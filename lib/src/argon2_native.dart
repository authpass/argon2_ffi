import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:argon2_ffi_base/argon2_ffi_base.dart';
import 'package:ffi/ffi.dart';

import 'bindings.dart';

/// Argon2 could not calculate a hash, for example because there is not enough
/// memory. It never contains any input.
final class const Argon2Exception(
  /// One of the `Argon2_ErrorCodes` in `argon2.h`.
  final int code,
  final String message,
) implements Exception {
  @override
  String toString() => 'Argon2Exception: $message ($code)';
}

/// The C implementation. [Argon2Arguments.memory] is in KiB, and
/// [Argon2Arguments.type] is 0 for Argon2d, 1 for Argon2i and 2 for Argon2id.
final class Argon2Native extends Argon2 {
  const Argon2Native();

  static const _ok = 0;
  static const _maxUint32 = 0xffffffff;

  /// 1.0 and 1.3.
  static const _versions = {0x10, 0x13};

  @override
  bool get isFfi => true;

  @override
  bool get isImplemented => true;

  /// Throws an [Argon2Exception] if there is no hash.
  @override
  Uint8List argon2(Argon2Arguments args) {
    for (final value in [
      args.memory,
      args.iterations,
      args.parallelism,
      args.type,
    ]) {
      // Dart would cut off the rest, and the hash would be a different one.
      RangeError.checkValueInInterval(value, 0, _maxUint32);
    }
    // The C code accepts any, and makes a hash nobody else would get.
    if (!_versions.contains(args.version)) {
      throw ArgumentError.value(args.version, 'version', 'is unknown');
    }
    return using((arena) {
      final password = _Secret(arena, args.key.length);
      final salt = _Secret(arena, args.salt.length);
      final hash = _Secret(arena, args.length);
      // Inside, so that the password is wiped whatever fails after this.
      try {
        password.write(args.key);
        salt.write(args.salt);
        final code = argon2Hash(
          args.iterations,
          args.memory,
          args.parallelism,
          password.pointer.cast(),
          args.key.length,
          salt.pointer.cast(),
          args.salt.length,
          hash.pointer.cast(),
          args.length,
          nullptr,
          0,
          args.type,
          args.version,
        );
        if (code != _ok) {
          throw Argon2Exception(code, argon2ErrorMessage(code).toDartString());
        }
        return Uint8List.fromList(hash.bytes);
      } finally {
        password.wipe();
        hash.wipe();
      }
    });
  }

  /// Like [argon2], in an isolate of its own.
  @override
  Future<Uint8List> argon2Async(Argon2Arguments args) =>
      Isolate.run(() => const Argon2Native().argon2(args));
}

/// Memory which doesn't keep what was in it.
extension type _Secret._(({Pointer<Uint8> pointer, int length}) _memory) {
  _Secret(Allocator allocator, int length)
    : _memory = (pointer: allocator<Uint8>(length), length: length);

  Pointer<Uint8> get pointer => _memory.pointer;
  Uint8List get bytes => pointer.asTypedList(_memory.length);

  void write(List<int> value) => bytes.setAll(0, value);
  void wipe() => bytes.fillRange(0, _memory.length, 0);
}

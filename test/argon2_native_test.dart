import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:argon2_ffi/argon2_ffi.dart';
import 'package:pointycastle/export.dart' hide Argon2BytesGenerator;
import 'package:pointycastle/key_derivators/argon2_native_int_impl.dart';
import 'package:test/test.dart';

const _d = 0;
const _i = 1;
const _id = 2;
const _version10 = 0x10;
const _version13 = 0x13;

Argon2Arguments _args({
  String password = 'password',
  String salt = 'somesalt',
  int memory = 256,
  int iterations = 2,
  int length = 32,
  int parallelism = 1,
  int type = _d,
  int version = _version13,
}) => Argon2Arguments(
  utf8.encode(password),
  utf8.encode(salt),
  memory,
  iterations,
  length,
  parallelism,
  type,
  version,
);

String _hex(Uint8List bytes) => [
  for (final byte in bytes) ...[byte.toRadixString(16).padLeft(2, '0')],
].join();

/// The same in Dart, by somebody else.
Uint8List _other(Argon2Arguments args) =>
    (Argon2BytesGenerator()..init(
          Argon2Parameters(
            args.type,
            args.salt,
            desiredKeyLength: args.length,
            iterations: args.iterations,
            memory: args.memory,
            lanes: args.parallelism,
            version: args.version,
          ),
        ))
        .process(args.key);

Matcher _throwsCode(int code) =>
    throwsA(isA<Argon2Exception>().having((e) => e.code, 'code', code));

void main() {
  const argon2 = Argon2Native();

  // From test.c of the reference implementation.
  for (final (args, expected) in [
    (
      _args(type: _i),
      '89e9029f4637b295beb027056a7336c414fadd43f6b208645281cb214a56452f',
    ),
    (
      _args(type: _i, parallelism: 2),
      '4ff5ce2769a1d7f4c8a491df09d41a9fbe90e5eb02155a13e4c01e20cd4eab61',
    ),
    (
      _args(type: _i, parallelism: 2, version: _version10),
      'b6c11560a6a9d61eac706b79a2f97d68b4463aa3ad87e00c07e2b01e90c564fb',
    ),
    (
      _args(type: _i, memory: 65536, password: 'differentpassword'),
      '14ae8da01afea8700c2358dcef7c5358d9021282bd88663a4562f59fb74d22ee',
    ),
    (
      _args(type: _id),
      '9dfeb910e80bad0311fee20f9c0e2b12c17987b4cac90c2ef54d5b3021c68bfe',
    ),
    (
      _args(type: _id, parallelism: 2),
      '6d093c501fd5999645e0ea3bf620d7b8be7fd2db59c20d9fff9539da2bf57037',
    ),
    (
      _args(type: _id, memory: 65536),
      '09316115d5cf24ed5a15a31a3ba326e5cf32edc24702987c02b6566f61913cf7',
    ),
  ]) {
    test('makes the hash ${expected.substring(0, 8)}', () {
      expect(_hex(argon2.argon2(args)), expected);
    });
  }

  for (final version in [_version10, _version13]) {
    for (final type in [_d, _i, _id]) {
      for (final parallelism in [1, 3]) {
        test('is the same as in Dart (version: $version, type: $type, '
            'parallelism: $parallelism)', () {
          final args = _args(
            type: type,
            version: version,
            parallelism: parallelism,
            iterations: 3,
          );
          expect(argon2.argon2(args), _other(args));
        });
      }
    }
  }

  test('makes the same hash in another isolate', () async {
    final args = _args();
    expect(await argon2.argon2Async(args), argon2.argon2(args));
  });

  test('takes an empty password', () {
    final args = _args(password: '');
    expect(argon2.argon2(args), _other(args));
  });

  test('throws instead of returning a wrong hash', () async {
    const saltTooShort = -6;
    const timeTooSmall = -12;
    const memoryTooLittle = -14;
    expect(
      () => argon2.argon2(_args(salt: 'short')),
      _throwsCode(saltTooShort),
    );
    expect(
      () => argon2.argon2(_args(iterations: 0)),
      _throwsCode(timeTooSmall),
    );
    expect(() => argon2.argon2(_args(memory: 1)), _throwsCode(memoryTooLittle));
    await expectLater(
      argon2.argon2Async(_args(salt: 'short')),
      _throwsCode(saltTooShort),
    );
  });

  test('does not cut off large numbers', () {
    const tooLarge = 0x100000000 + 256;
    expect(() => argon2.argon2(_args(memory: tooLarge)), throwsRangeError);
    expect(() => argon2.argon2(_args(iterations: -1)), throwsRangeError);
    // Cut off, this would be Argon2i.
    expect(
      () => argon2.argon2(_args(type: 0x100000000 + _i)),
      throwsRangeError,
    );
  });

  test('refuses an unknown version', () {
    expect(() => argon2.argon2(_args(version: 0x11)), throwsArgumentError);
  });

  test('says nothing about the input', () {
    try {
      argon2.argon2(_args(password: 'my secret', salt: 'short'));
      fail('It has to throw.');
    } on Argon2Exception catch (e) {
      expect(e.toString(), 'Argon2Exception: Salt is too short (-6)');
    }
  });

  test(
    'throws if there is not enough memory',
    () {
      const memoryAllocationError = -22;
      const twoTebibytes = 0x7fffffff;
      expect(
        () => argon2.argon2(_args(memory: twoTebibytes)),
        _throwsCode(memoryAllocationError),
      );
    },
    skip: _refusesTooMuchMemory()
        ? false
        : 'This system would really try to use all of it.',
  );
}

/// Others promise any amount, and run out of it later.
bool _refusesTooMuchMemory() {
  if (Platform.isWindows) {
    return true;
  }
  final setting = File('/proc/sys/vm/overcommit_memory');
  return setting.existsSync() && setting.readAsStringSync().trim() != '1';
}

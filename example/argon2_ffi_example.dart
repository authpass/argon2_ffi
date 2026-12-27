import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:argon2_ffi/argon2_ffi.dart';

Future<void> main() async {
  final random = Random.secure();
  final salt = Uint8List.fromList([
    for (var i = 0; i < 16; i++) ...[random.nextInt(256)],
  ]);
  final elapsed = Stopwatch()..start();
  final hash = await const Argon2Native().argon2Async(
    // Argon2d with 64 MiB, 3 rounds and 1 thread.
    Argon2Arguments(utf8.encode('password'), salt, 65536, 3, 32, 1, 0, 0x13),
  );
  stdout.writeln('${base64.encode(hash)} in ${elapsed.elapsedMilliseconds} ms');
}

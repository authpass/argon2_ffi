import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

/// Builds Argon2 for every platform, and for `dart test`.
Future<void> main(List<String> args) => build(args, (input, output) async {
  if (!input.config.buildCodeAssets) {
    return;
  }
  // Windows exports only what `argon2.h` marks anyway.
  final hidesInternals = input.config.code.targetOS != OS.windows;
  await CBuilder.library(
    name: 'argon2_ffi',
    assetName: 'src/bindings.dart',
    includes: const ['src/argon2'],
    sources: const [
      'src/argon2/argon2.c',
      'src/argon2/blake2/blake2b.c',
      'src/argon2/core.c',
      'src/argon2/encoding.c',
      'src/argon2/ref.c',
      'src/argon2/thread.c',
    ],
    // Argon2 has functions like `initialize` and `blake2b`. Exported, another
    // library of the program with the same names could be called instead.
    flags: [
      if (hidesInternals) ...['-fvisibility=hidden'],
    ],
    defines: {
      if (hidesInternals) ...{'A2_VISCTL': '1'},
    },
    libraries: [
      // Part of the C library since glibc 2.34.
      if (input.config.code.targetOS == OS.linux) ...['pthread'],
    ],
  ).run(input: input, output: output);
});

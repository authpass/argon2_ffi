# argon2_ffi

The [reference implementation](https://github.com/P-H-C/phc-winner-argon2) of
Argon2 for [AuthPass](https://github.com/authpass/authpass). It implements
`Argon2` of `argon2_ffi_base`, which
[kdbx.dart](https://github.com/authpass/kdbx.dart) uses to open and save files.

```dart
final hash = await const Argon2Native().argon2Async(arguments);
```

`argon2Async` works in an isolate of its own. Both functions throw an
`Argon2Exception` if there is no hash, for example without enough memory.

`hook/build.dart` compiles the C code for each platform, so there is no code for
a particular one. It needs a C compiler, or the NDK for Android. The web isn't
supported.

## Development

```bash
dart test
dart run example/argon2_ffi_example.dart
```

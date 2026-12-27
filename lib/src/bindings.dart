import 'dart:ffi';

import 'package:ffi/ffi.dart';

/// Not a leaf call. It can take seconds, and a leaf would keep all other
/// isolates from collecting garbage meanwhile.
@Native<
  Int Function(
    Uint32 iterations,
    Uint32 memory,
    Uint32 parallelism,
    Pointer<Void> password,
    Size passwordLength,
    Pointer<Void> salt,
    Size saltLength,
    Pointer<Void> hash,
    Size hashLength,
    Pointer<Char> encoded,
    Size encodedLength,
    Int type,
    Uint32 version,
  )
>(symbol: 'argon2_hash')
external int argon2Hash(
  int iterations,
  int memory,
  int parallelism,
  Pointer<Void> password,
  int passwordLength,
  Pointer<Void> salt,
  int saltLength,
  Pointer<Void> hash,
  int hashLength,
  Pointer<Char> encoded,
  int encodedLength,
  int type,
  int version,
);

@Native<Pointer<Utf8> Function(Int code)>(symbol: 'argon2_error_message')
external Pointer<Utf8> argon2ErrorMessage(int code);

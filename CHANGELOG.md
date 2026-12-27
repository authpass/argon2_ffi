## 2.0.0

* Throw an `Argon2Exception` if Argon2 fails. Before, the result was a key which
  has nothing to do with the password, for example without enough memory.
* Use `Argon2Native` instead of `Argon2FfiFlutter`. `argon2Async` works in an
  isolate of its own.
* Use the version from the arguments, refuse an unknown one, and support
  Argon2id. Before, the version was ignored.
* Export only the functions of Argon2, not its internal ones.
* Overwrite the password and the hash in native memory after use.
* Build with a hook instead of a Flutter plugin for each platform.
* Update the C code of Argon2.

## 1.0.0+2

* Upgrade to flutter 3.32.8 (gradle plugin, deprecated classes, etc)

## 1.0.0+1

* Upgrade to flutter 3.13, upgrade android gradle plugin, etc.

## 1.0.0

* Nullsafety "migration"

## 0.1.0

* Windows support.

## 0.0.1

* TODO: Describe initial release.

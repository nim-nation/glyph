## UUID version 4: 122 random bits plus the version and variant.
##
## `v4From` is deterministic and takes the caller's 16 bytes; `newV4` is the
## convenience that reads them from the operating system CSPRNG.

import std/result
import std/crypto/sysrand
import ./[errors, uuid]

func v4From*(random: array[16, byte]): Uuid =
  ## Sets the version (4) and RFC variant bits on the caller's bytes.
  var b = random
  b[6] = (b[6] and 0x0F'u8) or 0x40'u8
  b[8] = (b[8] and 0x3F'u8) or 0x80'u8
  result = fromBytes(b)

proc newV4*(): Result[Uuid, UuidError] =
  ## A fresh v4 from `std/crypto/sysrand`. The generator is never
  ## `std/random`: UUIDs must not be predictable.
  var b = default(array[16, byte])
  if not urandom(b):
    return err[Uuid, UuidError](
      uuidError(ueRandomFailed, "the system CSPRNG failed"))
  result = ok[Uuid, UuidError](v4From(b))

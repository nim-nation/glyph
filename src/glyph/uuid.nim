## The 128-bit UUID value, canonical text and comparison.
##
## A UUID is a plain 16-byte value: no heap allocation, no reference
## counting. The text form is always lowercase 8-4-4-4-12 with hyphens.
## `parseUuid` accepts the same form with either uppercase or lowercase hex
## and normalises it.

import std/[hashes, result]
import ./errors

type
  Uuid* = object
    data: array[16, byte]

  UuidVersion* = enum
    uvUnknown, uv1, uv2, uv3, uv4, uv5, uv6, uv7, uv8

  UuidVariant* = enum
    uvNCS, uvRFC9562, uvMicrosoft, uvFuture

const HexDigits = "0123456789abcdef"

func fromBytes*(bytes: array[16, byte]): Uuid =
  ## The raw 128 bits. Every 16-byte value is a valid UUID.
  result = Uuid(data: bytes)

func toBytes*(u: Uuid): array[16, byte] =
  ## A copy of the raw 128 bits, for storage as a BLOB or for inspection.
  result = u.data

func nilUuid*(): Uuid =
  ## 00000000-0000-0000-0000-000000000000.
  Uuid(data: default(array[16, byte]))

func maxUuid*(): Uuid =
  ## ffffffff-ffff-ffff-ffff-ffffffffffff.
  var b = default(array[16, byte])
  var i = 0
  while i < 16:
    b[i] = 0xFF'u8
    inc i
  result = fromBytes(b)

func isNil*(u: Uuid): bool =
  var i = 0
  while i < 16:
    if u.data[i] != 0'u8:
      return false
    inc i
  result = true

func isMax*(u: Uuid): bool =
  var i = 0
  while i < 16:
    if u.data[i] != 0xFF'u8:
      return false
    inc i
  result = true

func hexVal(c: char): int =
  case c
  of '0'..'9': ord(c) - ord('0')
  of 'a'..'f': ord(c) - ord('a') + 10
  of 'A'..'F': ord(c) - ord('A') + 10
  else: -1

proc parseUuid*(s: string): Result[Uuid, UuidError] =
  ## Strict canonical input: 36 characters, hyphens at 8/13/18/23, hex
  ## digits. Uppercase hex is accepted and normalised by `$`. Braces,
  ## `urn:uuid:` prefixes, whitespace and unhyphenated hex are rejected.
  if s.len != 36:
    return err[Uuid, UuidError](uuidError(ueBadLength))
  var raw = default(array[16, byte])
  var i = 0
  var j = 0
  while i < s.len:
    if i == 8 or i == 13 or i == 18 or i == 23:
      if s[i] != '-':
        return err[Uuid, UuidError](uuidError(ueBadFormat))
      inc i
    else:
      if s[i] == '-':
        return err[Uuid, UuidError](uuidError(ueBadFormat))
      if i + 1 >= s.len:
        return err[Uuid, UuidError](uuidError(ueBadFormat))
      let hi = hexVal(s[i])
      let lo = hexVal(s[i + 1])
      if hi < 0 or lo < 0:
        return err[Uuid, UuidError](uuidError(ueBadHex))
      raw[j] = byte(hi * 16 + lo)
      inc j
      i += 2
  result = ok[Uuid, UuidError](fromBytes(raw))

func `$`*(u: Uuid): string =
  ## Canonical lowercase text: 8-4-4-4-12.
  let b = toBytes(u)
  result = newStringOfCap(36)
  var i = 0
  while i < 16:
    if i == 4 or i == 6 or i == 8 or i == 10:
      result.add '-'
    result.add HexDigits[int(b[i]) shr 4]
    result.add HexDigits[int(b[i]) and 15]
    inc i

func `==`*(a, b: Uuid): bool =
  var i = 0
  while i < 16:
    if a.data[i] != b.data[i]:
      return false
    inc i
  result = true

func `<`*(a, b: Uuid): bool =
  ## Byte-wise lexical order. For canonical text this is the same order as
  ## comparing the strings.
  var i = 0
  while i < 16:
    if a.data[i] != b.data[i]:
      return a.data[i] < b.data[i]
    inc i
  result = false

func `<=`*(a, b: Uuid): bool =
  a < b or a == b

func hash*(u: Uuid): Hash =
  var h: Hash = 0
  var i = 0
  while i < 16:
    h = h !& uint(u.data[i])
    inc i
  result = !$h

func version*(u: Uuid): UuidVersion =
  ## The version nibble. `uvUnknown` is the reserved value 0; nil and max
  ## UUIDs also report it.
  let v = int((u.data[6] shr 4) and 0x0F'u8)
  case v
  of 1: uv1
  of 2: uv2
  of 3: uv3
  of 4: uv4
  of 5: uv5
  of 6: uv6
  of 7: uv7
  of 8: uv8
  else: uvUnknown

func variant*(u: Uuid): UuidVariant =
  ## The variant bits of octet 8.
  let b = u.data[8]
  if (b and 0x80'u8) == 0'u8:
    result = uvNCS
  elif (b and 0xC0'u8) == 0x80'u8:
    result = uvRFC9562
  elif (b and 0xE0'u8) == 0xC0'u8:
    result = uvMicrosoft
  else:
    result = uvFuture

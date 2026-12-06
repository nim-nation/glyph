## UUID version 7: Unix milliseconds plus a 12-bit counter and 62 random
## bits, ordered per generator.
##
## The generator is a value the caller owns. It has no global state and is
## not thread-safe: one generator per lane or worker. `next` is pure and
## deterministic; `newV7` reads the clock and the system CSPRNG.

import std/[result, times]
import std/crypto/sysrand
import ./[errors, uuid]

type
  V7Generator* = object
    ## Per-caller state: the last millisecond and the 12-bit counter that
    ## lives in `rand_a`.
    lastMs: int64
    counter: uint16
    started: bool

func initV7Generator*(): V7Generator =
  ## A fresh generator. The first `next` call sets the timestamp.
  V7Generator()

func next*(g: var V7Generator; nowMs: int64;
           random: array[8, byte]): Uuid =
  ## The deterministic core. Within one generator the result is strictly
  ## increasing: the same millisecond bumps the counter, a clock that goes
  ## backwards keeps the last timestamp, and a counter overflow advances the
  ## timestamp by one millisecond.
  var ms = nowMs
  if ms < 0:
    ms = 0
  var counter = 0'u16
  if g.started:
    if ms > g.lastMs:
      counter = 0'u16
    else:
      ms = g.lastMs
      counter = g.counter + 1'u16
      if counter > 0x0FFF'u16:
        ms = g.lastMs + 1
        counter = 0'u16
  g.started = true
  g.lastMs = ms
  g.counter = counter

  let ts = uint64(ms) and 0xFFFFFFFFFFFF'u64
  var b = default(array[16, byte])
  b[0] = byte((ts shr 40) and 0xFF'u64)
  b[1] = byte((ts shr 32) and 0xFF'u64)
  b[2] = byte((ts shr 24) and 0xFF'u64)
  b[3] = byte((ts shr 16) and 0xFF'u64)
  b[4] = byte((ts shr 8) and 0xFF'u64)
  b[5] = byte(ts and 0xFF'u64)
  b[6] = 0x70'u8 or byte((counter shr 8) and 0x0F'u16)
  b[7] = byte(counter and 0xFF'u16)
  b[8] = 0x80'u8 or (random[0] and 0x3F'u8)
  var i = 0
  while i < 7:
    b[9 + i] = random[1 + i]
    inc i
  result = fromBytes(b)

proc v7Time*(u: Uuid): Result[int64, UuidError] =
  ## The 48-bit Unix millisecond timestamp of a v7 UUID. Any other version
  ## is `ueBadVersion`.
  if version(u) != uv7:
    return err[int64, UuidError](uuidError(ueBadVersion))
  let b = toBytes(u)
  var ms = 0'u64
  var i = 0
  while i < 6:
    ms = (ms shl 8) or uint64(b[i])
    inc i
  result = ok[int64, UuidError](int64(ms))

proc newV7*(g: var V7Generator): Result[Uuid, UuidError] =
  ## A v7 for the current wall clock. The 62 random bits come from
  ## `std/crypto/sysrand`.
  var rnd = default(array[8, byte])
  if not urandom(rnd):
    return err[Uuid, UuidError](
      uuidError(ueRandomFailed, "the system CSPRNG failed"))
  let t = getTime()
  let ms = toUnix(t) * 1000'i64 + int64(nanosecond(t)) div 1_000_000'i64
  result = ok[Uuid, UuidError](next(g, ms, rnd))

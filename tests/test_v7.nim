import std/[assertions, result, syncio]
import glyph

proc expectOk(r: Result[Uuid, UuidError]): Uuid {.raises.} =
  case r
  of Ok(u):
    result = u
  of Err(e):
    raiseAssert(e.message)

proc timeOf(u: Uuid): int64 {.raises.} =
  case v7Time(u)
  of Ok(ms):
    result = ms
  of Err(e):
    raiseAssert(e.message)

proc main() {.raises.} =
  # Exact layout with a known timestamp and all-ones random bytes.
  var g = initV7Generator()
  var rnd = default(array[8, byte])
  var i = 0
  while i < 8:
    rnd[i] = 0xFF'u8
    inc i
  let u = next(g, 1'i64, rnd)
  let b = toBytes(u)
  i = 0
  while i < 5:
    assert b[i] == 0'u8
    inc i
  assert b[5] == 1'u8
  assert b[6] == 0x70'u8
  assert b[7] == 0x00'u8
  assert b[8] == 0xBF'u8
  i = 0
  while i < 7:
    assert b[9 + i] == 0xFF'u8
    inc i
  assert version(u) == uv7
  assert variant(u) == uvRFC9562
  assert timeOf(u) == 1'i64

  # The same millisecond increments the 12-bit counter.
  let second = next(g, 1'i64, rnd)
  let sb = toBytes(second)
  assert sb[6] == 0x70'u8
  assert sb[7] == 0x01'u8
  assert timeOf(second) == 1'i64
  assert u < second

  # A later millisecond resets the counter.
  let later = next(g, 2'i64, rnd)
  let lb = toBytes(later)
  assert lb[7] == 0x00'u8
  assert timeOf(later) == 2'i64
  assert second < later

  # A backwards clock keeps the last timestamp and bumps the counter.
  let backwards = next(g, 1'i64, rnd)
  assert timeOf(backwards) == 2'i64
  assert later < backwards

  # Counter overflow advances the timestamp by one millisecond.
  var overflow = initV7Generator()
  var prev = next(overflow, 10'i64, rnd)
  i = 0
  while i < 4096:
    let n = next(overflow, 10'i64, rnd)
    assert prev < n
    prev = n
    inc i
  assert timeOf(prev) == 11'i64

  # A non-v7 value has no timestamp.
  case v7Time(v4From(default(array[16, byte])))
  of Ok(_):
    assert false
  of Err(e):
    assert e.kind == ueBadVersion

  # The convenience path is ordered too.
  var live = initV7Generator()
  let firstLive = expectOk(newV7(live))
  let secondLive = expectOk(newV7(live))
  assert version(firstLive) == uv7
  assert variant(firstLive) == uvRFC9562
  assert firstLive < secondLive

  echo "test_v7: ok"

try: main()
except: echo "test_v7: unexpected error"

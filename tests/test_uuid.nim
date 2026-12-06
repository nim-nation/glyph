import std/[assertions, result, syncio, tables]
import glyph

proc expectUuid(s: string; want: string) =
  case parseUuid(s)
  of Ok(u):
    assert $u == want
  of Err(e):
    echo "parse failed: ", e.message
    assert false

proc main() {.raises.} =
  assert $nilUuid() == "00000000-0000-0000-0000-000000000000"
  assert isNil(nilUuid())
  assert default(Uuid) == nilUuid()
  assert not isNil(maxUuid())
  assert $maxUuid() == "ffffffff-ffff-ffff-ffff-ffffffffffff"
  assert isMax(maxUuid())

  case parseUuid("00000000-0000-0000-c000-000000000000")
  of Ok(u):
    assert variant(u) == uvMicrosoft
  of Err(e):
    assert false

  let v7text = "01937b1a-4e5c-7f2a-b3d1-4a8e9c0f1234"
  expectUuid(v7text, v7text)
  expectUuid("01937B1A-4E5C-7F2A-B3D1-4A8E9C0F1234", v7text)

  case parseUuid(v7text)
  of Ok(u):
    assert version(u) == uv7
    assert variant(u) == uvRFC9562
    assert not isNil(u)
    assert not isMax(u)
    let copy = fromBytes(toBytes(u))
    assert copy == u
    assert $copy == v7text
  of Err(e):
    echo "parse failed: ", e.message
    assert false

  case parseUuid("00000000-0000-0000-0000-000000000000")
  of Ok(u):
    assert version(u) == uvUnknown
    assert isNil(u)
  of Err(e):
    assert false

  case parseUuid("ffffffff-ffff-ffff-ffff-ffffffffffff")
  of Ok(u):
    assert version(u) == uvUnknown
    assert variant(u) == uvFuture
    assert isMax(u)
  of Err(e):
    assert false

  for bad in ["", "01937b1a-4e5c-7f2a-b3d1-4a8e9c0f123",
              "01937b1a-4e5c-7f2a-b3d1-4a8e9c0f12345"]:
    case parseUuid(bad)
    of Ok(_):
      echo "accepted too-short/long: ", bad
      assert false
    of Err(e):
      assert e.kind == ueBadLength

  case parseUuid("01937b1a4-e5c-7f2a-b3d1-4a8e9c0f1234")
  of Ok(_):
    assert false
  of Err(e):
    assert e.kind == ueBadFormat

  case parseUuid("01937b1a-4e5c-7f2a-b3d1-4a8e9c0f12zz")
  of Ok(_):
    assert false
  of Err(e):
    assert e.kind == ueBadHex

  case parseUuid("{01937b1a-4e5c-7f2a-b3d1-4a8e9c0f12}")
  of Ok(_):
    assert false
  of Err(e):
    assert e.kind in {ueBadLength, ueBadFormat, ueBadHex}

  # Every 16-byte pattern is a valid value and survives the copy.
  var mixed = default(array[16, byte])
  var k = 0
  while k < 16:
    mixed[k] = byte(0x10 + k)
    inc k
  let roundtrip = toBytes(fromBytes(mixed))
  k = 0
  while k < 16:
    assert roundtrip[k] == mixed[k]
    inc k

  let a = fromBytes(default(array[16, byte]))
  let b = maxUuid()
  assert a < b
  assert a <= b
  assert b > a
  assert a == nilUuid()
  assert hash(a) == hash(nilUuid())
  assert hash(a) != hash(b)

  var t = initTable[Uuid, int]()
  t[a] = 7
  t[b] = 9
  assert t[a] == 7
  assert t[b] == 9
  assert t.len == 2

  assert message(uuidError(ueBadLength)) == "UUID must be 36 characters"
  assert message(uuidError(ueBadHex)).len > 0

  echo "test_uuid: ok"

try: main()
except: echo "test_uuid: unexpected error"

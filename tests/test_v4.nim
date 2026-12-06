import std/[assertions, result, syncio]
import glyph

proc main() {.raises.} =
  var zero = default(array[16, byte])
  let a = v4From(zero)
  let ab = toBytes(a)
  assert ab[6] == 0x40'u8
  assert ab[8] == 0x80'u8
  var i = 0
  while i < 16:
    if i != 6 and i != 8:
      assert ab[i] == 0'u8
    inc i
  assert version(a) == uv4
  assert variant(a) == uvRFC9562

  var ones = default(array[16, byte])
  i = 0
  while i < 16:
    ones[i] = 0xFF'u8
    inc i
  let b = v4From(ones)
  let bb = toBytes(b)
  assert bb[6] == 0x4F'u8
  assert bb[8] == 0xBF'u8
  assert version(b) == uv4
  assert variant(b) == uvRFC9562

  # Only the version nibble and the variant bits may change.
  var mixed = default(array[16, byte])
  i = 0
  while i < 16:
    mixed[i] = byte(0xA0 + i)
    inc i
  let m = v4From(mixed)
  let mb = toBytes(m)
  i = 0
  while i < 16:
    if i != 6 and i != 8:
      assert mb[i] == mixed[i]
    inc i
  assert mb[6] == ((mixed[6] and 0x0F'u8) or 0x40'u8)
  assert mb[8] == ((mixed[8] and 0x3F'u8) or 0x80'u8)

  case newV4()
  of Ok(u):
    assert version(u) == uv4
    assert variant(u) == uvRFC9562
    assert not isNil(u)
  of Err(e):
    echo "newV4 failed: ", e.message
    assert false

  case newV4()
  of Ok(first):
    case newV4()
    of Ok(second):
      assert $first != $second
    of Err(e):
      assert false
  of Err(e):
    assert false

  echo "test_v4: ok"

try: main()
except: echo "test_v4: unexpected error"

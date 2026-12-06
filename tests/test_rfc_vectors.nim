import std/[assertions, result, syncio]
import glyph

proc check(text: string; ver: UuidVersion; variantWant: UuidVariant) =
  case parseUuid(text)
  of Ok(u):
    assert version(u) == ver
    assert variant(u) == variantWant
    assert $u == text
  of Err(e):
    echo "parse failed for ", text, ": ", e.message
    assert false

proc main() {.raises.} =
  # RFC 9562 Appendix A. The parser is version-agnostic on purpose.
  check("c232ab00-9414-11ec-b3c8-9f6bdeced846", uv1, uvRFC9562)
  check("5df41881-3aed-3515-88a7-2f4a814cf09e", uv3, uvRFC9562)
  check("919108f7-52d1-4320-9bac-f847db4148a8", uv4, uvRFC9562)
  check("2ed6657d-e927-568b-95e1-2665a8aea6a2", uv5, uvRFC9562)
  check("1ec9414c-232a-6b00-b3c8-9f6bdeced846", uv6, uvRFC9562)
  check("017f22e2-79b0-7cc3-98c4-dc0c0c07398f", uv7, uvRFC9562)
  check("00000000-0000-0000-0000-000000000000", uvUnknown, uvNCS)
  check("ffffffff-ffff-ffff-ffff-ffffffffffff", uvUnknown, uvFuture)

  echo "test_rfc_vectors: ok"

try: main()
except: echo "test_rfc_vectors: unexpected error"

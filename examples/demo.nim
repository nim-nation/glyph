import std/[result, syncio]
import glyph

proc main() {.raises.} =
  case newV4()
  of Ok(u):
    echo "v4 ", $u
  of Err(e):
    echo "v4 failed: ", e.message

  var gen = initV7Generator()
  case newV7(gen)
  of Ok(a):
    case newV7(gen)
    of Ok(b):
      echo "v7 ", $a
      echo "v7 ", $b
      echo "ordered: ", a < b
    of Err(e):
      echo "v7 failed: ", e.message
  of Err(e):
    echo "v7 failed: ", e.message

  case parseUuid("C232AB00-9414-11EC-B3C8-9F6BDECED846")
  of Ok(u):
    echo "parsed ", $u, " version ", version(u)
  of Err(e):
    echo "parse failed: ", e.message

try:
  main()
except:
  echo "demo: unexpected error"

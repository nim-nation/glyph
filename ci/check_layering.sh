#!/bin/sh
# glyph is a leaf: std only. It must never reach HTTP, DI, SQL or JSON.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
nimony=${NIMONY:-nimony}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/glyph-check.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/probe.nim" <<'EOF'
import std/result
import glyph

case parseUuid("01937b1a-4e5c-7f2a-b3d1-4a8e9c0f1234")
of Ok(u):
  discard u.version
of Err(_):
  discard
EOF

cd "$root"
if ! "$nimony" c -p:src --depfile:"$tmp/dep.nif" "$tmp/probe.nim" >/dev/null 2>&1; then
  echo "glyph-layering: FAIL (probe did not compile)"
  exit 1
fi
if grep -Eq 'stratus|vessel|siphon|breeze|anchor|helm|jot|sigil|pulse' "$tmp/dep.nif"; then
  echo "glyph-layering: FAIL (leaf reaches another package)"
  grep -E 'stratus|vessel|siphon|breeze|anchor|helm|jot|sigil|pulse' "$tmp/dep.nif" | head -20
  exit 1
fi

# UUID randomness is security-relevant. std/random is seedable and
# predictable; md5/sha1 are not used by v4 or v7.
if grep -RInE '^[[:space:]]*(import|export).*std/(random|md5|sha1)' src >"$tmp/forbidden.out" 2>&1; then
  echo "glyph-layering: FAIL (forbidden random or hash source)"
  cat "$tmp/forbidden.out"
  exit 1
fi

echo "glyph-layering: ok"

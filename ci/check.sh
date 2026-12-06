#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
nimony=${NIMONY:-nimony}
cd "$root"
"$root/ci/check_layering.sh"
"$root/run-tests.sh"
"$nimony" c -r examples/demo.nim

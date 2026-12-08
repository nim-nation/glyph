#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
nimony=${NIMONY:-nimony}
cd "$root"
"$root/ci/check_layering.sh"
# Tests (incl. the demo run) live in run-tests.sh, a separate CI job.

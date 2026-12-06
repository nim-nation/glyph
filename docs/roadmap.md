# glyph roadmap

## Parsing

- A tolerant input mode (braces, `urn:uuid:`, unhyphenated hex) only if a
  real caller needs it. The canonical output would stay lowercase.
- A `Uuid` JSON codec if `jot` grows a standard textual UUID mapping; the
  package must not depend on JSON.

## More versions

- **v3/v5**: name-based, MD5/SHA-1. Useful for deterministic ids; adds
  `std/md5` or `std/sha1` and the namespace constants.
- **v6**: reordered v1, sortable. Needs a Gregorian timestamp and a node id.
- **v8**: custom bits; easy once there is a caller with a defined layout.
- **v1**: not recommended: MAC/node exposure and a non-sortable layout.

## v7

- Evaluate a 42-bit millisecond + 12-bit counter layout with an explicit
  batch API for very high rates.
- A `V7Generator` clock source parameter, so tests and simulations do not
  need `getTime`.
- A monotonic multi-process strategy (per-process random counter seed) if a
  deployment needs cross-process ordering within one millisecond.

## Representation

- Revisit `distinct array[16, byte]` when Nimony's `borrow` support is
  proven on the C, native and wasm backends. It would remove the wrapper
  without changing the public API.

## Integration (not in this package)

- `siphon`: make the `uuid` column carry `glyph.Uuid` instead of
  `string`, with the driver binding to `TEXT`/`UUID`. This is a siphon
  macro and dialect change, not a glyph change.
- `sigil`: validate/generate the `jti` claim as a UUID.
- `stratus`: request ids are implemented in
  `stratus/http/requestid` on top of `glyph` v7. Structured logging and
  trace plumbing remain stratus work.
- Opaque secrets (session ids, CSRF tokens, socket ids) stay random bytes;
  do not turn them into UUIDs.

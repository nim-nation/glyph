# glyph — agent notes

- glyph is the UUID leaf. It knows `std` only: never `stratus`, `vessel`,
  `siphon`, `breeze`, `anchor`, `helm`, `jot`, `sigil` or `pulse`.
  `ci/check_layering.sh` enforces it.
- The public value is `Uuid`, a 16-byte `object` with a private array.
  Construct it with `fromBytes`/parsing/generation; read it with `toBytes`.
- Canonical output is always lowercase 8-4-4-4-12. Parsing accepts uppercase
  hex in that same layout and normalises it. Do not accept braces, URNs,
  whitespace or unhyphenated hex without an explicit roadmap change.
- v4 and v7 only. Do not add v1/v3/v5/v6/v8 without vectors and a call site.
- All randomness comes from `std/crypto/sysrand.urandom`. Never import
  `std/random`; a predictable UUID is a security bug. md5/sha1 are not used.
- `v4From`, `next` and `v7Time` are the deterministic core; `newV4` and
  `newV7` are the clock/CSPRNG conveniences. Keep that split.
- A `V7Generator` is explicit caller state, not a global. It is not
  thread-safe; one per lane or worker. Within one generator, output is
  strictly increasing.
- Expected failures are `Result[_, UuidError]`; no exceptions for control
  flow. `UuidError.detail` is diagnostics only.
- Keep the RFC 9562 Appendix A vectors green. They are the contract for
  version, variant and text layout.
- Run `NIMONY=$HOME/Development/projects/nimony-src/bin/nimony ./ci/check.sh`
  after any change.
- Keep `README.md`, `docs/design.md` and `docs/roadmap.md` in sync with
  the API and limits.

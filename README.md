# glyph

RFC 9562 UUIDs for Nimony 0.6.5. The MVP covers the two versions an
application actually needs: **v4** (random) and **v7** (time-ordered). The
value is 16 bytes on the stack; the text form is canonical and the v7
generator state is explicit.

`glyph` is a leaf: it knows `std` only, never HTTP, DI, SQL or JSON.

## Quick start

```nim
import std/[result, syncio]
import glyph

case newV4()
of Ok(id):
  echo $id                         # 7420496c-0c90-4208-9e7b-fd9920767f36
of Err(e):
  echo e.message

var gen = initV7Generator()
case newV7(gen)
of Ok(id):
  echo $id                         # 01a24927-1e7a-7000-8999-bffd3758898c
  echo version(id)                 # uv7
of Err(e):
  echo e.message
```

Parsing is strict; the output is always canonical lowercase:

```nim
case parseUuid("01937B1A-4E5C-7F2A-B3D1-4A8E9C0F1234")
of Ok(id):
  echo $id                         # 01937b1a-4e5c-7f2a-b3d1-4a8e9c0f1234
of Err(e):
  echo e.message
```

## When to use which

- **v4** for opaque values where ordering does not matter: correlation ids in
  an external system, fixtures, one-off identifiers.
- **v7** for primary keys, request ids and anything inserted or sorted over
  time. The first 48 bits are the Unix millisecond, so canonical text sorts
  by creation time.
- Neither is a secret. Use `std/crypto/sysrand` bytes directly for session,
  CSRF and reset tokens.

## API

| Symbol | Meaning |
|---|---|
| `Uuid` | 128-bit value; `default(Uuid)` is the nil UUID |
| `fromBytes` / `toBytes` | copy the raw 16 bytes, for BLOBs and inspection |
| `nilUuid` / `maxUuid` / `isNil` / `isMax` | RFC 9562 sentinels |
| `parseUuid(s)` | `Result[Uuid, UuidError]`; canonical 36-character input |
| `$` | canonical lowercase 8-4-4-4-12 |
| `==`, `<`, `<=`, `hash` | value semantics; usable in `Table` and sorting |
| `version` / `variant` | the RFC fields as enums |
| `v4From(random)` / `newV4()` | deterministic v4 / CSPRNG v4 |
| `initV7Generator` / `next` / `newV7` | explicit v7 generator / CSPRNG v7 |
| `v7Time(u)` | the 48-bit Unix millisecond timestamp, or `ueBadVersion` |
| `UuidError`, `message(e)` | typed failure and a short description |
| `UuidErrorKind` | `ueBadLength`, `ueBadFormat`, `ueBadHex`, `ueBadVersion`, `ueRandomFailed` |

`newV4`, `newV7`, `parseUuid` and `v7Time` return `Result`: expected
failures are values, not exceptions.

## Text form

- Output: exactly 36 characters, lowercase, hyphens at 8/13/18/23.
- Input: the same layout with uppercase or lowercase hex; uppercase is
  normalised.
- Rejected: braces, `urn:uuid:` prefixes, whitespace, unhyphenated hex and
  any other length.

This is deliberate: one canonical spelling for storage and one predictable
parser. A tolerant input mode can be added later without changing the value
type.

## v7 ordering

`next(gen, nowMs, random)` is the deterministic core:

- the first call sets the timestamp;
- a later timestamp resets the 12-bit counter to zero;
- the same millisecond increments the counter;
- a clock that goes backwards keeps the last timestamp and increments the
  counter, so the identifier never moves backwards;
- a counter overflow (4096 identifiers in one millisecond) advances the
  timestamp by one millisecond.

Within one generator, v7 values are strictly increasing and their canonical
text sorts in creation order. `V7Generator` is a value with mutable state and
is **not thread-safe**: use one generator per lane or worker. `newV7` reads
the wall clock and `std/crypto/sysrand`; it never uses `std/random`.

`newV7` can be slightly ahead of the wall clock after a counter overflow.
RFC 9562 section 6.2 allows this to preserve monotonicity.

## Security

v4 uses 122 random bits; v7 uses a 12-bit counter and 62 random bits plus
the timestamp. v4 reads all 122 random bits from the operating system CSPRNG
(`std/crypto/sysrand`); v7 reads its 62 random bits from there. Neither uses
a seedable generator. A UUID is not a secret: do not use it as a session
token, CSRF token or password-reset token. Those stay opaque random bytes in
`helm`, `anchor` and `pulse`.

## Integration

- `siphon` declares a `uuid` column but currently stores it as `TEXT`.
  `$id` produces exactly the canonical text that column expects.
- `stratus` ships `requestIdMiddleware` (in `stratus/http/requestid`),
  built on `glyph` v7. It reuses a valid incoming `X-Request-ID` and echoes
  the id on the answered response.
- `sigil`'s `jti` claim is a natural UUID use case; validation is future
  work, not a dependency of this package.

## Tests

```sh
cd glyph
NIMONY=$HOME/Development/projects/nimony-src/bin/nimony ./ci/check.sh
```

The suite covers RFC 9562 Appendix A vectors, v4 version/variant masking, the
v7 counter and clock regression, strict parsing and hash/table use.

## References

- [RFC 9562](https://www.rfc-editor.org/rfc/rfc9562.html): UUIDs (v4 §5.4,
  v7 §5.7, monotonicity §6.2, test vectors Appendix A).
- [RFC 4122](https://www.rfc-editor.org/rfc/rfc4122.html): the previous
  specification; v1/v3/v5 remain valid.
- [google/uuid](https://github.com/google/uuid): v7 timestamp + counter
  approach and injectable readers.
- [akvilary/uniq](https://github.com/akvilary/uniq): RFC 9562 in Nim,
  `distinct array[16, byte]`.
- [nim-lang/RFCs#566](https://github.com/nim-lang/RFCs/issues/566): the
  proposal for a standard-library `std/uuid`, still not part of Nimony.

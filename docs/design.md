# glyph design

## Value

```nim
Uuid = object
  data: array[16, byte]
```

Sixteen bytes, copied by value, no heap allocation and no reference
counting. The field is private: the invariant is "any 16 bytes are a valid
UUID", so there is no invalid bit pattern to protect, but construction still
goes through `fromBytes`, parsing or a generator so the version/variant
rules live in one place.

`default(Uuid)` is the nil UUID. `==`, `<`, `<=` and `hash` are
implemented byte-wise. Canonical text is lowercase, so byte order and text
order agree.

### Why not `distinct array[16, byte]`?

It is the better representation once Nimony's `borrow`/converter ergonomics
for `distinct` are verified on all backends. Today an object keeps the
public API ordinary and avoids an untested compiler path. The change is
internal: `fromBytes`/`toBytes` and the operators hide the field.

### Why not two `uint64`?

Pairs are convenient for SQL bindings but make the big-endian RFC layout and
the text form harder to audit. `toBytes` already gives a binding a flat
16-byte buffer.

## v4 layout

```text
byte  0..3   4..5   6        7    8        9..15
      random random ver=4    rand var=10   random
```

`v4From` keeps the caller's 122 random bits and overwrites only the version
nibble (`0x40`) and the variant bits (`0x80`). `newV4` fills 16 bytes
from `std/crypto/sysrand`.

## v7 layout

```text
 0                   1                   2                   3
 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|                           unix_ts_ms                          |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|          unix_ts_ms           |  ver  |       rand_a          |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|var|                        rand_b                             |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|                            rand_b                             |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
```

- bytes 0–5: Unix milliseconds, big-endian, 48 bits;
- byte 6 high nibble: `0111` (version 7);
- bytes 6 low nibble + byte 7: the 12-bit per-generator counter (`rand_a`);
- byte 8 high bits: `10` (RFC variant);
- byte 8 low 6 bits + bytes 9–15: 62 random bits (`rand_b`).

`next(gen, nowMs, random)` takes exactly 8 random bytes: the low 6 bits of
the first byte and the other 7 bytes fill `rand_b`.

### Generator state

```nim
V7Generator = object
  lastMs: int64
  counter: uint16
  started: bool
```

The algorithm:

1. first call: `lastMs = nowMs`, `counter = 0`;
2. `nowMs > lastMs`: use `nowMs`, reset the counter;
3. `nowMs <= lastMs`: keep `lastMs`, increment the counter;
4. counter overflow: `lastMs + 1`, counter `0`.

This gives strict per-generator monotonicity without a global lock. The
cost is that a burst above 4096 identifiers per millisecond advances the
timestamp by at most one millisecond per overflow; RFC 9562 §6.2 permits
this. A clock that steps backwards is absorbed the same way.

`newV7` reads `getTime()` (seconds + nanoseconds, converted to
milliseconds) and 8 bytes from `urandom`. It returns `ueRandomFailed` if
the CSPRNG is unavailable; the caller decides whether that is fatal.

## Errors

`UuidErrorKind`: `ueBadLength`, `ueBadFormat`, `ueBadHex`,
`ueBadVersion`, `ueRandomFailed`. `message(e)` is stable and safe to
show; `detail` is for logs.

## References

- RFC 9562 §5.4 (v4), §5.7 (v7), §6.2 (monotonicity), Appendix A.3/A.6.
- RFC 4122 (previous specification).
- `google/uuid` `version4.go`/`version7.go`: bit masking and timestamp +
  counter with injectable randomness.
- `akvilary/uniq`: RFC 9562 in Nim, all versions.

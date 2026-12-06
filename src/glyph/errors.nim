## Typed UUID errors.
##
## Expected failures travel as values: parsing and generation return
## `Result[T, UuidError]`. `detail` is for diagnostics and never contains
## secret material.

type
  UuidErrorKind* = enum
    ueBadLength
    ueBadFormat
    ueBadHex
    ueBadVersion
    ueRandomFailed

  UuidError* = object
    kind*: UuidErrorKind
    detail*: string

func uuidError*(kind: UuidErrorKind; detail = ""): UuidError =
  UuidError(kind: kind, detail: detail)

func message*(e: UuidError): string =
  ## A short, stable description. `detail` is deliberately not included.
  case e.kind
  of ueBadLength: "UUID must be 36 characters"
  of ueBadFormat: "UUID must use the 8-4-4-4-12 hyphen layout"
  of ueBadHex: "UUID contains a non-hexadecimal character"
  of ueBadVersion: "UUID is not version 7"
  of ueRandomFailed: "the system CSPRNG failed"

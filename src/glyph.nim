## glyph — UUIDs for Nimony.
##
## RFC 9562 values: v4 (random) and v7 (time-ordered). The value is 16 bytes
## on the stack, the text form is canonical and the generator state is
## explicit.
##
## ```nim
## import glyph
##
## let id = newV4()
## case id
## of Ok(u): echo $u
## of Err(e): echo e.message
## ```

import glyph/[errors, uuid, v4, v7]
export errors
export uuid
export v4
export v7

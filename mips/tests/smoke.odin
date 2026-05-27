package mips_tests

import "core:fmt"
import mips "../"

main :: proc() {
    add_enc := mips.ENCODING_TABLE[.ADD]
    fmt.printfln("ADD encodings: %d", len(add_enc))
    if len(add_enc) > 0 {
        fmt.printfln("  bits=%08x mask=%08x", add_enc[0].bits, add_enc[0].mask)
    }
}

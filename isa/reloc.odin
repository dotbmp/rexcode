package isa

// =============================================================================
// RELOCATION (shared interop currency, ELF-rela-shaped)
// =============================================================================
//
// The struct shape is universal across architectures. The `type` field is
// the relocation kind; the set of valid kinds is per-arch (x86 has
// REL8/REL32/ABS32/ABS64; RISC-V has BRANCH/JAL/CALL/PCREL_HI20/
// PCREL_LO12_I/S/HI20/LO12_I/S/RVC_BRANCH/RVC_JUMP/...; ARM has its own).
// To keep one common struct, the kinds live in this enum and arches use
// whichever subset they emit.

Relocation_Type :: enum u8 {
    NONE = 0,

    // x86
    REL8,    // 8-bit PC-relative (short jump)
    REL32,   // 32-bit PC-relative (call, jmp, RIP-relative)
    ABS32,   // 32-bit absolute address
    ABS64,   // 64-bit absolute address
}

// Relocation entry: 16 bytes, cache-line friendly. Layout intentionally
// mirrors ELF rela so this can flow into a linker/object emitter
// unchanged.
Relocation :: struct #packed {
    offset:   u32,             // byte offset in output where fixup needed
    label_id: u32,             // label ID this references
    addend:   i32,             // addend for relocation calculation
    type:     Relocation_Type,
    size:     u8,              // bytes to patch (1, 4, or 8)
    inst_idx: u16,             // instruction index (for error reporting)
}
#assert(size_of(Relocation) == 16)

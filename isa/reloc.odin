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

// -----------------------------------------------------------------------------
// Patch primitives
// -----------------------------------------------------------------------------
//
// Byte-level write helpers for the universal patch kinds. Each is a pure
// utility: the caller decides which kind to call (based on its own per-arch
// relocation type enum) and computes `next_pc` (the byte address after the
// value field, used to anchor PC-relative math).
//
// These match x86 semantics where the patched value covers `reloc.size`
// bytes contiguously starting at `patch_offset`, with `next_pc =
// patch_offset + reloc.size`. RISC-V (where immediates are scattered)
// will introduce its own scatter/gather helpers; these stay for x86 and
// any arch with contiguous PC-rel offsets.

// Patch an 8-bit signed PC-relative offset. Returns false if the
// resolved offset is outside [-128, 127]; the byte is still written
// (truncated) so the caller can decide how to report.
patch_pcrel_i8 :: #force_inline proc "contextless" (
    code: []u8, patch_offset: u32, target: u32, next_pc: u32, addend: i32,
) -> bool {
    relative := i32(target) - i32(next_pc) + addend
    code[patch_offset] = u8(i8(relative))
    return relative >= -128 && relative <= 127
}

// Patch a 32-bit signed PC-relative offset.
patch_pcrel_i32 :: #force_inline proc "contextless" (
    code: []u8, patch_offset: u32, target: u32, next_pc: u32, addend: i32,
) {
    relative := i32(target) - i32(next_pc) + addend
    code[patch_offset]     = u8(relative)
    code[patch_offset + 1] = u8(relative >> 8)
    code[patch_offset + 2] = u8(relative >> 16)
    code[patch_offset + 3] = u8(relative >> 24)
}

// Patch a 32-bit absolute address: base + target + addend.
patch_abs32 :: #force_inline proc "contextless" (
    code: []u8, patch_offset: u32, target: u32, base_address: u64, addend: i32,
) {
    absolute := u32(base_address) + target + u32(addend)
    code[patch_offset]     = u8(absolute)
    code[patch_offset + 1] = u8(absolute >> 8)
    code[patch_offset + 2] = u8(absolute >> 16)
    code[patch_offset + 3] = u8(absolute >> 24)
}

// Patch a 64-bit absolute address: base + target + addend.
patch_abs64 :: #force_inline proc "contextless" (
    code: []u8, patch_offset: u32, target: u32, base_address: u64, addend: i32,
) {
    absolute := base_address + u64(target) + u64(addend)
    for j in u32(0)..<8 {
        code[patch_offset + j] = u8(absolute >> (j * 8))
    }
}

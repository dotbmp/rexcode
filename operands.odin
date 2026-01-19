package x64

// =============================================================================
// SECTION: 2. OPERANDS
// =============================================================================

// -----------------------------------------------------------------------------
// SECTION: 2.1 Operand Kind Enum
// -----------------------------------------------------------------------------

Operand_Kind :: enum u8 {
    NONE,
    REGISTER,   // register operand
    MEMORY,     // memory operand
    IMMEDIATE,  // immediate value
    RELATIVE,   // relative offset (for jumps/calls)
}

// -----------------------------------------------------------------------------
// SECTION: 2.2 Memory Operand - Packed Representation
// -----------------------------------------------------------------------------

// Packed memory operand representation (fits in u64)
// Bit layout:
//   [0:4]   base register hw number (0-15, 30=RIP, 31=NONE)
//   [5]     base extended (for R8-R15)
//   [6:10]  index register hw number (0-15, 31=NONE)
//   [11]    index extended
//   [12:13] scale (0=1, 1=2, 2=4, 3=8)
//   [14:45] displacement (32 bits, signed)
//   [46:48] segment override (0=none, 1=ES, 2=CS, 3=SS, 4=DS, 5=FS, 6=GS)
//   [49]    address size override (1 = 32-bit address in 64-bit mode)
//   [50:54] base register class (to reconstruct full Register)
//   [55:59] index register class
//   [60:63] reserved

MEM_BASE_RIP  :: 30
MEM_BASE_NONE :: 31
MEM_INDEX_NONE :: 31

Memory :: distinct u64

memory_make :: proc "contextless" (
    base: Register,
    index: Register,
    scale: u8,
    displacement: i32,
    segment: Register,
) -> Memory {
    base_hw: u64 = MEM_BASE_NONE
    base_ext: u64 = 0
    base_class: u64 = 0
    if base == RIP {
        base_hw = MEM_BASE_RIP
    } else if base != NONE {
        base_hw = u64(reg_hw(base))
        base_ext = u64(reg_needs_rex(base) ? 1 : 0)
        base_class = u64((u16(base) >> 8) & 0x1F)
    }

    index_hw: u64 = MEM_INDEX_NONE
    index_ext: u64 = 0
    index_class: u64 = 0
    if index != NONE {
        index_hw = u64(reg_hw(index))
        index_ext = u64(reg_needs_rex(index) ? 1 : 0)
        index_class = u64((u16(index) >> 8) & 0x1F)
    }

    scale_enc: u64
    switch scale {
    case 1: scale_enc = 0
    case 2: scale_enc = 1
    case 4: scale_enc = 2
    case 8: scale_enc = 3
    case: scale_enc = 0
    }

    segment_enc: u64 = 0
    if segment != NONE && reg_class(segment) == REG_SEG {
        segment_enc = u64(reg_hw(segment)) + 1
    }

    return Memory(
        (base_hw & 0x1F) |
        (base_ext << 5) |
        ((index_hw & 0x1F) << 6) |
        (index_ext << 11) |
        (scale_enc << 12) |
        (u64(transmute(u32)displacement) << 14) |
        (segment_enc << 46) |
        (base_class << 50) |
        (index_class << 55),
    )
}

// -----------------------------------------------------------------------------
// SECTION: 2.3 Memory Utility Functions
// -----------------------------------------------------------------------------

memory_base_hw :: #force_inline proc "contextless" (m: Memory) -> u8 {
    return u8(u64(m) & 0x1F)
}

memory_base_ext :: #force_inline proc "contextless" (m: Memory) -> bool {
    return ((u64(m) >> 5) & 1) != 0
}

memory_index_hw :: #force_inline proc "contextless" (m: Memory) -> u8 {
    return u8((u64(m) >> 6) & 0x1F)
}

memory_index_ext :: #force_inline proc "contextless" (m: Memory) -> bool {
    return ((u64(m) >> 11) & 1) != 0
}

memory_scale :: #force_inline proc "contextless" (m: Memory) -> u8 {
    return 1 << u8((u64(m) >> 12) & 0x3)
}

memory_displacement :: #force_inline proc "contextless" (m: Memory) -> i32 {
    return transmute(i32)u32((u64(m) >> 14) & 0xFFFFFFFF)
}

memory_segment :: #force_inline proc "contextless" (m: Memory) -> u8 {
    return u8((u64(m) >> 46) & 0x7)
}

memory_is_rip_relative :: #force_inline proc "contextless" (m: Memory) -> bool {
    return memory_base_hw(m) == MEM_BASE_RIP
}

memory_has_base :: #force_inline proc "contextless" (m: Memory) -> bool {
    return memory_base_hw(m) != MEM_BASE_NONE
}

memory_has_index :: #force_inline proc "contextless" (m: Memory) -> bool {
    return memory_index_hw(m) != MEM_INDEX_NONE
}

// Reconstruct full base Register from packed mem
memory_base :: proc "contextless" (m: Memory) -> Register {
    hw := memory_base_hw(m)
    if hw == MEM_BASE_NONE { return NONE }
    if hw == MEM_BASE_RIP { return RIP }
    class := u16((u64(m) >> 50) & 0x1F) << 8
    return Register(class | u16(hw))
}

// Reconstruct full index Register from packed mem
memory_index :: proc "contextless" (m: Memory) -> Register {
    hw := memory_index_hw(m)
    if hw == MEM_INDEX_NONE { return NONE }
    class := u16((u64(m) >> 55) & 0x1F) << 8
    return Register(class | u16(hw))
}

// -----------------------------------------------------------------------------
// SECTION: 2.4 Memory Convenience Constructors
// -----------------------------------------------------------------------------

// Convenience constructors for common memory patterns
memory_base_only :: #force_inline proc "contextless" (base: Register) -> Memory {
    return memory_make(base, NONE, 1, 0, NONE)
}

memory_base_displacement :: #force_inline proc "contextless" (base: Register, displacement: i32) -> Memory {
    return memory_make(base, NONE, 1, displacement, NONE)
}

memory_base_index :: #force_inline proc "contextless" (base, index: Register, scale: u8) -> Memory {
    return memory_make(base, index, scale, 0, NONE)
}

memory_base_index_displacement :: #force_inline proc "contextless" (base, index: Register, scale: u8, displacement: i32) -> Memory {
    return memory_make(base, index, scale, displacement, NONE)
}

memory_rip_displacement :: #force_inline proc "contextless" (displacement: i32) -> Memory {
    return memory_make(RIP, NONE, 1, displacement, NONE)
}

// -----------------------------------------------------------------------------
// SECTION: 2.5 Operand STruct and Flags
// -----------------------------------------------------------------------------

// The unified Operand type
Operand :: struct #packed {
    using _: struct #raw_union {
        reg: Register,        // for Register kind
        mem: Memory,          // for Memory kind (packed)
        immediate: i64,       // for Immediate kind
        relative: i64,        // for Relative kind (offset or label id)
    },
    kind: Operand_Kind,
    size: u8,           // operand size in bytes (1, 2, 4, 8, 16, 32, 64)
    flags: Operand_Flags,
    _pad: [4]u8,
}
#assert(size_of(Operand) == 16)

// EVEX broadcast mode values for Operand_Flags.broadcast
// Used for EVEX instructions to broadcast a scalar element to all lanes
Broadcast :: enum u8 {
    NONE  = 0,  // No broadcast (full vector load)
    B1TO2 = 1,  // Broadcast 1 element to 2 (64-bit element to 128-bit vector)
    B1TO4 = 2,  // Broadcast 1 element to 4 (32-bit to 128-bit, or 64-bit to 256-bit)
    B1TO8 = 3,  // Broadcast 1 element to 8 (32-bit to 256-bit, or 64-bit to 512-bit)
    B1TO16 = 4, // Broadcast 1 element to 16 (32-bit to 512-bit)
}

Operand_Flags :: bit_field u16 {
    // EVEX-specific
    mask: u8 | 3,           // opmask register K1-K7 (0 = no mask)
    zeroing: bool | 1,      // merge (0) vs zero (1) masking
    broadcast: Broadcast | 3, // broadcast mode (see Broadcast enum)
    er_sae: u8 | 2,         // embedded rounding / SAE (0=none, 1=RN-SAE, 2=RD-SAE, 3=RU-SAE/RZ-SAE)
}

// -----------------------------------------------------------------------------
// SECTION: 2.6 Operand Constructors
// -----------------------------------------------------------------------------

// Operand constructors
op_reg :: #force_inline proc "contextless" (r: Register) -> Operand {
    return Operand{reg = r, kind = .REGISTER, size = u8(reg_size(r) / 8)}
}

op_mem :: #force_inline proc "contextless" (m: Memory, size: u8) -> Operand {
    return Operand{mem = m, kind = .MEMORY, size = size}
}

op_mem_from_parts :: #force_inline proc "contextless" (
    base: Register,
    index: Register,
    scale: u8,
    displacement: i32,
    size: u8,
) -> Operand {
    return op_mem(memory_make(base, index, scale, displacement, NONE), size)
}

op_imm8 :: #force_inline proc "contextless" (v: i8) -> Operand {
    return Operand{immediate = i64(v), kind = .IMMEDIATE, size = 1}
}

op_imm16 :: #force_inline proc "contextless" (v: i16) -> Operand {
    return Operand{immediate = i64(v), kind = .IMMEDIATE, size = 2}
}

op_imm32 :: #force_inline proc "contextless" (v: i32) -> Operand {
    return Operand{immediate = i64(v), kind = .IMMEDIATE, size = 4}
}

op_imm64 :: #force_inline proc "contextless" (v: i64) -> Operand {
    return Operand{immediate = v, kind = .IMMEDIATE, size = 8}
}

op_rel8 :: #force_inline proc "contextless" (offset: i8) -> Operand {
    return Operand{relative = i64(offset), kind = .RELATIVE, size = 1}
}

op_rel32 :: #force_inline proc "contextless" (offset: i32) -> Operand {
    return Operand{relative = i64(offset), kind = .RELATIVE, size = 4}
}

// -----------------------------------------------------------------------------
// SECTION: 2.7 Typed Operand Constructors (compile-time type safety)
// -----------------------------------------------------------------------------
// These provide compile-time type safety: op_gpr64(.XMM0) is a compile error.
// The enum value IS the hardware number, so we just cast - no table lookup.

op_gpr64 :: #force_inline proc "contextless" (r: GPR64) -> Operand {
    return Operand{reg = Register(REG_GPR64 | u16(r)), kind = .REGISTER, size = 8}
}

op_gpr32 :: #force_inline proc "contextless" (r: GPR32) -> Operand {
    return Operand{reg = Register(REG_GPR32 | u16(r)), kind = .REGISTER, size = 4}
}

op_gpr16 :: #force_inline proc "contextless" (r: GPR16) -> Operand {
    return Operand{reg = Register(REG_GPR16 | u16(r)), kind = .REGISTER, size = 2}
}

op_gpr8 :: #force_inline proc "contextless" (r: GPR8) -> Operand {
    return Operand{reg = Register(REG_GPR8 | u16(r)), kind = .REGISTER, size = 1}
}

op_gpr8h :: #force_inline proc "contextless" (r: GPR8H) -> Operand {
    return Operand{reg = Register(REG_GPR8H | u16(r)), kind = .REGISTER, size = 1}
}

op_xmm :: #force_inline proc "contextless" (r: XMM) -> Operand {
    return Operand{reg = Register(REG_XMM | u16(r)), kind = .REGISTER, size = 16}
}

op_ymm :: #force_inline proc "contextless" (r: YMM) -> Operand {
    return Operand{reg = Register(REG_YMM | u16(r)), kind = .REGISTER, size = 32}
}

op_zmm :: #force_inline proc "contextless" (r: ZMM) -> Operand {
    return Operand{reg = Register(REG_ZMM | u16(r)), kind = .REGISTER, size = 64}
}

op_kreg :: #force_inline proc "contextless" (r: KREG) -> Operand {
    return Operand{reg = Register(REG_K | u16(r)), kind = .REGISTER, size = 8}
}

op_sreg :: #force_inline proc "contextless" (r: SREG) -> Operand {
    return Operand{reg = Register(REG_SEG | u16(r)), kind = .REGISTER, size = 2}
}

op_mm :: #force_inline proc "contextless" (r: MM) -> Operand {
    return Operand{reg = Register(REG_MM | u16(r)), kind = .REGISTER, size = 8}
}

op_creg :: #force_inline proc "contextless" (r: CREG) -> Operand {
    return Operand{reg = Register(REG_CR | u16(r)), kind = .REGISTER, size = 8}
}

op_dreg :: #force_inline proc "contextless" (r: DREG) -> Operand {
    return Operand{reg = Register(REG_DR | u16(r)), kind = .REGISTER, size = 8}
}

op_st :: #force_inline proc "contextless" (r: ST) -> Operand {
    return Operand{reg = Register(REG_ST | u16(r)), kind = .REGISTER, size = 10}
}

op_bnd :: #force_inline proc "contextless" (r: BND) -> Operand {
    return Operand{reg = Register(REG_BND | u16(r)), kind = .REGISTER, size = 16}
}

package mips

// =============================================================================
// MIPS ENCODING_TABLE
// =============================================================================
//
// Indexed by Mnemonic. Each entry is a slice of Encoding forms (most have
// exactly one; a handful have alternate forms across ISA revisions).
//
// Entry shape:
//   {mnemonic, {ops4}, {enc4}, bits, mask, isa, flags}
//
// bits/mask: `bits` holds the static bit pattern of the 32-bit word;
// `mask` marks which bit positions are static. Operand-derived bits OR
// in over the zero positions in `bits`.
//
// Sections (filled incrementally):
//   1. MIPS I  -- core integer (this file)
//   2. MIPS II -- LL/SC, SYNC, traps, branch-likely    [§ MIPS_II]
//   3. MIPS III -- 64-bit core + load/store doublewords  [§ MIPS_III]
//   4. MIPS IV -- MOVN/MOVZ, MOVF/MOVT, PREF, indexed FP [§ MIPS_IV]
//   5. MIPS32 R1/R2 -- CLZ/MUL/MADD/EXT/INS/...        [§ R1_R2]
//   6. MIPS32 R6 -- compact branches, new mul/div      [§ R6]
//   7. FPU (COP1)                                       [§ FPU]
//   8. COP0 (system)                                    [§ COP0]
//   9. PS1 GTE (COP2)                                   [§ GTE]
//  10. PS2 EE MMI                                       [§ MMI]
//  11. PSP Allegrex VFPU                                [§ VFPU]

ENCODING_TABLE: [Mnemonic][]Encoding = #partial {
    .INVALID = {},

    // =========================================================================
    // §1 MIPS I — core integer
    // =========================================================================

    // ---- R-type arithmetic (SPECIAL, op=0) -----------------------------------
    // bits = funct; mask = OPCODE | SHAMT | FUNCT (shamt=0 fixed) = 0xFC0007FF

    .ADD  = { {.ADD,  {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x00000020, 0xFC0007FF, .MIPS_I, {}} },
    .ADDU = { {.ADDU, {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x00000021, 0xFC0007FF, .MIPS_I, {}} },
    .SUB  = { {.SUB,  {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x00000022, 0xFC0007FF, .MIPS_I, {}} },
    .SUBU = { {.SUBU, {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x00000023, 0xFC0007FF, .MIPS_I, {}} },
    .AND  = { {.AND,  {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x00000024, 0xFC0007FF, .MIPS_I, {}} },
    .OR   = { {.OR,   {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x00000025, 0xFC0007FF, .MIPS_I, {}} },
    .XOR  = { {.XOR,  {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x00000026, 0xFC0007FF, .MIPS_I, {}} },
    .NOR  = { {.NOR,  {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x00000027, 0xFC0007FF, .MIPS_I, {}} },
    .SLT  = { {.SLT,  {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x0000002A, 0xFC0007FF, .MIPS_I, {}} },
    .SLTU = { {.SLTU, {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x0000002B, 0xFC0007FF, .MIPS_I, {}} },

    // ---- Multiply/divide (writes HI:LO) --------------------------------------
    // mask = OPCODE | RD | SHAMT | FUNCT = 0xFC00FFFF
    .MULT  = { {.MULT,  {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x00000018, 0xFC00FFFF, .MIPS_I, {writes_hilo=true}} },
    .MULTU = { {.MULTU, {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x00000019, 0xFC00FFFF, .MIPS_I, {writes_hilo=true}} },
    .DIV   = { {.DIV,   {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x0000001A, 0xFC00FFFF, .MIPS_I, {writes_hilo=true}} },
    .DIVU  = { {.DIVU,  {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x0000001B, 0xFC00FFFF, .MIPS_I, {writes_hilo=true}} },

    // ---- HI/LO move ----------------------------------------------------------
    // MF*: only rd is operand; mask = OPCODE | RS | RT | SHAMT | FUNCT = 0xFFFF07FF
    // MT*: only rs is operand; mask = OPCODE | RT | RD | SHAMT | FUNCT = 0xFC1FFFFF
    .MFHI = { {.MFHI, {.GPR,.NONE,.NONE,.NONE}, {.RD,.NONE,.NONE,.NONE}, 0x00000010, 0xFFFF07FF, .MIPS_I, {}} },
    .MFLO = { {.MFLO, {.GPR,.NONE,.NONE,.NONE}, {.RD,.NONE,.NONE,.NONE}, 0x00000012, 0xFFFF07FF, .MIPS_I, {}} },
    .MTHI = { {.MTHI, {.GPR,.NONE,.NONE,.NONE}, {.RS,.NONE,.NONE,.NONE}, 0x00000011, 0xFC1FFFFF, .MIPS_I, {}} },
    .MTLO = { {.MTLO, {.GPR,.NONE,.NONE,.NONE}, {.RS,.NONE,.NONE,.NONE}, 0x00000013, 0xFC1FFFFF, .MIPS_I, {}} },

    // ---- Shifts by constant --------------------------------------------------
    // mask = OPCODE | RS | FUNCT = 0xFFE0003F (rs=0 fixed; shamt is operand)
    .SLL = { {.SLL, {.GPR,.GPR,.IMM5,.NONE}, {.RD,.RT,.IMM_5,.NONE}, 0x00000000, 0xFFE0003F, .MIPS_I, {}} },
    .SRL = { {.SRL, {.GPR,.GPR,.IMM5,.NONE}, {.RD,.RT,.IMM_5,.NONE}, 0x00000002, 0xFFE0003F, .MIPS_I, {}} },
    .SRA = { {.SRA, {.GPR,.GPR,.IMM5,.NONE}, {.RD,.RT,.IMM_5,.NONE}, 0x00000003, 0xFFE0003F, .MIPS_I, {}} },

    // ---- Variable shifts (shift count from $rs) ------------------------------
    // mask = OPCODE | SHAMT | FUNCT = 0xFC0007FF
    .SLLV = { {.SLLV, {.GPR,.GPR,.GPR,.NONE}, {.RD,.RT,.RS,.NONE}, 0x00000004, 0xFC0007FF, .MIPS_I, {}} },
    .SRLV = { {.SRLV, {.GPR,.GPR,.GPR,.NONE}, {.RD,.RT,.RS,.NONE}, 0x00000006, 0xFC0007FF, .MIPS_I, {}} },
    .SRAV = { {.SRAV, {.GPR,.GPR,.GPR,.NONE}, {.RD,.RT,.RS,.NONE}, 0x00000007, 0xFC0007FF, .MIPS_I, {}} },

    // ---- I-type arithmetic ---------------------------------------------------
    // mask = OPCODE = 0xFC000000
    .ADDI  = { {.ADDI,  {.GPR,.GPR,.IMM16S,.NONE}, {.RT,.RS,.IMM_16,.NONE}, 0x20000000, 0xFC000000, .MIPS_I, {}} },
    .ADDIU = { {.ADDIU, {.GPR,.GPR,.IMM16S,.NONE}, {.RT,.RS,.IMM_16,.NONE}, 0x24000000, 0xFC000000, .MIPS_I, {}} },
    .SLTI  = { {.SLTI,  {.GPR,.GPR,.IMM16S,.NONE}, {.RT,.RS,.IMM_16,.NONE}, 0x28000000, 0xFC000000, .MIPS_I, {}} },
    .SLTIU = { {.SLTIU, {.GPR,.GPR,.IMM16S,.NONE}, {.RT,.RS,.IMM_16,.NONE}, 0x2C000000, 0xFC000000, .MIPS_I, {}} },
    .ANDI  = { {.ANDI,  {.GPR,.GPR,.IMM16U,.NONE}, {.RT,.RS,.IMM_16,.NONE}, 0x30000000, 0xFC000000, .MIPS_I, {}} },
    .ORI   = { {.ORI,   {.GPR,.GPR,.IMM16U,.NONE}, {.RT,.RS,.IMM_16,.NONE}, 0x34000000, 0xFC000000, .MIPS_I, {}} },
    .XORI  = { {.XORI,  {.GPR,.GPR,.IMM16U,.NONE}, {.RT,.RS,.IMM_16,.NONE}, 0x38000000, 0xFC000000, .MIPS_I, {}} },

    // LUI: rs=0 fixed.  mask = OPCODE | RS = 0xFFE00000
    .LUI = { {.LUI, {.GPR,.IMM16U,.NONE,.NONE}, {.RT,.IMM_16,.NONE,.NONE}, 0x3C000000, 0xFFE00000, .MIPS_I, {}} },

    // ---- Branches (I-type, with delay slot) ----------------------------------
    .BEQ  = { {.BEQ,  {.GPR,.GPR,.REL16,.NONE}, {.RS,.RT,.BRANCH_16,.NONE}, 0x10000000, 0xFC000000, .MIPS_I, {delay_slot=true}} },
    .BNE  = { {.BNE,  {.GPR,.GPR,.REL16,.NONE}, {.RS,.RT,.BRANCH_16,.NONE}, 0x14000000, 0xFC000000, .MIPS_I, {delay_slot=true}} },
    // BLEZ/BGTZ have rt=0 fixed.  mask = OPCODE | RT = 0xFC1F0000
    .BLEZ = { {.BLEZ, {.GPR,.REL16,.NONE,.NONE}, {.RS,.BRANCH_16,.NONE,.NONE}, 0x18000000, 0xFC1F0000, .MIPS_I, {delay_slot=true}} },
    .BGTZ = { {.BGTZ, {.GPR,.REL16,.NONE,.NONE}, {.RS,.BRANCH_16,.NONE,.NONE}, 0x1C000000, 0xFC1F0000, .MIPS_I, {delay_slot=true}} },

    // ---- REGIMM branches (opcode=1, rt selects op) ---------------------------
    // mask = OPCODE | RT = 0xFC1F0000
    .BLTZ   = { {.BLTZ,   {.GPR,.REL16,.NONE,.NONE}, {.RS,.BRANCH_16,.NONE,.NONE}, 0x04000000, 0xFC1F0000, .MIPS_I, {delay_slot=true}} },
    .BGEZ   = { {.BGEZ,   {.GPR,.REL16,.NONE,.NONE}, {.RS,.BRANCH_16,.NONE,.NONE}, 0x04010000, 0xFC1F0000, .MIPS_I, {delay_slot=true}} },
    .BLTZAL = { {.BLTZAL, {.GPR,.REL16,.NONE,.NONE}, {.RS,.BRANCH_16,.NONE,.NONE}, 0x04100000, 0xFC1F0000, .MIPS_I, {delay_slot=true}} },
    .BGEZAL = { {.BGEZAL, {.GPR,.REL16,.NONE,.NONE}, {.RS,.BRANCH_16,.NONE,.NONE}, 0x04110000, 0xFC1F0000, .MIPS_I, {delay_slot=true}} },

    // ---- J-type jumps --------------------------------------------------------
    .J   = { {.J,   {.REL_J26,.NONE,.NONE,.NONE}, {.IMM_26,.NONE,.NONE,.NONE}, 0x08000000, 0xFC000000, .MIPS_I, {delay_slot=true}} },
    .JAL = { {.JAL, {.REL_J26,.NONE,.NONE,.NONE}, {.IMM_26,.NONE,.NONE,.NONE}, 0x0C000000, 0xFC000000, .MIPS_I, {delay_slot=true}} },

    // ---- R-type jumps --------------------------------------------------------
    // JR: only rs operand; rd=rt=shamt=0.  mask = 0xFC1FFFFF
    // JALR: rd defaults to $ra; rs is target.  mask = OPCODE | RT | SHAMT | FUNCT = 0xFC1F07FF
    .JR   = { {.JR,   {.GPR,.NONE,.NONE,.NONE}, {.RS,.NONE,.NONE,.NONE}, 0x00000008, 0xFC1FFFFF, .MIPS_I, {delay_slot=true}} },
    .JALR = { {.JALR, {.GPR,.GPR,.NONE,.NONE},  {.RD,.RS,.NONE,.NONE},  0x00000009, 0xFC1F07FF, .MIPS_I, {delay_slot=true}} },

    // ---- Loads (offset(base)) ------------------------------------------------
    .LB  = { {.LB,  {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0x80000000, 0xFC000000, .MIPS_I, {}} },
    .LH  = { {.LH,  {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0x84000000, 0xFC000000, .MIPS_I, {}} },
    .LWL = { {.LWL, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0x88000000, 0xFC000000, .MIPS_I, {}} },
    .LW  = { {.LW,  {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0x8C000000, 0xFC000000, .MIPS_I, {}} },
    .LBU = { {.LBU, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0x90000000, 0xFC000000, .MIPS_I, {}} },
    .LHU = { {.LHU, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0x94000000, 0xFC000000, .MIPS_I, {}} },
    .LWR = { {.LWR, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0x98000000, 0xFC000000, .MIPS_I, {}} },

    // ---- Stores --------------------------------------------------------------
    .SB  = { {.SB,  {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0xA0000000, 0xFC000000, .MIPS_I, {}} },
    .SH  = { {.SH,  {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0xA4000000, 0xFC000000, .MIPS_I, {}} },
    .SWL = { {.SWL, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0xA8000000, 0xFC000000, .MIPS_I, {}} },
    .SW  = { {.SW,  {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0xAC000000, 0xFC000000, .MIPS_I, {}} },
    .SWR = { {.SWR, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0xB8000000, 0xFC000000, .MIPS_I, {}} },

    // ---- System --------------------------------------------------------------
    // mask = OPCODE | FUNCT = 0xFC00003F (code field bits 25-6 are operand)
    .SYSCALL = { {.SYSCALL, {.IMM20,.NONE,.NONE,.NONE}, {.IMM_20,.NONE,.NONE,.NONE}, 0x0000000C, 0xFC00003F, .MIPS_I, {}} },
    .BREAK   = { {.BREAK,   {.IMM20,.NONE,.NONE,.NONE}, {.IMM_20,.NONE,.NONE,.NONE}, 0x0000000D, 0xFC00003F, .MIPS_I, {}} },

    // NOP = SLL $0, $0, 0 -- fully fixed pattern.
    .NOP = { {.NOP, {.NONE,.NONE,.NONE,.NONE}, {.NONE,.NONE,.NONE,.NONE}, 0x00000000, 0xFFFFFFFF, .MIPS_I, {}} },
}

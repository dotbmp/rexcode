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

    // =========================================================================
    // §2 MIPS II additions
    // =========================================================================

    // Load-Linked / Store-Conditional (atomic, paired use).
    .LL = { {.LL, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0xC0000000, 0xFC000000, .MIPS_II, {}} },
    .SC = { {.SC, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0xE0000000, 0xFC000000, .MIPS_II, {}} },

    // SYNC: SPECIAL funct 0x0F. The 5-bit "stype" field at bits 10-6 selects
    // a barrier variant; bits=0xF, mask leaves stype as a small operand.
    .SYNC = { {.SYNC, {.IMM5,.NONE,.NONE,.NONE}, {.IMM_5,.NONE,.NONE,.NONE}, 0x0000000F, 0xFFFFF83F, .MIPS_II, {}} },

    // Trap-immediate (REGIMM rt selects).
    .TGEI  = { {.TGEI,  {.GPR,.IMM16S,.NONE,.NONE}, {.RS,.IMM_16,.NONE,.NONE}, 0x04080000, 0xFC1F0000, .MIPS_II, {}} },
    .TGEIU = { {.TGEIU, {.GPR,.IMM16S,.NONE,.NONE}, {.RS,.IMM_16,.NONE,.NONE}, 0x04090000, 0xFC1F0000, .MIPS_II, {}} },
    .TLTI  = { {.TLTI,  {.GPR,.IMM16S,.NONE,.NONE}, {.RS,.IMM_16,.NONE,.NONE}, 0x040A0000, 0xFC1F0000, .MIPS_II, {}} },
    .TLTIU = { {.TLTIU, {.GPR,.IMM16S,.NONE,.NONE}, {.RS,.IMM_16,.NONE,.NONE}, 0x040B0000, 0xFC1F0000, .MIPS_II, {}} },
    .TEQI  = { {.TEQI,  {.GPR,.IMM16S,.NONE,.NONE}, {.RS,.IMM_16,.NONE,.NONE}, 0x040C0000, 0xFC1F0000, .MIPS_II, {}} },
    .TNEI  = { {.TNEI,  {.GPR,.IMM16S,.NONE,.NONE}, {.RS,.IMM_16,.NONE,.NONE}, 0x040E0000, 0xFC1F0000, .MIPS_II, {}} },

    // Trap-register (SPECIAL funct).  The 10-bit code at bits 15-6 is
    // usually 0; we leave it as a hidden zero by including those bits in
    // the mask. Mask = OPCODE | RD | SHAMT | FUNCT = 0xFC00FFFF.
    .TGE  = { {.TGE,  {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x00000030, 0xFC00FFFF, .MIPS_II, {}} },
    .TGEU = { {.TGEU, {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x00000031, 0xFC00FFFF, .MIPS_II, {}} },
    .TLT  = { {.TLT,  {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x00000032, 0xFC00FFFF, .MIPS_II, {}} },
    .TLTU = { {.TLTU, {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x00000033, 0xFC00FFFF, .MIPS_II, {}} },
    .TEQ  = { {.TEQ,  {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x00000034, 0xFC00FFFF, .MIPS_II, {}} },
    .TNE  = { {.TNE,  {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x00000036, 0xFC00FFFF, .MIPS_II, {}} },

    // Branch-likely (nullify delay slot if not taken).
    .BEQL    = { {.BEQL,    {.GPR,.GPR,.REL16,.NONE},  {.RS,.RT,.BRANCH_16,.NONE},   0x50000000, 0xFC000000, .MIPS_II, {delay_slot=true, likely=true}} },
    .BNEL    = { {.BNEL,    {.GPR,.GPR,.REL16,.NONE},  {.RS,.RT,.BRANCH_16,.NONE},   0x54000000, 0xFC000000, .MIPS_II, {delay_slot=true, likely=true}} },
    .BLEZL   = { {.BLEZL,   {.GPR,.REL16,.NONE,.NONE}, {.RS,.BRANCH_16,.NONE,.NONE}, 0x58000000, 0xFC1F0000, .MIPS_II, {delay_slot=true, likely=true}} },
    .BGTZL   = { {.BGTZL,   {.GPR,.REL16,.NONE,.NONE}, {.RS,.BRANCH_16,.NONE,.NONE}, 0x5C000000, 0xFC1F0000, .MIPS_II, {delay_slot=true, likely=true}} },
    .BLTZL   = { {.BLTZL,   {.GPR,.REL16,.NONE,.NONE}, {.RS,.BRANCH_16,.NONE,.NONE}, 0x04020000, 0xFC1F0000, .MIPS_II, {delay_slot=true, likely=true}} },
    .BGEZL   = { {.BGEZL,   {.GPR,.REL16,.NONE,.NONE}, {.RS,.BRANCH_16,.NONE,.NONE}, 0x04030000, 0xFC1F0000, .MIPS_II, {delay_slot=true, likely=true}} },
    .BLTZALL = { {.BLTZALL, {.GPR,.REL16,.NONE,.NONE}, {.RS,.BRANCH_16,.NONE,.NONE}, 0x04120000, 0xFC1F0000, .MIPS_II, {delay_slot=true, likely=true}} },
    .BGEZALL = { {.BGEZALL, {.GPR,.REL16,.NONE,.NONE}, {.RS,.BRANCH_16,.NONE,.NONE}, 0x04130000, 0xFC1F0000, .MIPS_II, {delay_slot=true, likely=true}} },

    // =========================================================================
    // §3 MIPS III additions (64-bit core)
    // =========================================================================

    // Doubleword arithmetic R-type (SPECIAL funct 0x2C-0x2F).
    .DADD  = { {.DADD,  {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x0000002C, 0xFC0007FF, .MIPS_III, {only_64=true}} },
    .DADDU = { {.DADDU, {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x0000002D, 0xFC0007FF, .MIPS_III, {only_64=true}} },
    .DSUB  = { {.DSUB,  {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x0000002E, 0xFC0007FF, .MIPS_III, {only_64=true}} },
    .DSUBU = { {.DSUBU, {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x0000002F, 0xFC0007FF, .MIPS_III, {only_64=true}} },

    // Doubleword arithmetic I-type (opcodes 0x18/0x19).
    .DADDI  = { {.DADDI,  {.GPR,.GPR,.IMM16S,.NONE}, {.RT,.RS,.IMM_16,.NONE}, 0x60000000, 0xFC000000, .MIPS_III, {only_64=true}} },
    .DADDIU = { {.DADDIU, {.GPR,.GPR,.IMM16S,.NONE}, {.RT,.RS,.IMM_16,.NONE}, 0x64000000, 0xFC000000, .MIPS_III, {only_64=true}} },

    // Doubleword multiply/divide.
    .DMULT  = { {.DMULT,  {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x0000001C, 0xFC00FFFF, .MIPS_III, {only_64=true, writes_hilo=true}} },
    .DMULTU = { {.DMULTU, {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x0000001D, 0xFC00FFFF, .MIPS_III, {only_64=true, writes_hilo=true}} },
    .DDIV   = { {.DDIV,   {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x0000001E, 0xFC00FFFF, .MIPS_III, {only_64=true, writes_hilo=true}} },
    .DDIVU  = { {.DDIVU,  {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x0000001F, 0xFC00FFFF, .MIPS_III, {only_64=true, writes_hilo=true}} },

    // Doubleword shifts by constant.
    .DSLL   = { {.DSLL,   {.GPR,.GPR,.IMM5,.NONE}, {.RD,.RT,.IMM_5,.NONE}, 0x00000038, 0xFFE0003F, .MIPS_III, {only_64=true}} },
    .DSRL   = { {.DSRL,   {.GPR,.GPR,.IMM5,.NONE}, {.RD,.RT,.IMM_5,.NONE}, 0x0000003A, 0xFFE0003F, .MIPS_III, {only_64=true}} },
    .DSRA   = { {.DSRA,   {.GPR,.GPR,.IMM5,.NONE}, {.RD,.RT,.IMM_5,.NONE}, 0x0000003B, 0xFFE0003F, .MIPS_III, {only_64=true}} },
    .DSLL32 = { {.DSLL32, {.GPR,.GPR,.IMM5,.NONE}, {.RD,.RT,.IMM_5,.NONE}, 0x0000003C, 0xFFE0003F, .MIPS_III, {only_64=true}} },
    .DSRL32 = { {.DSRL32, {.GPR,.GPR,.IMM5,.NONE}, {.RD,.RT,.IMM_5,.NONE}, 0x0000003E, 0xFFE0003F, .MIPS_III, {only_64=true}} },
    .DSRA32 = { {.DSRA32, {.GPR,.GPR,.IMM5,.NONE}, {.RD,.RT,.IMM_5,.NONE}, 0x0000003F, 0xFFE0003F, .MIPS_III, {only_64=true}} },

    // Doubleword variable shifts (count from $rs).
    .DSLLV = { {.DSLLV, {.GPR,.GPR,.GPR,.NONE}, {.RD,.RT,.RS,.NONE}, 0x00000014, 0xFC0007FF, .MIPS_III, {only_64=true}} },
    .DSRLV = { {.DSRLV, {.GPR,.GPR,.GPR,.NONE}, {.RD,.RT,.RS,.NONE}, 0x00000016, 0xFC0007FF, .MIPS_III, {only_64=true}} },
    .DSRAV = { {.DSRAV, {.GPR,.GPR,.GPR,.NONE}, {.RD,.RT,.RS,.NONE}, 0x00000017, 0xFC0007FF, .MIPS_III, {only_64=true}} },

    // Doubleword loads/stores.
    .LD  = { {.LD,  {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0xDC000000, 0xFC000000, .MIPS_III, {only_64=true}} },
    .LDL = { {.LDL, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0x68000000, 0xFC000000, .MIPS_III, {only_64=true}} },
    .LDR = { {.LDR, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0x6C000000, 0xFC000000, .MIPS_III, {only_64=true}} },
    .LWU = { {.LWU, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0x9C000000, 0xFC000000, .MIPS_III, {only_64=true}} },
    .SD  = { {.SD,  {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0xFC000000, 0xFC000000, .MIPS_III, {only_64=true}} },
    .SDL = { {.SDL, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0xB0000000, 0xFC000000, .MIPS_III, {only_64=true}} },
    .SDR = { {.SDR, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0xB4000000, 0xFC000000, .MIPS_III, {only_64=true}} },
    .LLD = { {.LLD, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0xD0000000, 0xFC000000, .MIPS_III, {only_64=true}} },
    .SCD = { {.SCD, {.GPR,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0xF0000000, 0xFC000000, .MIPS_III, {only_64=true}} },

    // =========================================================================
    // §4 MIPS IV additions
    // =========================================================================

    // Conditional move (GPR by GPR).  SPECIAL funct 0x0A/0x0B.
    .MOVZ = { {.MOVZ, {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x0000000A, 0xFC0007FF, .MIPS_IV, {}} },
    .MOVN = { {.MOVN, {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE}, 0x0000000B, 0xFC0007FF, .MIPS_IV, {}} },

    // GPR move on FPU condition code (SPECIAL funct 0x01; bit 16 = tf; cc at bits 20-18).
    // mask = OPCODE | (bit 17 = 0) | (bit 16 = tf-fixed) | SHAMT | FUNCT = 0xFC03073F
    .MOVF = { {.MOVF, {.GPR,.GPR,.FCC,.NONE}, {.RD,.RS,.FCC_BC,.NONE}, 0x00000001, 0xFC03073F, .MIPS_IV, {}} },
    .MOVT = { {.MOVT, {.GPR,.GPR,.FCC,.NONE}, {.RD,.RS,.FCC_BC,.NONE}, 0x00010001, 0xFC03073F, .MIPS_IV, {}} },

    // Prefetch (opcode 0x33: "PREF hint, off(base)"; hint at rt slot).
    .PREF = { {.PREF, {.IMM5,.MEM,.NONE,.NONE}, {.RT,.OFFSET_BASE,.NONE,.NONE}, 0xCC000000, 0xFC000000, .MIPS_IV, {}} },

    // Indexed FP load/store (COP1X = opcode 0x13).  R-type with funct selecting
    // op.  Layout: [op 0x13][base][index][0 5][fd 5][funct 6].
    // mask = OPCODE | SHAMT | FUNCT = 0xFC0007FF (bits 10-6 fixed at 0, except in PREFX).
    .LWXC1 = { {.LWXC1, {.FPR_S,.GPR,.GPR,.NONE}, {.FD,.RS,.RT,.NONE}, 0x4C000000, 0xFC0007FF, .MIPS_IV, {}} },
    .LDXC1 = { {.LDXC1, {.FPR_D,.GPR,.GPR,.NONE}, {.FD,.RS,.RT,.NONE}, 0x4C000001, 0xFC0007FF, .MIPS_IV, {}} },
    .SWXC1 = { {.SWXC1, {.FPR_S,.GPR,.GPR,.NONE}, {.FS,.RS,.RT,.NONE}, 0x4C000008, 0xFC0007FF, .MIPS_IV, {}} },
    .SDXC1 = { {.SDXC1, {.FPR_D,.GPR,.GPR,.NONE}, {.FS,.RS,.RT,.NONE}, 0x4C000009, 0xFC0007FF, .MIPS_IV, {}} },
    // PREFX: hint at fs slot, no destination FPR.
    .PREFX = { {.PREFX, {.IMM5,.GPR,.GPR,.NONE}, {.FS,.RS,.RT,.NONE}, 0x4C00000F, 0xFC0007FF, .MIPS_IV, {}} },

    // =========================================================================
    // §5 MIPS32 R1 / R2 — integer additions
    // =========================================================================

    // SPECIAL2 (opcode 0x1C) — common shape: bits = (0x1C<<26) | funct = 0x70000000 | f.
    // mask = OPCODE | SHAMT | FUNCT = 0xFC0007FF (shamt=0 fixed).
    .MADD  = { {.MADD,  {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x70000000, 0xFC00FFFF, .MIPS32_R1, {writes_hilo=true}} },
    .MADDU = { {.MADDU, {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x70000001, 0xFC00FFFF, .MIPS32_R1, {writes_hilo=true}} },
    .MUL   = { {.MUL,   {.GPR,.GPR,.GPR,.NONE}, {.RD,.RS,.RT,.NONE},  0x70000002, 0xFC0007FF, .MIPS32_R1, {}} },
    .MSUB  = { {.MSUB,  {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x70000004, 0xFC00FFFF, .MIPS32_R1, {writes_hilo=true}} },
    .MSUBU = { {.MSUBU, {.GPR,.GPR,.NONE,.NONE}, {.RS,.RT,.NONE,.NONE}, 0x70000005, 0xFC00FFFF, .MIPS32_R1, {writes_hilo=true}} },
    .CLZ   = { {.CLZ,   {.GPR,.GPR,.NONE,.NONE}, {.RD,.RS,.NONE,.NONE}, 0x70000020, 0xFC1F07FF, .MIPS32_R1, {}} },
    .CLO   = { {.CLO,   {.GPR,.GPR,.NONE,.NONE}, {.RD,.RS,.NONE,.NONE}, 0x70000021, 0xFC1F07FF, .MIPS32_R1, {}} },
    .DCLZ  = { {.DCLZ,  {.GPR,.GPR,.NONE,.NONE}, {.RD,.RS,.NONE,.NONE}, 0x70000024, 0xFC1F07FF, .MIPS64_R1, {only_64=true}} },
    .DCLO  = { {.DCLO,  {.GPR,.GPR,.NONE,.NONE}, {.RD,.RS,.NONE,.NONE}, 0x70000025, 0xFC1F07FF, .MIPS64_R1, {only_64=true}} },
    .SDBBP = { {.SDBBP, {.IMM20,.NONE,.NONE,.NONE}, {.IMM_20,.NONE,.NONE,.NONE}, 0x7000003F, 0xFC00003F, .MIPS32_R1, {}} },

    // Hint NOPs and barriers (SPECIAL funct 0x00 with shamt != 0, rd != 0).
    // SSNOP: SLL $0, $0, 1.  EHB: SLL $0, $0, 3.  PAUSE: SLL $0, $0, 5.
    .SSNOP = { {.SSNOP, {.NONE,.NONE,.NONE,.NONE}, {.NONE,.NONE,.NONE,.NONE}, 0x00000040, 0xFFFFFFFF, .MIPS32_R1, {}} },
    .EHB   = { {.EHB,   {.NONE,.NONE,.NONE,.NONE}, {.NONE,.NONE,.NONE,.NONE}, 0x000000C0, 0xFFFFFFFF, .MIPS32_R2, {}} },
    .PAUSE = { {.PAUSE, {.NONE,.NONE,.NONE,.NONE}, {.NONE,.NONE,.NONE,.NONE}, 0x00000140, 0xFFFFFFFF, .MIPS32_R2, {}} },

    // SPECIAL3 (opcode 0x1F): bitfield ops EXT/INS and 64-bit variants.
    // Encoder layout for EXT: rt=dst, rs=src, msbd=size-1 at rd-slot, lsb=pos at shamt.
    // mask = OPCODE | FUNCT = 0xFC00003F.
    .EXT   = { {.EXT,   {.GPR,.GPR,.IMM5,.IMM5}, {.RT,.RS,.SHAMT,.RD}, 0x7C000000, 0xFC00003F, .MIPS32_R2, {}} },
    .DEXTM = { {.DEXTM, {.GPR,.GPR,.IMM5,.IMM5}, {.RT,.RS,.SHAMT,.RD}, 0x7C000001, 0xFC00003F, .MIPS64_R2, {only_64=true}} },
    .DEXTU = { {.DEXTU, {.GPR,.GPR,.IMM5,.IMM5}, {.RT,.RS,.SHAMT,.RD}, 0x7C000002, 0xFC00003F, .MIPS64_R2, {only_64=true}} },
    .DEXT  = { {.DEXT,  {.GPR,.GPR,.IMM5,.IMM5}, {.RT,.RS,.SHAMT,.RD}, 0x7C000003, 0xFC00003F, .MIPS64_R2, {only_64=true}} },
    .INS   = { {.INS,   {.GPR,.GPR,.IMM5,.IMM5}, {.RT,.RS,.SHAMT,.RD}, 0x7C000004, 0xFC00003F, .MIPS32_R2, {}} },
    .DINSM = { {.DINSM, {.GPR,.GPR,.IMM5,.IMM5}, {.RT,.RS,.SHAMT,.RD}, 0x7C000005, 0xFC00003F, .MIPS64_R2, {only_64=true}} },
    .DINSU = { {.DINSU, {.GPR,.GPR,.IMM5,.IMM5}, {.RT,.RS,.SHAMT,.RD}, 0x7C000006, 0xFC00003F, .MIPS64_R2, {only_64=true}} },
    .DINS  = { {.DINS,  {.GPR,.GPR,.IMM5,.IMM5}, {.RT,.RS,.SHAMT,.RD}, 0x7C000007, 0xFC00003F, .MIPS64_R2, {only_64=true}} },

    // BSHFL family (SPECIAL3 funct 0x20, shamt selects op).  No operand
    // bits in shamt -- it's a fixed selector.
    // WSBH (shamt 0x02), SEB (shamt 0x10), SEH (shamt 0x18).
    .WSBH = { {.WSBH, {.GPR,.GPR,.NONE,.NONE}, {.RD,.RT,.NONE,.NONE}, 0x7C0000A0, 0xFFE007FF, .MIPS32_R2, {}} },
    .SEB  = { {.SEB,  {.GPR,.GPR,.NONE,.NONE}, {.RD,.RT,.NONE,.NONE}, 0x7C000420, 0xFFE007FF, .MIPS32_R2, {}} },
    .SEH  = { {.SEH,  {.GPR,.GPR,.NONE,.NONE}, {.RD,.RT,.NONE,.NONE}, 0x7C000620, 0xFFE007FF, .MIPS32_R2, {}} },

    // DBSHFL family (SPECIAL3 funct 0x24).
    // DSBH (shamt 0x02), DSHD (shamt 0x05).
    .DSBH = { {.DSBH, {.GPR,.GPR,.NONE,.NONE}, {.RD,.RT,.NONE,.NONE}, 0x7C0000A4, 0xFFE007FF, .MIPS64_R2, {only_64=true}} },
    .DSHD = { {.DSHD, {.GPR,.GPR,.NONE,.NONE}, {.RD,.RT,.NONE,.NONE}, 0x7C000164, 0xFFE007FF, .MIPS64_R2, {only_64=true}} },

    // Rotate (SPECIAL rs=1).  ROTR is SRL with rs=1; DROTR is DSRL with rs=1.
    .ROTR    = { {.ROTR,    {.GPR,.GPR,.IMM5,.NONE}, {.RD,.RT,.IMM_5,.NONE}, 0x00200002, 0xFFE0003F, .MIPS32_R2, {}} },
    .DROTR   = { {.DROTR,   {.GPR,.GPR,.IMM5,.NONE}, {.RD,.RT,.IMM_5,.NONE}, 0x0020003A, 0xFFE0003F, .MIPS64_R2, {only_64=true}} },
    .DROTR32 = { {.DROTR32, {.GPR,.GPR,.IMM5,.NONE}, {.RD,.RT,.IMM_5,.NONE}, 0x0020003E, 0xFFE0003F, .MIPS64_R2, {only_64=true}} },
    // ROTRV / DROTRV: variable rotate; shamt=1 marks the rotate variant of SRLV/DSRLV.
    .ROTRV  = { {.ROTRV,  {.GPR,.GPR,.GPR,.NONE}, {.RD,.RT,.RS,.NONE}, 0x00000046, 0xFC0007FF, .MIPS32_R2, {}} },
    .DROTRV = { {.DROTRV, {.GPR,.GPR,.GPR,.NONE}, {.RD,.RT,.RS,.NONE}, 0x00000056, 0xFC0007FF, .MIPS64_R2, {only_64=true}} },

    // R2 COP0 CO=1 ops (ERET, DERET, WAIT).
    .ERET  = { {.ERET,  {.NONE,.NONE,.NONE,.NONE}, {.NONE,.NONE,.NONE,.NONE}, 0x42000018, 0xFFFFFFFF, .MIPS_II, {}} },
    .DERET = { {.DERET, {.NONE,.NONE,.NONE,.NONE}, {.NONE,.NONE,.NONE,.NONE}, 0x4200001F, 0xFFFFFFFF, .MIPS32_R1, {}} },
    .WAIT  = { {.WAIT,  {.NONE,.NONE,.NONE,.NONE}, {.NONE,.NONE,.NONE,.NONE}, 0x42000020, 0xFE00003F, .MIPS32_R1, {}} },
}

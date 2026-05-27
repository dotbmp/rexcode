package mips

// =============================================================================
// MIPS MNEMONICS
// =============================================================================
//
// Covers MIPS I/II/III/IV/V, MIPS32/64 R1/R2/R6 (selected), FPU (COP1) in
// full, COP0 essentials, and console extensions: PS1 GTE (full), PS2 EE
// MMI (broad subset), PSP Allegrex VFPU (major families). FP arithmetic
// is bake-the-format-into-the-mnemonic: ADD.S => .ADD_S, ADD.D => .ADD_D,
// etc. — keeps the encoding lookup O(1).

Mnemonic :: enum u16 {
    INVALID = 0,

    // -------------------------------------------------------------------------
    // MIPS I — core integer
    // -------------------------------------------------------------------------

    // R-type arithmetic
    ADD, ADDU, SUB, SUBU,
    MULT, MULTU, DIV, DIVU,
    MFHI, MFLO, MTHI, MTLO,
    AND, OR, XOR, NOR,
    SLT, SLTU,

    // R-type shifts
    SLL, SRL, SRA,
    SLLV, SRLV, SRAV,

    // I-type arithmetic
    ADDI, ADDIU,
    SLTI, SLTIU,
    ANDI, ORI, XORI,
    LUI,

    // I-type branches
    BEQ, BNE, BLEZ, BGTZ,

    // REGIMM branches
    BLTZ, BGEZ, BLTZAL, BGEZAL,

    // J-type
    J, JAL,

    // R-type jumps
    JR, JALR,

    // Loads
    LB, LH, LW, LBU, LHU, LWL, LWR,

    // Stores
    SB, SH, SW, SWL, SWR,

    // System
    SYSCALL, BREAK, NOP,

    // -------------------------------------------------------------------------
    // MIPS II additions
    // -------------------------------------------------------------------------

    // Atomic
    LL, SC,

    // Synchronization
    SYNC,

    // Traps (immediate and register variants)
    TGEI, TGEIU, TLTI, TLTIU, TEQI, TNEI,
    TGE, TGEU, TLT, TLTU, TEQ, TNE,

    // Branch-likely (skip delay slot if not taken)
    BEQL, BNEL, BLEZL, BGTZL,
    BLTZL, BGEZL, BLTZALL, BGEZALL,

    // -------------------------------------------------------------------------
    // MIPS III additions (64-bit core)
    // -------------------------------------------------------------------------

    DADD, DADDU, DSUB, DSUBU,
    DADDI, DADDIU,
    DMULT, DMULTU, DDIV, DDIVU,

    DSLL, DSRL, DSRA,
    DSLLV, DSRLV, DSRAV,
    DSLL32, DSRL32, DSRA32,

    LD, LDL, LDR, LWU,
    SD, SDL, SDR,
    LLD, SCD,

    // -------------------------------------------------------------------------
    // MIPS IV additions
    // -------------------------------------------------------------------------

    MOVN, MOVZ,
    MOVF, MOVT,                 // FP-condition-based GPR move
    PREF, PREFX,
    LWXC1, SWXC1, LDXC1, SDXC1, // indexed FP load/store

    // -------------------------------------------------------------------------
    // MIPS32 R1 / R2 — integer additions
    // -------------------------------------------------------------------------

    CLZ, CLO, DCLZ, DCLO,
    MUL,                         // SPECIAL2 multiply-to-rd (doesn't touch HI/LO)
    MADD, MADDU, MSUB, MSUBU,
    SDBBP,
    SSNOP, EHB, PAUSE,

    // R2 bitfield + shuffle
    EXT, INS,
    DEXT, DEXTM, DEXTU,
    DINS, DINSM, DINSU,
    ROTR, ROTRV,
    DROTR, DROTRV, DROTR32,
    WSBH, DSBH, DSHD,
    SEB, SEH,

    // R2 misc
    RDHWR, RDPGPR, WRPGPR,
    DI, EI,
    ERET, DERET,
    WAIT,

    // -------------------------------------------------------------------------
    // MIPS32 R6 — compact branches and new mul/div
    // -------------------------------------------------------------------------

    // Compact (no delay slot)
    BC, BALC,                            // 26-bit
    BEQC, BNEC, BLTC, BGEC, BLTUC, BGEUC,
    BLEZC, BGEZC, BGTZC, BLTZC,
    BEQZC, BNEZC,
    BC1EQZ, BC1NEZ, BC2EQZ, BC2NEZ,
    JIC, JIALC,

    // R6 mul/div (replaces MULT/MULTU/DIV/DIVU; results in single GPR)
    MUH, MULU, MUHU, MOD, MODU,
    DMUL_R6, DMUH, DMULU, DMUHU,
    DDIV_R6, DMOD, DDIVU_R6, DMODU,

    // R6 PC-relative immediates
    AUI, AUIPC, ALUIPC, DAUI, DAHI, DATI,

    // R6 misc
    ALIGN, DALIGN,
    BITSWAP, DBITSWAP,
    LSA, DLSA,
    LWPC, LWUPC, LDPC,
    SELEQZ, SELNEZ,

    // R6 CRC32 (optional in MIPS32 R6)
    CRC32B, CRC32H, CRC32W, CRC32D,
    CRC32CB, CRC32CH, CRC32CW, CRC32CD,

    SIGRIE,    // signal reserved instruction exception

    // -------------------------------------------------------------------------
    // FPU (COP1) — moves between GPR/FPR/FCR
    // -------------------------------------------------------------------------

    MFC1, MTC1, DMFC1, DMTC1, CFC1, CTC1,
    MFHC1, MTHC1,                          // R2: high word of paired single

    LWC1, SWC1, LDC1, SDC1,

    // -------------------------------------------------------------------------
    // FPU arithmetic — .S (single), .D (double), .PS (paired single)
    // -------------------------------------------------------------------------

    ADD_S, ADD_D, ADD_PS,
    SUB_S, SUB_D, SUB_PS,
    MUL_S, MUL_D, MUL_PS,
    DIV_S, DIV_D,
    SQRT_S, SQRT_D,
    ABS_S, ABS_D, ABS_PS,
    NEG_S, NEG_D, NEG_PS,
    MOV_S, MOV_D, MOV_PS,
    RECIP_S, RECIP_D,
    RSQRT_S, RSQRT_D,

    // FMA family (MIPS IV+)
    MADD_S, MADD_D, MADD_PS,
    MSUB_S, MSUB_D, MSUB_PS,
    NMADD_S, NMADD_D, NMADD_PS,
    NMSUB_S, NMSUB_D, NMSUB_PS,

    // Conditional move (FPR by GPR / FCC)
    MOVN_S, MOVN_D, MOVN_PS,
    MOVZ_S, MOVZ_D, MOVZ_PS,
    MOVF_S, MOVF_D, MOVF_PS,
    MOVT_S, MOVT_D, MOVT_PS,

    // -------------------------------------------------------------------------
    // FPU conversions
    // -------------------------------------------------------------------------

    CVT_S_D, CVT_S_W, CVT_S_L,
    CVT_D_S, CVT_D_W, CVT_D_L,
    CVT_W_S, CVT_W_D,
    CVT_L_S, CVT_L_D,
    CVT_PS_S, CVT_S_PU, CVT_S_PL,
    PLL_PS, PLU_PS, PUL_PS, PUU_PS,

    // FPU round-to-fixed-point
    ROUND_W_S, ROUND_W_D, ROUND_L_S, ROUND_L_D,
    TRUNC_W_S, TRUNC_W_D, TRUNC_L_S, TRUNC_L_D,
    CEIL_W_S,  CEIL_W_D,  CEIL_L_S,  CEIL_L_D,
    FLOOR_W_S, FLOOR_W_D, FLOOR_L_S, FLOOR_L_D,

    // -------------------------------------------------------------------------
    // FPU compares — 16 conditions × 3 formats (.S, .D, .PS) = 48
    // -------------------------------------------------------------------------

    C_F_S,    C_F_D,    C_F_PS,
    C_UN_S,   C_UN_D,   C_UN_PS,
    C_EQ_S,   C_EQ_D,   C_EQ_PS,
    C_UEQ_S,  C_UEQ_D,  C_UEQ_PS,
    C_OLT_S,  C_OLT_D,  C_OLT_PS,
    C_ULT_S,  C_ULT_D,  C_ULT_PS,
    C_OLE_S,  C_OLE_D,  C_OLE_PS,
    C_ULE_S,  C_ULE_D,  C_ULE_PS,
    C_SF_S,   C_SF_D,   C_SF_PS,
    C_NGLE_S, C_NGLE_D, C_NGLE_PS,
    C_SEQ_S,  C_SEQ_D,  C_SEQ_PS,
    C_NGL_S,  C_NGL_D,  C_NGL_PS,
    C_LT_S,   C_LT_D,   C_LT_PS,
    C_NGE_S,  C_NGE_D,  C_NGE_PS,
    C_LE_S,   C_LE_D,   C_LE_PS,
    C_NGT_S,  C_NGT_D,  C_NGT_PS,

    // FPU branches
    BC1F, BC1T, BC1FL, BC1TL,

    // -------------------------------------------------------------------------
    // COP0 (system control)
    // -------------------------------------------------------------------------

    MFC0, MTC0, DMFC0, DMTC0,
    MFHC0, MTHC0,                  // R5+ high half of 64-bit registers
    TLBP, TLBR, TLBWI, TLBWR,
    CACHE,

    // -------------------------------------------------------------------------
    // PS1 GTE (COP2) — Geometry Transformation Engine
    // -------------------------------------------------------------------------

    // Standard COP2 moves (GTE registers via these)
    MFC2, MTC2, CFC2, CTC2, LWC2, SWC2,
    LDC2, SDC2,                    // LDC2/SDC2 exist on MIPS II+; PS1 R3000A does not implement

    // GTE ops (cofun-encoded, no GPR operands)
    RTPS, RTPT,
    DPCS, DPCT,
    INTPL,
    MVMVA,
    NCDS, NCDT,
    NCCS, NCCT,
    NCS,  NCT,
    CDP,  CC,
    NCLIP,
    AVSZ3, AVSZ4,
    OP_GTE,                         // "OP" (cross product) — disambiguated from MIPS R6 OP
    GPF, GPL,
    SQR_GTE,                        // "SQR" — disambiguated from generic
    DCPL,                           // depth-cue per light

    // -------------------------------------------------------------------------
    // PS2 EE — Multimedia Instructions (R5900 SPECIAL2 / MMI sub-spaces)
    // -------------------------------------------------------------------------

    // 128-bit GPR load/store
    LQ, SQ,

    // VU0 macro-mode 128-bit COP2 moves
    LQC2, SQC2,

    // Second HI/LO pair (R5900 dual MAC)
    MFHI1, MFLO1, MTHI1, MTLO1,
    MULT1, MULTU1, DIV1, DIVU1,
    MADD_EE, MADDU_EE, MSUB_EE, MSUBU_EE,
    MADD1, MADDU1, MSUB1, MSUBU1,

    // Packed pack/unpack HI:LO
    PMFHL_LW, PMFHL_UW, PMFHL_LH, PMFHL_SH, PMFHL_SLW,
    PMTHL_LW,

    // Parallel arithmetic (byte/halfword/word lanes)
    PADDB,  PADDH,  PADDW,
    PADDSB, PADDSH, PADDSW,
    PADDUB, PADDUH, PADDUW,
    PSUBB,  PSUBH,  PSUBW,
    PSUBSB, PSUBSH, PSUBSW,
    PSUBUB, PSUBUH, PSUBUW,

    // Parallel shifts
    PSLLH, PSRLH, PSRAH,
    PSLLW, PSRLW, PSRAW,
    PSLLVW, PSRLVW, PSRAVW,
    QFSRV,                          // quad funnel shift right (across 128 bits)

    // Parallel logical
    PAND, POR, PXOR, PNOR,

    // Parallel compare
    PCEQB, PCEQH, PCEQW,
    PCGTB, PCGTH, PCGTW,

    // Parallel multiply / divide
    PMULTW, PMULTUW, PMULTH,
    PMADDW, PMADDUW, PMADDH,
    PMSUBW, PMSUBH,
    PHMADH, PHMSBH,
    PDIVW, PDIVUW, PDIVBW,

    // Pack / rearrange
    PCPYLD, PCPYUD, PCPYH,
    PINTH, PINTOH,
    PEXEH, PEXEW,
    PEXCH, PEXCW,
    PROT3W,
    PPACB, PPACH, PPACW,
    PPAC5, PEXT5,
    PEXTLB, PEXTLH, PEXTLW,
    PEXTUB, PEXTUH, PEXTUW,

    // MMI HI/LO helpers
    PMFHI, PMFLO, PMTHI, PMTLO,

    // Misc MMI
    PLZCW, PABSH, PABSW,
    PMAXH, PMAXW, PMINH, PMINW,

    // Shift-amount register
    MFSA, MTSA, MTSAB, MTSAH,

    // -------------------------------------------------------------------------
    // PSP Allegrex VFPU (Vector FPU) — major families
    // -------------------------------------------------------------------------
    //
    // VFPU operates on 128 32-bit registers organised as 8 matrices of 4x4.
    // Each instruction has a suffix .s / .p / .t / .q for scalar / pair /
    // triple / quad lane width. This enum names the major mnemonics; the
    // ENCODING_TABLE has stubs to be filled in as the project needs them.

    // Move / load / store / immediates
    VMOV_S, VMOV_P, VMOV_T, VMOV_Q,
    LV_S, LV_Q,
    SV_S, SV_Q,
    LVL_Q, LVR_Q,
    SVL_Q, SVR_Q,
    VIIM_S, VFIM_S,

    // Arithmetic
    VADD_S, VADD_P, VADD_T, VADD_Q,
    VSUB_S, VSUB_P, VSUB_T, VSUB_Q,
    VMUL_S, VMUL_P, VMUL_T, VMUL_Q,
    VDIV_S, VDIV_P, VDIV_T, VDIV_Q,
    VABS_S, VABS_P, VABS_T, VABS_Q,
    VNEG_S, VNEG_P, VNEG_T, VNEG_Q,
    VSQRT_S,
    VRCP_S, VRCP_P, VRCP_T, VRCP_Q,
    VRSQ_S, VRSQ_P, VRSQ_T, VRSQ_Q,

    // Reductions / dot / scale
    VDOT_P, VDOT_T, VDOT_Q,
    VSCL_P, VSCL_T, VSCL_Q,
    VHDP_P, VHDP_T, VHDP_Q,
    VAVG_P, VAVG_T, VAVG_Q,
    VFAD_P, VFAD_T, VFAD_Q,

    // Matrix ops
    VMMUL_P, VMMUL_T, VMMUL_Q,
    VTFM2_P, VTFM3_T, VTFM4_Q,
    VHTFM2_P, VHTFM3_T, VHTFM4_Q,
    VMSCL_P, VMSCL_T, VMSCL_Q,
    VMMOV_P, VMMOV_T, VMMOV_Q,
    VMIDT_P, VMIDT_T, VMIDT_Q,
    VMZERO_P, VMZERO_T, VMZERO_Q,
    VMONE_P, VMONE_T, VMONE_Q,

    // Cross / quaternion
    VCRS_T, VCRSP_T,
    VQMUL_Q,

    // Compares & sel
    VCMP_S, VCMP_P, VCMP_T, VCMP_Q,
    VMIN_S, VMIN_P, VMIN_T, VMIN_Q,
    VMAX_S, VMAX_P, VMAX_T, VMAX_Q,

    // Transcendentals
    VSIN_S, VCOS_S, VEXP2_S, VLOG2_S,
    VASIN_S, VNRCP_S, VNSIN_S, VREXP2_S,
    VSGN_S,

    // Conversion
    VI2F_S, VI2F_P, VI2F_T, VI2F_Q,
    VF2IN_S, VF2IN_P, VF2IN_T, VF2IN_Q,
    VF2IZ_S, VF2IZ_P, VF2IZ_T, VF2IZ_Q,
    VF2IU_S, VF2IU_P, VF2IU_T, VF2IU_Q,
    VF2ID_S, VF2ID_P, VF2ID_T, VF2ID_Q,
    VF2H_P, VH2F_S,

    // Control / move-between
    VFLUSH, VSYNC, VNOP,
    VPFXS, VPFXT, VPFXD,
    VCST_S, VCST_P, VCST_T, VCST_Q,
    MFV, MTV, MFVC, MTVC,
    BVF, BVT, BVFL, BVTL,
}

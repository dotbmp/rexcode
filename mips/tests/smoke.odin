package mips_tests

// Spot-check that ENCODING_TABLE entries are present and have the
// known canonical bit patterns. Validates one entry from each major
// section of the table.
//
// Run with: odin run mips/tests

import "core:fmt"
import "core:os"
import mips "../"

@(private="file") passes := 0
@(private="file") failures := 0

check :: proc(name: string, m: mips.Mnemonic, want_bits, want_mask: u32) {
    encs := mips.ENCODING_TABLE[m]
    if len(encs) == 0 {
        fmt.printfln("  [FAIL] %s: no encoding in table", name)
        failures += 1
        return
    }
    e := encs[0]
    if e.bits != want_bits || e.mask != want_mask {
        fmt.printfln("  [FAIL] %s: got bits=%08x mask=%08x; want bits=%08x mask=%08x",
                     name, e.bits, e.mask, want_bits, want_mask)
        failures += 1
        return
    }
    fmt.printfln("  [ok]   %-10s %08x / %08x (isa=%v)", name, e.bits, e.mask, e.isa)
    passes += 1
}

main :: proc() {
    fmt.println("=== MIPS encoding-table spot checks ===")

    // MIPS I core
    check("ADD",     .ADD,     0x00000020, 0xFC0007FF)
    check("ADDI",    .ADDI,    0x20000000, 0xFC000000)
    check("LW",      .LW,      0x8C000000, 0xFC000000)
    check("SW",      .SW,      0xAC000000, 0xFC000000)
    check("BEQ",     .BEQ,     0x10000000, 0xFC000000)
    check("BLTZ",    .BLTZ,    0x04000000, 0xFC1F0000)
    check("J",       .J,       0x08000000, 0xFC000000)
    check("JR",      .JR,      0x00000008, 0xFC1FFFFF)
    check("MULT",    .MULT,    0x00000018, 0xFC00FFFF)
    check("MFHI",    .MFHI,    0x00000010, 0xFFFF07FF)
    check("SLL",     .SLL,     0x00000000, 0xFFE0003F)
    check("NOP",     .NOP,     0x00000000, 0xFFFFFFFF)
    check("LUI",     .LUI,     0x3C000000, 0xFFE00000)
    check("SYSCALL", .SYSCALL, 0x0000000C, 0xFC00003F)

    // MIPS II
    check("LL",      .LL,      0xC0000000, 0xFC000000)
    check("BEQL",    .BEQL,    0x50000000, 0xFC000000)

    // MIPS III
    check("DADD",    .DADD,    0x0000002C, 0xFC0007FF)
    check("LD",      .LD,      0xDC000000, 0xFC000000)

    // MIPS IV
    check("MOVN",    .MOVN,    0x0000000B, 0xFC0007FF)

    // MIPS32 R1/R2
    check("MUL",     .MUL,     0x70000002, 0xFC0007FF)
    check("CLZ",     .CLZ,     0x70000020, 0xFC1F07FF)
    check("EXT",     .EXT,     0x7C000000, 0xFC00003F)
    check("SEB",     .SEB,     0x7C000420, 0xFFE007FF)
    check("ROTR",    .ROTR,    0x00200002, 0xFFE0003F)
    check("ERET",    .ERET,    0x42000018, 0xFFFFFFFF)

    // FPU base
    check("ADD.S",   .ADD_S,   0x46000000, 0xFFE0003F)
    check("MUL.D",   .MUL_D,   0x46200002, 0xFFE0003F)
    check("ABS.S",   .ABS_S,   0x46000005, 0xFFFF003F)
    check("SQRT.D",  .SQRT_D,  0x46200004, 0xFFFF003F)
    check("CVT.D.S", .CVT_D_S, 0x46000021, 0xFFFF003F)
    check("MFC1",    .MFC1,    0x44000000, 0xFFE007FF)
    check("LWC1",    .LWC1,    0xC4000000, 0xFC000000)
    check("BC1F",    .BC1F,    0x45000000, 0xFFE30000)
    check("BC1T",    .BC1T,    0x45010000, 0xFFE30000)

    // FP compares
    check("C.F.S",   .C_F_S,   0x46000030, 0xFFE000FF)
    check("C.EQ.S",  .C_EQ_S,  0x46000032, 0xFFE000FF)
    check("C.LT.D",  .C_LT_D,  0x4620003C, 0xFFE000FF)
    check("C.NGT.S", .C_NGT_S, 0x4600003F, 0xFFE000FF)
    check("C.EQ.PS", .C_EQ_PS, 0x46C00032, 0xFFE000FF)

    // COP0
    check("MFC0",    .MFC0,    0x40000000, 0xFFE007F8)
    check("TLBP",    .TLBP,    0x42000008, 0xFFFFFFFF)
    check("CACHE",   .CACHE,   0xBC000000, 0xFC000000)

    // PS1 GTE
    check("RTPS",    .RTPS,    0x4A000001, 0xFE00003F)
    check("NCLIP",   .NCLIP,   0x4A000006, 0xFE00003F)
    check("RTPT",    .RTPT,    0x4A000030, 0xFE00003F)
    check("AVSZ3",   .AVSZ3,   0x4A00002D, 0xFE00003F)
    check("MFC2",    .MFC2,    0x48000000, 0xFFE007FF)

    // PS2 MMI
    check("LQ",      .LQ,      0x78000000, 0xFC000000)
    check("SQ",      .SQ,      0x7C000000, 0xFC000000)
    check("MFHI1",   .MFHI1,   0x70000010, 0xFFFF07FF)
    check("PADDB",   .PADDB,   0x70000208, 0xFC0007FF)
    check("PADDW",   .PADDW,   0x70000008, 0xFC0007FF)
    check("PMULTW",  .PMULTW,  0x70000309, 0xFC0007FF)
    check("PMFHI",   .PMFHI,   0x70000209, 0xFFFF07FF)
    check("PINTOH",  .PINTOH,  0x700002A9, 0xFC0007FF)
    check("MFSA",    .MFSA,    0x00000028, 0xFFFF07FF)

    // MIPS32 R6
    check("BC",      .BC,      0xC8000000, 0xFC000000)
    check("BALC",    .BALC,    0xE8000000, 0xFC000000)
    check("JIC",     .JIC,     0xD8000000, 0xFFE00000)
    check("BEQZC",   .BEQZC,   0xD8000000, 0xFC000000)
    check("AUI",     .AUI,     0x3C000000, 0xFC000000)
    check("MUH",     .MUH,     0x000000D8, 0xFC0007FF)
    check("MODU",    .MODU,    0x000000DB, 0xFC0007FF)
    check("LSA",     .LSA,     0x00000005, 0xFC00071F)
    check("SELEQZ",  .SELEQZ,  0x00000035, 0xFC0007FF)
    check("BITSWAP", .BITSWAP, 0x7C000020, 0xFFE007FF)
    check("BC1EQZ",  .BC1EQZ,  0x45200000, 0xFFE00000)
    check("CRC32B",  .CRC32B,  0x7C00000F, 0xFC00F8FF)
    check("CRC32CD", .CRC32CD, 0x7C00034F, 0xFC00F8FF)

    // MIPS DSP ASE
    check("ADDU.QB",    .ADDU_QB,    0x7C000010, 0xFC0007FF)
    check("ADDQ.PH",    .ADDQ_PH,    0x7C000310, 0xFC0007FF)
    check("DPAQ.S.W.PH",.DPAQ_S_W_PH,0x7C000130, 0xFC0007FF)
    check("EXTR.W",     .EXTR_W,     0x7C000038, 0xFC00073F)
    check("RDDSP",      .RDDSP,      0x7C000638, 0xFC1F07FF)
    check("BITREV",     .BITREV,     0x7C0006D2, 0xFFE007FF)
    check("LWX",        .LWX,        0x7C00000A, 0xFC0007FF)
    check("INSV",       .INSV,       0x7C00000C, 0xFC00FFFF)
    check("BPOSGE32",   .BPOSGE32,   0x041C0000, 0xFFFF0000)

    fmt.println()
    fmt.printfln("==> %d passed, %d failed", passes, failures)
    if failures > 0 { os.exit(1) }
}

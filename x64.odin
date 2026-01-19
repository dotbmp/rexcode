package x64

// ╔═══════════════════════════════════════════════════════════════════════════╗
// ║                         x64 Encoder/Decoder                               ║
// ║        High-performance table-driven x64 instruction encoding             ║
// ╚═══════════════════════════════════════════════════════════════════════════╝
//
// ┌───────────────────────────────────────────────────────────────────────────┐
// │                          TABLE OF CONTENTS                                │
// │                                                                           │
// │  Search for "SECTION:" to jump to any section.                            │
// │                                                                           │
// │  SECTION: 1. REGISTERS                                                    │
// │      1.1  Register Type and Classes                                       │
// │      1.2  GPR 64-bit Registers (RAX-R15)                                  │
// │      1.3  GPR 32-bit Registers (EAX-R15D)                                 │
// │      1.4  GPR 16-bit Registers (AX-R15W)                                  │
// │      1.5  GPR 8-bit Registers (AL-R15B, AH-BH)                            │
// │      1.6  XMM Registers (XMM0-XMM31)                                      │
// │      1.7  YMM Registers (YMM0-YMM31)                                      │
// │      1.8  ZMM Registers (ZMM0-ZMM31)                                      │
// │      1.9  Opmask Registers (K0-K7)                                        │
// │      1.10 Segment Registers (ES-GS)                                       │
// │      1.11 Control and Debug Registers                                     │
// │      1.12 Other Registers (BND, MM, ST)                                   │
// │      1.13 Register Utility Functions                                      │
// │                                                                           │
// │  SECTION: 2. OPERANDS                                                     │
// │      2.1  Operand Kind Enum                                               │
// │      2.2  Memory Operand (Mem) - Packed Representation                    │
// │      2.3  Memory Utility Functions                                        │
// │      2.4  Memory Convenience Constructors                                 │
// │      2.5  Operand STruct and Flags                                        │
// │      2.6  Operand Constructors                                            │
// │                                                                           │
// │  SECTION: 3. INSTRUCTION                                                  │
// │      3.1  Instruction Flags and Rep Prefix                                │
// │      3.2  Instruction STruct                                              │
// │                                                                           │
// │  SECTION: 4. MNEMONICS                                                    │
// │      4.1  Data Transfer Instructions                                      │
// │      4.2  Arithmetic Instructions                                         │
// │      4.3  Logical Instructions                                            │
// │      4.4  Shift and Rotate Instructions                                   │
// │      4.5  Bit Operations                                                  │
// │      4.6  Control Flow Instructions                                       │
// │      4.7  Conditional Set Instructions (SETcc)                            │
// │      4.8  Conditional Move Instructions (CMOVcc)                          │
// │      4.9  STring Operations                                               │
// │      4.10 Flag Operations                                                 │
// │      4.11 Miscellaneous Instructions                                      │
// │      4.12 Conversion Instructions                                         │
// │      4.13 BMI1/BMI2 Instructions                                          │
// │      4.14 ADX Instructions                                                │
// │      4.15 SSE Instructions                                                │
// │      4.16 SSE2 Integer Instructions                                       │
// │      4.17 SSE3/SSSE3 Instructions                                         │
// │      4.18 SSE4.1/SSE4.2 Instructions                                      │
// │      4.19 AES-NI and SHA Instructions                                     │
// │      4.20 AVX Instructions                                                │
// │      4.21 AVX2 Instructions                                               │
// │      4.22 FMA Instructions                                                │
// │      4.23 AVX-512 Instructions                                            │
// │      4.24 x87 FPU Instructions                                            │
// │      4.25 System Instructions                                             │
// │      4.26 VMX Instructions                                                │
// │      4.27 Miscellaneous Extensions                                        │
// │                                                                           │
// │  SECTION: 5. LABELS AND REFERENCES                                        │
// │      5.1  Label Type                                                      │
// │      5.2  Reference Kind and STruct                                       │
// │      5.3  Label STate Management                                          │
// │      5.4  Label Resolution                                                │
// │                                                                           │
// │  SECTION: 6. ENCODING TABLES                                              │
// │      6.1  Operand Type Descriptors (Op enum)                              │
// │      6.2  Operand Encoding (Op_En enum)                                   │
// │      6.3  Opcode Escape Sequences                                         │
// │      6.4  VEX/EVEX Prefix Types                                           │
// │      6.5  Encoding Flags                                                  │
// │      6.6  Encoding STruct (Encoding)                                      │
// │      6.7  Helper Functions                                                │
// │                                                                           │
// │  SECTION: 7. HIGH-PERFORMANCE ENCODER                                     │
// │      7.1  Encoder Configuration and Limits                                │
// │      7.2  Relocation Types                                                │
// │      7.3  Label and Symbol Management                                     │
// │      7.4  Encoder Input Types                                             │
// │      7.5  Encoder Output and Result                                       │
// │      7.6  Encoder STate (Thread-Local Working Memory)                     │
// │      7.7  Core Encoding Engine                                            │
// │      7.8  Instruction Encoding Core                                       │
// │      7.9  REX Prefix Computation                                          │
// │      7.10 VEX Prefix Encoding                                             │
// │      7.11 EVEX Prefix Encoding                                            │
// │      7.12 ModR/M and SIB Computation                                      │
// │      7.13 Relocation Handling                                             │
// │      7.14 Convenience API                                                 │
// │      7.15 Batch Encoding Utilities                                        │
// │      7.16 Instruction Builder Helpers                                     │
// │                                                                           │
// │  SECTION: 8. DECODER                                                      │
// │      8.1  Instruction Info                                                │
// │      8.2  Decoder STate                                                   │
// │      8.3  Prefix Decoding                                                 │
// │      8.4  VEX/EVEX Prefix Decoding                                        │
// │      8.5  Opcode Decoding                                                 │
// │      8.6  Operand Decoding                                                │
// │      8.7  Memory Operand Decoding                                         │
// │      8.8  Register Decoding Helpers                                       │
// │      8.9  Decode Result                                                   │
// │      8.10 Core Decode Procedure                                           │
// │                                                                           │
// └───────────────────────────────────────────────────────────────────────────┘


// =============================================================================
// SECTION: 1. REGISTERS
// =============================================================================

// -----------------------------------------------------------------------------
// SECTION: 1.1 Register Type and Classes
// -----------------------------------------------------------------------------

// Register encoding: 0b_0000_CCCC_EEEN_NNNN
// NNNNN = hardware register number (0-31)
// E     = needs REX/VEX .B/.R/.X extension (hw num >= 8)
// EE    = needs EVEX for regs 16-31
// CCCC  = register class
Register :: distinct u16

// Register classes (upper byte)
REG_NONE  :: 0x000
REG_GPR64 :: 0x100
REG_GPR32 :: 0x200
REG_GPR16 :: 0x300
REG_GPR8  :: 0x400
REG_GPR8H :: 0x500  // AH, CH, DH, BH - legacy high byte regs
REG_XMM   :: 0x600
REG_YMM   :: 0x700
REG_ZMM   :: 0x800
REG_K     :: 0x900  // opmask
REG_SEG   :: 0xA00  // segment
REG_CR    :: 0xB00  // control
REG_DR    :: 0xC00  // debug
REG_BND   :: 0xD00  // bound
REG_MM    :: 0xE00  // MMX
REG_ST    :: 0xF00  // x87 FPU

// Sentinel
NONE :: Register(0xFFFF)

// -----------------------------------------------------------------------------
// SECTION: 1.1b Typed Register Enums (for compile-time type safety)
// -----------------------------------------------------------------------------
// These enums provide type-safe register handling. The enum value IS the hardware
// register number, allowing direct casting instead of table lookups.
// Use these with the typed operand constructors (op_gpr64, op_xmm, etc.)
// for compile-time safety: op_gpr64(.XMM0) is a compile error.

GPR64 :: enum u8 {
    RAX=0, RCX=1, RDX=2, RBX=3, RSP=4, RBP=5, RSI=6, RDI=7,
    R8=8, R9=9, R10=10, R11=11, R12=12, R13=13, R14=14, R15=15,
}

GPR32 :: enum u8 {
    EAX=0, ECX=1, EDX=2, EBX=3, ESP=4, EBP=5, ESI=6, EDI=7,
    R8D=8, R9D=9, R10D=10, R11D=11, R12D=12, R13D=13, R14D=14, R15D=15,
}

GPR16 :: enum u8 {
    AX=0, CX=1, DX=2, BX=3, SP=4, BP=5, SI=6, DI=7,
    R8W=8, R9W=9, R10W=10, R11W=11, R12W=12, R13W=13, R14W=14, R15W=15,
}

GPR8 :: enum u8 {
    AL=0, CL=1, DL=2, BL=3, SPL=4, BPL=5, SIL=6, DIL=7,
    R8B=8, R9B=9, R10B=10, R11B=11, R12B=12, R13B=13, R14B=14, R15B=15,
}

// Legacy high-byte registers (AH, CH, DH, BH) - no REX allowed with these
// Hardware numbers 4-7 (not 0-3) because they share encoding space with SPL/BPL/SIL/DIL
GPR8H :: enum u8 { AH=4, CH=5, DH=6, BH=7 }

XMM :: enum u8 {
    XMM0=0, XMM1=1, XMM2=2, XMM3=3, XMM4=4, XMM5=5, XMM6=6, XMM7=7,
    XMM8=8, XMM9=9, XMM10=10, XMM11=11, XMM12=12, XMM13=13, XMM14=14, XMM15=15,
    XMM16=16, XMM17=17, XMM18=18, XMM19=19, XMM20=20, XMM21=21, XMM22=22, XMM23=23,
    XMM24=24, XMM25=25, XMM26=26, XMM27=27, XMM28=28, XMM29=29, XMM30=30, XMM31=31,
}

YMM :: enum u8 {
    YMM0=0, YMM1=1, YMM2=2, YMM3=3, YMM4=4, YMM5=5, YMM6=6, YMM7=7,
    YMM8=8, YMM9=9, YMM10=10, YMM11=11, YMM12=12, YMM13=13, YMM14=14, YMM15=15,
    YMM16=16, YMM17=17, YMM18=18, YMM19=19, YMM20=20, YMM21=21, YMM22=22, YMM23=23,
    YMM24=24, YMM25=25, YMM26=26, YMM27=27, YMM28=28, YMM29=29, YMM30=30, YMM31=31,
}

ZMM :: enum u8 {
    ZMM0=0, ZMM1=1, ZMM2=2, ZMM3=3, ZMM4=4, ZMM5=5, ZMM6=6, ZMM7=7,
    ZMM8=8, ZMM9=9, ZMM10=10, ZMM11=11, ZMM12=12, ZMM13=13, ZMM14=14, ZMM15=15,
    ZMM16=16, ZMM17=17, ZMM18=18, ZMM19=19, ZMM20=20, ZMM21=21, ZMM22=22, ZMM23=23,
    ZMM24=24, ZMM25=25, ZMM26=26, ZMM27=27, ZMM28=28, ZMM29=29, ZMM30=30, ZMM31=31,
}

KREG :: enum u8 { K0=0, K1=1, K2=2, K3=3, K4=4, K5=5, K6=6, K7=7 }

SREG :: enum u8 { ES=0, CS=1, SS=2, DS=3, FS=4, GS=5 }

MM :: enum u8 { MM0=0, MM1=1, MM2=2, MM3=3, MM4=4, MM5=5, MM6=6, MM7=7 }

// Control registers (non-contiguous: CR0, CR2, CR3, CR4, CR8)
CREG :: enum u8 { CR0=0, CR2=2, CR3=3, CR4=4, CR8=8 }

// Debug registers
DREG :: enum u8 { DR0=0, DR1=1, DR2=2, DR3=3, DR6=6, DR7=7 }

// x87 FPU registers
ST :: enum u8 { ST0=0, ST1=1, ST2=2, ST3=3, ST4=4, ST5=5, ST6=6, ST7=7 }

// Bound registers (MPX)
BND :: enum u8 { BND0=0, BND1=1, BND2=2, BND3=3 }

// -----------------------------------------------------------------------------
// SECTION: 1.2 GPR 64-bit Registers (RAX-R15)
// -----------------------------------------------------------------------------

// GPR 64-bit
RAX :: Register(REG_GPR64 | 0);  RCX :: Register(REG_GPR64 | 1)
RDX :: Register(REG_GPR64 | 2);  RBX :: Register(REG_GPR64 | 3)
RSP :: Register(REG_GPR64 | 4);  RBP :: Register(REG_GPR64 | 5)
RSI :: Register(REG_GPR64 | 6);  RDI :: Register(REG_GPR64 | 7)
R8  :: Register(REG_GPR64 | 8);  R9  :: Register(REG_GPR64 | 9)
R10 :: Register(REG_GPR64 | 10); R11 :: Register(REG_GPR64 | 11)
R12 :: Register(REG_GPR64 | 12); R13 :: Register(REG_GPR64 | 13)
R14 :: Register(REG_GPR64 | 14); R15 :: Register(REG_GPR64 | 15)

// -----------------------------------------------------------------------------
// SECTION: 1.3 GPR 32-bit Registers (EAX-R15D)
// -----------------------------------------------------------------------------

// GPR 32-bit
EAX  :: Register(REG_GPR32 | 0);  ECX  :: Register(REG_GPR32 | 1)
EDX  :: Register(REG_GPR32 | 2);  EBX  :: Register(REG_GPR32 | 3)
ESP  :: Register(REG_GPR32 | 4);  EBP  :: Register(REG_GPR32 | 5)
ESI  :: Register(REG_GPR32 | 6);  EDI  :: Register(REG_GPR32 | 7)
R8D  :: Register(REG_GPR32 | 8);  R9D  :: Register(REG_GPR32 | 9)
R10D :: Register(REG_GPR32 | 10); R11D :: Register(REG_GPR32 | 11)
R12D :: Register(REG_GPR32 | 12); R13D :: Register(REG_GPR32 | 13)
R14D :: Register(REG_GPR32 | 14); R15D :: Register(REG_GPR32 | 15)

// -----------------------------------------------------------------------------
// SECTION: 1.4 GPR 16-bit Registers (AX-R15W)
// -----------------------------------------------------------------------------

// GPR 16-bit
AX   :: Register(REG_GPR16 | 0);  CX   :: Register(REG_GPR16 | 1)
DX   :: Register(REG_GPR16 | 2);  BX   :: Register(REG_GPR16 | 3)
SP   :: Register(REG_GPR16 | 4);  BP   :: Register(REG_GPR16 | 5)
SI   :: Register(REG_GPR16 | 6);  DI   :: Register(REG_GPR16 | 7)
R8W  :: Register(REG_GPR16 | 8);  R9W  :: Register(REG_GPR16 | 9)
R10W :: Register(REG_GPR16 | 10); R11W :: Register(REG_GPR16 | 11)
R12W :: Register(REG_GPR16 | 12); R13W :: Register(REG_GPR16 | 13)
R14W :: Register(REG_GPR16 | 14); R15W :: Register(REG_GPR16 | 15)

// -----------------------------------------------------------------------------
// SECTION: 1.5 GPR 8-bit Registers (AL-R15B, AH-BH)
// -----------------------------------------------------------------------------

// GPR 8-bit (low)
AL   :: Register(REG_GPR8 | 0);   CL   :: Register(REG_GPR8 | 1)
DL   :: Register(REG_GPR8 | 2);   BL   :: Register(REG_GPR8 | 3)
SPL  :: Register(REG_GPR8 | 4);   BPL  :: Register(REG_GPR8 | 5)
SIL  :: Register(REG_GPR8 | 6);   DIL  :: Register(REG_GPR8 | 7)
R8B  :: Register(REG_GPR8 | 8);   R9B  :: Register(REG_GPR8 | 9)
R10B :: Register(REG_GPR8 | 10);  R11B :: Register(REG_GPR8 | 11)
R12B :: Register(REG_GPR8 | 12);  R13B :: Register(REG_GPR8 | 13)
R14B :: Register(REG_GPR8 | 14);  R15B :: Register(REG_GPR8 | 15)

// GPR 8-bit (high) - no REX allowed with these
AH :: Register(REG_GPR8H | 4);   CH :: Register(REG_GPR8H | 5)
DH :: Register(REG_GPR8H | 6);   BH :: Register(REG_GPR8H | 7)

// -----------------------------------------------------------------------------
// SECTION: 1.6 XMM Registers (XMM0-XMM31)
// -----------------------------------------------------------------------------

// XMM (0-31)
XMM0  :: Register(REG_XMM | 0);   XMM1  :: Register(REG_XMM | 1)
XMM2  :: Register(REG_XMM | 2);   XMM3  :: Register(REG_XMM | 3)
XMM4  :: Register(REG_XMM | 4);   XMM5  :: Register(REG_XMM | 5)
XMM6  :: Register(REG_XMM | 6);   XMM7  :: Register(REG_XMM | 7)
XMM8  :: Register(REG_XMM | 8);   XMM9  :: Register(REG_XMM | 9)
XMM10 :: Register(REG_XMM | 10);  XMM11 :: Register(REG_XMM | 11)
XMM12 :: Register(REG_XMM | 12);  XMM13 :: Register(REG_XMM | 13)
XMM14 :: Register(REG_XMM | 14);  XMM15 :: Register(REG_XMM | 15)
XMM16 :: Register(REG_XMM | 16);  XMM17 :: Register(REG_XMM | 17)
XMM18 :: Register(REG_XMM | 18);  XMM19 :: Register(REG_XMM | 19)
XMM20 :: Register(REG_XMM | 20);  XMM21 :: Register(REG_XMM | 21)
XMM22 :: Register(REG_XMM | 22);  XMM23 :: Register(REG_XMM | 23)
XMM24 :: Register(REG_XMM | 24);  XMM25 :: Register(REG_XMM | 25)
XMM26 :: Register(REG_XMM | 26);  XMM27 :: Register(REG_XMM | 27)
XMM28 :: Register(REG_XMM | 28);  XMM29 :: Register(REG_XMM | 29)
XMM30 :: Register(REG_XMM | 30);  XMM31 :: Register(REG_XMM | 31)

// -----------------------------------------------------------------------------
// SECTION: 1.7 YMM Registers (YMM0-YMM31)
// -----------------------------------------------------------------------------

// YMM (0-31)
YMM0  :: Register(REG_YMM | 0);   YMM1  :: Register(REG_YMM | 1)
YMM2  :: Register(REG_YMM | 2);   YMM3  :: Register(REG_YMM | 3)
YMM4  :: Register(REG_YMM | 4);   YMM5  :: Register(REG_YMM | 5)
YMM6  :: Register(REG_YMM | 6);   YMM7  :: Register(REG_YMM | 7)
YMM8  :: Register(REG_YMM | 8);   YMM9  :: Register(REG_YMM | 9)
YMM10 :: Register(REG_YMM | 10);  YMM11 :: Register(REG_YMM | 11)
YMM12 :: Register(REG_YMM | 12);  YMM13 :: Register(REG_YMM | 13)
YMM14 :: Register(REG_YMM | 14);  YMM15 :: Register(REG_YMM | 15)
YMM16 :: Register(REG_YMM | 16);  YMM17 :: Register(REG_YMM | 17)
YMM18 :: Register(REG_YMM | 18);  YMM19 :: Register(REG_YMM | 19)
YMM20 :: Register(REG_YMM | 20);  YMM21 :: Register(REG_YMM | 21)
YMM22 :: Register(REG_YMM | 22);  YMM23 :: Register(REG_YMM | 23)
YMM24 :: Register(REG_YMM | 24);  YMM25 :: Register(REG_YMM | 25)
YMM26 :: Register(REG_YMM | 26);  YMM27 :: Register(REG_YMM | 27)
YMM28 :: Register(REG_YMM | 28);  YMM29 :: Register(REG_YMM | 29)
YMM30 :: Register(REG_YMM | 30);  YMM31 :: Register(REG_YMM | 31)

// -----------------------------------------------------------------------------
// SECTION: 1.8 ZMM Registers (ZMM0-ZMM31)
// -----------------------------------------------------------------------------

// ZMM (0-31)
ZMM0  :: Register(REG_ZMM | 0);   ZMM1  :: Register(REG_ZMM | 1)
ZMM2  :: Register(REG_ZMM | 2);   ZMM3  :: Register(REG_ZMM | 3)
ZMM4  :: Register(REG_ZMM | 4);   ZMM5  :: Register(REG_ZMM | 5)
ZMM6  :: Register(REG_ZMM | 6);   ZMM7  :: Register(REG_ZMM | 7)
ZMM8  :: Register(REG_ZMM | 8);   ZMM9  :: Register(REG_ZMM | 9)
ZMM10 :: Register(REG_ZMM | 10);  ZMM11 :: Register(REG_ZMM | 11)
ZMM12 :: Register(REG_ZMM | 12);  ZMM13 :: Register(REG_ZMM | 13)
ZMM14 :: Register(REG_ZMM | 14);  ZMM15 :: Register(REG_ZMM | 15)
ZMM16 :: Register(REG_ZMM | 16);  ZMM17 :: Register(REG_ZMM | 17)
ZMM18 :: Register(REG_ZMM | 18);  ZMM19 :: Register(REG_ZMM | 19)
ZMM20 :: Register(REG_ZMM | 20);  ZMM21 :: Register(REG_ZMM | 21)
ZMM22 :: Register(REG_ZMM | 22);  ZMM23 :: Register(REG_ZMM | 23)
ZMM24 :: Register(REG_ZMM | 24);  ZMM25 :: Register(REG_ZMM | 25)
ZMM26 :: Register(REG_ZMM | 26);  ZMM27 :: Register(REG_ZMM | 27)
ZMM28 :: Register(REG_ZMM | 28);  ZMM29 :: Register(REG_ZMM | 29)
ZMM30 :: Register(REG_ZMM | 30);  ZMM31 :: Register(REG_ZMM | 31)

// -----------------------------------------------------------------------------
// SECTION: 1.9 Opmask Registers (K0-K7)
// -----------------------------------------------------------------------------

// Opmask registers
K0 :: Register(REG_K | 0); K1 :: Register(REG_K | 1)
K2 :: Register(REG_K | 2); K3 :: Register(REG_K | 3)
K4 :: Register(REG_K | 4); K5 :: Register(REG_K | 5)
K6 :: Register(REG_K | 6); K7 :: Register(REG_K | 7)

// -----------------------------------------------------------------------------
// SECTION: 1.10 Segment Registers (ES-GS)
// -----------------------------------------------------------------------------

// Segment registers
ES :: Register(REG_SEG | 0); CS :: Register(REG_SEG | 1)
SS :: Register(REG_SEG | 2); DS :: Register(REG_SEG | 3)
FS :: Register(REG_SEG | 4); GS :: Register(REG_SEG | 5)

// -----------------------------------------------------------------------------
// SECTION: 1.11 Control and Debug Registers
// -----------------------------------------------------------------------------

// Control registers
CR0 :: Register(REG_CR | 0);  CR2 :: Register(REG_CR | 2)
CR3 :: Register(REG_CR | 3);  CR4 :: Register(REG_CR | 4)
CR8 :: Register(REG_CR | 8)

// Debug registers
DR0 :: Register(REG_DR | 0); DR1 :: Register(REG_DR | 1)
DR2 :: Register(REG_DR | 2); DR3 :: Register(REG_DR | 3)
DR6 :: Register(REG_DR | 6); DR7 :: Register(REG_DR | 7)

// -----------------------------------------------------------------------------
// SECTION: 1.12 Other Registers (BND, MM, ST)
// -----------------------------------------------------------------------------

// Bound registers (MPX)
BND0 :: Register(REG_BND | 0); BND1 :: Register(REG_BND | 1)
BND2 :: Register(REG_BND | 2); BND3 :: Register(REG_BND | 3)

// MMX registers
MM0 :: Register(REG_MM | 0); MM1 :: Register(REG_MM | 1)
MM2 :: Register(REG_MM | 2); MM3 :: Register(REG_MM | 3)
MM4 :: Register(REG_MM | 4); MM5 :: Register(REG_MM | 5)
MM6 :: Register(REG_MM | 6); MM7 :: Register(REG_MM | 7)

// x87 FPU registers
ST0 :: Register(REG_ST | 0); ST1 :: Register(REG_ST | 1)
ST2 :: Register(REG_ST | 2); ST3 :: Register(REG_ST | 3)
ST4 :: Register(REG_ST | 4); ST5 :: Register(REG_ST | 5)
ST6 :: Register(REG_ST | 6); ST7 :: Register(REG_ST | 7)

// Special: RIP for RIP-relative addressing
RIP :: Register(0xFFFE)

// -----------------------------------------------------------------------------
// SECTION: 1.13 Register Utility Functions
// -----------------------------------------------------------------------------

// Register utility functions - all branchless single-cycle operations
reg_hw :: #force_inline proc "contextless" (r: Register) -> u8 {
    return u8(r) & 0x1F
}

reg_class :: #force_inline proc "contextless" (r: Register) -> u16 {
    return u16(r) & 0xFF00
}

reg_needs_rex :: #force_inline proc "contextless" (r: Register) -> bool {
    return (u16(r) & 0x08) != 0
}

reg_needs_rex_ext :: #force_inline proc "contextless" (r: Register) -> bool {
    return (u16(r) & 0x08) != 0 && reg_class(r) < REG_K
}

reg_needs_evex :: #force_inline proc "contextless" (r: Register) -> bool {
    return (u16(r) & 0x10) != 0
}

reg_is_gpr :: #force_inline proc "contextless" (r: Register) -> bool {
    c := reg_class(r)
    return c >= REG_GPR64 && c <= REG_GPR8H
}

reg_is_vector :: #force_inline proc "contextless" (r: Register) -> bool {
    c := reg_class(r)
    return c >= REG_XMM && c <= REG_ZMM
}

reg_is_high_byte :: #force_inline proc "contextless" (r: Register) -> bool {
    return reg_class(r) == REG_GPR8H
}

// Size in bits for register
reg_size :: proc "contextless" (r: Register) -> u16 {
    switch reg_class(r) {
    case REG_GPR64: return 64
    case REG_GPR32: return 32
    case REG_GPR16: return 16
    case REG_GPR8, REG_GPR8H: return 8
    case REG_XMM: return 128
    case REG_YMM: return 256
    case REG_ZMM: return 512
    case REG_K: return 64
    case REG_MM: return 64
    case REG_ST: return 80
    case REG_SEG: return 16
    case REG_CR, REG_DR: return 64
    case REG_BND: return 128
    case: return 0
    }
}


// =============================================================================
// SECTION: 2. OPERANDS
// =============================================================================

// -----------------------------------------------------------------------------
// SECTION: 2.1 Operand Kind Enum
// -----------------------------------------------------------------------------

Operand_Kind :: enum u8 {
    None,
    Register,   // register operand
    Memory,     // memory operand
    Immediate,  // immediate value
    Relative,   // relative offset (for jumps/calls)
}

// -----------------------------------------------------------------------------
// SECTION: 2.2 Memory Operand (Mem) - Packed Representation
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
) -> Mem {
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

    return Mem(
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

memory_base_hw :: #force_inline proc "contextless" (m: Mem) -> u8 {
    return u8(u64(m) & 0x1F)
}

memory_base_ext :: #force_inline proc "contextless" (m: Mem) -> bool {
    return ((u64(m) >> 5) & 1) != 0
}

memory_index_hw :: #force_inline proc "contextless" (m: Mem) -> u8 {
    return u8((u64(m) >> 6) & 0x1F)
}

memory_index_ext :: #force_inline proc "contextless" (m: Mem) -> bool {
    return ((u64(m) >> 11) & 1) != 0
}

memory_scale :: #force_inline proc "contextless" (m: Mem) -> u8 {
    return 1 << u8((u64(m) >> 12) & 0x3)
}

memory_displacement :: #force_inline proc "contextless" (m: Mem) -> i32 {
    return transmute(i32)u32((u64(m) >> 14) & 0xFFFFFFFF)
}

memory_segment :: #force_inline proc "contextless" (m: Mem) -> u8 {
    return u8((u64(m) >> 46) & 0x7)
}

memory_is_rip_relative :: #force_inline proc "contextless" (m: Mem) -> bool {
    return memory_base_hw(m) == MEM_BASE_RIP
}

memory_has_base :: #force_inline proc "contextless" (m: Mem) -> bool {
    return memory_base_hw(m) != MEM_BASE_NONE
}

memory_has_index :: #force_inline proc "contextless" (m: Mem) -> bool {
    return memory_index_hw(m) != MEM_INDEX_NONE
}

// Reconstruct full base Register from packed mem
memory_base :: proc "contextless" (m: Mem) -> Register {
    hw := memory_base_hw(m)
    if hw == MEM_BASE_NONE { return NONE }
    if hw == MEM_BASE_RIP { return RIP }
    class := u16((u64(m) >> 50) & 0x1F) << 8
    return Register(class | u16(hw))
}

// Reconstruct full index Register from packed mem
memory_index :: proc "contextless" (m: Mem) -> Register {
    hw := memory_index_hw(m)
    if hw == MEM_INDEX_NONE { return NONE }
    class := u16((u64(m) >> 55) & 0x1F) << 8
    return Register(class | u16(hw))
}

// -----------------------------------------------------------------------------
// SECTION: 2.4 Memory Convenience Constructors
// -----------------------------------------------------------------------------

// Convenience constructors for common memory patterns
memory_base_only :: #force_inline proc "contextless" (base: Register) -> Mem {
    return memory_make(base, NONE, 1, 0, NONE)
}

memory_base_displacement :: #force_inline proc "contextless" (base: Register, displacement: i32) -> Mem {
    return memory_make(base, NONE, 1, displacement, NONE)
}

memory_base_index :: #force_inline proc "contextless" (base, index: Register, scale: u8) -> Mem {
    return memory_make(base, index, scale, 0, NONE)
}

memory_base_index_displacement :: #force_inline proc "contextless" (base, index: Register, scale: u8, displacement: i32) -> Mem {
    return memory_make(base, index, scale, displacement, NONE)
}

memory_rip_displacement :: #force_inline proc "contextless" (displacement: i32) -> Mem {
    return memory_make(RIP, NONE, 1, displacement, NONE)
}

// -----------------------------------------------------------------------------
// SECTION: 2.5 Operand STruct and Flags
// -----------------------------------------------------------------------------

// The unified Operand type
Operand :: struct #packed {
    using _: struct #raw_union {
        reg: Register,        // for Register kind
        mem: Mem,             // for Memory kind (packed)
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
    None  = 0,  // No broadcast (full vector load)
    B1to2 = 1,  // Broadcast 1 element to 2 (64-bit element to 128-bit vector)
    B1to4 = 2,  // Broadcast 1 element to 4 (32-bit to 128-bit, or 64-bit to 256-bit)
    B1to8 = 3,  // Broadcast 1 element to 8 (32-bit to 256-bit, or 64-bit to 512-bit)
    B1to16 = 4, // Broadcast 1 element to 16 (32-bit to 512-bit)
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
    return Operand{reg = r, kind = .Register, size = u8(reg_size(r) / 8)}
}

op_mem :: #force_inline proc "contextless" (m: Mem, size: u8) -> Operand {
    return Operand{mem = m, kind = .Memory, size = size}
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
    return Operand{immediate = i64(v), kind = .Immediate, size = 1}
}

op_imm16 :: #force_inline proc "contextless" (v: i16) -> Operand {
    return Operand{immediate = i64(v), kind = .Immediate, size = 2}
}

op_imm32 :: #force_inline proc "contextless" (v: i32) -> Operand {
    return Operand{immediate = i64(v), kind = .Immediate, size = 4}
}

op_imm64 :: #force_inline proc "contextless" (v: i64) -> Operand {
    return Operand{immediate = v, kind = .Immediate, size = 8}
}

op_rel8 :: #force_inline proc "contextless" (offset: i8) -> Operand {
    return Operand{relative = i64(offset), kind = .Relative, size = 1}
}

op_rel32 :: #force_inline proc "contextless" (offset: i32) -> Operand {
    return Operand{relative = i64(offset), kind = .Relative, size = 4}
}

// -----------------------------------------------------------------------------
// SECTION: 2.7 Typed Operand Constructors (compile-time type safety)
// -----------------------------------------------------------------------------
// These provide compile-time type safety: op_gpr64(.XMM0) is a compile error.
// The enum value IS the hardware number, so we just cast - no table lookup.

op_gpr64 :: #force_inline proc "contextless" (r: GPR64) -> Operand {
    return Operand{reg = Register(REG_GPR64 | u16(r)), kind = .Register, size = 8}
}

op_gpr32 :: #force_inline proc "contextless" (r: GPR32) -> Operand {
    return Operand{reg = Register(REG_GPR32 | u16(r)), kind = .Register, size = 4}
}

op_gpr16 :: #force_inline proc "contextless" (r: GPR16) -> Operand {
    return Operand{reg = Register(REG_GPR16 | u16(r)), kind = .Register, size = 2}
}

op_gpr8 :: #force_inline proc "contextless" (r: GPR8) -> Operand {
    return Operand{reg = Register(REG_GPR8 | u16(r)), kind = .Register, size = 1}
}

op_gpr8h :: #force_inline proc "contextless" (r: GPR8H) -> Operand {
    return Operand{reg = Register(REG_GPR8H | u16(r)), kind = .Register, size = 1}
}

op_xmm :: #force_inline proc "contextless" (r: XMM) -> Operand {
    return Operand{reg = Register(REG_XMM | u16(r)), kind = .Register, size = 16}
}

op_ymm :: #force_inline proc "contextless" (r: YMM) -> Operand {
    return Operand{reg = Register(REG_YMM | u16(r)), kind = .Register, size = 32}
}

op_zmm :: #force_inline proc "contextless" (r: ZMM) -> Operand {
    return Operand{reg = Register(REG_ZMM | u16(r)), kind = .Register, size = 64}
}

op_kreg :: #force_inline proc "contextless" (r: KREG) -> Operand {
    return Operand{reg = Register(REG_K | u16(r)), kind = .Register, size = 8}
}

op_sreg :: #force_inline proc "contextless" (r: SREG) -> Operand {
    return Operand{reg = Register(REG_SEG | u16(r)), kind = .Register, size = 2}
}

op_mm :: #force_inline proc "contextless" (r: MM) -> Operand {
    return Operand{reg = Register(REG_MM | u16(r)), kind = .Register, size = 8}
}

op_creg :: #force_inline proc "contextless" (r: CREG) -> Operand {
    return Operand{reg = Register(REG_CR | u16(r)), kind = .Register, size = 8}
}

op_dreg :: #force_inline proc "contextless" (r: DREG) -> Operand {
    return Operand{reg = Register(REG_DR | u16(r)), kind = .Register, size = 8}
}

op_st :: #force_inline proc "contextless" (r: ST) -> Operand {
    return Operand{reg = Register(REG_ST | u16(r)), kind = .Register, size = 10}
}

op_bnd :: #force_inline proc "contextless" (r: BND) -> Operand {
    return Operand{reg = Register(REG_BND | u16(r)), kind = .Register, size = 16}
}


// =============================================================================
// SECTION: 3. INSTRUCTION
// =============================================================================

// -----------------------------------------------------------------------------
// SECTION: 3.1 Instruction Flags and Rep Prefix
// -----------------------------------------------------------------------------

// Instruction flags for prefixes and modifiers
Instruction_Flags :: bit_field u8 {
    lock: bool | 1,
    rep: Rep | 2,
    segment: u8 | 3,     // 0=none, 1=ES, 2=CS, 3=SS, 4=DS, 5=FS, 6=GS
    addr32: bool | 1,    // address size override (32-bit in 64-bit mode)
    data16: bool | 1,    // operand size override (for 16-bit operands)
}

Rep :: enum u8 {
    None = 0,
    Rep = 1,      // REP/REPE/REPZ
    Repne = 2,    // REPNE/REPNZ
}

// -----------------------------------------------------------------------------
// SECTION: 3.2 Instruction STruct
// -----------------------------------------------------------------------------

Instruction :: struct #packed {
    ops: [4]Operand,     // 64 bytes
    mnemonic: Mnemonic,  // 2 bytes
    operand_count: u8,        // 1 byte
    flags: Instruction_Flags,   // 1 byte
    length: u8,          // 1 byte (filled by decoder, used for iteration)
    _pad: [3]u8,         // 3 bytes
}
#assert(size_of(Instruction) == 72)


// =============================================================================
// SECTION: 4. MNEMONICS
// =============================================================================

Mnemonic :: enum u16 {
    INVALID = 0,

    // -------------------------------------------------------------------------
    // SECTION: 4.1 Data Transfer Instructions
    // -------------------------------------------------------------------------
    MOV,
    MOVABS,
    MOVZX,
    MOVSX,
    MOVSXD,
    XCHG,
    PUSH,
    POP,
    LEA,

    // -------------------------------------------------------------------------
    // SECTION: 4.2 Arithmetic Instructions
    // -------------------------------------------------------------------------
    ADD,
    ADC,
    SUB,
    SBB,
    MUL,
    IMUL,
    DIV,
    IDIV,
    INC,
    DEC,
    NEG,
    CMP,

    // -------------------------------------------------------------------------
    // SECTION: 4.3 Logical Instructions
    // -------------------------------------------------------------------------
    AND,
    OR,
    XOR,
    NOT,
    TEST,

    // -------------------------------------------------------------------------
    // SECTION: 4.4 Shift and Rotate Instructions
    // -------------------------------------------------------------------------
    SHL,
    SHR,
    SAR,
    ROL,
    ROR,
    RCL,
    RCR,
    SHLD,
    SHRD,

    // -------------------------------------------------------------------------
    // SECTION: 4.5 Bit Operations
    // -------------------------------------------------------------------------
    BT,
    BTS,
    BTR,
    BTC,
    BSF,
    BSR,
    POPCNT,
    LZCNT,
    TZCNT,

    // -------------------------------------------------------------------------
    // SECTION: 4.6 Control Flow Instructions
    // -------------------------------------------------------------------------
    JMP,
    JA,
    JAE,
    JB,
    JBE,
    JC,
    JE,
    JZ,
    JG,
    JGE,
    JL,
    JLE,
    JNA,
    JNAE,
    JNB,
    JNBE,
    JNC,
    JNE,
    JNZ,
    JNG,
    JNGE,
    JNL,
    JNLE,
    JNO,
    JNP,
    JNS,
    JO,
    JP,
    JPE,
    JPO,
    JS,
    JCXZ,
    JECXZ,
    JRCXZ,
    LOOP,
    LOOPE,
    LOOPNE,
    CALL,
    RET,
    IRET,
    IRETD,
    IRETQ,
    INT,
    INT3,
    INTO,
    SYSCALL,
    SYSRET,
    SYSENTER,
    SYSEXIT,

    // -------------------------------------------------------------------------
    // SECTION: 4.7 Conditional Set Instructions (SETcc)
    // -------------------------------------------------------------------------
    SETA,
    SETAE,
    SETB,
    SETBE,
    SETC,
    SETE,
    SETG,
    SETGE,
    SETL,
    SETLE,
    SETNA,
    SETNAE,
    SETNB,
    SETNBE,
    SETNC,
    SETNE,
    SETNG,
    SETNGE,
    SETNL,
    SETNLE,
    SETNO,
    SETNP,
    SETNS,
    SETNZ,
    SETO,
    SETP,
    SETPE,
    SETPO,
    SETS,
    SETZ,

    // -------------------------------------------------------------------------
    // SECTION: 4.8 Conditional Move Instructions (CMOVcc)
    // -------------------------------------------------------------------------
    CMOVA,
    CMOVAE,
    CMOVB,
    CMOVBE,
    CMOVC,
    CMOVE,
    CMOVG,
    CMOVGE,
    CMOVL,
    CMOVLE,
    CMOVNA,
    CMOVNAE,
    CMOVNB,
    CMOVNBE,
    CMOVNC,
    CMOVNE,
    CMOVNG,
    CMOVNGE,
    CMOVNL,
    CMOVNLE,
    CMOVNO,
    CMOVNP,
    CMOVNS,
    CMOVNZ,
    CMOVO,
    CMOVP,
    CMOVPE,
    CMOVPO,
    CMOVS,
    CMOVZ,

    // -------------------------------------------------------------------------
    // SECTION: 4.9 STring Operations
    // -------------------------------------------------------------------------
    MOVS,
    MOVSB,
    MOVSW,
    MOVSD,
    MOVSQ,
    CMPS,
    CMPSB,
    CMPSW,
    CMPSD,
    CMPSQ,
    SCAS,
    SCASB,
    SCASW,
    SCASD,
    SCASQ,
    LODS,
    LODSB,
    LODSW,
    LODSD,
    LODSQ,
    STOS,
    STOSB,
    STOSW,
    STOSD,
    STOSQ,

    // -------------------------------------------------------------------------
    // SECTION: 4.10 Flag Operations
    // -------------------------------------------------------------------------
    CLC,
    STC,
    CMC,
    CLD,
    STD,
    CLI,
    STI,
    LAHF,
    SAHF,
    PUSHF,
    PUSHFD,
    PUSHFQ,
    POPF,
    POPFD,
    POPFQ,

    // -------------------------------------------------------------------------
    // SECTION: 4.11 Miscellaneous Instructions
    // -------------------------------------------------------------------------
    NOP,
    HLT,
    WAIT,
    LOCK,
    UD0,
    UD1,
    UD2,
    CPUID,
    RDTSC,
    RDTSCP,
    RDPMC,
    XGETBV,
    XSETBV,

    // -------------------------------------------------------------------------
    // SECTION: 4.12 Conversion Instructions
    // -------------------------------------------------------------------------
    CBW,
    CWDE,
    CDQE,
    CWD,
    CDQ,
    CQO,

    // -------------------------------------------------------------------------
    // SECTION: 4.13 BMI1/BMI2 Instructions
    // -------------------------------------------------------------------------
    ANDN,
    BEXTR,
    BLSI,
    BLSMSK,
    BLSR,
    BZHI,
    PDEP,
    PEXT,
    RORX,
    SARX,
    SHLX,
    SHRX,
    MULX,

    // -------------------------------------------------------------------------
    // SECTION: 4.14 ADX Instructions
    // -------------------------------------------------------------------------
    ADCX,
    ADOX,

    // -------------------------------------------------------------------------
    // SECTION: 4.15 SSE Instructions
    // -------------------------------------------------------------------------
    MOVAPS,
    MOVUPS,
    MOVAPD,
    MOVUPD,
    MOVSS,
    MOVSD_SSE,  // distinguish from string MOVSD
    MOVDQA,
    MOVDQU,
    MOVQ,
    MOVD,
    MOVLPS,
    MOVHPS,
    MOVLPD,
    MOVHPD,
    MOVLHPS,
    MOVHLPS,
    MOVMSKPS,
    MOVMSKPD,
    MOVNTPS,
    MOVNTPD,
    MOVNTDQ,
    MOVNTDQA,
    ADDPS,
    ADDPD,
    ADDSS,
    ADDSD,
    SUBPS,
    SUBPD,
    SUBSS,
    SUBSD,
    MULPS,
    MULPD,
    MULSS,
    MULSD,
    DIVPS,
    DIVPD,
    DIVSS,
    DIVSD,
    SQRTPS,
    SQRTPD,
    SQRTSS,
    SQRTSD,
    RCPPS,
    RCPSS,
    RSQRTPS,
    RSQRTSS,
    MAXPS,
    MAXPD,
    MAXSS,
    MAXSD,
    MINPS,
    MINPD,
    MINSS,
    MINSD,
    ANDPS,
    ANDPD,
    ANDNPS,
    ANDNPD,
    ORPS,
    ORPD,
    XORPS,
    XORPD,
    CMPPS,
    CMPPD,
    CMPSS,
    CMPSD_SSE,
    COMISS,
    COMISD,
    UCOMISS,
    UCOMISD,
    SHUFPS,
    SHUFPD,
    UNPCKLPS,
    UNPCKHPS,
    UNPCKLPD,
    UNPCKHPD,
    CVTPS2PD,
    CVTPD2PS,
    CVTSS2SD,
    CVTSD2SS,
    CVTPS2DQ,
    CVTPD2DQ,
    CVTDQ2PS,
    CVTDQ2PD,
    CVTSS2SI,
    CVTSD2SI,
    CVTSI2SS,
    CVTSI2SD,
    CVTTPS2DQ,
    CVTTPD2DQ,
    CVTTSS2SI,
    CVTTSD2SI,

    // -------------------------------------------------------------------------
    // SECTION: 4.16 SSE2 Integer Instructions
    // -------------------------------------------------------------------------
    PADDB,
    PADDW,
    PADDD,
    PADDQ,
    PSUBB,
    PSUBW,
    PSUBD,
    PSUBQ,
    PADDSB,
    PADDSW,
    PADDUSB,
    PADDUSW,
    PSUBSB,
    PSUBSW,
    PSUBUSB,
    PSUBUSW,
    PMULLW,
    PMULHW,
    PMULHUW,
    PMULUDQ,
    PMADDWD,
    PAND,
    PANDN,
    POR,
    PXOR,
    PSLLW,
    PSLLD,
    PSLLQ,
    PSRLW,
    PSRLD,
    PSRLQ,
    PSRAW,
    PSRAD,
    PCMPEQB,
    PCMPEQW,
    PCMPEQD,
    PCMPGTB,
    PCMPGTW,
    PCMPGTD,
    PACKSSWB,
    PACKSSDW,
    PACKUSWB,
    PUNPCKLBW,
    PUNPCKLWD,
    PUNPCKLDQ,
    PUNPCKLQDQ,
    PUNPCKHBW,
    PUNPCKHWD,
    PUNPCKHDQ,
    PUNPCKHQDQ,
    PSHUFD,
    PSHUFHW,
    PSHUFLW,
    PSHUFW,
    PEXTRW,
    PINSRW,
    PMOVMSKB,
    PAVGB,
    PAVGW,
    PMAXUB,
    PMAXSW,
    PMINUB,
    PMINSW,
    PSADBW,
    MASKMOVDQU,
    LFENCE,
    SFENCE,
    MFENCE,
    PAUSE,
    CLFLUSH,

    // -------------------------------------------------------------------------
    // SECTION: 4.17 SSE3/SSSE3 Instructions
    // -------------------------------------------------------------------------
    ADDSUBPS,
    ADDSUBPD,
    HADDPS,
    HADDPD,
    HSUBPS,
    HSUBPD,
    MOVDDUP,
    MOVSLDUP,
    MOVSHDUP,
    LDDQU,
    PSHUFB,
    PHADDW,
    PHADDD,
    PHADDSW,
    PHSUBW,
    PHSUBD,
    PHSUBSW,
    PMADDUBSW,
    PMULHRSW,
    PSIGNB,
    PSIGNW,
    PSIGND,
    PABSB,
    PABSW,
    PABSD,
    PALIGNR,

    // -------------------------------------------------------------------------
    // SECTION: 4.18 SSE4.1/SSE4.2 Instructions
    // -------------------------------------------------------------------------
    BLENDPS,
    BLENDPD,
    BLENDVPS,
    BLENDVPD,
    PBLENDW,
    PBLENDVB,
    DPPS,
    DPPD,
    EXTRACTPS,
    INSERTPS,
    MPSADBW,
    PACKUSDW,
    PEXTRB,
    PEXTRD,
    PEXTRQ,
    PHMINPOSUW,
    PINSRB,
    PINSRD,
    PINSRQ,
    PMAXSB,
    PMAXSD,
    PMAXUW,
    PMAXUD,
    PMINSB,
    PMINSD,
    PMINUW,
    PMINUD,
    PMOVSXBW,
    PMOVSXBD,
    PMOVSXBQ,
    PMOVSXWD,
    PMOVSXWQ,
    PMOVSXDQ,
    PMOVZXBW,
    PMOVZXBD,
    PMOVZXBQ,
    PMOVZXWD,
    PMOVZXWQ,
    PMOVZXDQ,
    PMULDQ,
    PMULLD,
    PTEST,
    ROUNDPS,
    ROUNDPD,
    ROUNDSS,
    ROUNDSD,
    PCMPEQQ,
    CRC32,
    PCMPESTRI,
    PCMPESTRM,
    PCMPISTRI,
    PCMPISTRM,
    PCMPGTQ,

    // -------------------------------------------------------------------------
    // SECTION: 4.19 AES-NI and SHA Instructions
    // -------------------------------------------------------------------------
    PCLMULQDQ,
    AESDEC,
    AESDECLAST,
    AESENC,
    AESENCLAST,
    AESIMC,
    AESKEYGENASSIST,
    SHA1MSG1,
    SHA1MSG2,
    SHA1NEXTE,
    SHA1RNDS4,
    SHA256MSG1,
    SHA256MSG2,
    SHA256RNDS2,

    // -------------------------------------------------------------------------
    // SECTION: 4.20 AVX Instructions
    // -------------------------------------------------------------------------
    VADDPS,
    VADDPD,
    VADDSS,
    VADDSD,
    VSUBPS,
    VSUBPD,
    VSUBSS,
    VSUBSD,
    VMULPS,
    VMULPD,
    VMULSS,
    VMULSD,
    VDIVPS,
    VDIVPD,
    VDIVSS,
    VDIVSD,
    VSQRTPS,
    VSQRTPD,
    VSQRTSS,
    VSQRTSD,
    VRCPPS,
    VRCPSS,
    VRSQRTPS,
    VRSQRTSS,
    VMAXPS,
    VMAXPD,
    VMAXSS,
    VMAXSD,
    VMINPS,
    VMINPD,
    VMINSS,
    VMINSD,
    VANDPS,
    VANDPD,
    VANDNPS,
    VANDNPD,
    VORPS,
    VORPD,
    VXORPS,
    VXORPD,
    VCMPPS,
    VCMPPD,
    VCMPSS,
    VCMPSD,
    VCOMISS,
    VCOMISD,
    VUCOMISS,
    VUCOMISD,
    VSHUFPS,
    VSHUFPD,
    VUNPCKLPS,
    VUNPCKHPS,
    VUNPCKLPD,
    VUNPCKHPD,
    VBLENDPS,
    VBLENDPD,
    VBLENDVPS,
    VBLENDVPD,
    VDPPS,
    VDPPD,
    VROUNDPS,
    VROUNDPD,
    VROUNDSS,
    VROUNDSD,
    VEXTRACTPS,
    VINSERTPS,
    VMOVAPS,
    VMOVUPS,
    VMOVAPD,
    VMOVUPD,
    VMOVSS,
    VMOVSD,
    VMOVDQA,
    VMOVDQU,
    VMOVQ,
    VMOVD,
    VMOVLPS,
    VMOVHPS,
    VMOVLPD,
    VMOVHPD,
    VMOVLHPS,
    VMOVHLPS,
    VMOVMSKPS,
    VMOVMSKPD,
    VMOVNTPS,
    VMOVNTPD,
    VMOVNTDQ,
    VMOVNTDQA,
    VCVTPS2PD,
    VCVTPD2PS,
    VCVTSS2SD,
    VCVTSD2SS,
    VCVTPS2DQ,
    VCVTPD2DQ,
    VCVTDQ2PS,
    VCVTDQ2PD,
    VCVTSS2SI,
    VCVTSD2SI,
    VCVTSI2SS,
    VCVTSI2SD,
    VCVTTPS2DQ,
    VCVTTPD2DQ,
    VCVTTSS2SI,
    VCVTTSD2SI,
    VPADDB,
    VPADDW,
    VPADDD,
    VPADDQ,
    VPSUBB,
    VPSUBW,
    VPSUBD,
    VPSUBQ,
    VPMULLW,
    VPMULHW,
    VPMULHUW,
    VPMULUDQ,
    VPMADDWD,
    VPAND,
    VPANDN,
    VPOR,
    VPXOR,
    VPSLLW,
    VPSLLD,
    VPSLLQ,
    VPSRLW,
    VPSRLD,
    VPSRLQ,
    VPSRAW,
    VPSRAD,
    VPCMPEQB,
    VPCMPEQW,
    VPCMPEQD,
    VPCMPEQQ,
    VPCMPGTB,
    VPCMPGTW,
    VPCMPGTD,
    VPCMPGTQ,
    VPACKSSWB,
    VPACKSSDW,
    VPACKUSWB,
    VPACKUSDW,
    VPUNPCKLBW,
    VPUNPCKLWD,
    VPUNPCKLDQ,
    VPUNPCKLQDQ,
    VPUNPCKHBW,
    VPUNPCKHWD,
    VPUNPCKHDQ,
    VPUNPCKHQDQ,
    VPSHUFD,
    VPSHUFHW,
    VPSHUFLW,
    VPEXTRB,
    VPEXTRW,
    VPEXTRD,
    VPEXTRQ,
    VPINSRB,
    VPINSRW,
    VPINSRD,
    VPINSRQ,
    VPMOVMSKB,
    VPTEST,
    VPSHUFB,
    VPHADDW,
    VPHADDD,
    VPHADDSW,
    VPHSUBW,
    VPHSUBD,
    VPHSUBSW,
    VPMADDUBSW,
    VPMULHRSW,
    VPSIGNB,
    VPSIGNW,
    VPSIGND,
    VPABSB,
    VPABSW,
    VPABSD,
    VPALIGNR,
    VPBLENDW,
    VPBLENDVB,
    VMPSADBW,
    VPHMINPOSUW,
    VPMAXSB,
    VPMAXSD,
    VPMAXUW,
    VPMAXUD,
    VPMINSB,
    VPMINSD,
    VPMINUW,
    VPMINUD,
    VPMOVSXBW,
    VPMOVSXBD,
    VPMOVSXBQ,
    VPMOVSXWD,
    VPMOVSXWQ,
    VPMOVSXDQ,
    VPMOVZXBW,
    VPMOVZXBD,
    VPMOVZXBQ,
    VPMOVZXWD,
    VPMOVZXWQ,
    VPMOVZXDQ,
    VPMULDQ,
    VPMULLD,
    VMASKMOVDQU,
    VPCLMULQDQ,
    VAESDEC,
    VAESDECLAST,
    VAESENC,
    VAESENCLAST,
    VAESIMC,
    VAESKEYGENASSIST,
    VBROADCASTSS,
    VBROADCASTSD,
    VBROADCASTF128,
    VEXTRACTF128,
    VINSERTF128,
    VPERM2F128,
    VMASKMOVPS,
    VMASKMOVPD,
    VTESTPS,
    VTESTPD,
    VZEROALL,
    VZEROUPPER,

    // -------------------------------------------------------------------------
    // SECTION: 4.21 AVX2 Instructions
    // -------------------------------------------------------------------------
    VBROADCASTI128,
    VEXTRACTI128,
    VINSERTI128,
    VPERM2I128,
    VPERMD,
    VPERMPS,
    VPERMQ,
    VPERMPD,
    VPBLENDD,
    VPSLLVD,
    VPSLLVQ,
    VPSRLVD,
    VPSRLVQ,
    VPSRAVD,
    VPMASKMOVD,
    VPMASKMOVQ,
    VGATHERDPS,
    VGATHERDPD,
    VGATHERQPS,
    VGATHERQPD,
    VPGATHERDD,
    VPGATHERDQ,
    VPGATHERQD,
    VPGATHERQQ,

    // -------------------------------------------------------------------------
    // SECTION: 4.22 FMA Instructions
    // -------------------------------------------------------------------------
    VFMADD132PS,
    VFMADD213PS,
    VFMADD231PS,
    VFMADD132PD,
    VFMADD213PD,
    VFMADD231PD,
    VFMADD132SS,
    VFMADD213SS,
    VFMADD231SS,
    VFMADD132SD,
    VFMADD213SD,
    VFMADD231SD,
    VFMSUB132PS,
    VFMSUB213PS,
    VFMSUB231PS,
    VFMSUB132PD,
    VFMSUB213PD,
    VFMSUB231PD,
    VFMSUB132SS,
    VFMSUB213SS,
    VFMSUB231SS,
    VFMSUB132SD,
    VFMSUB213SD,
    VFMSUB231SD,
    VFNMADD132PS,
    VFNMADD213PS,
    VFNMADD231PS,
    VFNMADD132PD,
    VFNMADD213PD,
    VFNMADD231PD,
    VFNMADD132SS,
    VFNMADD213SS,
    VFNMADD231SS,
    VFNMADD132SD,
    VFNMADD213SD,
    VFNMADD231SD,
    VFNMSUB132PS,
    VFNMSUB213PS,
    VFNMSUB231PS,
    VFNMSUB132PD,
    VFNMSUB213PD,
    VFNMSUB231PD,
    VFNMSUB132SS,
    VFNMSUB213SS,
    VFNMSUB231SS,
    VFNMSUB132SD,
    VFNMSUB213SD,
    VFNMSUB231SD,
    VFMADDSUB132PS,
    VFMADDSUB213PS,
    VFMADDSUB231PS,
    VFMADDSUB132PD,
    VFMADDSUB213PD,
    VFMADDSUB231PD,
    VFMSUBADD132PS,
    VFMSUBADD213PS,
    VFMSUBADD231PS,
    VFMSUBADD132PD,
    VFMSUBADD213PD,
    VFMSUBADD231PD,
    VCVTPH2PS,
    VCVTPS2PH,

    // -------------------------------------------------------------------------
    // SECTION: 4.23 AVX-512 Instructions
    // -------------------------------------------------------------------------
    VMOVDQA32,
    VMOVDQA64,
    VMOVDQU8,
    VMOVDQU16,
    VMOVDQU32,
    VMOVDQU64,
    VPBLENDMB,
    VPBLENDMW,
    VPBLENDMD,
    VPBLENDMQ,
    VBLENDMPS,
    VBLENDMPD,
    VPCMPB,
    VPCMPUB,
    VPCMPW,
    VPCMPUW,
    VPCMPD,
    VPCMPUD,
    VPCMPQ,
    VPCMPUQ,
    VPTESTMB,
    VPTESTMW,
    VPTESTMD,
    VPTESTMQ,
    VPTESTNMB,
    VPTESTNMW,
    VPTESTNMD,
    VPTESTNMQ,
    VPCOMPRESSD,
    VPCOMPRESSQ,
    VCOMPRESSPS,
    VCOMPRESSPD,
    VPEXPANDD,
    VPEXPANDQ,
    VEXPANDPS,
    VEXPANDPD,
    VPCONFLICTD,
    VPCONFLICTQ,
    VPLZCNTD,
    VPLZCNTQ,
    VPERMI2B,
    VPERMI2W,
    VPERMI2D,
    VPERMI2Q,
    VPERMI2PS,
    VPERMI2PD,
    VPERMT2B,
    VPERMT2W,
    VPERMT2D,
    VPERMT2Q,
    VPERMT2PS,
    VPERMT2PD,
    VPERMB,
    VPERMW,
    VPMOVB2M,
    VPMOVW2M,
    VPMOVD2M,
    VPMOVQ2M,
    VPMOVM2B,
    VPMOVM2W,
    VPMOVM2D,
    VPMOVM2Q,
    VPMOVQB,
    VPMOVSQB,
    VPMOVUSQB,
    VPMOVQW,
    VPMOVSQW,
    VPMOVUSQW,
    VPMOVQD,
    VPMOVSQD,
    VPMOVUSQD,
    VPMOVDB,
    VPMOVSDB,
    VPMOVUSDB,
    VPMOVDW,
    VPMOVSDW,
    VPMOVUSDW,
    VPMOVWB,
    VPMOVSWB,
    VPMOVUSWB,
    VPROLD,
    VPROLQ,
    VPROLVD,
    VPROLVQ,
    VPRORD,
    VPRORQ,
    VPRORVD,
    VPRORVQ,
    VPSCATTERDD,
    VPSCATTERDQ,
    VPSCATTERQD,
    VPSCATTERQQ,
    VSCATTERDPS,
    VSCATTERDPD,
    VSCATTERQPS,
    VSCATTERQPD,
    VPSRAVQ,
    VPSRAVW,
    VPSLLVW,
    VPSRLVW,
    VRANGEPS,
    VRANGEPD,
    VRANGESS,
    VRANGESD,
    VREDUCEPS,
    VREDUCEPD,
    VREDUCESS,
    VREDUCESD,
    VRNDSCALEPS,
    VRNDSCALEPD,
    VRNDSCALESS,
    VRNDSCALESD,
    VRSQRT14PS,
    VRSQRT14PD,
    VRSQRT14SS,
    VRSQRT14SD,
    VRCP14PS,
    VRCP14PD,
    VRCP14SS,
    VRCP14SD,
    VSCALEFPS,
    VSCALEFPD,
    VSCALEFSS,
    VSCALEFSD,
    VGETEXPPS,
    VGETEXPPD,
    VGETEXPSS,
    VGETEXPSD,
    VGETMANTPS,
    VGETMANTPD,
    VGETMANTSS,
    VGETMANTSD,
    VFIXUPIMMPS,
    VFIXUPIMMPD,
    VFIXUPIMMSS,
    VFIXUPIMMSD,
    VFPCLASSPS,
    VFPCLASSPD,
    VFPCLASSSS,
    VFPCLASSSD,
    VALIGNQ,
    VALIGND,
    VDBPSADBW,
    VPTERNLOGD,
    VPTERNLOGQ,
    VPMULTISHIFTQB,
    KADDW,
    KADDB,
    KADDQ,
    KADDD,
    KANDW,
    KANDB,
    KANDQ,
    KANDD,
    KANDNW,
    KANDNB,
    KANDNQ,
    KANDND,
    KMOVW,
    KMOVB,
    KMOVQ,
    KMOVD,
    KNOTW,
    KNOTB,
    KNOTQ,
    KNOTD,
    KORW,
    KORB,
    KORQ,
    KORD,
    KORTESTW,
    KORTESTB,
    KORTESTQ,
    KORTESTD,
    KSHIFTLW,
    KSHIFTLB,
    KSHIFTLQ,
    KSHIFTLD,
    KSHIFTRW,
    KSHIFTRB,
    KSHIFTRQ,
    KSHIFTRD,
    KTESTW,
    KTESTB,
    KTESTQ,
    KTESTD,
    KUNPCKBW,
    KUNPCKWD,
    KUNPCKDQ,
    KXNORW,
    KXNORB,
    KXNORQ,
    KXNORD,
    KXORW,
    KXORB,
    KXORQ,
    KXORD,

    // -------------------------------------------------------------------------
    // SECTION: 4.24 x87 FPU Instructions
    // -------------------------------------------------------------------------
    FADD,
    FADDP,
    FIADD,
    FSUB,
    FSUBP,
    FISUB,
    FSUBR,
    FSUBRP,
    FISUBR,
    FMUL,
    FMULP,
    FIMUL,
    FDIV,
    FDIVP,
    FIDIV,
    FDIVR,
    FDIVRP,
    FIDIVR,
    FSQRT,
    FABS,
    FCHS,
    FPREM,
    FPREM1,
    FRNDINT,
    FSCALE,
    FXTRACT,
    FXAM,
    FLD,
    FILD,
    FBLD,
    FST,
    FSTP,
    FIST,
    FISTP,
    FISTTP,
    FBSTP,
    FXCH,
    FCMOVB,
    FCMOVE,
    FCMOVBE,
    FCMOVU,
    FCMOVNB,
    FCMOVNE,
    FCMOVNBE,
    FCMOVNU,
    FCOM,
    FCOMP,
    FCOMPP,
    FICOM,
    FICOMP,
    FCOMI,
    FCOMIP,
    FUCOMI,
    FUCOMIP,
    FUCOM,
    FUCOMP,
    FUCOMPP,
    FTST,
    FLDZ,
    FLD1,
    FLDPI,
    FLDL2T,
    FLDL2E,
    FLDLG2,
    FLDLN2,
    FSIN,
    FCOS,
    FSINCOS,
    FPTAN,
    FPATAN,
    F2XM1,
    FYL2X,
    FYL2XP1,
    FINIT,
    FNINIT,
    FINCSTP,
    FDECSTP,
    FFREE,
    FFREEP,
    FNOP,
    FWAIT,
    FCLEX,
    FNCLEX,
    FSTCW,
    FNSTCW,
    FLDCW,
    FSTENV,
    FNSTENV,
    FLDENV,
    FSAVE,
    FNSAVE,
    FRSTOR,
    FSTSW,
    FNSTSW,
    FXSAVE,
    FXSAVE64,
    FXRSTOR,
    FXRSTOR64,

    // -------------------------------------------------------------------------
    // SECTION: 4.25 System Instructions
    // -------------------------------------------------------------------------
    LGDT,
    SGDT,
    LIDT,
    SIDT,
    LLDT,
    SLDT,
    LTR,
    STR,
    LMSW,
    SMSW,
    CLTS,
    ARPL,
    LAR,
    LSL,
    VERR,
    VERW,
    INVD,
    WBINVD,
    INVLPG,
    INVPCID,
    RSM,
    RDMSR,
    WRMSR,

    // -------------------------------------------------------------------------
    // SECTION: 4.26 VMX Instructions
    // -------------------------------------------------------------------------
    VMCALL,
    VMLAUNCH,
    VMRESUME,
    VMXOFF,
    VMXON,
    VMCLEAR,
    VMPTRLD,
    VMPTRST,
    VMREAD,
    VMWRITE,
    VMFUNC,
    INVEPT,
    INVVPID,

    // -------------------------------------------------------------------------
    // SECTION: 4.27 Miscellaneous Extensions
    // -------------------------------------------------------------------------
    ENCLS,
    ENCLU,
    ENCLV,
    RDPKRU,
    WRPKRU,
    INCSSPD,
    INCSSPQ,
    RDSSPD,
    RDSSPQ,
    SAVEPREVSSP,
    RSTORSSP,
    WRSSD,
    WRSSQ,
    WRUSSD,
    WRUSSQ,
    SETSSBSY,
    CLRSSBSY,
    ENDBR64,
    ENDBR32,
    XSAVE,
    XSAVE64,
    XRSTOR,
    XRSTOR64,
    XSAVEOPT,
    XSAVEOPT64,
    XSAVEC,
    XSAVEC64,
    XSAVES,
    XSAVES64,
    XRSTORS,
    XRSTORS64,
    PREFETCHT0,
    PREFETCHT1,
    PREFETCHT2,
    PREFETCHNTA,
    PREFETCHW,
    CLFLUSHOPT,
    CLWB,
    CLDEMOTE,
    BSWAP,
    CMPXCHG,
    CMPXCHG8B,
    CMPXCHG16B,
    XADD,
    BOUND,
    ENTER,
    LEAVE,
    XLAT,
    XLATB,
    MOVBE,
    RDRAND,
    RDSEED,

    // Sentinel
    _COUNT,
}


// =============================================================================
// SECTION: 5. LABELS AND REFERENCES
// =============================================================================

// -----------------------------------------------------------------------------
// SECTION: 5.1 Label Type
// -----------------------------------------------------------------------------

Label :: distinct u32

// -----------------------------------------------------------------------------
// SECTION: 5.2 Reference Kind and STruct
// -----------------------------------------------------------------------------

Reference_Kind :: enum u8 {
    Rel8,      // 8-bit PC-relative (short jumps)
    Rel32,     // 32-bit PC-relative (near jumps, RIP-relative)
    Abs64,     // 64-bit absolute (movabs)
}

Reference :: struct #packed {
    offset: u32,            // byte offset in output where the fixup is needed
    ref_offset: u8,         // offset within the instruction to the value to patch
    size: u8,               // size of value to patch (1, 4, or 8)
    kind: Reference_Kind,
    _pad: u8,
    target: Label,          // target label
}

// -----------------------------------------------------------------------------
// SECTION: 5.3 Label STate Management
// -----------------------------------------------------------------------------

Label_STate :: struct {
    labels: map[Label]u32,           // label -> offset (only defined labels)
    references: [dynamic]Reference,   // unresolved references
    next_label: Label,
}

label_state_init :: proc(allocator := context.allocator) -> Label_STate {
    return Label_STate{
        labels = make(map[Label]u32, 64, allocator),
        references = make([dynamic]Reference, 0, 64, allocator),
        next_label = Label(1),
    }
}

label_state_destroy :: proc(state: ^Label_STate) {
    delete(state.labels)
    delete(state.references)
}

label_create :: proc(state: ^Label_STate) -> Label {
    l := state.next_label
    state.next_label = Label(u32(state.next_label) + 1)
    return l
}

label_define :: proc(state: ^Label_STate, label: Label, offset: u32) {
    state.labels[label] = offset
}

label_reference :: proc(state: ^Label_STate, reference: Reference) {
    append(&state.references, reference)
}

// -----------------------------------------------------------------------------
// SECTION: 5.4 Label Resolution
// -----------------------------------------------------------------------------

// Resolve all references. Returns false if any label is undefined.
labels_resolve :: proc(state: ^Label_STate, code: []u8) -> bool {
    for reference in state.references {
        target_offset, ok := state.labels[reference.target]
        if !ok {
            return false  // undefined label
        }

        patch_offset := reference.offset + u32(reference.ref_offset)

        switch reference.kind {
        case .Rel8:
            // relative offset from end of instruction
            relative := i32(target_offset) - i32(reference.offset) - i32(reference.size)
            if relative < -128 || relative > 127 {
                return false  // out of range for rel8
            }
            code[patch_offset] = u8(i8(relative))

        case .Rel32:
            relative := i32(target_offset) - i32(reference.offset) - i32(reference.size)
            (cast(^i32)&code[patch_offset])^ = relative

        case .Abs64:
            (cast(^u64)&code[patch_offset])^ = u64(target_offset)
        }
    }
    return true
}


// =============================================================================
// SECTION: 6. ENCODING TABLES
// =============================================================================

// -----------------------------------------------------------------------------
// SECTION: 6.1 Operand Type Descriptors (Op enum)
// -----------------------------------------------------------------------------

// Operand type descriptors for instruction definitions
Op :: enum u8 {
    None = 0,

    // GPR by size
    R8,             // 8-bit register
    R16,            // 16-bit register
    R32,            // 32-bit register
    R64,            // 64-bit register

    // GPR or memory
    RM8,            // r/m8
    RM16,           // r/m16
    RM32,           // r/m32
    RM64,           // r/m64

    // Memory only (for LEA, etc.)
    M,              // any memory
    M8,             // memory 8-bit
    M16,            // memory 16-bit
    M32,            // memory 32-bit
    M64,            // memory 64-bit
    M80,            // memory 80-bit (x87)
    M128,           // memory 128-bit
    M256,           // memory 256-bit
    M512,           // memory 512-bit

    // Immediates
    Imm8,           // 8-bit immediate
    Imm16,          // 16-bit immediate
    Imm32,          // 32-bit immediate
    Imm64,          // 64-bit immediate (only for MOV r64, imm64)

    // Sign-extended immediates
    Imm8sx,         // 8-bit sign-extended to operand size

    // Relative offsets
    Rel8,           // 8-bit relative
    Rel32,          // 32-bit relative

    // Fixed registers (implicit)
    AL_Impl,        // implicit AL
    AX_Impl,        // implicit AX
    EAX_Impl,       // implicit EAX
    RAX_Impl,       // implicit RAX
    CL_Impl,        // implicit CL (for shifts)
    DX_Impl,        // implicit DX (for IN/OUT)
    One_Impl,       // implicit 1 (for shifts)

    // Segment registers
    SREG,           // segment register

    // Control/debug registers
    CR,             // control register
    DR,             // debug register

    // Vector registers
    XMM,            // XMM register
    YMM,            // YMM register
    ZMM,            // ZMM register

    // Vector register or memory
    XMM_M32,        // xmm or m32
    XMM_M64,        // xmm or m64
    XMM_M128,       // xmm or m128
    YMM_M256,       // ymm or m256
    ZMM_M512,       // zmm or m512

    // MMX
    MM,             // MMX register
    MM_M64,         // MMX or m64

    // x87 FPU
    ST0_Impl,       // implicit ST(0)
    STi,            // ST(i) register

    // Implicit XMM0 (for BLENDV, SHA256RNDS2)
    XMM0_Impl,      // implicit XMM0

    // Opmask
    K,              // opmask register
    K_M8,           // opmask or m8
    K_M16,          // opmask or m16
    K_M32,          // opmask or m32
    K_M64,          // opmask or m64

    // Special
    Moffs8,         // memory offset 8-bit (MOV AL, moffs)
    Moffs16,        // memory offset 16-bit
    Moffs32,        // memory offset 32-bit
    Moffs64,        // memory offset 64-bit

    // Far pointers
    Ptr16_16,       // 16:16 far pointer
    Ptr16_32,       // 16:32 far pointer
    Ptr16_64,       // 16:64 far pointer
    M16_16,         // memory 16:16
    M16_32,         // memory 16:32
    M16_64,         // memory 16:64
}

// -----------------------------------------------------------------------------
// SECTION: 6.2 Operand Encoding (Op_En enum)
// -----------------------------------------------------------------------------

Op_En :: enum u8 {
    None = 0,

    // ModR/M based
    MR,             // operand in ModR/M r/m field (register or memory)
    Reg,            // operand in ModR/M reg field

    // VEX/EVEX specific
    Vvvv,           // operand in VEX.vvvv

    // Opcode-embedded
    Op_R,           // register encoded in low 3 bits of opcode (+rb, +rw, +rd, +ro)

    // Immediate
    Ib,             // immediate byte following instruction
    Iw,             // immediate word following instruction
    Id,             // immediate dword following instruction
    Iq,             // immediate qword following instruction

    // Implicit
    Impl,           // implicit operand (not encoded)

    // Special
    IS4,            // high 4 bits of 8-bit immediate (for some AVX)

    // EVEX
    AAA,            // opmask in EVEX.aaa
}

// -----------------------------------------------------------------------------
// SECTION: 6.3 Opcode Escape Sequences
// -----------------------------------------------------------------------------

Esc :: enum u8 {
    None = 0,       // single-byte opcode
    _0F,            // 0F xx
    _0F38,          // 0F 38 xx
    _0F3A,          // 0F 3A xx
}

// -----------------------------------------------------------------------------
// SECTION: 6.4 VEX/EVEX Prefix Types
// -----------------------------------------------------------------------------

Vex_Type :: enum u8 {
    None = 0,       // legacy encoding
    VEX,            // VEX prefix (AVX)
    EVEX,           // EVEX prefix (AVX-512)
    XOP,            // XOP prefix (AMD)
}

// VEX.W / EVEX.W field
Vex_W :: enum u8 {
    WIG = 0,        // W ignored
    W0,             // W = 0
    W1,             // W = 1
}

// VEX.L / EVEX.L'L field
Vex_L :: enum u8 {
    LIG = 0,        // L ignored
    L0,             // L = 0 (128-bit / scalar)
    L1,             // L = 1 (256-bit)
    L2,             // L = 2 (512-bit, EVEX only)
}

// -----------------------------------------------------------------------------
// SECTION: 6.5 Encoding Flags
// -----------------------------------------------------------------------------

Encoding_Flags :: bit_field u16 {
    esc: Esc | 2,           // escape sequence
    prefix: u8 | 2,         // mandatory prefix: 0=none, 1=66, 2=F3, 3=F2
    vex_type: Vex_Type | 2, // VEX/EVEX/XOP
    vex_w: Vex_W | 2,       // VEX.W requirement
    vex_l: Vex_L | 2,       // VEX.L requirement
    default_64: bool | 1,   // default to 64-bit operand size (PUSH, POP, etc.)
    force_rex_w: bool | 1,  // always emit REX.W
    no_rex: bool | 1,       // REX prefix not allowed (high byte regs)
    lock_ok: bool | 1,      // LOCK prefix valid
    rep_ok: bool | 1,       // REP prefix valid
    modrm_reg_ext: bool | 1,// ModR/M reg field is opcode extension (use ext field)
}

// -----------------------------------------------------------------------------
// SECTION: 6.6 Encoding STruct (Encoding)
// -----------------------------------------------------------------------------

Encoding :: struct #packed {
    mnemonic: Mnemonic,     // 2 bytes
    ops: [4]Op,             // 4 bytes - operand types
    enc: [4]Op_En,          // 4 bytes - operand encodings
    opcode: u8,             // 1 byte - primary opcode byte
    ext: u8,                // 1 byte - ModR/M reg extension (/0-/7) or secondary opcode
    flags: Encoding_Flags,       // 2 bytes
}
#assert(size_of(Encoding) == 14)

// Prefix byte constants
PREFIX_66 :: 1
PREFIX_F3 :: 2
PREFIX_F2 :: 3

// -----------------------------------------------------------------------------
// SECTION: 6.7 Helper Functions
// -----------------------------------------------------------------------------

encoding_flags :: #force_inline proc "contextless" (
    esc: Esc = .None,
    prefix: u8 = 0,
    vex_type: Vex_Type = .None,
    vex_w: Vex_W = .WIG,
    vex_l: Vex_L = .LIG,
    default_64: bool = false,
    force_rex_w: bool = false,
    no_rex: bool = false,
    lock_ok: bool = false,
    rep_ok: bool = false,
    modrm_reg_ext: bool = false,
) -> Encoding_Flags {
    return Encoding_Flags{
        esc = esc,
        prefix = prefix,
        vex_type = vex_type,
        vex_w = vex_w,
        vex_l = vex_l,
        default_64 = default_64,
        force_rex_w = force_rex_w,
        no_rex = no_rex,
        lock_ok = lock_ok,
        rep_ok = rep_ok,
        modrm_reg_ext = modrm_reg_ext,
    }
}


// =============================================================================
// SECTION: 7. HIGH-PERFORMANCE ENCODER
// =============================================================================
//
// Ultra-fast table-driven x64 instruction encoder with:
// - Zero allocations: user provides all buffers
// - O(1) mnemonic lookup via enum-indexed table
// - O(1) label lookup via array indexing
// - Fully inlined hot path - no function call overhead
// - Trivially parallelizable: encode() is pure, no shared state
//
// API: Single entry point `encode()` that takes:
// - instructions: []Instruction to encode
// - label_defs: []Label_Def mapping label_id -> instruction_index
// - code: []u8 output buffer for machine code
// - relocs: []Relocation output buffer for relocations
// - errors: []Error output buffer for errors
//
// Returns Encode_Result with counts and success status.
// Unresolved labels are returned as relocations (no extern/internal distinction).

import "base:intrinsics"

// -----------------------------------------------------------------------------
// SECTION: 7.1 Constants
// -----------------------------------------------------------------------------

MAX_INST_SIZE :: 15  // Maximum x64 instruction length

// -----------------------------------------------------------------------------
// SECTION: 7.2 Relocation Types
// -----------------------------------------------------------------------------

Reloc_Type :: enum u8 {
    None = 0,
    Rel8,    // 8-bit PC-relative (short jump)
    Rel32,   // 32-bit PC-relative (call, jmp, RIP-relative)
    Abs32,   // 32-bit absolute address
    Abs64,   // 64-bit absolute address
}

// Relocation entry: 16 bytes, cache-line friendly
Relocation :: struct #packed {
    offset:   u32,        // Byte offset in output where fixup needed
    label_id: u32,        // Label ID this references
    addend:   i32,        // Addend for relocation calculation
    type:     Reloc_Type, // Type of relocation
    size:     u8,         // Bytes to patch (1, 4, or 8)
    instruction_index: u16,        // Instruction index (for error reporting)
}
#assert(size_of(Relocation) == 16)

// -----------------------------------------------------------------------------
// SECTION: 7.3 Label Definition
// -----------------------------------------------------------------------------

// Label_Def maps a label ID to the instruction index where it's defined.
// User provides array where label_defs[label_id] = instruction index.
// During encoding, this is converted in-place to byte offsets for resolution.
// After encode() returns, label_defs contains byte offsets (not instruction indices).
Label_Def :: distinct u32

LABEL_UNDEFINED :: Label_Def(0xFFFFFFFF)

// -----------------------------------------------------------------------------
// SECTION: 7.4 Error Types (unified for encoder and decoder)
// -----------------------------------------------------------------------------

Error_Code :: enum u8 {
    None = 0,
    // Encoding errors
    Invalid_Mnemonic,
    No_Matching_Encoding,
    Operand_Mismatch,
    Immediate_Out_Of_Range,
    Buffer_Overflow,
    Label_Out_Of_Range,
    Invalid_Operand_Count,       // operand_count > 4 or doesn't match operands
    // Decoding errors
    Buffer_Too_Short,
    Invalid_Opcode,
    Invalid_ModRM,
    Invalid_SIB,
    Invalid_Prefix,
    Invalid_VEX,
    Invalid_EVEX,
    Too_Many_Prefixes,
}

Error :: struct #packed {
    instruction_index: u32,           // Which instruction failed (or byte offset for decode)
    code:     Error_Code,
    _pad:     [3]u8,
}
#assert(size_of(Error) == 8)

// -----------------------------------------------------------------------------
// SECTION: 7.5 Encoder Result
// -----------------------------------------------------------------------------

Encode_Result :: struct {
    byte_count: u32,   // Bytes written to code buffer
    success:    bool,  // True if no errors
}

// -----------------------------------------------------------------------------
// SECTION: 7.6 Core Encoding Function
// -----------------------------------------------------------------------------

// encode: The single entry point for x64 instruction encoding.
//
// Parameters:
//   instructions  - Array of instructions to encode
//   label_defs    - Array mapping label_id -> instruction index. MODIFIED IN PLACE
//                   to contain byte offsets after encoding.
//   code          - Output buffer for machine code (must be large enough)
//   relocs        - Dynamic array; unresolved relocations are appended
//   errors        - Dynamic array; encoding errors are appended
//   resolve       - If true, resolve relocations and patch code in place
//   base_address  - Base address for absolute relocations (when resolve=true)
//
// Returns:
//   Encode_Result with code size and success status.
//
// After encoding, label_defs[label_id] contains the byte offset of that label.
// Unresolved references (labels not in label_defs) are appended to relocs.
//
encode :: proc(
    instructions: []Instruction,
    label_defs:   []Label_Def,            // Input: inst index. Modified to byte offset.
    code:         []u8,
    relocs:       ^[dynamic]Relocation,        // Unresolved relocations appended here
    errors:       ^[dynamic]Error, // Errors appended here
    resolve:      bool       = true,
    base_address: u64        = 0,
) -> Encode_Result {
    code_pos: u32 = 0
    has_errors := false

    // Temp storage for pending relocations (before resolution)
    pending_relocations: [dynamic]Relocation
    defer delete(pending_relocations)

    // Temp storage for instruction byte offsets
    inst_offsets: [dynamic]u32
    defer delete(inst_offsets)
    resize(&inst_offsets, len(instructions))

    // =========================================================================
    // PASS 1: Encode all instructions, collect relocations
    // =========================================================================

    for &inst, instruction_index in instructions {
        // Record this instruction's byte offset
        inst_offsets[instruction_index] = code_pos

        // Validate operand_count bounds
        if inst.operand_count > 4 {
            append(errors, Error{u32(instruction_index), .Invalid_Operand_Count, {}})
            has_errors = true
            continue
        }

        // Check buffer space
        if code_pos + MAX_INST_SIZE > u32(len(code)) {
            append(errors, Error{u32(instruction_index), .Buffer_Overflow, {}})
            has_errors = true
            continue
        }

        // Find matching encoding from table (O(1) mnemonic lookup)
        encodings := ENCODING_TABLE[inst.mnemonic]
        if len(encodings) == 0 {
            append(errors, Error{u32(instruction_index), .Invalid_Mnemonic, {}})
            has_errors = true
            continue
        }

        // Find the first encoding that matches operands
        matched_enc: ^Encoding = nil
        for &e in encodings {
            if encoding_matches_inline(&inst, &e) {
                matched_enc = &e
                break
            }
        }

        if matched_enc == nil {
            append(errors, Error{u32(instruction_index), .No_Matching_Encoding, {}})
            has_errors = true
            continue
        }

        // =====================================================================
        // ENCODE INSTRUCTION (fully inlined hot path)
        // =====================================================================

        enc := matched_enc
        out := code[code_pos:]
        pos: u32 = 0

        // --- Legacy Prefixes ---

        // Lock prefix (F0)
        if inst.flags.lock && enc.flags.lock_ok {
            out[pos] = 0xF0
            pos += 1
        }

        // Rep/Repne prefix
        #partial switch inst.flags.rep {
        case .Rep:   out[pos] = 0xF3; pos += 1
        case .Repne: out[pos] = 0xF2; pos += 1
        }

        // Segment override
        if inst.flags.segment != 0 {
            seg_prefix := [8]u8{0, 0x26, 0x2E, 0x36, 0x3E, 0x64, 0x65, 0}
            out[pos] = seg_prefix[inst.flags.segment]
            pos += 1
        }

        // Address size override (67h)
        if inst.flags.addr32 {
            out[pos] = 0x67
            pos += 1
        }

        // --- VEX/EVEX or Legacy Encoding ---

        if enc.flags.vex_type == .VEX {
            // VEX prefix encoding
            r: u8 = 1; x: u8 = 1; b: u8 = 1
            vvvv: u8 = 0xF; l: u8 = 0; pp: u8 = 0; mmmmm: u8 = 1; w: u8 = 0

            #partial switch enc.flags.esc {
            case ._0F:   mmmmm = 1
            case ._0F38: mmmmm = 2
            case ._0F3A: mmmmm = 3
            }

            switch enc.flags.prefix {
            case 1: pp = 1  // 66
            case 2: pp = 2  // F3
            case 3: pp = 3  // F2
            }

            #partial switch enc.flags.vex_l {
            case .L1: l = 1
            }

            #partial switch enc.flags.vex_w {
            case .W1: w = 1
            }

            // Check operands for REX bits
            for i in 0..<4 {
                user_op := get_user_op_inline(&inst, enc, i)
                if user_op == nil { continue }

                #partial switch enc.enc[i] {
                case .Register:
                    if user_op.kind == .Register && reg_needs_rex(user_op.reg) { r = 0 }
                case .MR:
                    if user_op.kind == .Register {
                        if reg_needs_rex(user_op.reg) { b = 0 }
                    } else if user_op.kind == .Memory {
                        m := user_op.mem
                        if memory_has_base(m) && memory_base_ext(m) { b = 0 }
                        if memory_has_index(m) && memory_index_ext(m) { x = 0 }
                    }
                case .Vvvv:
                    if user_op.kind == .Register { vvvv = ~reg_hw(user_op.reg) & 0xF }
                }
            }

            // 2-byte or 3-byte VEX
            if x == 1 && b == 1 && w == 0 && mmmmm == 1 {
                out[pos] = 0xC5
                out[pos+1] = (r << 7) | (vvvv << 3) | (l << 2) | pp
                pos += 2
            } else {
                out[pos] = 0xC4
                out[pos+1] = (r << 7) | (x << 6) | (b << 5) | mmmmm
                out[pos+2] = (w << 7) | (vvvv << 3) | (l << 2) | pp
                pos += 3
            }

        } else if enc.flags.vex_type == .EVEX {
            // EVEX prefix encoding (4 bytes)
            r: u8 = 1; x: u8 = 1; b: u8 = 1; rr: u8 = 1
            mm: u8 = 1; w: u8 = 0; vvvv: u8 = 0xF; pp: u8 = 0
            z: u8 = 0; ll: u8 = 0; bb: u8 = 0; vvv: u8 = 1; aaa: u8 = 0

            #partial switch enc.flags.esc {
            case ._0F:   mm = 1
            case ._0F38: mm = 2
            case ._0F3A: mm = 3
            }

            switch enc.flags.prefix {
            case 1: pp = 1
            case 2: pp = 2
            case 3: pp = 3
            }

            #partial switch enc.flags.vex_l {
            case .L1: ll = 1
            case .L2: ll = 2
            }

            #partial switch enc.flags.vex_w {
            case .W1: w = 1
            }

            for i in 0..<4 {
                user_op := get_user_op_inline(&inst, enc, i)
                if user_op == nil { continue }

                #partial switch enc.enc[i] {
                case .Register:
                    if user_op.kind == .Register {
                        hw := reg_hw(user_op.reg)
                        if hw >= 8 { r = 0 }
                        if hw >= 16 { rr = 0 }
                    }
                case .MR:
                    if user_op.kind == .Register {
                        hw := reg_hw(user_op.reg)
                        if hw >= 8 { b = 0 }
                    } else if user_op.kind == .Memory {
                        m := user_op.mem
                        if memory_has_base(m) && memory_base_ext(m) { b = 0 }
                        if memory_has_index(m) && memory_index_ext(m) { x = 0 }
                        if user_op.flags.broadcast != .None { bb = 1 }
                    }
                case .Vvvv:
                    if user_op.kind == .Register {
                        hw := reg_hw(user_op.reg)
                        vvvv = ~hw & 0xF
                        if hw >= 16 { vvv = 0 }
                    }
                case .AAA:
                    if user_op.kind == .Register { aaa = reg_hw(user_op.reg) & 0x7 }
                }
                if user_op.flags.zeroing { z = 1 }
            }

            out[pos] = 0x62
            out[pos+1] = (r << 7) | (x << 6) | (b << 5) | (rr << 4) | mm
            out[pos+2] = (w << 7) | (vvvv << 3) | 0x04 | pp
            out[pos+3] = (z << 7) | (ll << 5) | (bb << 4) | (vvv << 3) | aaa
            pos += 4

        } else {
            // Legacy encoding

            // Operand size override (66h)
            needs_66 := false
            for i in 0..<inst.operand_count {
                if inst.ops[i].kind == .Register && reg_class(inst.ops[i].reg) == REG_GPR16 {
                    needs_66 = enc.flags.prefix != 1  // PREFIX_66
                    break
                }
            }
            if needs_66 {
                out[pos] = 0x66
                pos += 1
            }

            // Mandatory prefix
            if enc.flags.prefix != 0 && !needs_66 {
                mand_prefix := [4]u8{0, 0x66, 0xF3, 0xF2}
                out[pos] = mand_prefix[enc.flags.prefix]
                pos += 1
            } else if enc.flags.prefix != 0 && enc.flags.prefix != 1 {
                mand_prefix := [4]u8{0, 0x66, 0xF3, 0xF2}
                out[pos] = mand_prefix[enc.flags.prefix]
                pos += 1
            }

            // REX prefix
            rex: u8 = 0
            if enc.flags.force_rex_w { rex |= 0x48 }

            for i in 0..<4 {
                if enc.enc[i] == .None { continue }
                user_op := get_user_op_inline(&inst, enc, i)
                if user_op == nil { continue }

                #partial switch enc.enc[i] {
                case .Register:
                    if user_op.kind == .Register && reg_needs_rex(user_op.reg) { rex |= 0x44 }
                case .MR:
                    if user_op.kind == .Register {
                        if reg_needs_rex(user_op.reg) { rex |= 0x41 }
                    } else if user_op.kind == .Memory {
                        m := user_op.mem
                        if memory_has_base(m) && memory_base_ext(m) { rex |= 0x41 }
                        if memory_has_index(m) && memory_index_ext(m) { rex |= 0x42 }
                    }
                case .Op_R:
                    if user_op.kind == .Register && reg_needs_rex(user_op.reg) { rex |= 0x41 }
                }
            }

            // SPL, BPL, SIL, DIL require REX
            for i in 0..<inst.operand_count {
                op := &inst.ops[i]
                if op.kind == .Register {
                    class := reg_class(op.reg)
                    hw := reg_hw(op.reg)
                    if class == REG_GPR8 && hw >= 4 && hw <= 7 {
                        if rex == 0 { rex = 0x40 }
                    }
                }
            }

            if rex != 0 {
                out[pos] = rex
                pos += 1
            }

            // Escape bytes
            #partial switch enc.flags.esc {
            case ._0F:
                out[pos] = 0x0F
                pos += 1
            case ._0F38:
                out[pos] = 0x0F; out[pos+1] = 0x38
                pos += 2
            case ._0F3A:
                out[pos] = 0x0F; out[pos+1] = 0x3A
                pos += 2
            }
        }

        // --- Opcode ---
        opcode := enc.opcode

        // Handle +rb/+rw/+rd/+ro (register in opcode)
        for i in 0..<4 {
            if enc.enc[i] == .Op_R {
                user_op := get_user_op_inline(&inst, enc, i)
                if user_op != nil && user_op.kind == .Register {
                    opcode += reg_hw(user_op.reg) & 0x07
                }
                break
            }
        }

        out[pos] = opcode
        pos += 1

        // --- ModR/M and SIB ---
        has_modrm := false
        mr_slot: int = -1
        reg_slot: int = -1

        for i in 0..<4 {
            #partial switch enc.enc[i] {
            case .MR:  mr_slot = i; has_modrm = true
            case .Register: reg_slot = i; has_modrm = true
            }
        }

        if has_modrm {
            mod: u8 = 0
            reg_field: u8 = 0
            rm: u8 = 0
            has_sib := false
            sib: u8 = 0
            displacement: i32 = 0
            displacement_size: u8 = 0

            // Reg field
            if enc.flags.modrm_reg_ext {
                reg_field = enc.ext & 0x07
            } else if reg_slot >= 0 {
                reg_op := get_user_op_inline(&inst, enc, reg_slot)
                if reg_op != nil && reg_op.kind == .Register {
                    reg_field = reg_hw(reg_op.reg) & 0x07
                }
            }

            // R/M field
            if mr_slot >= 0 {
                mr_op := get_user_op_inline(&inst, enc, mr_slot)
                if mr_op != nil {
                    if mr_op.kind == .Register {
                        mod = 0b11
                        rm = reg_hw(mr_op.reg) & 0x07
                    } else if mr_op.kind == .Memory {
                        m := mr_op.mem

                        if memory_is_rip_relative(m) {
                            mod = 0b00
                            rm = 0b101
                            displacement = memory_displacement(m)
                            displacement_size = 4
                        } else if !memory_has_base(m) && !memory_has_index(m) {
                            mod = 0b00
                            rm = 0b100
                            has_sib = true
                            sib = 0b00_100_101
                            displacement = memory_displacement(m)
                            displacement_size = 4
                        } else {
                            base_hw := memory_base_hw(m)
                            has_index := memory_has_index(m)
                            disp_value := memory_displacement(m)

                            needs_sib := has_index || (base_hw & 0x07) == 4

                            if needs_sib {
                                has_sib = true
                                rm = 0b100

                                scale: u8 = 0
                                switch memory_scale(m) {
                                case 2: scale = 1
                                case 4: scale = 2
                                case 8: scale = 3
                                }

                                idx: u8 = 0b100
                                if has_index { idx = memory_index_hw(m) & 0x07 }

                                base_sib := base_hw & 0x07
                                if !memory_has_base(m) { base_sib = 0b101 }

                                sib = (scale << 6) | (idx << 3) | base_sib

                                if memory_has_base(m) && (base_hw & 0x07) == 5 && disp_value == 0 {
                                    mod = 0b01; displacement = 0; displacement_size = 1
                                } else if !memory_has_base(m) {
                                    mod = 0b00; displacement = disp_value; displacement_size = 4
                                } else if disp_value == 0 {
                                    mod = 0b00
                                } else if disp_value >= -128 && disp_value <= 127 {
                                    mod = 0b01; displacement = disp_value; displacement_size = 1
                                } else {
                                    mod = 0b10; displacement = disp_value; displacement_size = 4
                                }
                            } else {
                                rm = base_hw & 0x07

                                if (base_hw & 0x07) == 5 && disp_value == 0 {
                                    mod = 0b01; displacement = 0; displacement_size = 1
                                } else if disp_value == 0 {
                                    mod = 0b00
                                } else if disp_value >= -128 && disp_value <= 127 {
                                    mod = 0b01; displacement = disp_value; displacement_size = 1
                                } else {
                                    mod = 0b10; displacement = disp_value; displacement_size = 4
                                }
                            }
                        }
                    }
                }
            }

            out[pos] = (mod << 6) | (reg_field << 3) | rm
            pos += 1

            if has_sib {
                out[pos] = sib
                pos += 1
            }

            for i in 0..<displacement_size {
                out[pos] = u8(displacement & 0xFF)
                displacement >>= 8
                pos += 1
            }
        }

        // Fixed ModR/M for special instructions
        if enc.ext >= 0xC0 && !has_modrm && enc.flags.esc != .None {
            out[pos] = enc.ext
            pos += 1
        }

        // --- Immediates ---
        for i in 0..<4 {
            #partial switch enc.enc[i] {
            case .Ib:
                user_op := get_user_op_inline(&inst, enc, i)
                if user_op != nil {
                    if user_op.kind == .Immediate {
                        out[pos] = u8(user_op.immediate)
                        pos += 1
                    } else if user_op.kind == .Relative {
                        // Relative reference - record relocation
                        label_id := u32(user_op.relative)
                        append(&pending_relocations, Relocation{code_pos + pos, label_id, 0, .Rel8, 1, u16(instruction_index)})
                        out[pos] = 0
                        pos += 1
                    }
                }

            case .Iw:
                user_op := get_user_op_inline(&inst, enc, i)
                if user_op != nil && user_op.kind == .Immediate {
                    immediate_val := u16(user_op.immediate)
                    out[pos] = u8(immediate_val); out[pos+1] = u8(immediate_val >> 8)
                    pos += 2
                }

            case .Id:
                user_op := get_user_op_inline(&inst, enc, i)
                if user_op != nil {
                    if user_op.kind == .Immediate {
                        immediate_val := u32(user_op.immediate)
                        out[pos] = u8(immediate_val); out[pos+1] = u8(immediate_val >> 8)
                        out[pos+2] = u8(immediate_val >> 16); out[pos+3] = u8(immediate_val >> 24)
                        pos += 4
                    } else if user_op.kind == .Relative {
                        label_id := u32(user_op.relative)
                        append(&pending_relocations, Relocation{code_pos + pos, label_id, 0, .Rel32, 4, u16(instruction_index)})
                        out[pos] = 0; out[pos+1] = 0; out[pos+2] = 0; out[pos+3] = 0
                        pos += 4
                    }
                }

            case .Iq:
                user_op := get_user_op_inline(&inst, enc, i)
                if user_op != nil && user_op.kind == .Immediate {
                    immediate_val := u64(user_op.immediate)
                    for j in u32(0)..<8 { out[pos + j] = u8(immediate_val >> (j * 8)) }
                    pos += 8
                }
            }
        }

        code_pos += pos
    }

    // =========================================================================
    // PASS 1.5: Convert label_defs from instruction indices to byte offsets
    // =========================================================================

    for &label in label_defs {
        if label != LABEL_UNDEFINED {
            instruction_index := u32(label)
            if instruction_index < u32(len(inst_offsets)) {
                label = Label_Def(inst_offsets[instruction_index])
            } else {
                label = LABEL_UNDEFINED
            }
        }
    }

    // =========================================================================
    // PASS 2: Resolve relocations
    // =========================================================================

    for &relocation in pending_relocations {
        label_id := relocation.label_id

        // O(1) label lookup - label_defs now contains byte offsets
        if label_id >= u32(len(label_defs)) || label_defs[label_id] == LABEL_UNDEFINED {
            // Unresolved - append to user's relocs array
            append(relocs, relocation)
            continue
        }

        target_offset := u32(label_defs[label_id])
        patch_offset := relocation.offset

        if !resolve {
            // User wants all relocations, even resolvable ones
            append(relocs, relocation)
            continue
        }

        // Resolve and patch
        #partial switch relocation.type {
        case .Rel8:
            relative_value := i32(target_offset) - i32(patch_offset) - 1 + relocation.addend
            if relative_value < -128 || relative_value > 127 {
                append(errors, Error{u32(relocation.instruction_index), .Label_Out_Of_Range, {}})
                has_errors = true
            }
            code[patch_offset] = u8(i8(relative_value))

        case .Rel32:
            relative_value := i32(target_offset) - i32(patch_offset) - 4 + relocation.addend
            code[patch_offset] = u8(relative_value)
            code[patch_offset + 1] = u8(relative_value >> 8)
            code[patch_offset + 2] = u8(relative_value >> 16)
            code[patch_offset + 3] = u8(relative_value >> 24)

        case .Abs32:
            absolute := u32(base_address) + target_offset + u32(relocation.addend)
            code[patch_offset] = u8(absolute)
            code[patch_offset + 1] = u8(absolute >> 8)
            code[patch_offset + 2] = u8(absolute >> 16)
            code[patch_offset + 3] = u8(absolute >> 24)

        case .Abs64:
            absolute := base_address + u64(target_offset) + u64(relocation.addend)
            for j in u32(0)..<8 {
                code[patch_offset + j] = u8(absolute >> (j * 8))
            }
        }
    }

    return Encode_Result{
        byte_count = code_pos,
        success   = !has_errors,
    }
}

// -----------------------------------------------------------------------------
// SECTION: 7.7 Inline Helper Functions
// -----------------------------------------------------------------------------

// Check if instruction matches encoding (inlined for hot path)
encoding_matches_inline :: #force_inline proc "contextless" (inst: ^Instruction, enc: ^Encoding) -> bool {
    // Count non-implicit encoding operands
    encoding_operand_count: u8 = 0
    for i in 0..<4 {
        op_type := enc.ops[i]
        if op_type == .None { break }
        if !is_implicit_op_inline(op_type) { encoding_operand_count += 1 }
    }

    // Special case: if user provides exactly one more operand than non-implicit count,
    // check if the extra operand matches an implicit operand (e.g., CL for shifts)
    if inst.operand_count == encoding_operand_count + 1 {
        // Check if the last user operand matches an implicit operand in the encoding
        last_user_op := &inst.ops[inst.operand_count - 1]
        found_matching_implicit := false
        for i in 0..<4 {
            op_type := enc.ops[i]
            if op_type == .None { break }
            if is_implicit_op_inline(op_type) && implicit_operand_matches(last_user_op, op_type) {
                found_matching_implicit = true
                break
            }
        }
        if !found_matching_implicit { return false }

        // Match the first (operand_count - 1) user operands against non-implicit encoding operands
        user_idx: u8 = 0
        for i in 0..<4 {
            op_type := enc.ops[i]
            if op_type == .None { break }
            if is_implicit_op_inline(op_type) { continue }

            if user_idx >= inst.operand_count - 1 { return false }
            if !operand_matches_inline(&inst.ops[user_idx], op_type) { return false }
            user_idx += 1
        }
        return user_idx == inst.operand_count - 1
    }

    // STandard case: operand count must match non-implicit count
    if inst.operand_count != encoding_operand_count { return false }

    // Match each user operand against non-implicit encoding operands
    user_idx: u8 = 0
    for i in 0..<4 {
        op_type := enc.ops[i]
        if op_type == .None { break }
        if is_implicit_op_inline(op_type) { continue }

        if user_idx >= inst.operand_count { return false }
        if !operand_matches_inline(&inst.ops[user_idx], op_type) { return false }
        user_idx += 1
    }

    return true
}

// Check if a user operand matches an implicit operand type (for explicit implicit operand matching)
implicit_operand_matches :: #force_inline proc "contextless" (op: ^Operand, op_type: Op) -> bool {
    if op.kind != .Register { return false }
    #partial switch op_type {
    case .CL_Impl:   return op.reg == CL
    case .DX_Impl:   return op.reg == DX
    case .ST0_Impl:  return op.reg == ST0
    case .XMM0_Impl: return op.reg == XMM0
    // Don't match AL/AX/EAX/RAX_Impl - those are for short-form encodings
    // Don't match One_Impl - can't provide "1" as a register
    }
    return false
}

is_implicit_op_inline :: #force_inline proc "contextless" (op: Op) -> bool {
    #partial switch op {
    case .AL_Impl, .AX_Impl, .EAX_Impl, .RAX_Impl,
         .CL_Impl, .DX_Impl, .One_Impl, .ST0_Impl, .XMM0_Impl:
        return true
    }
    return false
}

operand_matches_inline :: #force_inline proc "contextless" (op: ^Operand, op_type: Op) -> bool {
    switch op.kind {
    case .None: return op_type == .None
    case .Register:  return reg_matches_inline(op, op_type)
    case .Memory:  return memory_matches_inline(op, op_type)
    case .Immediate:  return imm_matches_inline(op, op_type)
    case .Relative:
        // Respect user's size preference: size=1 -> Rel8, size=4 -> Rel32
        if op.size == 1 { return op_type == .Rel8 }
        if op.size == 4 { return op_type == .Rel32 }
        // Default: accept either
        return op_type == .Rel8 || op_type == .Rel32
    }
    return false
}

reg_matches_inline :: #force_inline proc "contextless" (op: ^Operand, op_type: Op) -> bool {
    class := reg_class(op.reg)
    #partial switch op_type {
    case .R8, .RM8:                    return class == REG_GPR8 || class == REG_GPR8H
    case .R16, .RM16:                  return class == REG_GPR16
    case .R32, .RM32:                  return class == REG_GPR32
    case .R64, .RM64:                  return class == REG_GPR64
    case .XMM, .XMM_M32, .XMM_M64, .XMM_M128: return class == REG_XMM
    case .YMM, .YMM_M256:              return class == REG_YMM
    case .ZMM, .ZMM_M512:              return class == REG_ZMM
    case .MM, .MM_M64:                 return class == REG_MM
    case .K, .K_M8, .K_M16, .K_M32, .K_M64: return class == REG_K
    case .SREG:                        return class == REG_SEG
    case .CR:                          return class == REG_CR
    case .DR:                          return class == REG_DR
    case .STi:                         return class == REG_ST
    }
    return false
}

memory_matches_inline :: #force_inline proc "contextless" (op: ^Operand, op_type: Op) -> bool {
    #partial switch op_type {
    case .M:        return true  // Any size memory
    case .RM8:      return op.size == 1
    case .RM16:     return op.size == 2
    case .RM32:     return op.size == 4
    case .RM64:     return op.size == 8
    case .M8:       return op.size == 1
    case .M16:      return op.size == 2
    case .M32:      return op.size == 4
    case .M64:      return op.size == 8
    case .M80:      return op.size == 10
    case .M128:     return op.size == 16
    case .M256:     return op.size == 32
    case .M512:     return op.size == 64
    case .XMM_M32:  return op.size == 4
    case .XMM_M64, .MM_M64: return op.size == 8
    case .XMM_M128: return op.size == 16
    case .YMM_M256: return op.size == 32
    case .ZMM_M512: return op.size == 64
    case .K_M8:     return op.size == 1
    case .K_M16:    return op.size == 2
    case .K_M32:    return op.size == 4
    case .K_M64:    return op.size == 8
    case .M16_16, .M16_32, .M16_64: return true
    }
    return false
}

imm_matches_inline :: #force_inline proc "contextless" (op: ^Operand, op_type: Op) -> bool {
    // Match based on whether the VALUE fits in the encoding's immediate size.
    // x64 immediates are interpreted as both signed and unsigned depending on context:
    // - ADD r32, imm8sx: sign-extended, so -1 becomes 0xFFFFFFFF
    // - MOV r32, imm32: can be 0xFFFFFFFF (unsigned) or -1 (signed), same encoding
    // We accept the full range that can be encoded (union of signed and unsigned).
    #partial switch op_type {
    case .Imm8:
        // Full 8-bit range: signed [-128, 127] OR unsigned [0, 255]
        return op.immediate >= -128 && op.immediate <= 255
    case .Imm8sx:
        // Sign-extended 8-bit: must be in signed 8-bit range
        return op.immediate >= -128 && op.immediate <= 127
    case .Imm16:
        // Full 16-bit range: signed [-32768, 32767] OR unsigned [0, 65535]
        return op.immediate >= -32768 && op.immediate <= 65535
    case .Imm32:
        // Full 32-bit range: signed [-2147483648, 2147483647] OR unsigned [0, 4294967295]
        return op.immediate >= -2147483648 && op.immediate <= 4294967295
    case .Imm64:
        return true  // Any i64 value fits
    }
    return false
}

get_user_op_inline :: #force_inline proc "contextless" (inst: ^Instruction, enc: ^Encoding, slot: int) -> ^Operand {
    user_idx := 0
    for i in 0..<4 {
        if enc.ops[i] == .None { break }
        if is_implicit_op_inline(enc.ops[i]) { continue }
        if i == slot {
            if user_idx < int(inst.operand_count) {
                return &inst.ops[user_idx]
            }
            return nil
        }
        user_idx += 1
    }
    return nil
}

// -----------------------------------------------------------------------------
// SECTION: 7.8 Convenience Functions
// -----------------------------------------------------------------------------

// Compute safe buffer sizes for encoding
encode_max_code_size :: #force_inline proc "contextless" (n: int) -> int {
    return n * MAX_INST_SIZE
}

encode_max_relocation_count :: #force_inline proc "contextless" (n: int) -> int {
    return n  // At most 1 reloc per instruction
}

// Create a relative operand referencing a label
op_label :: #force_inline proc "contextless" (label_id: u32, size: u8 = 4) -> Operand {
    return Operand{relative = i64(label_id), kind = .Relative, size = size}
}

// -----------------------------------------------------------------------------
// SECTION: 7.9 Instruction Builder Helpers
// -----------------------------------------------------------------------------

// Convenient instruction builders for common patterns
inst_r_r :: #force_inline proc "contextless" (mnemonic: Mnemonic, destination, source: Register) -> Instruction {
    return Instruction{
        mnemonic = mnemonic,
        operand_count = 2,
        ops = {op_reg(destination), op_reg(source), {}, {}},
    }
}

inst_r_m :: #force_inline proc "contextless" (mnemonic: Mnemonic, destination: Register, source: Mem, size: u8) -> Instruction {
    return Instruction{
        mnemonic = mnemonic,
        operand_count = 2,
        ops = {op_reg(destination), op_mem(source, size), {}, {}},
    }
}

inst_m_r :: #force_inline proc "contextless" (mnemonic: Mnemonic, destination: Mem, size: u8, source: Register) -> Instruction {
    return Instruction{
        mnemonic = mnemonic,
        operand_count = 2,
        ops = {op_mem(destination, size), op_reg(source), {}, {}},
    }
}

inst_r_i :: #force_inline proc "contextless" (mnemonic: Mnemonic, destination: Register, immediate: i64, immediate_size: u8) -> Instruction {
    return Instruction{
        mnemonic = mnemonic,
        operand_count = 2,
        ops = {op_reg(destination), Operand{immediate = immediate, kind = .Immediate, size = immediate_size}, {}, {}},
    }
}

inst_r :: #force_inline proc "contextless" (mnemonic: Mnemonic, r: Register) -> Instruction {
    return Instruction{
        mnemonic = mnemonic,
        operand_count = 1,
        ops = {op_reg(r), {}, {}, {}},
    }
}

inst_m :: #force_inline proc "contextless" (mnemonic: Mnemonic, m: Mem, size: u8) -> Instruction {
    return Instruction{
        mnemonic = mnemonic,
        operand_count = 1,
        ops = {op_mem(m, size), {}, {}, {}},
    }
}

inst_none :: #force_inline proc "contextless" (mnemonic: Mnemonic) -> Instruction {
    return Instruction{
        mnemonic = mnemonic,
        operand_count = 0,
    }
}

inst_rel :: #force_inline proc "contextless" (mnemonic: Mnemonic, label_id: u32, size: u8 = 4) -> Instruction {
    return Instruction{
        mnemonic = mnemonic,
        operand_count = 1,
        ops = {op_label(label_id, size), {}, {}, {}},
    }
}

// 3-operand register instructions (VEX/EVEX: VADDPS xmm0, xmm1, xmm2)
inst_r_r_r :: #force_inline proc "contextless" (mnemonic: Mnemonic, destination, source1, source2: Register) -> Instruction {
    return Instruction{
        mnemonic = mnemonic,
        operand_count = 3,
        ops = {op_reg(destination), op_reg(source1), op_reg(source2), {}},
    }
}

// 3-operand register-register-memory (VEX/EVEX: VADDPS xmm0, xmm1, [mem])
inst_r_r_m :: #force_inline proc "contextless" (mnemonic: Mnemonic, destination, source1: Register, source2: Mem, size: u8) -> Instruction {
    return Instruction{
        mnemonic = mnemonic,
        operand_count = 3,
        ops = {op_reg(destination), op_reg(source1), op_mem(source2, size), {}},
    }
}

// 3-operand register-register-immediate (e.g., SHLD r64, r64, imm8)
inst_r_r_i :: #force_inline proc "contextless" (mnemonic: Mnemonic, destination, source: Register, immediate: i64, immediate_size: u8) -> Instruction {
    return Instruction{
        mnemonic = mnemonic,
        operand_count = 3,
        ops = {op_reg(destination), op_reg(source), Operand{immediate = immediate, kind = .Immediate, size = immediate_size}, {}},
    }
}

// Memory-immediate (MOV [mem], imm32)
inst_m_i :: #force_inline proc "contextless" (mnemonic: Mnemonic, destination: Mem, size: u8, immediate: i64, immediate_size: u8) -> Instruction {
    return Instruction{
        mnemonic = mnemonic,
        operand_count = 2,
        ops = {op_mem(destination, size), Operand{immediate = immediate, kind = .Immediate, size = immediate_size}, {}, {}},
    }
}

// 4-operand register instructions (EVEX with 4 operands)
inst_r_r_r_r :: #force_inline proc "contextless" (mnemonic: Mnemonic, destination, source1, source2, source3: Register) -> Instruction {
    return Instruction{
        mnemonic = mnemonic,
        operand_count = 4,
        ops = {op_reg(destination), op_reg(source1), op_reg(source2), op_reg(source3)},
    }
}
// -----------------------------------------------------------------------------
// SECTION: 7.10 Dynamic Array Builders
// -----------------------------------------------------------------------------

// Define a label at the current instruction position (dynamic array version)
label :: #force_inline proc(labels: ^[dynamic]Label_Def, instructions: ^[dynamic]Instruction) -> u32 {
    id := u32(len(labels))
    append(labels, Label_Def(len(instructions)))
    return id
}

// Reserve a label slot for forward references (dynamic array version)
label_forward :: #force_inline proc(labels: ^[dynamic]Label_Def) -> u32 {
    id := u32(len(labels))
    append(labels, LABEL_UNDEFINED)
    return id
}

// Label map for named labels - maps string names to label IDs
Label_Map :: struct {
    labels: [dynamic]Label_Def,
    names:  map[string]u32,
}

// Initialize a label map
label_map_init :: #force_inline proc(lm: ^Label_Map, allocator := context.allocator) {
    lm.labels = make([dynamic]Label_Def, allocator)
    lm.names = make(map[string]u32, allocator = allocator)
}

// Free a label map
label_map_destroy :: #force_inline proc(lm: ^Label_Map) {
    delete(lm.labels)
    delete(lm.names)
}

// Define a named label at the current instruction position
// Returns the label ID for use in instruction operands
label_named :: #force_inline proc(lm: ^Label_Map, name: string, instructions: ^[dynamic]Instruction) -> u32 {
    id := u32(len(lm.labels))
    append(&lm.labels, Label_Def(len(instructions)))
    lm.names[name] = id
    return id
}

// Reserve a named label for forward reference
// Returns the label ID; define position later with label_define
label_reserve :: #force_inline proc(lm: ^Label_Map, name: string) -> u32 {
    id := u32(len(lm.labels))
    append(&lm.labels, LABEL_UNDEFINED)
    lm.names[name] = id
    return id
}

// Define a previously reserved label's position
label_set :: #force_inline proc(lm: ^Label_Map, name: string, instructions: ^[dynamic]Instruction) {
    lm.labels[lm.names[name]] = Label_Def(len(instructions))
}

// Instruction emitters
emit_none :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic) {
    append(instructions, inst_none(mnemonic))
}

emit_r :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, r: Register) {
    append(instructions, inst_r(mnemonic, r))
}

emit_rr :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination, source: Register) {
    append(instructions, inst_r_r(mnemonic, destination, source))
}

emit_ri :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination: Register, immediate: i64, immediate_size: u8) {
    append(instructions, inst_r_i(mnemonic, destination, immediate, immediate_size))
}

emit_rm :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination: Register, source: Mem, size: u8) {
    append(instructions, inst_r_m(mnemonic, destination, source, size))
}

emit_mr :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination: Mem, size: u8, source: Register) {
    append(instructions, inst_m_r(mnemonic, destination, size, source))
}

emit_m :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, m: Mem, size: u8) {
    append(instructions, inst_m(mnemonic, m, size))
}

emit_mi :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination: Mem, size: u8, immediate: i64, immediate_size: u8) {
    append(instructions, inst_m_i(mnemonic, destination, size, immediate, immediate_size))
}

emit_rel :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, label_id: u32, size: u8 = 4) {
    append(instructions, inst_rel(mnemonic, label_id, size))
}

emit_rrr :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination, source1, source2: Register) {
    append(instructions, inst_r_r_r(mnemonic, destination, source1, source2))
}

emit_rrm :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination, source1: Register, source2: Mem, size: u8) {
    append(instructions, inst_r_r_m(mnemonic, destination, source1, source2, size))
}

emit_rri :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination, source: Register, immediate: i64, immediate_size: u8) {
    append(instructions, inst_r_r_i(mnemonic, destination, source, immediate, immediate_size))
}

emit_rrrr :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination, source1, source2, source3: Register) {
    append(instructions, inst_r_r_r_r(mnemonic, destination, source1, source2, source3))
}


// =============================================================================
// SECTION: 8. DECODER
// =============================================================================
//
// High-performance table-driven x64 instruction decoder.
// Design goals:
//   - O(1) opcode lookups via precomputed tables
//   - Zero allocations (caller provides output buffer)
//   - Cache-friendly: hot tables fit in L1 (~5KB)
//   - Target: 400+ MB/s decode throughput

// -----------------------------------------------------------------------------
// 8.1 Instruction Info (per-instruction metadata)
// -----------------------------------------------------------------------------

// Instruction_Info captures extra metadata produced during decoding that isn't
// part of the core Instruction struct. For batch decoding, this is stored
// in a parallel array at the same index as the corresponding Instruction.
Instruction_Info :: struct {
    offset: u32,            // Byte offset from start of decoded region

    // Prefix info
    rex: u8,                // REX byte (0 if none)
    has_lock: bool,
    rep: Rep,               // Rep prefix (uses same enum as Instruction_Flags)
    segment: Register,      // Segment override (NONE if none)

    // VEX/EVEX info
    vex_type: Vex_Type,
    vex_l: Vex_L,
    vex_w: Vex_W,
    evex_b: bool,           // EVEX broadcast
    evex_z: bool,           // EVEX zeroing
    opmask: u8,             // EVEX opmask register (k0-k7)
}



// -----------------------------------------------------------------------------
// 8.2 Decoder STate
// -----------------------------------------------------------------------------

Decoder_STate :: struct {
    data: []u8,             // Input bytes
    position: int,          // Current position

    // Decoded prefix state
    rex: u8,
    prefix_66: bool,
    prefix_f2: bool,
    prefix_f3: bool,
    prefix_67: bool,        // Address size override
    segment: Register,
    has_lock: bool,

    // +r opcode encoding
    opcode_reg: u8,         // Register encoded in low 3 bits of opcode

    // VEX/EVEX state
    vex_type: Vex_Type,
    vex_r: bool,            // VEX.R (inverted)
    vex_x: bool,            // VEX.X (inverted)
    vex_b: bool,            // VEX.B (inverted)
    vex_w: bool,            // VEX.W
    vex_l: u8,              // VEX.L (0, 1, or 2 for EVEX)
    vex_vvvv: u8,           // VEX.vvvv register
    vex_pp: u8,             // VEX.pp (implied prefix)
    vex_mmmmm: u8,          // VEX.mmmmm (implied escape)

    // EVEX specific
    evex_r2: bool,          // EVEX.R'
    evex_v2: bool,          // EVEX.V'
    evex_z: bool,           // EVEX.z (zeroing)
    evex_b: bool,           // EVEX.b (broadcast/rc/sae)
    evex_aaa: u8,           // EVEX.aaa (opmask)
}


// -----------------------------------------------------------------------------
// 8.3 Prefix Decoding
// -----------------------------------------------------------------------------

// Prefix type lookup table for O(1) prefix identification
// 0 = not a prefix, 1 = LOCK (F0), 2 = F2 (REPNE), 3 = F3 (REP)
// 4 = segment ES, 5 = segment CS, 6 = segment SS, 7 = segment DS
// 8 = segment FS, 9 = segment GS, 10 = 0x66, 11 = 0x67
// 12 = REX (0x40-0x4F), 13 = VEX2 (C5), 14 = VEX3 (C4), 15 = EVEX (62)
@(private="file", rodata)
PREFIX_TYPE_TABLE := [256]u8{
    0x26 = 4,   // ES
    0x2E = 5,   // CS
    0x36 = 6,   // SS
    0x3E = 7,   // DS
    0x40 = 12, 0x41 = 12, 0x42 = 12, 0x43 = 12,  // REX
    0x44 = 12, 0x45 = 12, 0x46 = 12, 0x47 = 12,
    0x48 = 12, 0x49 = 12, 0x4A = 12, 0x4B = 12,
    0x4C = 12, 0x4D = 12, 0x4E = 12, 0x4F = 12,
    0x62 = 15,  // EVEX
    0x64 = 8,   // FS
    0x65 = 9,   // GS
    0x66 = 10,  // Operand size
    0x67 = 11,  // Address size
    0xC4 = 14,  // VEX 3-byte
    0xC5 = 13,  // VEX 2-byte
    0xF0 = 1,   // LOCK
    0xF2 = 2,   // REPNE
    0xF3 = 3,   // REP
}

// Segment register lookup for prefix types 4-9
PREFIX_SEGMENT_TABLE := [6]Register{ES, CS, SS, DS, FS, GS}

decode_prefixes :: #force_inline proc(state: ^Decoder_STate) -> Error_Code {
    data := state.data
    pos := state.position
    data_length := len(data)

    for prefix_count := 0; pos < data_length && prefix_count < 15; prefix_count += 1 {
        b := data[pos]
        ptype := PREFIX_TYPE_TABLE[b]

        switch ptype {
        case 0:
            // Not a prefix, done
            state.position = pos
            return .None
        case 1:
            state.has_lock = true
            pos += 1
        case 2:
            state.prefix_f2 = true
            pos += 1
        case 3:
            state.prefix_f3 = true
            pos += 1
        case 4..=9:
            state.segment = PREFIX_SEGMENT_TABLE[ptype - 4]
            pos += 1
        case 10:
            state.prefix_66 = true
            pos += 1
        case 11:
            state.prefix_67 = true
            pos += 1
        case 12:
            state.rex = b
            pos += 1
        case 13:
            state.position = pos
            return decode_vex2(state)
        case 14:
            state.position = pos
            return decode_vex3(state)
        case 15:
            state.position = pos
            return decode_evex(state)
        }
    }

    state.position = pos
    return pos < data_length ? .None : .Too_Many_Prefixes
}

// -----------------------------------------------------------------------------
// 8.4 VEX/EVEX Prefix Decoding
// -----------------------------------------------------------------------------

decode_vex2 :: #force_inline proc(state: ^Decoder_STate) -> Error_Code {
    if state.position + 2 > len(state.data) {
        return .Buffer_Too_Short
    }

    b1 := state.data[state.position + 1]
    state.position += 2

    state.vex_type = .VEX
    state.vex_r = (b1 & 0x80) == 0      // true = extend (bit was 0)
    state.vex_x = false                  // Implied 1 in 2-byte VEX = no extend
    state.vex_b = false                  // Implied 1 in 2-byte VEX = no extend
    state.vex_vvvv = (b1 >> 3) & 0x0F
    state.vex_l = (b1 >> 2) & 0x01
    state.vex_pp = b1 & 0x03
    state.vex_mmmmm = 1                  // Implied 0F escape
    state.vex_w = false                  // Implied 0 in 2-byte VEX

    return .None
}

decode_vex3 :: #force_inline proc(state: ^Decoder_STate) -> Error_Code {
    if state.position + 3 > len(state.data) {
        return .Buffer_Too_Short
    }

    data := state.data
    pos := state.position
    b1 := data[pos + 1]
    b2 := data[pos + 2]
    state.position = pos + 3

    state.vex_type = .VEX
    state.vex_r = (b1 & 0x80) == 0      // Inverted
    state.vex_x = (b1 & 0x40) == 0      // Inverted
    state.vex_b = (b1 & 0x20) == 0      // Inverted
    state.vex_mmmmm = b1 & 0x1F
    state.vex_w = (b2 & 0x80) != 0
    state.vex_vvvv = (b2 >> 3) & 0x0F
    state.vex_l = (b2 >> 2) & 0x01
    state.vex_pp = b2 & 0x03

    return .None
}

decode_evex :: #force_inline proc(state: ^Decoder_STate) -> Error_Code {
    if state.position + 4 > len(state.data) {
        return .Buffer_Too_Short
    }

    data := state.data
    pos := state.position
    b1 := data[pos + 1]
    b2 := data[pos + 2]
    b3 := data[pos + 3]
    state.position = pos + 4

    state.vex_type = .EVEX
    // Byte 1: R, X, B, R', 0, 0, m, m
    state.vex_r = (b1 & 0x80) == 0      // Inverted
    state.vex_x = (b1 & 0x40) == 0      // Inverted
    state.vex_b = (b1 & 0x20) == 0      // Inverted
    state.evex_r2 = (b1 & 0x10) == 0    // Inverted (R')
    state.vex_mmmmm = b1 & 0x03
    // Byte 2: W, v, v, v, v, 1, p, p
    state.vex_w = (b2 & 0x80) != 0
    state.vex_vvvv = (b2 >> 3) & 0x0F
    state.vex_pp = b2 & 0x03
    // Byte 3: z, L', L, b, V', a, a, a
    state.evex_z = (b3 & 0x80) != 0
    state.vex_l = ((b3 >> 5) & 0x03)    // L'L combined
    state.evex_b = (b3 & 0x10) != 0
    state.evex_v2 = (b3 & 0x08) == 0    // Inverted (V')
    state.evex_aaa = b3 & 0x07

    return .None
}

// -----------------------------------------------------------------------------
// 8.5 Opcode Decoding
// -----------------------------------------------------------------------------

decode_opcode :: proc(state: ^Decoder_STate) -> (entry: ^Decode_Entry, vex_entry: ^VEX_Decode_Entry, err: Error_Code) {
    if state.position >= len(state.data) {
        return nil, nil, .Buffer_Too_Short
    }

    // Handle VEX/EVEX encoded instructions
    if state.vex_type != .None {
        return decode_opcode_vex(state)
    }

    // Legacy instruction decoding
    opcode := state.data[state.position]
    state.position += 1

    esc := Esc.None

    // Check for escape sequences
    if opcode == 0x0F {
        if state.position >= len(state.data) {
            return nil, nil, .Buffer_Too_Short
        }
        opcode = state.data[state.position]
        state.position += 1

        if opcode == 0x38 {
            if state.position >= len(state.data) {
                return nil, nil, .Buffer_Too_Short
            }
            opcode = state.data[state.position]
            state.position += 1
            esc = ._0F38
        } else if opcode == 0x3A {
            if state.position >= len(state.data) {
                return nil, nil, .Buffer_Too_Short
            }
            opcode = state.data[state.position]
            state.position += 1
            esc = ._0F3A
        } else {
            esc = ._0F
        }
    }

    // Determine mandatory prefix
    // For legacy (no escape), 0x66 is operand size override, not mandatory prefix
    // For 0F/0F38/0F3A, 0x66 can be mandatory prefix - try with prefix first, fallback to no prefix
    prefix: u8 = 0
    if state.prefix_66 { prefix = 1 }
    else if state.prefix_f3 { prefix = 2 }
    else if state.prefix_f2 { prefix = 3 }

    // Look up in index table
    idx: Decode_Index
    switch esc {
    case .None:
        // For legacy instructions, 0x66 is operand size override, use prefix=0
        idx = DECODE_INDEX_LEGACY[0][opcode]
    case ._0F:
        idx = DECODE_INDEX_ESC_0F[prefix][opcode]
        // If not found with 66 prefix, try without (66 is operand size override)
        if idx.count == 0 && prefix == 1 {
            idx = DECODE_INDEX_ESC_0F[0][opcode]
        }
    case ._0F38:
        idx = DECODE_INDEX_ESC_0F38[prefix][opcode]
        if idx.count == 0 && prefix == 1 {
            idx = DECODE_INDEX_ESC_0F38[0][opcode]
        }
    case ._0F3A:
        idx = DECODE_INDEX_ESC_0F3A[prefix][opcode]
        if idx.count == 0 && prefix == 1 {
            idx = DECODE_INDEX_ESC_0F3A[0][opcode]
        }
    }

    // If not found, try +r encoding (opcode with register in low 3 bits)
    if idx.count == 0 && esc == .None {
        base_opcode := opcode & 0xF8  // Mask off low 3 bits
        idx = DECODE_INDEX_LEGACY[prefix][base_opcode]

        // Check if this is actually an Op_R encoding
        if idx.count > 0 {
            first := &LEGACY_DECODE_ENTRIES[idx.start]
            if first.enc[0] == .Op_R {
                // STore the register number for later operand decoding
                state.opcode_reg = opcode & 0x07

                // For Op_R with multiple entries (e.g., PUSH/POP with R64 and R16),
                // select based on prefix_66 and default_64 flag
                if idx.count > 1 {
                    for i in 0..<int(idx.count) {
                        e := &LEGACY_DECODE_ENTRIES[int(idx.start) + i]
                        op0 := e.ops[0]

                        if state.prefix_66 {
                            if op0 == .R16 {
                                return e, nil, .None
                            }
                        } else {
                            is_64 := e.flags.default_64 || (state.rex & 0x08 != 0)
                            if is_64 && op0 == .R64 {
                                return e, nil, .None
                            }
                        }
                    }
                }
                return first, nil, .None
            }
        }
        return nil, nil, .Invalid_Opcode
    }

    if idx.count == 0 {
        return nil, nil, .Invalid_Opcode
    }

    // Check if this is a +r encoding (register in low 3 bits of opcode)
    // This needs to be checked BEFORE the ModR/M disambiguation
    first_entry := &LEGACY_DECODE_ENTRIES[idx.start]
    uses_op_r := false
    for enc in first_entry.enc {
        if enc == .Op_R {
            uses_op_r = true
            break
        }
    }
    if uses_op_r {
        state.opcode_reg = opcode & 0x07
        // For NOP (0x90), if opcode_reg == 0, check if there's a NOP entry
        if opcode == 0x90 && state.opcode_reg == 0 {
            // Look for NOP entry (no operands)
            for i in 0..<int(idx.count) {
                e := &LEGACY_DECODE_ENTRIES[int(idx.start) + i]
                if e.mnemonic == .NOP {
                    return e, nil, .None
                }
            }
        }

        // For Op_R with multiple entries (e.g., PUSH/POP with R64 and R16 variants),
        // we need to select based on prefix_66 and default_64 flag
        if idx.count > 1 {
            // In 64-bit mode: default_64=true means 64-bit without REX.W
            // prefix_66 means 16-bit
            for i in 0..<int(idx.count) {
                e := &LEGACY_DECODE_ENTRIES[int(idx.start) + i]
                op0 := e.ops[0]

                if state.prefix_66 {
                    // 16-bit operand requested
                    if op0 == .R16 {
                        return e, nil, .None
                    }
                } else {
                    // No prefix - check if default_64 or REX.W
                    is_64 := e.flags.default_64 || (state.rex & 0x08 != 0)
                    if is_64 && op0 == .R64 {
                        return e, nil, .None
                    }
                }
            }
        }
        return first_entry, nil, .None
    }

    // If there's a ModR/M extension, we need to peek at it
    if idx.count > 1 {
        // Multiple entries - need to disambiguate by ModR/M.reg field and operand size
        // Peek at ModR/M byte (don't consume it yet)
        if state.position >= len(state.data) {
            return nil, nil, .Buffer_Too_Short
        }
        modrm := state.data[state.position]
        modrm_reg := (modrm >> 3) & 0x07

        // Determine target operand size based on prefixes
        // REX.W -> 64-bit, 0x66 -> 16-bit, default -> 32-bit
        target_size: Op = .RM32  // default
        if state.rex & 0x08 != 0 {  // REX.W
            target_size = .RM64
        } else if state.prefix_66 {
            target_size = .RM16
        }

        // Search for matching entry based on extension field AND operand size
        for i in 0..<int(idx.count) {
            e := &LEGACY_DECODE_ENTRIES[int(idx.start) + i]

            // Check if extension matches (or entry doesn't use extension)
            ext_matches := e.ext == 0xFF || e.ext == modrm_reg
            if !ext_matches { continue }

            // Check if operand size matches
            op0 := e.ops[0]
            size_matches := false

            #partial switch target_size {
            case .RM64:
                size_matches = op0 == .RM64 || op0 == .R64 || op0 == .RAX_Impl
            case .RM16:
                size_matches = op0 == .RM16 || op0 == .R16 || op0 == .AX_Impl
            case .RM32:
                size_matches = op0 == .RM32 || op0 == .R32 || op0 == .EAX_Impl
            }

            if size_matches {
                return e, nil, .None
            }
        }

        // Fall back to first entry with matching extension
        for i in 0..<int(idx.count) {
            e := &LEGACY_DECODE_ENTRIES[int(idx.start) + i]
            if e.ext == 0xFF || e.ext == modrm_reg {
                return e, nil, .None
            }
        }

        return &LEGACY_DECODE_ENTRIES[idx.start], nil, .None
    }

    return &LEGACY_DECODE_ENTRIES[idx.start], nil, .None
}

decode_opcode_vex :: #force_inline proc(state: ^Decoder_STate) -> (entry: ^Decode_Entry, vex_entry: ^VEX_Decode_Entry, err: Error_Code) {
    if state.position >= len(state.data) {
        return nil, nil, .Buffer_Too_Short
    }

    opcode := state.data[state.position]
    state.position += 1

    // Determine escape index from VEX.mmmmm (1=0F, 2=0F38, 3=0F3A -> 0, 1, 2)
    esc_idx := state.vex_mmmmm - 1
    if esc_idx > 2 {
        return nil, nil, .Invalid_VEX
    }

    // Determine prefix from VEX.pp (0=none, 1=66, 2=F3, 3=F2)
    prefix := state.vex_pp

    // Use indexed lookup for O(1) opcode resolution
    idx: Decode_Index
    entries: []VEX_Decode_Entry

    if state.vex_type == .EVEX {
        switch esc_idx {
        case 0: idx = EVEX_INDEX_0F[prefix][opcode]
        case 1: idx = EVEX_INDEX_0F38[prefix][opcode]
        case 2: idx = EVEX_INDEX_0F3A[prefix][opcode]
        }
        entries = EVEX_DECODE_ENTRIES[:]
    } else {
        switch esc_idx {
        case 0: idx = VEX_INDEX_0F[prefix][opcode]
        case 1: idx = VEX_INDEX_0F38[prefix][opcode]
        case 2: idx = VEX_INDEX_0F3A[prefix][opcode]
        }
        entries = VEX_DECODE_ENTRIES[:]
    }

    if idx.count == 0 {
        return nil, nil, .Invalid_Opcode
    }

    // Search within the indexed range for VEX.W and VEX.L match
    for i in 0..<int(idx.count) {
        e := &entries[int(idx.start) + i]

        // Check VEX.W constraint
        w_match := e.vex_w == .WIG ||
                   (e.vex_w == .W0 && !state.vex_w) ||
                   (e.vex_w == .W1 && state.vex_w)
        if !w_match { continue }

        // Check VEX.L constraint
        l_match := e.vex_l == .LIG ||
                   (e.vex_l == .L0 && state.vex_l == 0) ||
                   (e.vex_l == .L1 && state.vex_l == 1) ||
                   (e.vex_l == .L2 && state.vex_l == 2)
        if !l_match { continue }

        return nil, e, .None
    }

    return nil, nil, .Invalid_Opcode
}

// -----------------------------------------------------------------------------
// 8.6 Operand Decoding
// -----------------------------------------------------------------------------

decode_operands :: proc(state: ^Decoder_STate, entry: ^Decode_Entry) -> (inst: Instruction, err: Error_Code) {
    inst.mnemonic = entry.mnemonic

    // Check if we need ModR/M
    needs_modrm := false
    for i in 0..<4 {
        enc := entry.enc[i]
        if enc == .MR || enc == .Reg || enc == .Vvvv {
            needs_modrm = true
            break
        }
    }

    modrm: u8 = 0
    modrm_info: ModRM_Info
    sib: u8 = 0
    sib_info: SIB_Info
    has_sib := false

    if needs_modrm {
        if state.position >= len(state.data) {
            return {}, .Buffer_Too_Short
        }
        modrm = state.data[state.position]
        state.position += 1
        modrm_info = MODRM_TABLE[modrm]

        // Check for ModR/M reg extension match
        if entry.ext != 0xFF {
            if modrm_info.reg != entry.ext {
                return {}, .Invalid_ModRM
            }
        }

        // Parse SIB if needed
        if modrm_info.has_sib {
            if state.position >= len(state.data) {
                return {}, .Buffer_Too_Short
            }
            sib = state.data[state.position]
            state.position += 1
            sib_info = SIB_TABLE[sib]
            has_sib = true
        }
    }

    // Decode each operand
    for i in 0..<4 {
        op_type := entry.ops[i]
        op_enc := entry.enc[i]

        if op_type == .None {
            break
        }

        inst.ops[i], err = decode_single_operand(state, op_type, op_enc, modrm_info, sib_info, has_sib)
        if err != .None {
            return {}, err
        }
        inst.operand_count += 1
    }

    return inst, .None
}

decode_operands_vex :: proc(state: ^Decoder_STate, entry: ^VEX_Decode_Entry) -> (inst: Instruction, err: Error_Code) {
    inst.mnemonic = entry.mnemonic

    // VEX instructions always have ModR/M
    if state.position >= len(state.data) {
        return {}, .Buffer_Too_Short
    }
    modrm := state.data[state.position]
    state.position += 1
    modrm_info := MODRM_TABLE[modrm]

    sib: u8 = 0
    sib_info: SIB_Info
    has_sib := false

    if modrm_info.has_sib {
        if state.position >= len(state.data) {
            return {}, .Buffer_Too_Short
        }
        sib = state.data[state.position]
        state.position += 1
        sib_info = SIB_TABLE[sib]
        has_sib = true
    }

    // Decode each operand
    for i in 0..<4 {
        op_type := entry.ops[i]
        op_enc := entry.enc[i]

        if op_type == .None {
            break
        }

        inst.ops[i], err = decode_single_operand_vex(state, op_type, op_enc, modrm_info, sib_info, has_sib)
        if err != .None {
            return {}, err
        }
        inst.operand_count += 1
    }

    return inst, .None
}

decode_single_operand :: proc(state: ^Decoder_STate, op_type: Op, op_enc: Op_En,
                               modrm_info: ModRM_Info, sib_info: SIB_Info, has_sib: bool) -> (op: Operand, err: Error_Code) {

    #partial switch op_enc {
    case .None:
        return {}, .None

    case .Register:
        // Register encoded in ModR/M.reg
        register_number := modrm_info.reg
        if state.rex & 0x04 != 0 {  // REX.R
            register_number += 8
        }
        reg := decode_register(register_number, op_type, state.rex)
        return op_reg(reg), .None

    case .MR:
        // Register or memory in ModR/M.rm
        if modrm_info.mod == 3 {
            // Register
            register_number := modrm_info.rm
            if state.rex & 0x01 != 0 {  // REX.B
                register_number += 8
            }
            reg := decode_register(register_number, op_type, state.rex)
            return op_reg(reg), .None
        } else {
            // Memory
            return decode_memory_operand(state, modrm_info, sib_info, has_sib, op_type)
        }

    case .Ib:
        // 8-bit immediate or rel8
        if state.position >= len(state.data) {
            return {}, .Buffer_Too_Short
        }
        immediate_value := i64(i8(state.data[state.position]))
        state.position += 1
        if op_type == .Rel8 {
            return Operand{kind = .Relative, relative = immediate_value, size = 1}, .None
        }
        return Operand{kind = .Immediate, immediate = immediate_value, size = 1}, .None

    case .Iw:
        // 16-bit immediate
        if state.position + 2 > len(state.data) {
            return {}, .Buffer_Too_Short
        }
        immediate_value := i64(i16(u16(state.data[state.position]) | u16(state.data[state.position+1]) << 8))
        state.position += 2
        return Operand{kind = .Immediate, immediate = immediate_value, size = 2}, .None

    case .Id:
        // 32-bit immediate or rel32
        if state.position + 4 > len(state.data) {
            return {}, .Buffer_Too_Short
        }
        immediate_value := i64(i32(u32(state.data[state.position]) |
                       u32(state.data[state.position+1]) << 8 |
                       u32(state.data[state.position+2]) << 16 |
                       u32(state.data[state.position+3]) << 24))
        state.position += 4
        if op_type == .Rel32 {
            return Operand{kind = .Relative, relative = immediate_value, size = 4}, .None
        }
        return Operand{kind = .Immediate, immediate = immediate_value, size = 4}, .None

    case .Iq:
        // 64-bit immediate
        if state.position + 8 > len(state.data) {
            return {}, .Buffer_Too_Short
        }
        immediate_value := i64(u64(state.data[state.position]) |
                   u64(state.data[state.position+1]) << 8 |
                   u64(state.data[state.position+2]) << 16 |
                   u64(state.data[state.position+3]) << 24 |
                   u64(state.data[state.position+4]) << 32 |
                   u64(state.data[state.position+5]) << 40 |
                   u64(state.data[state.position+6]) << 48 |
                   u64(state.data[state.position+7]) << 56)
        state.position += 8
        return Operand{kind = .Immediate, immediate = immediate_value, size = 8}, .None

    case .Impl:
        // Implicit register - decode from operand type
        return decode_implicit_operand(op_type), .None

    case .Op_R:
        // Register encoded in low 3 bits of opcode
        register_number := state.opcode_reg
        if state.rex & 0x01 != 0 {  // REX.B extends the register
            register_number += 8
        }
        reg := decode_register(register_number, op_type, state.rex)
        return op_reg(reg), .None

    case .Vvvv:
        // VEX.vvvv register
        register_number := 15 - state.vex_vvvv
        if state.evex_v2 {
            register_number += 16
        }
        reg := decode_register(register_number, op_type, state.rex)
        return op_reg(reg), .None

    case .IS4:
        // Immediate byte with register in high 4 bits
        if state.position >= len(state.data) {
            return {}, .Buffer_Too_Short
        }
        immediate_byte := state.data[state.position]
        state.position += 1
        register_number := (immediate_byte >> 4) & 0x0F
        reg := decode_register(register_number, op_type, state.rex)
        return op_reg(reg), .None

    case .AAA:
        // EVEX opmask - already decoded in state
        return {}, .None
    }

    return {}, .None
}

decode_single_operand_vex :: proc(state: ^Decoder_STate, op_type: Op, op_enc: Op_En,
                                   modrm_info: ModRM_Info, sib_info: SIB_Info, has_sib: bool) -> (op: Operand, err: Error_Code) {

    #partial switch op_enc {
    case .Register:
        // Register in ModR/M.reg, extended by VEX.R
        // vex_r is true when the encoded bit is 0, meaning extension is active
        register_number := modrm_info.reg
        if state.vex_r {  // vex_r=true means extend (bit was 0 in inverted encoding)
            register_number += 8
        }
        if state.vex_type == .EVEX && state.evex_r2 {  // evex_r2=true means extend
            register_number += 16
        }
        reg := decode_register(register_number, op_type, 0)
        return op_reg(reg), .None

    case .MR:
        if modrm_info.mod == 3 {
            // Register in ModR/M.rm, extended by VEX.B
            // vex_b is true when the encoded bit is 0, meaning extension is active
            register_number := modrm_info.rm
            if state.vex_b {  // vex_b=true means extend
                register_number += 8
            }
            reg := decode_register(register_number, op_type, 0)
            return op_reg(reg), .None
        } else {
            return decode_memory_operand(state, modrm_info, sib_info, has_sib, op_type)
        }

    case .Vvvv:
        register_number := 15 - state.vex_vvvv
        if state.vex_type == .EVEX && state.evex_v2 {
            register_number += 16
        }
        reg := decode_register(register_number, op_type, 0)
        return op_reg(reg), .None

    case:
        // Fall back to legacy handling
        return decode_single_operand(state, op_type, op_enc, modrm_info, sib_info, has_sib)
    }
}

// -----------------------------------------------------------------------------
// 8.7 Memory Operand Decoding
// -----------------------------------------------------------------------------

decode_memory_operand :: proc(state: ^Decoder_STate, modrm_info: ModRM_Info,
                               sib_info: SIB_Info, has_sib: bool, op_type: Op) -> (op: Operand, err: Error_Code) {

    base_reg := NONE
    index_reg := NONE
    scale: u8 = 1
    displacement: i32 = 0

    if has_sib {
        // SIB addressing
        base_number := sib_info.base
        if state.rex & 0x01 != 0 {  // REX.B
            base_number += 8
        }

        // Special case: base=5 with mod=0 means no base (displacement32 only)
        if sib_info.base == 5 && modrm_info.mod == 0 {
            base_reg = NONE
        } else {
            base_reg = gpr64_from_num(base_number)
        }

        // Index register (0xFF means no index)
        if sib_info.index != 0xFF {
            index_number := sib_info.index
            if state.rex & 0x02 != 0 {  // REX.X
                index_number += 8
            }
            index_reg = gpr64_from_num(index_number)
            scale = sib_info.scale
        }
    } else {
        // Simple addressing with ModR/M.rm as base
        if modrm_info.mod == 0 && modrm_info.rm == 5 {
            // RIP-relative
            base_reg = RIP
        } else {
            base_number := modrm_info.rm
            if state.rex & 0x01 != 0 {  // REX.B
                base_number += 8
            }
            base_reg = gpr64_from_num(base_number)
        }
    }

    // Read displacement
    if modrm_info.displacement_size == 1 {
        if state.position >= len(state.data) {
            return {}, .Buffer_Too_Short
        }
        displacement = i32(i8(state.data[state.position]))
        state.position += 1
    } else if modrm_info.displacement_size == 4 {
        if state.position + 4 > len(state.data) {
            return {}, .Buffer_Too_Short
        }
        displacement = i32(u32(state.data[state.position]) |
                   u32(state.data[state.position+1]) << 8 |
                   u32(state.data[state.position+2]) << 16 |
                   u32(state.data[state.position+3]) << 24)
        state.position += 4
    }

    // Determine operand size from op_type
    size := op_type_to_size(op_type)

    mem := memory_make(base_reg, index_reg, scale, displacement, NONE)

    return op_mem(mem, size), .None
}

// -----------------------------------------------------------------------------
// 8.8 Register Decoding Helpers
// -----------------------------------------------------------------------------

decode_register :: proc(num: u8, op_type: Op, rex: u8) -> Register {
    #partial switch op_type {
    case .R64, .RM64:
        return gpr64_from_num(num)
    case .R32, .RM32:
        return gpr32_from_num(num)
    case .R16, .RM16:
        return gpr16_from_num(num)
    case .R8, .RM8:
        return gpr8_from_num(num, rex != 0)
    case .XMM, .XMM_M32, .XMM_M64, .XMM_M128:
        return xmm_from_num(num)
    case .YMM, .YMM_M256:
        return ymm_from_num(num)
    case .ZMM, .ZMM_M512:
        return zmm_from_num(num)
    case .MM:
        return mm_from_num(num)
    case:
        return gpr64_from_num(num)
    }
}

decode_implicit_operand :: proc(op_type: Op) -> Operand {
    #partial switch op_type {
    case .AL_Impl:
        return op_reg(AL)
    case .AX_Impl:
        return op_reg(AX)
    case .EAX_Impl:
        return op_reg(EAX)
    case .RAX_Impl:
        return op_reg(RAX)
    case .CL_Impl:
        return op_reg(CL)
    case:
        return {}
    }
}

// Register-from-number functions: direct cast, no table lookup.
// Since Register = class | hardware_number, and num IS the hardware number,
// we just OR with the class constant. This is O(1) with no stack allocation.

gpr64_from_num :: #force_inline proc "contextless" (num: u8) -> Register {
    return num < 16 ? Register(REG_GPR64 | u16(num)) : NONE
}

gpr32_from_num :: #force_inline proc "contextless" (num: u8) -> Register {
    return num < 16 ? Register(REG_GPR32 | u16(num)) : NONE
}

gpr16_from_num :: #force_inline proc "contextless" (num: u8) -> Register {
    return num < 16 ? Register(REG_GPR16 | u16(num)) : NONE
}

gpr8_from_num :: proc(num: u8, has_rex: bool) -> Register {
    // Without REX prefix, nums 4-7 encode AH/CH/DH/BH (high byte legacy regs)
    // With REX prefix, nums 4-7 encode SPL/BPL/SIL/DIL (low byte regs)
    if has_rex {
        return num < 16 ? Register(REG_GPR8 | u16(num)) : NONE
    } else {
        if num < 4 {
            return Register(REG_GPR8 | u16(num))  // AL, CL, DL, BL
        } else if num < 8 {
            return Register(REG_GPR8H | u16(num))  // AH, CH, DH, BH (hw num 4-7)
        }
        return NONE
    }
}

xmm_from_num :: #force_inline proc "contextless" (num: u8) -> Register {
    return num < 32 ? Register(REG_XMM | u16(num)) : NONE
}

ymm_from_num :: #force_inline proc "contextless" (num: u8) -> Register {
    return num < 32 ? Register(REG_YMM | u16(num)) : NONE
}

zmm_from_num :: #force_inline proc "contextless" (num: u8) -> Register {
    return num < 32 ? Register(REG_ZMM | u16(num)) : NONE
}

mm_from_num :: #force_inline proc "contextless" (num: u8) -> Register {
    return num < 8 ? Register(REG_MM | u16(num)) : NONE
}

op_type_to_size :: proc(op_type: Op) -> u8 {
    #partial switch op_type {
    case .R8, .RM8, .M8, .Imm8:
        return 1
    case .R16, .RM16, .M16, .Imm16:
        return 2
    case .R32, .RM32, .M32, .Imm32, .XMM_M32:
        return 4
    case .R64, .RM64, .M64, .Imm64, .XMM_M64:
        return 8
    case .XMM, .XMM_M128, .M128:
        return 16
    case .YMM, .YMM_M256, .M256:
        return 32
    case .ZMM, .ZMM_M512, .M512:
        return 64
    case:
        return 0
    }
}


// =============================================================================
// -----------------------------------------------------------------------------
// 8.9 Decode Result
// -----------------------------------------------------------------------------

Decode_Result :: struct {
    byte_count: u32,    // Total bytes consumed from input
    success:    bool,   // True if no errors
}

// -----------------------------------------------------------------------------
// 8.10 Core Decode Procedure
// -----------------------------------------------------------------------------

// decode: The single entry point for x64 instruction decoding.
//
// Parameters:
//   data          - Input bytes to decode
//   instructions  - Output buffer for decoded Instructions (user-provided)
//   inst_info     - Output buffer for per-instruction metadata (parallel to instructions)
//   label_defs    - Array where label_defs[label_id] will be set to byte offset.
//                   On input, all entries should be LABEL_UNDEFINED.
//                   On output, defined labels have byte offsets.
//   relocs        - Dynamic array; unresolved relocations are appended
//   errors        - Dynamic array; decoding errors are appended
//
// Returns:
//   Decode_Result with bytes read and success status.
//
// After decoding:
//   - instructions[0..n] contains decoded instructions
//   - inst_info[0..n] contains parallel metadata (offsets, prefix info, etc.)
//   - label_defs contains labels inferred from branch targets
//
// The relocs parameter is optional input - if provided, relocations are used
// to give labels proper names. If empty or missing info, labels get placeholder
// names based on offset when printed.
//
decode :: proc(
    data:         []u8,
    relocs:       []Relocation,
    instructions: ^[dynamic]Instruction,
    inst_info:    ^[dynamic]Instruction_Info,
    label_defs:   ^[dynamic]Label_Def,
    errors:       ^[dynamic]Error,
) -> Decode_Result {
    if len(data) == 0 {
        return Decode_Result{success = true}
    }

    data_length := len(data)
    pos: u32 = 0
    has_errors := false

    // Track branch targets for label inference (offset -> label_id)
    Branch_Target :: struct {
        instruction_index: u32,  // Which instruction has this branch
        op_idx:   u8,   // Which operand is the branch target
        target:   u32,  // Absolute target offset
    }
    pending_branches: [dynamic]Branch_Target
    defer delete(pending_branches)

    // =========================================================================
    // PASS 1: Decode all instructions, collect branch targets
    // =========================================================================

    for pos < u32(data_length) {
        inst: Instruction
        info: Instruction_Info

        // Record offset
        info.offset = pos

        // Initialize decoder state
        state := Decoder_STate{
            data = data[pos:],
            pos = 0,
            segment = NONE,
        }

        // Phase 1: Parse prefixes
        err := decode_prefixes(&state)
        if err != .None {
            append(errors, Error{instruction_index = u32(len(instructions)), code = err})
            has_errors = true
            break
        }

        // Phase 2: Decode opcode and find instruction entry
        entry: ^Decode_Entry
        vex_entry: ^VEX_Decode_Entry
        entry, vex_entry, err = decode_opcode(&state)
        if err != .None {
            append(errors, Error{instruction_index = u32(len(instructions)), code = err})
            has_errors = true
            break
        }

        // Phase 3: Decode operands
        if vex_entry != nil {
            inst, err = decode_operands_vex(&state, vex_entry)
        } else if entry != nil {
            inst, err = decode_operands(&state, entry)
        } else {
            append(errors, Error{instruction_index = u32(len(instructions)), code = .Invalid_Opcode})
            has_errors = true
            break
        }
        if err != .None {
            append(errors, Error{instruction_index = u32(len(instructions)), code = err})
            has_errors = true
            break
        }

        // Fill instruction length and flags (for round-trip encode/decode)
        inst.length = u8(state.position)
        inst.flags.lock = state.has_lock
        inst.flags.rep = state.prefix_f2 ? .Repne : (state.prefix_f3 ? .Rep : .None)
        inst.flags.addr32 = state.prefix_67
        // Segment: 0=none, 1=ES, 2=CS, 3=SS, 4=DS, 5=FS, 6=GS
        inst.flags.segment = state.segment != NONE ? u8(reg_hw(state.segment)) + 1 : 0

        // Fill instruction info (extended metadata)
        info.rex = state.rex
        info.has_lock = state.has_lock
        info.rep = inst.flags.rep
        info.segment = state.segment
        info.vex_type = state.vex_type
        if state.vex_type != .None && vex_entry != nil {
            // Use encoding requirements to distinguish LIG/WIG from L0/W0
            // If encoding says LIG, the actual L value doesn't matter for re-encoding
            // If encoding says L0/L1/L2, we should preserve the actual value
            if vex_entry.vex_l == .LIG {
                info.vex_l = .LIG
            } else {
                info.vex_l = state.vex_l == 0 ? .L0 : (state.vex_l == 1 ? .L1 : .L2)
            }
            if vex_entry.vex_w == .WIG {
                info.vex_w = .WIG
            } else {
                info.vex_w = state.vex_w ? .W1 : .W0
            }
            info.evex_b = state.evex_b
            info.evex_z = state.evex_z
            info.opmask = state.evex_aaa
        } else if state.vex_type != .None {
            // Fallback when vex_entry is nil (shouldn't happen normally)
            info.vex_l = state.vex_l == 0 ? .L0 : (state.vex_l == 1 ? .L1 : .L2)
            info.vex_w = state.vex_w ? .W1 : .W0
            info.evex_b = state.evex_b
            info.evex_z = state.evex_z
            info.opmask = state.evex_aaa
        }

        // Check for relative operands and record pending branch targets
        inst_end := pos + u32(state.position)
        for op_idx in 0..<inst.operand_count {
            op := &inst.ops[op_idx]
            if op.kind == .Relative {
                // Compute absolute target address
                target := i64(inst_end) + op.relative
                if target >= 0 {
                    append(&pending_branches, Branch_Target{
                        instruction_index = u32(len(instructions)),
                        op_idx   = op_idx,
                        target   = u32(target),
                    })
                }
            }
        }

        append(instructions, inst)
        append(inst_info, info)

        pos += u32(state.position)
    }

    // =========================================================================
    // PASS 2: Infer labels from branch targets within the decoded region
    // =========================================================================

    // Build offset->id lookup map for existing labels (O(n) setup, then O(1) lookups)
    offset_to_label: map[u32]u32
    defer delete(offset_to_label)
    for id in 0..<u32(len(label_defs)) {
        if label_defs[id] != LABEL_UNDEFINED {
            offset_to_label[u32(label_defs[id])] = id
        }
    }

    // Build offset->label_id lookup from relocs (for named labels)
    relocation_offset_to_label: map[u32]u32
    defer delete(relocation_offset_to_label)
    for relocation in relocs {
        relocation_offset_to_label[relocation.offset] = relocation.label_id
    }

    for branch in pending_branches {
        // Check if target is within decoded region
        if branch.target < pos {
            // O(1) lookup: Check if we already have a label for this offset
            if branch.target in offset_to_label {
                continue  // Already have a label for this offset
            }

            // O(1) lookup: Check if relocs provide a label_id for this offset
            if relocation_label_id, ok := relocation_offset_to_label[branch.target]; ok {
                // Ensure label_defs is large enough for this ID
                for u32(len(label_defs)) <= relocation_label_id {
                    append(label_defs, LABEL_UNDEFINED)
                }
                label_defs[relocation_label_id] = Label_Def(branch.target)
                offset_to_label[branch.target] = relocation_label_id
            } else {
                // Create new label at this offset
                new_id := u32(len(label_defs))
                append(label_defs, Label_Def(branch.target))
                offset_to_label[branch.target] = new_id
            }
        }
    }

    return Decode_Result{
        byte_count = pos,
        success    = !has_errors,
    }
}


// =============================================================================
// SECTION: 9. PRINTER / DISASSEMBLER
// =============================================================================
//
// Modified Intel syntax disassembler with:
//   - User-provided allocator for output string
//   - Size suffixes on mnemonic instead of PTR notation:
//     .b = byte (8-bit)
//     .w = word (16-bit)
//     .d = dword (32-bit)
//     .q = qword (64-bit)
//     .x = xmmword (128-bit)
//     .y = ymmword (256-bit)
//     .z = zmmword (512-bit)
//   - Clean memory syntax: [base + index*scale + disp]
//
// Example outputs:
//   mov rax, rbx
//   mov.q rax, [rbx + rcx*8 + 0x10]
//   add.d eax, 42
//   vmovaps ymm0, ymm1

import "core:strings"
import "core:fmt"

// -----------------------------------------------------------------------------
// 9.1 Printer Configuration
// -----------------------------------------------------------------------------

// =============================================================================
// SECTION: 9.1 Printer Configuration
// =============================================================================

// Token_Kind identifies the type of each printed element for syntax highlighting
Token_Kind :: enum u8 {
    Whitespace,      // Spaces, tabs, indentation
    Newline,         // Line breaks
    Label_Def,       // Label definition (e.g., ".L1:")
    Label_Ref,       // Label reference in operand (e.g., ".L1")
    Offset,          // Byte offset (e.g., "0x10:")
    Mnemonic,        // Instruction mnemonic (e.g., "mov", "add")
    Register,        // Register name (e.g., "rax", "xmm0")
    Immediate,       // Immediate value (e.g., "0x42", "123")
    Memory_Bracket,  // '[' or ']'
    Memory_Operator, // '+', '-', '*' in memory operands
    Memory_Disp,     // Displacement in memory operand
    Memory_Scale,    // Scale factor in memory operand
    Punctuation,     // Comma separator, colon
    Comment,         // Comments (if any)
}

// Token represents a single printed element with its position and kind
Token :: struct {
    offset: u32,      // Byte offset in output string
    length: u16,      // Length in bytes
    kind:   Token_Kind,
    instruction_index: u16,    // Which instruction this token belongs to (0xFFFF for labels/whitespace)
}

// Print_Options controls formatting of disassembly output
Print_Options :: struct {
    uppercase:      bool,     // Uppercase mnemonics/registers (default: false)
    hex_prefix:     string,   // Hex prefix (default: "0x")
    hex_lowercase:  bool,     // Lowercase hex digits (default: true)
    label_prefix:   string,   // Prefix for labels (default: ".L")
    show_offsets:   bool,     // Show byte offsets before each instruction
    indent:         string,   // Indentation for instructions (default: "    ")
    separator:      string,   // Separator between instructions (default: "\n")
    space_after_comma: bool,  // Add space after comma (default: true)
}

DEFAULT_PRINT_OPTIONS :: Print_Options{
    uppercase       = false,
    hex_prefix      = "0x",
    hex_lowercase   = true,
    label_prefix    = ".L",
    show_offsets    = false,
    indent          = "    ",
    separator       = "\n",
    space_after_comma = true,
}

// Print_Result contains the output string and optional token metadata
Print_Result :: struct {
    text:   string,      // The formatted disassembly text
    tokens: []Token,     // Token metadata for syntax highlighting (nil if not requested)
}

// -----------------------------------------------------------------------------
// 9.2 Register Name Tables
// -----------------------------------------------------------------------------

@(private="file", rodata)
REG_NAMES_GPR64 := [16]string{
    "rax", "rcx", "rdx", "rbx", "rsp", "rbp", "rsi", "rdi",
    "r8", "r9", "r10", "r11", "r12", "r13", "r14", "r15",
}

@(private="file", rodata)
REG_NAMES_GPR32 := [16]string{
    "eax", "ecx", "edx", "ebx", "esp", "ebp", "esi", "edi",
    "r8d", "r9d", "r10d", "r11d", "r12d", "r13d", "r14d", "r15d",
}

@(private="file", rodata)
REG_NAMES_GPR16 := [16]string{
    "ax", "cx", "dx", "bx", "sp", "bp", "si", "di",
    "r8w", "r9w", "r10w", "r11w", "r12w", "r13w", "r14w", "r15w",
}

@(private="file", rodata)
REG_NAMES_GPR8 := [16]string{
    "al", "cl", "dl", "bl", "spl", "bpl", "sil", "dil",
    "r8b", "r9b", "r10b", "r11b", "r12b", "r13b", "r14b", "r15b",
}

@(private="file", rodata)
REG_NAMES_GPR8H := [4]string{"ah", "ch", "dh", "bh"}

@(private="file", rodata)
REG_NAMES_SEG := [6]string{"es", "cs", "ss", "ds", "fs", "gs"}

@(private="file", rodata)
REG_NAMES_K := [8]string{"k0", "k1", "k2", "k3", "k4", "k5", "k6", "k7"}

// -----------------------------------------------------------------------------
// 9.3 Internal Mnemonic Printing
// -----------------------------------------------------------------------------

print_mnemonic :: proc(b: ^strings.Builder, inst: ^Instruction, opts: ^Print_Options) {
    mnem_str := mnemonic_to_string(inst.mnemonic)

    // Determine if we need a size suffix
    // We add suffix when there's a memory operand and size isn't implicit from register
    suffix := get_size_suffix(inst)

    if opts.uppercase {
        for c in mnem_str { strings.write_byte(b, upper(u8(c))) }
        if suffix != 0 {
            strings.write_byte(b, '.')
            strings.write_byte(b, upper(suffix))
        }
    } else {
        strings.write_string(b, mnem_str)
        if suffix != 0 {
            strings.write_byte(b, '.')
            strings.write_byte(b, suffix)
        }
    }
}

print_mnemonic_decoded :: proc(b: ^strings.Builder, inst: ^Instruction, opts: ^Print_Options) {
    mnem_str := mnemonic_to_string(inst.mnemonic)

    // For decoded instructions, check for memory operands
    suffix: u8 = 0
    for i in 0..<inst.operand_count {
        if inst.ops[i].kind == .Memory {
            suffix = size_to_suffix(inst.ops[i].size)
            break
        }
    }

    if opts.uppercase {
        for c in mnem_str { strings.write_byte(b, upper(u8(c))) }
        if suffix != 0 {
            strings.write_byte(b, '.')
            strings.write_byte(b, upper(suffix))
        }
    } else {
        strings.write_string(b, mnem_str)
        if suffix != 0 {
            strings.write_byte(b, '.')
            strings.write_byte(b, suffix)
        }
    }
}

get_size_suffix :: proc(inst: ^Instruction) -> u8 {
    // Find memory operand
    for i in 0..<inst.operand_count {
        if inst.ops[i].kind == .Memory {
            return size_to_suffix(inst.ops[i].size)
        }
    }
    return 0
}

size_to_suffix :: proc(size: u8) -> u8 {
    switch size {
    case 1:  return 'b'  // byte
    case 2:  return 'w'  // word
    case 4:  return 'd'  // dword
    case 8:  return 'q'  // qword
    case 16: return 'x'  // xmmword
    case 32: return 'y'  // ymmword
    case 64: return 'z'  // zmmword
    case:    return 0
    }
}

upper :: #force_inline proc "contextless" (c: u8) -> u8 {
    return c >= 'a' && c <= 'z' ? c - 32 : c
}

// -----------------------------------------------------------------------------
// 9.4 Internal Operand Printing
// -----------------------------------------------------------------------------

print_operand :: proc(b: ^strings.Builder, op: ^Operand, opts: ^Print_Options) {
    switch op.kind {
    case .None:
        // Nothing
    case .Register:
        print_register(b, op.reg, opts)
    case .Memory:
        print_memory(b, op.mem, opts)
    case .Immediate:
        print_immediate(b, op.immediate, op.size, opts)
    case .Relative:
        print_relative(b, op.relative, op.size, opts)
    }
}

// -----------------------------------------------------------------------------
// 9.5 Internal Register Printing
// -----------------------------------------------------------------------------

print_register :: proc(b: ^strings.Builder, r: Register, opts: ^Print_Options) {
    name := register_name(r)
    if opts.uppercase {
        for c in name { strings.write_byte(b, upper(u8(c))) }
    } else {
        strings.write_string(b, name)
    }
}

register_name :: proc(r: Register) -> string {
    if r == NONE { return "???" }
    if r == RIP { return "rip" }

    class := reg_class(r)
    hw := reg_hw(r)

    switch class {
    case REG_GPR64:
        return hw < 16 ? REG_NAMES_GPR64[hw] : "???"
    case REG_GPR32:
        return hw < 16 ? REG_NAMES_GPR32[hw] : "???"
    case REG_GPR16:
        return hw < 16 ? REG_NAMES_GPR16[hw] : "???"
    case REG_GPR8:
        return hw < 16 ? REG_NAMES_GPR8[hw] : "???"
    case REG_GPR8H:
        idx := hw - 4
        return idx < 4 ? REG_NAMES_GPR8H[idx] : "???"
    case REG_XMM:
        return xmm_name(hw)
    case REG_YMM:
        return ymm_name(hw)
    case REG_ZMM:
        return zmm_name(hw)
    case REG_K:
        return hw < 8 ? REG_NAMES_K[hw] : "???"
    case REG_SEG:
        return hw < 6 ? REG_NAMES_SEG[hw] : "???"
    case REG_MM:
        return mm_name(hw)
    case REG_CR:
        return cr_name(hw)
    case REG_DR:
        return dr_name(hw)
    case REG_ST:
        return st_name(hw)
    case:
        return "???"
    }
}

// Vector register names
xmm_name :: proc(n: u8) -> string {
    @(static, rodata) names := [32]string{
        "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7",
        "xmm8", "xmm9", "xmm10", "xmm11", "xmm12", "xmm13", "xmm14", "xmm15",
        "xmm16", "xmm17", "xmm18", "xmm19", "xmm20", "xmm21", "xmm22", "xmm23",
        "xmm24", "xmm25", "xmm26", "xmm27", "xmm28", "xmm29", "xmm30", "xmm31",
    }
    return n < 32 ? names[n] : "???"
}

ymm_name :: proc(n: u8) -> string {
    @(static, rodata) names := [32]string{
        "ymm0", "ymm1", "ymm2", "ymm3", "ymm4", "ymm5", "ymm6", "ymm7",
        "ymm8", "ymm9", "ymm10", "ymm11", "ymm12", "ymm13", "ymm14", "ymm15",
        "ymm16", "ymm17", "ymm18", "ymm19", "ymm20", "ymm21", "ymm22", "ymm23",
        "ymm24", "ymm25", "ymm26", "ymm27", "ymm28", "ymm29", "ymm30", "ymm31",
    }
    return n < 32 ? names[n] : "???"
}

zmm_name :: proc(n: u8) -> string {
    @(static, rodata) names := [32]string{
        "zmm0", "zmm1", "zmm2", "zmm3", "zmm4", "zmm5", "zmm6", "zmm7",
        "zmm8", "zmm9", "zmm10", "zmm11", "zmm12", "zmm13", "zmm14", "zmm15",
        "zmm16", "zmm17", "zmm18", "zmm19", "zmm20", "zmm21", "zmm22", "zmm23",
        "zmm24", "zmm25", "zmm26", "zmm27", "zmm28", "zmm29", "zmm30", "zmm31",
    }
    return n < 32 ? names[n] : "???"
}

mm_name :: proc(n: u8) -> string {
    @(static, rodata) names := [8]string{"mm0", "mm1", "mm2", "mm3", "mm4", "mm5", "mm6", "mm7"}
    return n < 8 ? names[n] : "???"
}

cr_name :: proc(n: u8) -> string {
    @(static, rodata) names := [16]string{
        "cr0", "cr1", "cr2", "cr3", "cr4", "cr5", "cr6", "cr7",
        "cr8", "cr9", "cr10", "cr11", "cr12", "cr13", "cr14", "cr15",
    }
    return n < 16 ? names[n] : "???"
}

dr_name :: proc(n: u8) -> string {
    @(static, rodata) names := [8]string{"dr0", "dr1", "dr2", "dr3", "dr4", "dr5", "dr6", "dr7"}
    return n < 8 ? names[n] : "???"
}

st_name :: proc(n: u8) -> string {
    @(static, rodata) names := [8]string{"st0", "st1", "st2", "st3", "st4", "st5", "st6", "st7"}
    return n < 8 ? names[n] : "???"
}

// -----------------------------------------------------------------------------
// 9.6 Internal Memory Operand Printing
// -----------------------------------------------------------------------------

print_memory :: proc(b: ^strings.Builder, m: Mem, opts: ^Print_Options) {
    strings.write_byte(b, '[')

    has_content := false

    // RIP-relative
    if memory_is_rip_relative(m) {
        if opts.uppercase {
            strings.write_string(b, "RIP")
        } else {
            strings.write_string(b, "rip")
        }
        has_content = true

        displacement := memory_displacement(m)
        if displacement != 0 {
            if displacement > 0 {
                strings.write_string(b, " + ")
                print_hex(b, u64(displacement), opts)
            } else {
                strings.write_string(b, " - ")
                print_hex(b, u64(-displacement), opts)
            }
        }
    } else {
        // Base register
        if memory_has_base(m) {
            base := memory_base(m)
            print_register(b, base, opts)
            has_content = true
        }

        // Index register with scale
        if memory_has_index(m) {
            if has_content {
                strings.write_string(b, " + ")
            }
            index := memory_index(m)
            print_register(b, index, opts)

            scale := memory_scale(m)
            if scale > 1 {
                strings.write_byte(b, '*')
                strings.write_byte(b, '0' + scale)
            }
            has_content = true
        }

        // Displacement
        displacement := memory_displacement(m)
        if displacement != 0 || !has_content {
            if has_content {
                if displacement > 0 {
                    strings.write_string(b, " + ")
                    print_hex(b, u64(displacement), opts)
                } else {
                    strings.write_string(b, " - ")
                    print_hex(b, u64(-displacement), opts)
                }
            } else {
                // Absolute address
                print_hex(b, u64(transmute(u32)displacement), opts)
                has_content = true
            }
        }
    }

    strings.write_byte(b, ']')
}

// -----------------------------------------------------------------------------
// 9.7 Internal Immediate and Relative Printing
// -----------------------------------------------------------------------------

print_immediate :: proc(b: ^strings.Builder, immediate: i64, size: u8, opts: ^Print_Options) {
    // Small positive values: print as decimal
    if immediate >= 0 && immediate < 10 {
        strings.write_byte(b, '0' + u8(immediate))
        return
    }

    // Negative small values: print as signed decimal
    if immediate < 0 && immediate >= -9 {
        strings.write_byte(b, '-')
        strings.write_byte(b, '0' + u8(-immediate))
        return
    }

    // Otherwise print as hex
    if immediate < 0 {
        strings.write_byte(b, '-')
        print_hex(b, u64(-immediate), opts)
    } else {
        print_hex(b, u64(immediate), opts)
    }
}

print_relative :: proc(b: ^strings.Builder, relative: i64, size: u8, opts: ^Print_Options) {
    // Relative offset - print as signed hex offset
    if relative >= 0 {
        strings.write_byte(b, '+')
        print_hex(b, u64(relative), opts)
    } else {
        strings.write_byte(b, '-')
        print_hex(b, u64(-relative), opts)
    }
}

print_hex :: proc(b: ^strings.Builder, value: u64, opts: ^Print_Options) {
    strings.write_string(b, opts.hex_prefix)
    print_hex_digits(b, value, opts)
}

print_hex_digits :: proc(b: ^strings.Builder, value: u64, opts: ^Print_Options) {

    // Find the number of hex digits needed
    if value == 0 {
        strings.write_byte(b, '0')
        return
    }

    // Write digits in reverse order
    buf: [16]u8
    i := 0
    v := value
    for v > 0 {
        digit := u8(v & 0xF)
        buf[i] = digit < 10 ? '0' + digit : 'a' + digit - 10
        v >>= 4
        i += 1
    }

    // Reverse and write
    for j := i - 1; j >= 0; j -= 1 {
        c := buf[j]
        if opts.uppercase && c >= 'a' && c <= 'f' {
            c -= 32
        }
        strings.write_byte(b, c)
    }
}

// print_decimal: Print a decimal number (for label IDs)
print_decimal :: proc(b: ^strings.Builder, value: u32) {
    if value == 0 {
        strings.write_byte(b, '0')
        return
    }

    buf: [10]u8
    i := 0
    v := value
    for v > 0 {
        buf[i] = '0' + u8(v % 10)
        v /= 10
        i += 1
    }

    // Reverse and write
    for j := i - 1; j >= 0; j -= 1 {
        strings.write_byte(b, buf[j])
    }
}

// -----------------------------------------------------------------------------
// 9.9 Mnemonic to STring Conversion
// -----------------------------------------------------------------------------

mnemonic_to_string :: proc(m: Mnemonic) -> string {
    // Direct lookup table would be ideal, but for now use switch
    // In practice this could be a static array indexed by enum value

    #partial switch m {
    // Basic
    case .INVALID: return "???"
    case .MOV: return "mov"
    case .MOVABS: return "movabs"
    case .MOVZX: return "movzx"
    case .MOVSX: return "movsx"
    case .MOVSXD: return "movsxd"
    case .XCHG: return "xchg"
    case .PUSH: return "push"
    case .POP: return "pop"
    case .LEA: return "lea"

    // Arithmetic
    case .ADD: return "add"
    case .ADC: return "adc"
    case .SUB: return "sub"
    case .SBB: return "sbb"
    case .MUL: return "mul"
    case .IMUL: return "imul"
    case .DIV: return "div"
    case .IDIV: return "idiv"
    case .INC: return "inc"
    case .DEC: return "dec"
    case .NEG: return "neg"
    case .CMP: return "cmp"

    // Logical
    case .AND: return "and"
    case .OR: return "or"
    case .XOR: return "xor"
    case .NOT: return "not"
    case .TEST: return "test"

    // Shifts
    case .SHL: return "shl"
    case .SHR: return "shr"
    case .SAR: return "sar"
    case .ROL: return "rol"
    case .ROR: return "ror"
    case .RCL: return "rcl"
    case .RCR: return "rcr"
    case .SHLD: return "shld"
    case .SHRD: return "shrd"

    // Bit operations
    case .BT: return "bt"
    case .BTS: return "bts"
    case .BTR: return "btr"
    case .BTC: return "btc"
    case .BSF: return "bsf"
    case .BSR: return "bsr"
    case .POPCNT: return "popcnt"
    case .LZCNT: return "lzcnt"
    case .TZCNT: return "tzcnt"

    // Control flow
    case .JMP: return "jmp"
    case .JA: return "ja"
    case .JAE: return "jae"
    case .JB: return "jb"
    case .JBE: return "jbe"
    case .JC: return "jc"
    case .JE, .JZ: return "je"
    case .JG: return "jg"
    case .JGE: return "jge"
    case .JL: return "jl"
    case .JLE: return "jle"
    case .JNE, .JNZ: return "jne"
    case .JNO: return "jno"
    case .JNP: return "jnp"
    case .JNS: return "jns"
    case .JO: return "jo"
    case .JP: return "jp"
    case .JS: return "js"
    case .CALL: return "call"
    case .RET: return "ret"
    case .INT: return "int"
    case .INT3: return "int3"
    case .SYSCALL: return "syscall"
    case .SYSRET: return "sysret"

    // Conditional set
    case .SETA: return "seta"
    case .SETAE: return "setae"
    case .SETB: return "setb"
    case .SETBE: return "setbe"
    case .SETE, .SETZ: return "sete"
    case .SETG: return "setg"
    case .SETGE: return "setge"
    case .SETL: return "setl"
    case .SETLE: return "setle"
    case .SETNE, .SETNZ: return "setne"
    case .SETNO: return "setno"
    case .SETNP: return "setnp"
    case .SETNS: return "setns"
    case .SETO: return "seto"
    case .SETP: return "setp"
    case .SETS: return "sets"
    // Negative forms (aliases)
    case .SETNAE: return "setnae"
    case .SETNB: return "setnb"
    case .SETNBE: return "setnbe"
    case .SETNC: return "setnc"
    case .SETNG: return "setng"
    case .SETNGE: return "setnge"
    case .SETNL: return "setnl"
    case .SETNLE: return "setnle"
    case .SETNA: return "setna"

    // Conditional move
    case .CMOVA: return "cmova"
    case .CMOVAE: return "cmovae"
    case .CMOVB: return "cmovb"
    case .CMOVBE: return "cmovbe"
    case .CMOVE, .CMOVZ: return "cmove"
    case .CMOVG: return "cmovg"
    case .CMOVGE: return "cmovge"
    case .CMOVL: return "cmovl"
    case .CMOVLE: return "cmovle"
    case .CMOVNE, .CMOVNZ: return "cmovne"
    case .CMOVNO: return "cmovno"
    case .CMOVNP: return "cmovnp"
    case .CMOVNS: return "cmovns"
    case .CMOVO: return "cmovo"
    case .CMOVP: return "cmovp"
    case .CMOVS: return "cmovs"
    // Negative forms (aliases)
    case .CMOVNAE: return "cmovnae"
    case .CMOVNB: return "cmovnb"
    case .CMOVNBE: return "cmovnbe"
    case .CMOVC: return "cmovc"
    case .CMOVNC: return "cmovnc"
    case .CMOVNG: return "cmovng"
    case .CMOVNGE: return "cmovnge"
    case .CMOVNL: return "cmovnl"
    case .CMOVNLE: return "cmovnle"
    case .CMOVNA: return "cmovna"

    // Simple
    case .NOP: return "nop"
    case .HLT: return "hlt"
    case .WAIT: return "wait"
    case .UD2: return "ud2"
    case .CPUID: return "cpuid"
    case .RDTSC: return "rdtsc"
    case .RDTSCP: return "rdtscp"
    case .PAUSE: return "pause"
    case .LFENCE: return "lfence"
    case .SFENCE: return "sfence"
    case .MFENCE: return "mfence"

    // Conversion
    case .CBW: return "cbw"
    case .CWDE: return "cwde"
    case .CDQE: return "cdqe"
    case .CWD: return "cwd"
    case .CDQ: return "cdq"
    case .CQO: return "cqo"

    // SSE
    case .MOVAPS: return "movaps"
    case .MOVUPS: return "movups"
    case .MOVAPD: return "movapd"
    case .MOVUPD: return "movupd"
    case .MOVSS: return "movss"
    case .MOVSD_SSE: return "movsd"
    case .MOVDQA: return "movdqa"
    case .MOVDQU: return "movdqu"
    case .MOVQ: return "movq"
    case .MOVD: return "movd"
    case .ADDPS: return "addps"
    case .ADDPD: return "addpd"
    case .ADDSS: return "addss"
    case .ADDSD: return "addsd"
    case .SUBPS: return "subps"
    case .SUBPD: return "subpd"
    case .SUBSS: return "subss"
    case .SUBSD: return "subsd"
    case .MULPS: return "mulps"
    case .MULPD: return "mulpd"
    case .MULSS: return "mulss"
    case .MULSD: return "mulsd"
    case .DIVPS: return "divps"
    case .DIVPD: return "divpd"
    case .DIVSS: return "divss"
    case .DIVSD: return "divsd"
    case .SQRTPS: return "sqrtps"
    case .SQRTPD: return "sqrtpd"
    case .SQRTSS: return "sqrtss"
    case .SQRTSD: return "sqrtsd"
    case .ANDPS: return "andps"
    case .ANDPD: return "andpd"
    case .ORPS: return "orps"
    case .ORPD: return "orpd"
    case .XORPS: return "xorps"
    case .XORPD: return "xorpd"
    case .CMPPS: return "cmpps"
    case .CMPPD: return "cmppd"
    case .COMISS: return "comiss"
    case .COMISD: return "comisd"
    case .UCOMISS: return "ucomiss"
    case .UCOMISD: return "ucomisd"

    // VEX/AVX
    case .VMOVAPS: return "vmovaps"
    case .VMOVUPS: return "vmovups"
    case .VMOVAPD: return "vmovapd"
    case .VMOVUPD: return "vmovupd"
    case .VMOVSS: return "vmovss"
    case .VMOVSD: return "vmovsd"
    case .VMOVDQA: return "vmovdqa"
    case .VMOVDQU: return "vmovdqu"
    case .VMOVQ: return "vmovq"
    case .VMOVD: return "vmovd"
    case .VADDPS: return "vaddps"
    case .VADDPD: return "vaddpd"
    case .VADDSS: return "vaddss"
    case .VADDSD: return "vaddsd"
    case .VSUBPS: return "vsubps"
    case .VSUBPD: return "vsubpd"
    case .VSUBSS: return "vsubss"
    case .VSUBSD: return "vsubsd"
    case .VMULPS: return "vmulps"
    case .VMULPD: return "vmulpd"
    case .VMULSS: return "vmulss"
    case .VMULSD: return "vmulsd"
    case .VDIVPS: return "vdivps"
    case .VDIVPD: return "vdivpd"
    case .VDIVSS: return "vdivss"
    case .VDIVSD: return "vdivsd"
    case .VSQRTPS: return "vsqrtps"
    case .VSQRTPD: return "vsqrtpd"
    case .VSQRTSS: return "vsqrtss"
    case .VSQRTSD: return "vsqrtsd"
    case .VANDPS: return "vandps"
    case .VANDPD: return "vandpd"
    case .VORPS: return "vorps"
    case .VORPD: return "vorpd"
    case .VXORPS: return "vxorps"
    case .VXORPD: return "vxorpd"
    case .VCMPPS: return "vcmpps"
    case .VCMPPD: return "vcmppd"
    case .VCOMISS: return "vcomiss"
    case .VCOMISD: return "vcomisd"
    case .VUCOMISS: return "vucomiss"
    case .VUCOMISD: return "vucomisd"
    case .VZEROUPPER: return "vzeroupper"
    case .VZEROALL: return "vzeroall"

    // EVEX/AVX-512
    case .VMOVDQA32: return "vmovdqa32"
    case .VMOVDQA64: return "vmovdqa64"
    case .VMOVDQU8: return "vmovdqu8"
    case .VMOVDQU16: return "vmovdqu16"
    case .VMOVDQU32: return "vmovdqu32"
    case .VMOVDQU64: return "vmovdqu64"

    // Integer SIMD
    case .PADDB: return "paddb"
    case .PADDW: return "paddw"
    case .PADDD: return "paddd"
    case .PADDQ: return "paddq"
    case .PSUBB: return "psubb"
    case .PSUBW: return "psubw"
    case .PSUBD: return "psubd"
    case .PSUBQ: return "psubq"
    case .PMULLW: return "pmullw"
    case .PMULLD: return "pmulld"
    case .PAND: return "pand"
    case .PANDN: return "pandn"
    case .POR: return "por"
    case .PXOR: return "pxor"
    case .PSLLW: return "psllw"
    case .PSLLD: return "pslld"
    case .PSLLQ: return "psllq"
    case .PSRLW: return "psrlw"
    case .PSRLD: return "psrld"
    case .PSRLQ: return "psrlq"
    case .PSRAW: return "psraw"
    case .PSRAD: return "psrad"
    case .PCMPEQB: return "pcmpeqb"
    case .PCMPEQW: return "pcmpeqw"
    case .PCMPEQD: return "pcmpeqd"
    case .PCMPEQQ: return "pcmpeqq"
    case .PCMPGTB: return "pcmpgtb"
    case .PCMPGTW: return "pcmpgtw"
    case .PCMPGTD: return "pcmpgtd"
    case .PCMPGTQ: return "pcmpgtq"
    case .PSHUFB: return "pshufb"
    case .PSHUFD: return "pshufd"
    case .PSHUFHW: return "pshufhw"
    case .PSHUFLW: return "pshuflw"

    // VEX integer
    case .VPADDB: return "vpaddb"
    case .VPADDW: return "vpaddw"
    case .VPADDD: return "vpaddd"
    case .VPADDQ: return "vpaddq"
    case .VPSUBB: return "vpsubb"
    case .VPSUBW: return "vpsubw"
    case .VPSUBD: return "vpsubd"
    case .VPSUBQ: return "vpsubq"
    case .VPMULLW: return "vpmullw"
    case .VPMULLD: return "vpmulld"
    case .VPAND: return "vpand"
    case .VPANDN: return "vpandn"
    case .VPOR: return "vpor"
    case .VPXOR: return "vpxor"
    case .VPSLLW: return "vpsllw"
    case .VPSLLD: return "vpslld"
    case .VPSLLQ: return "vpsllq"
    case .VPSRLW: return "vpsrlw"
    case .VPSRLD: return "vpsrld"
    case .VPSRLQ: return "vpsrlq"
    case .VPSRAW: return "vpsraw"
    case .VPSRAD: return "vpsrad"
    case .VPCMPEQB: return "vpcmpeqb"
    case .VPCMPEQW: return "vpcmpeqw"
    case .VPCMPEQD: return "vpcmpeqd"
    case .VPCMPEQQ: return "vpcmpeqq"
    case .VPCMPGTB: return "vpcmpgtb"
    case .VPCMPGTW: return "vpcmpgtw"
    case .VPCMPGTD: return "vpcmpgtd"
    case .VPCMPGTQ: return "vpcmpgtq"
    case .VPSHUFB: return "vpshufb"
    case .VPSHUFD: return "vpshufd"
    case .VPSHUFHW: return "vpshufhw"
    case .VPSHUFLW: return "vpshuflw"

    // BMI
    case .ANDN: return "andn"
    case .BEXTR: return "bextr"
    case .BLSI: return "blsi"
    case .BLSMSK: return "blsmsk"
    case .BLSR: return "blsr"
    case .BZHI: return "bzhi"
    case .PDEP: return "pdep"
    case .PEXT: return "pext"
    case .RORX: return "rorx"
    case .SARX: return "sarx"
    case .SHLX: return "shlx"
    case .SHRX: return "shrx"
    case .MULX: return "mulx"

    // STring ops
    case .MOVSB: return "movsb"
    case .MOVSW: return "movsw"
    case .MOVSD: return "movsd"
    case .MOVSQ: return "movsq"
    case .STOSB: return "stosb"
    case .STOSW: return "stosw"
    case .STOSD: return "stosd"
    case .STOSQ: return "stosq"
    case .LODSB: return "lodsb"
    case .LODSW: return "lodsw"
    case .LODSD: return "lodsd"
    case .LODSQ: return "lodsq"
    case .SCASB: return "scasb"
    case .SCASW: return "scasw"
    case .SCASD: return "scasd"
    case .SCASQ: return "scasq"
    case .CMPSB: return "cmpsb"
    case .CMPSW: return "cmpsw"
    case .CMPSD: return "cmpsd"
    case .CMPSQ: return "cmpsq"

    // Flag ops
    case .CLC: return "clc"
    case .STC: return "stc"
    case .CMC: return "cmc"
    case .CLD: return "cld"
    case .STD: return "std"
    case .CLI: return "cli"
    case .STI: return "sti"
    case .LAHF: return "lahf"
    case .SAHF: return "sahf"
    case .PUSHF: return "pushf"
    case .PUSHFQ: return "pushfq"
    case .POPF: return "popf"
    case .POPFQ: return "popfq"

    // Misc
    case .LEAVE: return "leave"
    case .ENTER: return "enter"
    case .BSWAP: return "bswap"
    case .CMPXCHG: return "cmpxchg"
    case .CMPXCHG8B: return "cmpxchg8b"
    case .CMPXCHG16B: return "cmpxchg16b"
    case .XADD: return "xadd"
    case .CLFLUSH: return "clflush"
    case .CLFLUSHOPT: return "clflushopt"
    case .CLWB: return "clwb"
    case .PREFETCHT0: return "prefetcht0"
    case .PREFETCHT1: return "prefetcht1"
    case .PREFETCHT2: return "prefetcht2"
    case .PREFETCHNTA: return "prefetchnta"
    case .PREFETCHW: return "prefetchw"

    // Default: return enum name lowercased
    case:
        // Fallback - shouldn't happen for common instructions
        return "???"
    }
}

// =============================================================================
// SECTION: 9.10 BATCH PRINTING WITH LABELS
// =============================================================================
// =============================================================================
// SECTION: 9.10 Batch Disassembly Printer
// =============================================================================
//
// print: The single entry point for batch disassembly printing.
// Prints decoded instructions with labels, with optional token metadata for syntax highlighting.
//

// print: Print full disassembly of decoded instructions with optional token metadata.
//
// Parameters:
//   instructions - Decoded instructions from decode()
//   inst_info    - Instruction metadata from decode()
//   label_defs   - Label definitions from decode() (for resolving relative jumps to label names)
//   tokens       - Optional dynamic array to receive token metadata for syntax highlighting
//   opts         - Formatting options (nil = use defaults)
//   allocator    - Allocator for result string
//
// Returns:
//   Formatted disassembly string. Caller owns the string and must free it.
//   If tokens parameter is provided, it will be populated with Token structs.
//
print :: proc(
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Def,
    tokens:       ^[dynamic]Token = nil,
    opts:         ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,  // Optional: for named label output
    allocator := context.allocator,
) -> string {
    options := opts != nil ? opts^ : DEFAULT_PRINT_OPTIONS

    // Build reverse map from label ID to name if names provided
    id_to_name: map[u32]string
    if label_names != nil {
        id_to_name = make(map[u32]string, len(label_names), context.temp_allocator)
        for name, id in label_names {
            id_to_name[id] = name
        }
    }

    b := strings.builder_make(allocator)

    emit_token :: proc(tokens: ^[dynamic]Token, b: ^strings.Builder, kind: Token_Kind, instruction_index: u16, start: int) {
        if tokens != nil {
            length := strings.builder_len(b^) - start
            if length > 0 {
                append(tokens, Token{
                    offset = u32(start),
                    length = u16(length),
                    kind = kind,
                    instruction_index = instruction_index,
                })
            }
        }
    }

    for instruction_index in 0..<len(instructions) {
        inst := &instructions[instruction_index]
        info := &inst_info[instruction_index]

        // Check if there's a label at this offset
        for lbl_id in 0..<u32(len(label_defs)) {
            if label_defs[lbl_id] != LABEL_UNDEFINED && u32(label_defs[lbl_id]) == info.offset {
                // Print label definition
                start := strings.builder_len(b)
                if name, ok := id_to_name[lbl_id]; ok {
                    strings.write_string(&b, name)
                } else {
                    strings.write_string(&b, options.label_prefix)
                    print_decimal(&b, lbl_id)
                }
                strings.write_byte(&b, ':')
                emit_token(tokens, &b, .Label_Def, 0xFFFF, start)

                start = strings.builder_len(b)
                strings.write_string(&b, options.separator)
                emit_token(tokens, &b, .Newline, 0xFFFF, start)
                break
            }
        }

        // Print offset if requested, otherwise indent
        if options.show_offsets {
            start := strings.builder_len(b)
            print_hex(&b, u64(info.offset), &options)
            strings.write_byte(&b, ':')
            emit_token(tokens, &b, .Offset, u16(instruction_index), start)

            start = strings.builder_len(b)
            strings.write_byte(&b, ' ')
            emit_token(tokens, &b, .Whitespace, u16(instruction_index), start)
        } else if len(options.indent) > 0 {
            start := strings.builder_len(b)
            strings.write_string(&b, options.indent)
            emit_token(tokens, &b, .Whitespace, u16(instruction_index), start)
        }

        // Print mnemonic
        {
            start := strings.builder_len(b)
            print_mnemonic_decoded(&b, inst, &options)
            emit_token(tokens, &b, .Mnemonic, u16(instruction_index), start)
        }

        // Print operands
        for i in 0..<inst.operand_count {
            if i == 0 {
                start := strings.builder_len(b)
                strings.write_byte(&b, ' ')
                emit_token(tokens, &b, .Whitespace, u16(instruction_index), start)
            } else {
                start := strings.builder_len(b)
                strings.write_byte(&b, ',')
                emit_token(tokens, &b, .Punctuation, u16(instruction_index), start)
                if options.space_after_comma {
                    start = strings.builder_len(b)
                    strings.write_byte(&b, ' ')
                    emit_token(tokens, &b, .Whitespace, u16(instruction_index), start)
                }
            }

            op := &inst.ops[i]
            #partial switch op.kind {
            case .Register:
                start := strings.builder_len(b)
                print_register(&b, op.reg, &options)
                emit_token(tokens, &b, .Register, u16(instruction_index), start)

            case .Immediate:
                start := strings.builder_len(b)
                print_immediate(&b, op.immediate, op.size, &options)
                emit_token(tokens, &b, .Immediate, u16(instruction_index), start)

            case .Memory:
                print_memory_with_tokens(&b, op.mem, &options, tokens, u16(instruction_index))

            case .Relative:
                // Compute absolute target and check if it matches a label
                inst_end := i64(info.offset) + i64(inst.length)
                target := inst_end + op.relative

                // Find label at this target
                found_label: u32 = 0
                found_label_valid := false
                for lbl_id in 0..<u32(len(label_defs)) {
                    if label_defs[lbl_id] != LABEL_UNDEFINED && i64(label_defs[lbl_id]) == target {
                        found_label = lbl_id
                        found_label_valid = true
                        break
                    }
                }

                if found_label_valid {
                    start := strings.builder_len(b)
                    if name, ok := id_to_name[found_label]; ok {
                        strings.write_string(&b, name)
                    } else {
                        strings.write_string(&b, options.label_prefix)
                        print_decimal(&b, found_label)
                    }
                    emit_token(tokens, &b, .Label_Ref, u16(instruction_index), start)
                } else {
                    start := strings.builder_len(b)
                    print_relative(&b, op.relative, op.size, &options)
                    emit_token(tokens, &b, .Immediate, u16(instruction_index), start)
                }
            }
        }

        // Separator (newline by default)
        if len(options.separator) > 0 {
            start := strings.builder_len(b)
            strings.write_string(&b, options.separator)
            emit_token(tokens, &b, .Newline, u16(instruction_index), start)
        }
    }

    return strings.to_string(b)
}

// print_memory_with_tokens: Print memory operand with token metadata
print_memory_with_tokens :: proc(
    b: ^strings.Builder,
    m: Mem,
    opts: ^Print_Options,
    tokens: ^[dynamic]Token,
    instruction_index: u16,
) {
    emit_token :: proc(tokens: ^[dynamic]Token, b: ^strings.Builder, kind: Token_Kind, instruction_index: u16, start: int) {
        if tokens != nil {
            length := strings.builder_len(b^) - start
            if length > 0 {
                append(tokens, Token{
                    offset = u32(start),
                    length = u16(length),
                    kind = kind,
                    instruction_index = instruction_index,
                })
            }
        }
    }

    start := strings.builder_len(b^)
    strings.write_byte(b, '[')
    emit_token(tokens, b, .Memory_Bracket, instruction_index, start)

    has_content := false

    // RIP-relative
    if memory_is_rip_relative(m) {
        start = strings.builder_len(b^)
        if opts.uppercase {
            strings.write_string(b, "RIP")
        } else {
            strings.write_string(b, "rip")
        }
        emit_token(tokens, b, .Register, instruction_index, start)
        has_content = true

        displacement := memory_displacement(m)
        if displacement != 0 {
            start = strings.builder_len(b^)
            if displacement > 0 {
                strings.write_string(b, " + ")
            } else {
                strings.write_string(b, " - ")
            }
            emit_token(tokens, b, .Memory_Operator, instruction_index, start)

            start = strings.builder_len(b^)
            print_hex(b, u64(displacement > 0 ? displacement : -displacement), opts)
            emit_token(tokens, b, .Memory_Disp, instruction_index, start)
        }
    } else {
        // Base register
        if memory_has_base(m) {
            base := memory_base(m)
            start = strings.builder_len(b^)
            print_register(b, base, opts)
            emit_token(tokens, b, .Register, instruction_index, start)
            has_content = true
        }

        // Index register with scale
        if memory_has_index(m) {
            if has_content {
                start = strings.builder_len(b^)
                strings.write_string(b, " + ")
                emit_token(tokens, b, .Memory_Operator, instruction_index, start)
            }

            index := memory_index(m)
            start = strings.builder_len(b^)
            print_register(b, index, opts)
            emit_token(tokens, b, .Register, instruction_index, start)

            scale := memory_scale(m)
            if scale > 1 {
                start = strings.builder_len(b^)
                strings.write_byte(b, '*')
                emit_token(tokens, b, .Memory_Operator, instruction_index, start)

                start = strings.builder_len(b^)
                strings.write_byte(b, '0' + scale)
                emit_token(tokens, b, .Memory_Scale, instruction_index, start)
            }
            has_content = true
        }

        // Displacement
        displacement := memory_displacement(m)
        if displacement != 0 || !has_content {
            if has_content {
                start = strings.builder_len(b^)
                if displacement > 0 {
                    strings.write_string(b, " + ")
                } else {
                    strings.write_string(b, " - ")
                }
                emit_token(tokens, b, .Memory_Operator, instruction_index, start)

                start = strings.builder_len(b^)
                print_hex(b, u64(displacement > 0 ? displacement : -displacement), opts)
                emit_token(tokens, b, .Memory_Disp, instruction_index, start)
            } else {
                // Absolute address
                start = strings.builder_len(b^)
                print_hex(b, u64(transmute(u32)displacement), opts)
                emit_token(tokens, b, .Memory_Disp, instruction_index, start)
            }
        }
    }

    start = strings.builder_len(b^)
    strings.write_byte(b, ']')
    emit_token(tokens, b, .Memory_Bracket, instruction_index, start)
}

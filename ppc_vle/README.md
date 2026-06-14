# ppc_vle — PowerPC Variable Length Encoding

Sibling package to `ppc/` for Freescale's VLE extension, used in embedded
PowerPC e200 cores (automotive ECUs, STM SPC58x, NXP MPC5xxx).

VLE is a **variable-length** instruction set with both 16-bit (`se_*`) and
32-bit (`e_*`) instructions sharing some opcode space with standard PPC.
It is mutually exclusive with standard PPC mode (a chip runs in either
VLE-mode or BookE-mode).

## Coverage

- **222 / 222 entries** from binutils 2.44 PPCVLE
- All entries classified as `expected_unknown` for LLVM verification
  (LLVM 22 has no VLE support)
- 40 `se_*` 16-bit short instructions
- 178 `e_*` 32-bit instructions
- 4 EBD15 counter-decrement branches (E_BDNZ/BDNZL/BDZ/BDZL)

## Status

- ✅ Encoding table: complete from binutils (222 entries)
- ✅ Encoder: variable-length, emits 2 bytes for `se_*` and 4 bytes for `e_*`
- ✅ Decoder: variable-length, reads halfword first and tries 16-bit match;
  falls back to 32-bit by reading second halfword and combining
- ✅ Printer: lowercase canonical output with `_DOT` → `.` suffix translation
- ✅ Relocations: BRANCH_BD8 / BRANCH_BD15 / BRANCH_BD24 types defined

### Test results

| Test | Status |
|---|---|
| smoke | 6/6 |
| roundtrip | 8/8 (mixed 16-bit + 32-bit, encode→decode→re-encode) |
| printer | 6/6 |
| full_sweep | 222/222 round-trip stable (173 strict + 49 byte-stable aliases) |

### Files

```
ppc_vle/
├── encoding_types.odin   Mnemonic, Encoding, Mode, Feature, Encoding_Flags (short bit)
├── mnemonics.odin        222 enum members
├── encoding_table.odin   ENCODING_TABLE: [Mnemonic][]Encoding
├── registers.odin        GPR/CR/SPR (independent of ppc/)
├── operands.odin         Operand_Kind, Memory, Operand, builders
├── instructions.odin     Instruction struct + builders
├── reloc.odin            Relocation_Type, Relocation
├── encoder.odin          Variable-length encode + relocation resolver
├── decoder.odin          Variable-length decode (try 16-bit, fall back to 32-bit)
├── printer.odin          Canonical assembly printer
└── tests/
    ├── smoke.odin
    ├── roundtrip.odin
    ├── printer.odin
    └── full_sweep.odin
```

### Operand encoding

Per-form operand encoders are now implemented for the major forms:

- **16-bit forms**: `SE_R` (RX), `SE_RR` (RX, RY), `SE_IM5` (RX, UI5),
  `IM7` (RX, UI7), `SD4` (RZ, SE_SD, RX), `BD8` (B8 branch), `BD8IO`
  (BO16, BI16, B8), `EBD8IO` (B8 branch with baked BO/BI), `C`/`C_LK`
  (no operands)
- **32-bit forms**: `OP` (D-form loads/stores + e_add16i family),
  `BD15`/`EBD15`/`EBD15BI` (BO32, BI32, B15 displacement), `BD24` (B24),
  `I16A`/`I16L`/`IA16` (RT + RA + 16-bit imm), `LI20` (RT + 20-bit),
  `SCI8`/`SCI8BF` (8-bit split immediate), `X`/`EX` (X-form RT, RA, RB),
  `XL` (XL-form BO, BI), `M`/`MME` (mask form)

VLE 4-bit register encoding (16-register subset r0..r7 + r24..r31)
is handled by `encode_vle16_reg`/`decode_vle16_reg`.

Decoder uses mask-popcount sort so the most-specific form wins on
ambiguous matches (e.g. `E_BGE` outranks the generic `E_B` when their
bit patterns both match).

### Extensions (2026-06-14)

- **ELF relocation types**: 18 VLE-specific `R_PPC_VLE_*` reloc types from
  binutils 2.44 elf/ppc.h, with `elf_reloc_number()` mapping to ELF numbers.
  Includes REL8/REL15/REL24 PC-relative, LO16A/D + HI16A/D + HA16A/D
  immediate halves, SDA21 + SDAREL_* for small-data-area, ADDR20 absolute.
- **Decode dispatch tables** (`tools/gen_decode_tables.odin` →
  `decoding_tables.odin`): bucketed primary-opcode dispatch replacing the
  linear scan. Stats: SHORT 23/64 buckets (max=25); LONG 13/64 buckets
  (max=47). `try_decode` now uses the generated tables for O(1) primary
  + small linear scan within bucket.
- **Named e200 SPRs**: XER, LR, CTR, DEC, SRR0/1, PID, CSRR0/1, DEAR, ESR,
  IVPR, SPRG0-7, TBL/TBU, PIR, PVR, DBSR, DBCR0-2, IAC1-4, DAC1-2,
  IVOR0-15, SPEFSCR, L1CFG0/1, HID0/1. Available as both constants
  (`v.XER`, `v.LR`, etc.) and auto-named in printer output.
- **Class tag rebase**: changed `REG_SPR` from `0x0600` to `0x6000` to
  prevent class-tag/hardware-index collision for SPR numbers ≥ 512 (e.g.
  SPEFSCR=512). Class tag now at top nibble (`reg_class :: u16 & 0xF000`),
  12-bit hardware index in low 12 bits.

### Known limitations

- **LLVM verification**: LLVM 22 has no VLE support, so verification is not
  possible. Bit patterns are derived directly from binutils-2.44 PPCVLE
  opcode tables and have been cross-checked against the binutils-defined
  form macros.
- **Some uncommon forms still bake-everything**: `OPVUP`/`OPVUPRT`
  (e_mr, e_mtxer family) and a few rare patterns use bake-everything
  encoding; operand mutation is not yet supported for them.

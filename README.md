# rexcode

A high-performance x86-64 instruction encoder/decoder library written in Odin.

## Features

- **Encoder**: Assembles instructions to machine code with label resolution and relocation support
- **Decoder**: Disassembles machine code back to structured instructions
- **Printer**: Generates assembly text output with optional syntax highlighting tokens
- **Table-driven**: O(1) opcode lookup using pre-generated encoding/decoding tables
- **Comprehensive ISA coverage**: GPR, SSE, AVX, AVX-512, BMI, FMA, AES-NI, and more

## Performance

With `-o:speed -microarch:native -no-bounds-check`:
- Encoder: ~17 M instructions/sec (~56 MB/s)
- Decoder: ~16 M instructions/sec (~54 MB/s)

Measured on AMD Ryzen 3950X.

## Usage

```odin
import "x64"

// Build instructions
instructions := []x64.Instruction{
    x64.inst_r_r(.MOV, x64.RAX, x64.RDI),
    x64.inst_r_r(.ADD, x64.RAX, x64.RSI),
    x64.inst_none(.RET),
}

// Encode to machine code
code: [4096]u8
relocs: [dynamic]x64.Relocation
errors: [dynamic]x64.Error
result := x64.encode(instructions[:], nil, code[:], &relocs, &errors)
// result.byte_count contains the number of bytes written

// Decode back to instructions
decoded_insts: [dynamic]x64.Instruction
decoded_info: [dynamic]x64.Instruction_Info
decoded_labels: [dynamic]x64.Label_Definition
decode_errors: [dynamic]x64.Error
x64.decode(code[:result.byte_count], nil, &decoded_insts, &decoded_info, &decoded_labels, &decode_errors)

// Print disassembly to stdout
x64.print(decoded_insts[:], decoded_info[:], decoded_labels[:])

// Or get as string
disasm := x64.tprint(decoded_insts[:], decoded_info[:], decoded_labels[:])
```

## Instruction Builders

```odin
x64.inst_none(.RET)                                                      // No operands
x64.inst_r(.PUSH, x64.RAX)                                               // Single register
x64.inst_r_r(.MOV, x64.RAX, x64.RBX)                                     // Register to register
x64.inst_r_i(.MOV, x64.EAX, 42, 4)                                       // Immediate (with size)
x64.inst_r_r_r(.VADDPS, x64.XMM0, x64.XMM1, x64.XMM2)                    // 3-operand VEX
x64.inst_m_r(.MOV, x64.mem_base(x64.RSP), 8, x64.RAX)                    // Memory destination
x64.inst_r_m(.MOV, x64.RAX, x64.mem_base_displacement(x64.RBP, -8), 8)   // Memory source
x64.inst_rel(.JMP, label_id, 1)                                          // Relative branch
```

## Memory Operands

```odin
x64.mem_base(x64.RAX)                                  // [RAX]
x64.mem_base_displacement(x64.RBP, -16)                // [RBP - 16]
x64.mem_base_index(x64.RAX, x64.RCX, 4)                // [RAX + RCX*4]
x64.mem_base_index_displacement(x64.RAX, x64.RCX, 8, 32)  // [RAX + RCX*8 + 32]
x64.mem_rip_relative(0)                                // [RIP + disp]
```

## Labels

Labels enable forward/backward references in branches:

```odin
labels: [dynamic]x64.Label_Definition
instructions: [dynamic]x64.Instruction

loop := x64.label(&labels, &instructions)         // Define at current position
x64.emit_r(&instructions, .DEC, x64.RDI)
x64.emit_rel(&instructions, .JNZ, loop)

done := x64.label_forward(&labels)                // Reserve for forward ref
x64.emit_rel(&instructions, .JMP, done)
labels[done] = x64.Label_Definition(len(instructions))  // Define position

result := x64.encode(instructions[:], labels[:], code[:], &relocs, &errors)
```

For named labels, use `Label_Map`:

```odin
lm: x64.Label_Map
x64.label_map_init(&lm)
defer x64.label_map_destroy(&lm)

loop := x64.label_named(&lm, "loop", &instructions)
done := x64.label_reserve(&lm, "done")
// ... emit instructions ...
x64.label_set(&lm, "done", &instructions)

result := x64.encode(instructions[:], lm.labels[:], code[:], &relocs, &errors)
x64.print(decoded_insts[:], decoded_info[:], lm.labels[:], label_names = &lm.names)
```

## Running Tests

```sh
odin run tests
```

The test suite validates 66 tests with 2246 cases across integer, SSE, and AVX instructions.

## Project Structure

```
x64/
  encoder.odin          # Instruction encoder
  decoder.odin          # Instruction decoder
  printer.odin          # Disassembly output
  registers.odin        # Register definitions
  operands.odin         # Operand types (Memory, Immediate, etc.)
  instructions.odin     # Instruction type and builders
  labels.odin           # Label handling
  encoding_types.odin   # Shared encoding types
  encoding_table.odin   # Mnemonic -> encoding lookup
  decoding_tables.odin  # Opcode -> decoding lookup (generated)
  mnemonics.odin        # Mnemonic enum (generated)
  tests/
    test.odin           # Test suite
  tools/
    gen_decode_tables.odin  # Decoding table generator
    verify_tables.odin      # Table verification
```

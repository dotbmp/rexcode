# rexcode

A high-performance x86 (i386 + x86-64) instruction encoder/decoder library written in Odin.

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
import "x86"

// Build instructions
instructions := []x86.Instruction{
    x86.inst_r_r(.MOV, x86.RAX, x86.RDI),
    x86.inst_r_r(.ADD, x86.RAX, x86.RSI),
    x86.inst_none(.RET),
}

// Encode to machine code
code: [4096]u8
relocs: [dynamic]x86.Relocation
errors: [dynamic]x86.Error
result := x86.encode(instructions[:], nil, code[:], &relocs, &errors)
// result.byte_count contains the number of bytes written

// Decode back to instructions
decoded_insts: [dynamic]x86.Instruction
decoded_info: [dynamic]x86.Instruction_Info
decoded_labels: [dynamic]x86.Label_Definition
decode_errors: [dynamic]x86.Error
x86.decode(code[:result.byte_count], nil, &decoded_insts, &decoded_info, &decoded_labels, &decode_errors)

// Print disassembly to stdout
x86.print(decoded_insts[:], decoded_info[:], decoded_labels[:])

// Or get as string
disasm := x86.tprint(decoded_insts[:], decoded_info[:], decoded_labels[:])
```

## Instruction Builders

```odin
x86.inst_none(.RET)                                                      // No operands
x86.inst_r(.PUSH, x86.RAX)                                               // Single register
x86.inst_r_r(.MOV, x86.RAX, x86.RBX)                                     // Register to register
x86.inst_r_i(.MOV, x86.EAX, 42, 4)                                       // Immediate (with size)
x86.inst_r_r_r(.VADDPS, x86.XMM0, x86.XMM1, x86.XMM2)                    // 3-operand VEX
x86.inst_m_r(.MOV, x86.mem_base_only(x86.RSP), 8, x86.RAX)                    // Memory destination
x86.inst_r_m(.MOV, x86.RAX, x86.mem_base_disp(x86.RBP, -8), 8)   // Memory source
x86.inst_rel(.JMP, label_id, 1)                                          // Relative branch
```

## Memory Operands

```odin
x86.mem_base_only(x86.RAX)                                  // [RAX]
x86.mem_base_disp(x86.RBP, -16)                // [RBP - 16]
x86.mem_base_index(x86.RAX, x86.RCX, 4)                // [RAX + RCX*4]
x86.mem_base_index_disp(x86.RAX, x86.RCX, 8, 32)  // [RAX + RCX*8 + 32]
x86.mem_rip_disp(0)                                // [RIP + disp]
```

## Labels

Labels enable forward/backward references in branches:

```odin
labels: [dynamic]x86.Label_Definition
instructions: [dynamic]x86.Instruction

loop := x86.label(&labels, &instructions)         // Define at current position
x86.emit_r(&instructions, .DEC, x86.RDI)
x86.emit_rel(&instructions, .JNZ, loop)

done := x86.label_forward(&labels)                // Reserve for forward ref
x86.emit_rel(&instructions, .JMP, done)
labels[done] = x86.Label_Definition(len(instructions))  // Define position

result := x86.encode(instructions[:], labels[:], code[:], &relocs, &errors)
```

For named labels, use `Label_Map`:

```odin
lm: x86.Label_Map
x86.label_map_init(&lm)
defer x86.label_map_destroy(&lm)

loop := x86.label_named(&lm, "loop", &instructions)
done := x86.label_reserve(&lm, "done")
// ... emit instructions ...
x86.label_set(&lm, "done", &instructions)

result := x86.encode(instructions[:], lm.labels[:], code[:], &relocs, &errors)
x86.print(decoded_insts[:], decoded_info[:], lm.labels[:], label_names = &lm.names)
```

## Running Tests

```sh
odin run tests
```

The test suite validates 66 tests with 2246 cases across integer, SSE, and AVX instructions.

## Project Structure

```
x86/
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

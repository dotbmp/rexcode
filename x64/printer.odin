package x64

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
import "core:reflect"
import "core:io"
import "core:os"

// -----------------------------------------------------------------------------
// 9.1 Printer Configuration
// -----------------------------------------------------------------------------

// Token_Kind identifies the type of each printed element for syntax highlighting
Token_Kind :: enum u8 {
    WHITESPACE,      // Spaces, tabs, indentation
    NEWLINE,         // Line breaks
    LABEL_DEF,       // Label definition (e.g., ".L1:")
    LABEL_REF,       // Label reference in operand (e.g., ".L1")
    OFFSET,          // Byte offset (e.g., "0x10:")
    MNEMONIC,        // Instruction mnemonic (e.g., "mov", "add")
    REGISTER,        // Register name (e.g., "rax", "xmm0")
    IMMEDIATE,       // Immediate value (e.g., "0x42", "123")
    MEMORY_BRACKET,  // '[' or ']'
    MEMORY_OPERATOR, // '+', '-', '*' in memory operands
    MEMORY_DISP,     // Displacement in memory operand
    MEMORY_SCALE,    // Scale factor in memory operand
    PUNCTUATION,     // Comma separator, colon
    COMMENT,         // Comments (if any)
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
// 9.2 Enum-to-String Utilities
// -----------------------------------------------------------------------------

mnemonic_to_string :: proc(m: Mnemonic, lowercase: bool) -> string {
    #partial switch m {
    case .INVALID: return "???"
    case .MOVSD_SSE: return lowercase ? "movsd" : "MOVSD"
    }
    if name, ok := reflect.enum_name_from_value(m); ok {
        return lowercase ? strings.to_lower(name, context.temp_allocator) : name
    }
    return "???"
}

token_kind_to_string :: proc(k: Token_Kind) -> string {
    if name, ok := reflect.enum_name_from_value(k); ok {
        return name
    }
    return "???"
}

register_name :: proc(r: Register, lowercase: bool) -> string {
    if r == NONE { return "???" }
    if r == RIP { return lowercase ? "rip" : "RIP" }

    class := reg_class(r)
    hw := reg_hw(r)

    name: string
    ok: bool

    switch class {
    case REG_GPR64: name, ok = reflect.enum_name_from_value(GPR64(hw))
    case REG_GPR32: name, ok = reflect.enum_name_from_value(GPR32(hw))
    case REG_GPR16: name, ok = reflect.enum_name_from_value(GPR16(hw))
    case REG_GPR8:  name, ok = reflect.enum_name_from_value(GPR8(hw))
    case REG_GPR8H: name, ok = reflect.enum_name_from_value(GPR8H(hw))
    case REG_XMM:   name, ok = reflect.enum_name_from_value(XMM(hw))
    case REG_YMM:   name, ok = reflect.enum_name_from_value(YMM(hw))
    case REG_ZMM:   name, ok = reflect.enum_name_from_value(ZMM(hw))
    case REG_K:     name, ok = reflect.enum_name_from_value(KREG(hw))
    case REG_SEG:   name, ok = reflect.enum_name_from_value(SREG(hw))
    case REG_MM:    name, ok = reflect.enum_name_from_value(MM(hw))
    case REG_CR:    name, ok = reflect.enum_name_from_value(CREG(hw))
    case REG_DR:    name, ok = reflect.enum_name_from_value(DREG(hw))
    case REG_ST:    name, ok = reflect.enum_name_from_value(ST(hw))
    case REG_BND:   name, ok = reflect.enum_name_from_value(BND(hw))
    case:           return "???"
    }

    if !ok { return "???" }
    return lowercase ? strings.to_lower(name, context.temp_allocator) : name
}

// -----------------------------------------------------------------------------
// 9.3 Internal Mnemonic Printing
// -----------------------------------------------------------------------------

print_mnemonic :: proc(sb: ^strings.Builder, inst: ^Instruction, options: ^Print_Options) {
    strings.write_string(sb, mnemonic_to_string(inst.mnemonic, !options.uppercase))
    for i in 0..<inst.operand_count {
        if inst.ops[i].kind == .MEMORY {
            suffix := size_to_suffix(inst.ops[i].size)
            if suffix != 0 {
                strings.write_byte(sb, '.')
                strings.write_byte(sb, options.uppercase ? suffix - 32 : suffix)
            }
            break
        }
    }
}

size_to_suffix :: proc(size: u8) -> u8 {
    switch size {
    case 1:  return 'b'
    case 2:  return 'w'
    case 4:  return 'd'
    case 8:  return 'q'
    case 16: return 'x'
    case 32: return 'y'
    case 64: return 'z'
    case:    return 0
    }
}

// -----------------------------------------------------------------------------
// 9.4 Internal Operand Printing
// -----------------------------------------------------------------------------

print_operand :: proc(sb: ^strings.Builder, op: ^Operand, options: ^Print_Options) {
    switch op.kind {
    case .NONE:      // Nothing
    case .REGISTER:  print_register(sb, op.reg, options)
    case .MEMORY:    print_memory(sb, op.mem, options)
    case .IMMEDIATE: print_immediate(sb, op.immediate, op.size, options)
    case .RELATIVE:  print_relative(sb, op.relative, op.size, options)
    }
}

// -----------------------------------------------------------------------------
// 9.5 Internal Register Printing
// -----------------------------------------------------------------------------

print_register :: proc(sb: ^strings.Builder, r: Register, options: ^Print_Options) {
    strings.write_string(sb, register_name(r, !options.uppercase))
}

// -----------------------------------------------------------------------------
// 9.6 Internal Memory Operand Printing
// -----------------------------------------------------------------------------

print_memory :: proc(sb: ^strings.Builder, m: Memory, options: ^Print_Options) {
    strings.write_byte(sb, '[')

    has_content := false

    // RIP-relative
    if mem_is_rip_relative(m) {
        if options.uppercase {
            strings.write_string(sb, "RIP")
        } else {
            strings.write_string(sb, "rip")
        }
        has_content = true

        displacement := m.displacement
        if displacement != 0 {
            if displacement > 0 {
                strings.write_string(sb, " + ")
                print_hex(sb, u64(displacement), options)
            } else {
                strings.write_string(sb, " - ")
                print_hex(sb, u64(-displacement), options)
            }
        }
    } else {
        // Base register
        if mem_has_base(m) {
            base := mem_base(m)
            print_register(sb, base, options)
            has_content = true
        }

        // Index register with scale
        if mem_has_index(m) {
            if has_content {
                strings.write_string(sb, " + ")
            }
            index := mem_index(m)
            print_register(sb, index, options)

            scale := mem_scale(m)
            if scale > 1 {
                strings.write_byte(sb, '*')
                strings.write_byte(sb, '0' + scale)
            }
            has_content = true
        }

        // Displacement
        displacement := m.displacement
        if displacement != 0 || !has_content {
            if has_content {
                if displacement > 0 {
                    strings.write_string(sb, " + ")
                    print_hex(sb, u64(displacement), options)
                } else {
                    strings.write_string(sb, " - ")
                    print_hex(sb, u64(-displacement), options)
                }
            } else {
                // Absolute address
                print_hex(sb, u64(transmute(u32)displacement), options)
                has_content = true
            }
        }
    }

    strings.write_byte(sb, ']')
}

// -----------------------------------------------------------------------------
// 9.7 Internal Immediate and Relative Printing
// -----------------------------------------------------------------------------

print_immediate :: proc(sb: ^strings.Builder, immediate: i64, size: u8, options: ^Print_Options) {
    // Small positive values: print as decimal
    if immediate >= 0 && immediate < 10 {
        strings.write_byte(sb, '0' + u8(immediate))
        return
    }

    // Negative small values: print as signed decimal
    if immediate < 0 && immediate >= -9 {
        strings.write_byte(sb, '-')
        strings.write_byte(sb, '0' + u8(-immediate))
        return
    }

    // Otherwise print as hex
    if immediate < 0 {
        strings.write_byte(sb, '-')
        print_hex(sb, u64(-immediate), options)
    } else {
        print_hex(sb, u64(immediate), options)
    }
}

print_relative :: proc(sb: ^strings.Builder, relative: i64, size: u8, options: ^Print_Options) {
    // Relative offset - print as signed hex offset
    if relative >= 0 {
        strings.write_byte(sb, '+')
        print_hex(sb, u64(relative), options)
    } else {
        strings.write_byte(sb, '-')
        print_hex(sb, u64(-relative), options)
    }
}

print_hex :: proc(sb: ^strings.Builder, value: u64, options: ^Print_Options) {
    strings.write_string(sb, options.hex_prefix)
    print_hex_digits(sb, value, options)
}

print_hex_digits :: proc(sb: ^strings.Builder, value: u64, options: ^Print_Options) {

    // Find the number of hex digits needed
    if value == 0 {
        strings.write_byte(sb, '0')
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
        if options.uppercase && c >= 'a' && c <= 'f' {
            c -= 32
        }
        strings.write_byte(sb, c)
    }
}

// print_decimal: Print a decimal number (for label IDs)
print_decimal :: proc(sb: ^strings.Builder, value: u32) {
    if value == 0 {
        strings.write_byte(sb, '0')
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
        strings.write_byte(sb, buf[j])
    }
}

// -----------------------------------------------------------------------------
// 9.8 Batch Disassembly Printer
// -----------------------------------------------------------------------------
sbprint :: proc(
    sb:           ^strings.Builder,
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Definition,
    tokens:       ^[dynamic]Token = nil,
    options:      ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,  // Optional: for named label output
) {
    options := options != nil ? options^ : DEFAULT_PRINT_OPTIONS

    // Build reverse map from label ID to name if names provided
    id_to_name: map[u32]string
    if label_names != nil {
        id_to_name = make(map[u32]string, len(label_names), context.temp_allocator)
        for name, id in label_names {
            id_to_name[id] = name
        }
    }

    emit_token :: proc(tokens: ^[dynamic]Token, sb: ^strings.Builder, kind: Token_Kind, instruction_index: u16, start: int) {
        if tokens != nil {
            length := strings.builder_len(sb^) - start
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
        for label_id in 0..<u32(len(label_defs)) {
            if label_defs[label_id] != LABEL_UNDEFINED && u32(label_defs[label_id]) == info.offset {
                // Print label definition
                start := strings.builder_len(sb^)
                if name, ok := id_to_name[label_id]; ok {
                    strings.write_string(sb, name)
                } else {
                    strings.write_string(sb, options.label_prefix)
                    print_decimal(sb, label_id)
                }
                strings.write_byte(sb, ':')
                emit_token(tokens, sb, .LABEL_DEF, 0xFFFF, start)

                start = strings.builder_len(sb^)
                strings.write_string(sb, options.separator)
                emit_token(tokens, sb, .NEWLINE, 0xFFFF, start)
                break
            }
        }

        // Print offset if requested, otherwise indent
        if options.show_offsets {
            start := strings.builder_len(sb^)
            print_hex(sb, u64(info.offset), &options)
            strings.write_byte(sb, ':')
            emit_token(tokens, sb, .OFFSET, u16(instruction_index), start)

            start = strings.builder_len(sb^)
            strings.write_byte(sb, ' ')
            emit_token(tokens, sb, .WHITESPACE, u16(instruction_index), start)
        } else if len(options.indent) > 0 {
            start := strings.builder_len(sb^)
            strings.write_string(sb, options.indent)
            emit_token(tokens, sb, .WHITESPACE, u16(instruction_index), start)
        }

        // Print mnemonic
        {
            start := strings.builder_len(sb^)
            print_mnemonic(sb, inst, &options)
            emit_token(tokens, sb, .MNEMONIC, u16(instruction_index), start)
        }

        // Print operands
        for i in 0..<inst.operand_count {
            if i == 0 {
                start := strings.builder_len(sb^)
                strings.write_byte(sb, ' ')
                emit_token(tokens, sb, .WHITESPACE, u16(instruction_index), start)
            } else {
                start := strings.builder_len(sb^)
                strings.write_byte(sb, ',')
                emit_token(tokens, sb, .PUNCTUATION, u16(instruction_index), start)
                if options.space_after_comma {
                    start = strings.builder_len(sb^)
                    strings.write_byte(sb, ' ')
                    emit_token(tokens, sb, .WHITESPACE, u16(instruction_index), start)
                }
            }

            op := &inst.ops[i]
            #partial switch op.kind {
            case .REGISTER:
                start := strings.builder_len(sb^)
                print_register(sb, op.reg, &options)
                emit_token(tokens, sb, .REGISTER, u16(instruction_index), start)

            case .IMMEDIATE:
                start := strings.builder_len(sb^)
                print_immediate(sb, op.immediate, op.size, &options)
                emit_token(tokens, sb, .IMMEDIATE, u16(instruction_index), start)

            case .MEMORY:
                print_memory_with_tokens(sb, op.mem, &options, tokens, u16(instruction_index))

            case .RELATIVE:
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
                    start := strings.builder_len(sb^)
                    if name, ok := id_to_name[found_label]; ok {
                        strings.write_string(sb, name)
                    } else {
                        strings.write_string(sb, options.label_prefix)
                        print_decimal(sb, found_label)
                    }
                    emit_token(tokens, sb, .LABEL_REF, u16(instruction_index), start)
                } else {
                    start := strings.builder_len(sb^)
                    print_relative(sb, op.relative, op.size, &options)
                    emit_token(tokens, sb, .IMMEDIATE, u16(instruction_index), start)
                }
            }
        }

        // Separator (newline by default)
        if len(options.separator) > 0 {
            start := strings.builder_len(sb^)
            strings.write_string(sb, options.separator)
            emit_token(tokens, sb, .NEWLINE, u16(instruction_index), start)
        }
    }
}

// print_memory_with_tokens: Print memory operand with token metadata
print_memory_with_tokens :: proc(
    sb: ^strings.Builder,
    m: Memory,
    options: ^Print_Options,
    tokens: ^[dynamic]Token,
    instruction_index: u16,
) {
    emit_token :: proc(tokens: ^[dynamic]Token, sb: ^strings.Builder, kind: Token_Kind, instruction_index: u16, start: int) {
        if tokens != nil {
            length := strings.builder_len(sb^) - start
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

    start := strings.builder_len(sb^)
    strings.write_byte(sb, '[')
    emit_token(tokens, sb, .MEMORY_BRACKET, instruction_index, start)

    has_content := false

    // RIP-relative
    if mem_is_rip_relative(m) {
        start = strings.builder_len(sb^)
        if options.uppercase {
            strings.write_string(sb, "RIP")
        } else {
            strings.write_string(sb, "rip")
        }
        emit_token(tokens, sb, .REGISTER, instruction_index, start)
        has_content = true

        displacement := m.displacement
        if displacement != 0 {
            start = strings.builder_len(sb^)
            if displacement > 0 {
                strings.write_string(sb, " + ")
            } else {
                strings.write_string(sb, " - ")
            }
            emit_token(tokens, sb, .MEMORY_OPERATOR, instruction_index, start)

            start = strings.builder_len(sb^)
            print_hex(sb, u64(displacement > 0 ? displacement : -displacement), options)
            emit_token(tokens, sb, .MEMORY_DISP, instruction_index, start)
        }
    } else {
        // Base register
        if mem_has_base(m) {
            base := mem_base(m)
            start = strings.builder_len(sb^)
            print_register(sb, base, options)
            emit_token(tokens, sb, .REGISTER, instruction_index, start)
            has_content = true
        }

        // Index register with scale
        if mem_has_index(m) {
            if has_content {
                start = strings.builder_len(sb^)
                strings.write_string(sb, " + ")
                emit_token(tokens, sb, .MEMORY_OPERATOR, instruction_index, start)
            }

            index := mem_index(m)
            start = strings.builder_len(sb^)
            print_register(sb, index, options)
            emit_token(tokens, sb, .REGISTER, instruction_index, start)

            scale := mem_scale(m)
            if scale > 1 {
                start = strings.builder_len(sb^)
                strings.write_byte(sb, '*')
                emit_token(tokens, sb, .MEMORY_OPERATOR, instruction_index, start)

                start = strings.builder_len(sb^)
                strings.write_byte(sb, '0' + scale)
                emit_token(tokens, sb, .MEMORY_SCALE, instruction_index, start)
            }
            has_content = true
        }

        // Displacement
        displacement := m.displacement
        if displacement != 0 || !has_content {
            if has_content {
                start = strings.builder_len(sb^)
                if displacement > 0 {
                    strings.write_string(sb, " + ")
                } else {
                    strings.write_string(sb, " - ")
                }
                emit_token(tokens, sb, .MEMORY_OPERATOR, instruction_index, start)

                start = strings.builder_len(sb^)
                print_hex(sb, u64(displacement > 0 ? displacement : -displacement), options)
                emit_token(tokens, sb, .MEMORY_DISP, instruction_index, start)
            } else {
                // Absolute address
                start = strings.builder_len(sb^)
                print_hex(sb, u64(transmute(u32)displacement), options)
                emit_token(tokens, sb, .MEMORY_DISP, instruction_index, start)
            }
        }
    }

    start = strings.builder_len(sb^)
    strings.write_byte(sb, ']')
    emit_token(tokens, sb, .MEMORY_BRACKET, instruction_index, start)
}

// -----------------------------------------------------------------------------
// 9.9 Print Function Variants
// -----------------------------------------------------------------------------

// sbprintln: Print instructions to string builder with trailing newline
sbprintln :: proc(
    sb:           ^strings.Builder,
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Definition,
    tokens:       ^[dynamic]Token = nil,
    options:      ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,
) {
    #force_inline sbprint(sb, instructions, inst_info, label_defs, tokens, options, label_names)
    strings.write_byte(sb, '\n')
}

// print: Print instructions to stdout
print :: proc(
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Definition,
    tokens:       ^[dynamic]Token = nil,
    options:      ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,
) {
    sb := strings.builder_make(context.temp_allocator)
    #force_inline sbprint(&sb, instructions, inst_info, label_defs, tokens, options, label_names)
    result := strings.to_string(sb)
    os.write_string(os.stdout, result)
}

// println: Print instructions to stdout with trailing newline
println :: proc(
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Definition,
    tokens:       ^[dynamic]Token = nil,
    options:      ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,
) {
    sb := strings.builder_make(context.temp_allocator)
    #force_inline sbprintln(&sb, instructions, inst_info, label_defs, tokens, options, label_names)
    result := strings.to_string(sb)
    os.write_string(os.stdout, result)
}

// aprint: Print instructions to an allocated string
aprint :: proc(
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Definition,
    tokens:       ^[dynamic]Token = nil,
    options:      ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,
    allocator := context.allocator,
) -> string {
    sb := strings.builder_make(allocator)
    #force_inline sbprint(&sb, instructions, inst_info, label_defs, tokens, options, label_names)
    result := strings.to_string(sb)
    return result
}

// aprintln: Print instructions to an allocated string with trailing newline
aprintln :: proc(
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Definition,
    tokens:       ^[dynamic]Token = nil,
    options:      ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,
    allocator := context.allocator,
) -> string {
    sb := strings.builder_make(allocator)
    #force_inline sbprintln(&sb, instructions, inst_info, label_defs, tokens, options, label_names)
    result := strings.to_string(sb)
    return result
}

// tprint: Print instructions to a string using the temp allocator
tprint :: proc(
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Definition,
    tokens:       ^[dynamic]Token = nil,
    options:      ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,
    allocator := context.temp_allocator,
) -> string {
    sb := strings.builder_make(allocator)
    #force_inline sbprint(&sb, instructions, inst_info, label_defs, tokens, options, label_names)
    result := strings.to_string(sb)
    return result
}

// tprintln: Print instructions to a string using the temp allocator with temp allocator
tprintln :: proc(
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Definition,
    tokens:       ^[dynamic]Token = nil,
    options:      ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,
    allocator := context.temp_allocator,
) -> string {
    sb := strings.builder_make(allocator)
    #force_inline sbprintln(&sb, instructions, inst_info, label_defs, tokens, options, label_names)
    result := strings.to_string(sb)
    return result
}

// bprint: Print instructions to a byte buffer
bprint :: #force_inline proc(
    buf:          []u8,
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Definition,
    tokens:       ^[dynamic]Token = nil,
    options:      ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,
) -> string {
    sb := strings.builder_from_slice(buf)
    #force_inline sbprint(&sb, instructions, inst_info, label_defs, tokens, options, label_names)
    result := strings.to_string(sb)
    return result
}

// bprintln: Print instructions to a byte buffer with trailing newline
bprintln :: proc(
    buf:          []u8,
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Definition,
    tokens:       ^[dynamic]Token = nil,
    options:      ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,
) -> string {
    sb := strings.builder_from_slice(buf)
    #force_inline sbprintln(&sb, instructions, inst_info, label_defs, tokens, options, label_names)
    result := strings.to_string(sb)
    return result
}

// fprint: Print instructions to a file handle
fprint :: proc(
    fd:           os.Handle,
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Definition,
    tokens:       ^[dynamic]Token = nil,
    options:      ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,
) {
    sb := strings.builder_make(context.temp_allocator)
    #force_inline sbprint(&sb, instructions, inst_info, label_defs, tokens, options, label_names)
    result := strings.to_string(sb)
    os.write_string(fd, result)
}

// fprintln: Print instructions to a file handle with trailing newline
fprintln :: proc(
    fd:           os.Handle,
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Definition,
    tokens:       ^[dynamic]Token = nil,
    options:      ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,
) {
    sb := strings.builder_make(context.temp_allocator)
    #force_inline sbprintln(&sb, instructions, inst_info, label_defs, tokens, options, label_names)
    result := strings.to_string(sb)
    os.write_string(fd, result)
}

// wprint: Print instructions to an io.Writer
wprint :: #force_inline proc(
    w:            io.Writer,
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Definition,
    tokens:       ^[dynamic]Token = nil,
    options:      ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,
) {
    sb := strings.builder_make(context.temp_allocator)
    sbprint(&sb, instructions, inst_info, label_defs, tokens, options, label_names)
    result := strings.to_string(sb)
    io.write_string(w, result)
}

// wprintln: Print instructions to an io.Writer with trailing newline
wprintln :: #force_inline proc(
    w:            io.Writer,
    instructions: []Instruction,
    inst_info:    []Instruction_Info,
    label_defs:   []Label_Definition,
    tokens:       ^[dynamic]Token = nil,
    options:      ^Print_Options = nil,
    label_names:  ^map[string]u32 = nil,
) {
    sb := strings.builder_make(context.temp_allocator)
    sbprintln(&sb, instructions, inst_info, label_defs, tokens, options, label_names)
    result := strings.to_string(sb)
    io.write_string(w, result)
}

package x64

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
    NONE = 0,
    REL8,    // 8-bit PC-relative (short jump)
    REL32,   // 32-bit PC-relative (call, jmp, RIP-relative)
    ABS32,   // 32-bit absolute address
    ABS64,   // 64-bit absolute address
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
// SECTION: 7.4 Error Types (unified for encoder and decoder)
// -----------------------------------------------------------------------------

Error_Code :: enum u8 {
    NONE = 0,
    // Encoding errors
    INVALID_MNEMONIC,
    NO_MATCHING_ENCODING,
    OPERAND_MISMATCH,
    IMMEDIATE_OUT_OF_RANGE,
    BUFFER_OVERFLOW,
    LABEL_OUT_OF_RANGE,
    INVALID_OPERAND_COUNT,       // operand_count > 4 or doesn't match operands
    // Decoding errors
    BUFFER_TOO_SHORT,
    INVALID_OPCODE,
    INVALID_MODRM,
    INVALID_SIB,
    INVALID_PREFIX,
    INVALID_VEX,
    INVALID_EVEX,
    TOO_MANY_PREFIXES,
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
            append(errors, Error{u32(instruction_index), .INVALID_OPERAND_COUNT, {}})
            has_errors = true
            continue
        }

        // Check buffer space
        if code_pos + MAX_INST_SIZE > u32(len(code)) {
            append(errors, Error{u32(instruction_index), .BUFFER_OVERFLOW, {}})
            has_errors = true
            continue
        }

        // Find matching encoding from table (O(1) mnemonic lookup)
        encodings := ENCODING_TABLE[inst.mnemonic]
        if len(encodings) == 0 {
            append(errors, Error{u32(instruction_index), .INVALID_MNEMONIC, {}})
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
            append(errors, Error{u32(instruction_index), .NO_MATCHING_ENCODING, {}})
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
        case .REP:   out[pos] = 0xF3; pos += 1
        case .REPNE: out[pos] = 0xF2; pos += 1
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
                case .REG:
                    if user_op.kind == .REGISTER && reg_needs_rex(user_op.reg) { r = 0 }
                case .MR:
                    if user_op.kind == .REGISTER {
                        if reg_needs_rex(user_op.reg) { b = 0 }
                    } else if user_op.kind == .MEMORY {
                        m := user_op.mem
                        if memory_has_base(m) && memory_base_ext(m) { b = 0 }
                        if memory_has_index(m) && memory_index_ext(m) { x = 0 }
                    }
                case .VVVV:
                    if user_op.kind == .REGISTER { vvvv = ~reg_hw(user_op.reg) & 0xF }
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
                case .REG:
                    if user_op.kind == .REGISTER {
                        hw := reg_hw(user_op.reg)
                        if hw >= 8 { r = 0 }
                        if hw >= 16 { rr = 0 }
                    }
                case .MR:
                    if user_op.kind == .REGISTER {
                        hw := reg_hw(user_op.reg)
                        if hw >= 8 { b = 0 }
                    } else if user_op.kind == .MEMORY {
                        m := user_op.mem
                        if memory_has_base(m) && memory_base_ext(m) { b = 0 }
                        if memory_has_index(m) && memory_index_ext(m) { x = 0 }
                        if user_op.flags.broadcast != .NONE { bb = 1 }
                    }
                case .VVVV:
                    if user_op.kind == .REGISTER {
                        hw := reg_hw(user_op.reg)
                        vvvv = ~hw & 0xF
                        if hw >= 16 { vvv = 0 }
                    }
                case .AAA:
                    if user_op.kind == .REGISTER { aaa = reg_hw(user_op.reg) & 0x7 }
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
                if inst.ops[i].kind == .REGISTER && reg_class(inst.ops[i].reg) == REG_GPR16 {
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
                if enc.enc[i] == .NONE { continue }
                user_op := get_user_op_inline(&inst, enc, i)
                if user_op == nil { continue }

                #partial switch enc.enc[i] {
                case .REG:
                    if user_op.kind == .REGISTER && reg_needs_rex(user_op.reg) { rex |= 0x44 }
                case .MR:
                    if user_op.kind == .REGISTER {
                        if reg_needs_rex(user_op.reg) { rex |= 0x41 }
                    } else if user_op.kind == .MEMORY {
                        m := user_op.mem
                        if memory_has_base(m) && memory_base_ext(m) { rex |= 0x41 }
                        if memory_has_index(m) && memory_index_ext(m) { rex |= 0x42 }
                    }
                case .OP_R:
                    if user_op.kind == .REGISTER && reg_needs_rex(user_op.reg) { rex |= 0x41 }
                }
            }

            // SPL, BPL, SIL, DIL require REX
            for i in 0..<inst.operand_count {
                op := &inst.ops[i]
                if op.kind == .REGISTER {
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
            if enc.enc[i] == .OP_R {
                user_op := get_user_op_inline(&inst, enc, i)
                if user_op != nil && user_op.kind == .REGISTER {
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
            case .REG: reg_slot = i; has_modrm = true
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
                if reg_op != nil && reg_op.kind == .REGISTER {
                    reg_field = reg_hw(reg_op.reg) & 0x07
                }
            }

            // R/M field
            if mr_slot >= 0 {
                mr_op := get_user_op_inline(&inst, enc, mr_slot)
                if mr_op != nil {
                    if mr_op.kind == .REGISTER {
                        mod = 0b11
                        rm = reg_hw(mr_op.reg) & 0x07
                    } else if mr_op.kind == .MEMORY {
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
        if enc.ext >= 0xC0 && !has_modrm && enc.flags.esc != .NONE {
            out[pos] = enc.ext
            pos += 1
        }

        // --- Immediates ---
        for i in 0..<4 {
            #partial switch enc.enc[i] {
            case .IB:
                user_op := get_user_op_inline(&inst, enc, i)
                if user_op != nil {
                    if user_op.kind == .IMMEDIATE {
                        out[pos] = u8(user_op.immediate)
                        pos += 1
                    } else if user_op.kind == .RELATIVE {
                        // Relative reference - record relocation
                        label_id := u32(user_op.relative)
                        append(&pending_relocations, Relocation{code_pos + pos, label_id, 0, .REL8, 1, u16(instruction_index)})
                        out[pos] = 0
                        pos += 1
                    }
                }

            case .IW:
                user_op := get_user_op_inline(&inst, enc, i)
                if user_op != nil && user_op.kind == .IMMEDIATE {
                    immediate_val := u16(user_op.immediate)
                    out[pos] = u8(immediate_val); out[pos+1] = u8(immediate_val >> 8)
                    pos += 2
                }

            case .ID:
                user_op := get_user_op_inline(&inst, enc, i)
                if user_op != nil {
                    if user_op.kind == .IMMEDIATE {
                        immediate_val := u32(user_op.immediate)
                        out[pos] = u8(immediate_val); out[pos+1] = u8(immediate_val >> 8)
                        out[pos+2] = u8(immediate_val >> 16); out[pos+3] = u8(immediate_val >> 24)
                        pos += 4
                    } else if user_op.kind == .RELATIVE {
                        label_id := u32(user_op.relative)
                        append(&pending_relocations, Relocation{code_pos + pos, label_id, 0, .REL32, 4, u16(instruction_index)})
                        out[pos] = 0; out[pos+1] = 0; out[pos+2] = 0; out[pos+3] = 0
                        pos += 4
                    }
                }

            case .IQ:
                user_op := get_user_op_inline(&inst, enc, i)
                if user_op != nil && user_op.kind == .IMMEDIATE {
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
        case .REL8:
            relative_value := i32(target_offset) - i32(patch_offset) - 1 + relocation.addend
            if relative_value < -128 || relative_value > 127 {
                append(errors, Error{u32(relocation.instruction_index), .LABEL_OUT_OF_RANGE, {}})
                has_errors = true
            }
            code[patch_offset] = u8(i8(relative_value))

        case .REL32:
            relative_value := i32(target_offset) - i32(patch_offset) - 4 + relocation.addend
            code[patch_offset] = u8(relative_value)
            code[patch_offset + 1] = u8(relative_value >> 8)
            code[patch_offset + 2] = u8(relative_value >> 16)
            code[patch_offset + 3] = u8(relative_value >> 24)

        case .ABS32:
            absolute := u32(base_address) + target_offset + u32(relocation.addend)
            code[patch_offset] = u8(absolute)
            code[patch_offset + 1] = u8(absolute >> 8)
            code[patch_offset + 2] = u8(absolute >> 16)
            code[patch_offset + 3] = u8(absolute >> 24)

        case .ABS64:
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
        if op_type == .NONE { break }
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
            if op_type == .NONE { break }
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
            if op_type == .NONE { break }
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
        if op_type == .NONE { break }
        if is_implicit_op_inline(op_type) { continue }

        if user_idx >= inst.operand_count { return false }
        if !operand_matches_inline(&inst.ops[user_idx], op_type) { return false }
        user_idx += 1
    }

    return true
}

// Check if a user operand matches an implicit operand type (for explicit implicit operand matching)
implicit_operand_matches :: #force_inline proc "contextless" (op: ^Operand, op_type: Op) -> bool {
    if op.kind != .REGISTER { return false }
    #partial switch op_type {
    case .CL_IMPL:   return op.reg == CL
    case .DX_IMPL:   return op.reg == DX
    case .ST0_IMPL:  return op.reg == ST0
    case .XMM0_IMPL: return op.reg == XMM0
    // Don't match AL/AX/EAX/RAX_Impl - those are for short-form encodings
    // Don't match One_Impl - can't provide "1" as a register
    }
    return false
}

is_implicit_op_inline :: #force_inline proc "contextless" (op: Op) -> bool {
    #partial switch op {
    case .AL_IMPL, .AX_IMPL, .EAX_IMPL, .RAX_IMPL,
         .CL_IMPL, .DX_IMPL, .ONE_IMPL, .ST0_IMPL, .XMM0_IMPL:
        return true
    }
    return false
}

operand_matches_inline :: #force_inline proc "contextless" (op: ^Operand, op_type: Op) -> bool {
    switch op.kind {
    case .NONE: return op_type == .NONE
    case .REGISTER:  return reg_matches_inline(op, op_type)
    case .MEMORY:  return memory_matches_inline(op, op_type)
    case .IMMEDIATE:  return imm_matches_inline(op, op_type)
    case .RELATIVE:
        // Respect user's size preference: size=1 -> REL8, size=4 -> REL32
        if op.size == 1 { return op_type == .REL8 }
        if op.size == 4 { return op_type == .REL32 }
        // Default: accept either
        return op_type == .REL8 || op_type == .REL32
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
    case .STI:                         return class == REG_ST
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
    case .IMM8:
        // Full 8-bit range: signed [-128, 127] OR unsigned [0, 255]
        return op.immediate >= -128 && op.immediate <= 255
    case .IMM8SX:
        // Sign-extended 8-bit: must be in signed 8-bit range
        return op.immediate >= -128 && op.immediate <= 127
    case .IMM16:
        // Full 16-bit range: signed [-32768, 32767] OR unsigned [0, 65535]
        return op.immediate >= -32768 && op.immediate <= 65535
    case .IMM32:
        // Full 32-bit range: signed [-2147483648, 2147483647] OR unsigned [0, 4294967295]
        return op.immediate >= -2147483648 && op.immediate <= 4294967295
    case .IMM64:
        return true  // Any i64 value fits
    }
    return false
}

get_user_op_inline :: #force_inline proc "contextless" (inst: ^Instruction, enc: ^Encoding, slot: int) -> ^Operand {
    user_idx := 0
    for i in 0..<4 {
        if enc.ops[i] == .NONE { break }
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
    return Operand{relative = i64(label_id), kind = .RELATIVE, size = size}
}

// -----------------------------------------------------------------------------
// SECTION: 7.10 Dynamic Array Instruction Emitters
// -----------------------------------------------------------------------------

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

emit_rm :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination: Register, source: Memory, size: u8) {
    append(instructions, inst_r_m(mnemonic, destination, source, size))
}

emit_mr :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination: Memory, size: u8, source: Register) {
    append(instructions, inst_m_r(mnemonic, destination, size, source))
}

emit_m :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, m: Memory, size: u8) {
    append(instructions, inst_m(mnemonic, m, size))
}

emit_mi :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination: Memory, size: u8, immediate: i64, immediate_size: u8) {
    append(instructions, inst_m_i(mnemonic, destination, size, immediate, immediate_size))
}

emit_rel :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, label_id: u32, size: u8 = 4) {
    append(instructions, inst_rel(mnemonic, label_id, size))
}

emit_rrr :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination, source1, source2: Register) {
    append(instructions, inst_r_r_r(mnemonic, destination, source1, source2))
}

emit_rrm :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination, source1: Register, source2: Memory, size: u8) {
    append(instructions, inst_r_r_m(mnemonic, destination, source1, source2, size))
}

emit_rri :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination, source: Register, immediate: i64, immediate_size: u8) {
    append(instructions, inst_r_r_i(mnemonic, destination, source, immediate, immediate_size))
}

emit_rrrr :: #force_inline proc(instructions: ^[dynamic]Instruction, mnemonic: Mnemonic, destination, source1, source2, source3: Register) {
    append(instructions, inst_r_r_r_r(mnemonic, destination, source1, source2, source3))
}

package isa

// =============================================================================
// LABELS AND REFERENCES (architecture-independent)
// =============================================================================
//
// Two label models coexist:
//
//   - Stateful (Label_State): full assembler-style. Labels and Reference
//     entries live in maps/arrays; labels_resolve() patches all references
//     once positions are known.
//
//   - Array-index (Label_Definition + Label_Map): lightweight. The encoder
//     stores label_id → instruction_index then rewrites in place to
//     label_id → byte_offset during encoding.
//
// All bookkeeping here is arch-independent. The few helpers that touch a
// `^[dynamic]Instruction` are parametric on the instruction type and
// monomorphize per arch at compile time -- zero runtime cost.

// -----------------------------------------------------------------------------
// Stateful model
// -----------------------------------------------------------------------------

Label :: distinct u32

Reference_Kind :: enum u8 {
    REL8,      // 8-bit PC-relative (short jumps)
    REL32,     // 32-bit PC-relative (near jumps, RIP-relative)
    ABS64,     // 64-bit absolute (movabs)
}

Reference :: struct #packed {
    offset:     u32,            // byte offset in output where the fixup is needed
    ref_offset: u8,             // offset within the instruction to the value to patch
    size:       u8,             // size of value to patch (1, 4, or 8)
    kind:       Reference_Kind,
    _pad:       u8,
    target:     Label,          // target label
}

Label_State :: struct {
    labels:     map[Label]u32,        // label -> offset (defined labels only)
    references: [dynamic]Reference,    // unresolved references
    next_label: Label,
}

label_state_init :: proc(allocator := context.allocator) -> Label_State {
    return Label_State{
        labels     = make(map[Label]u32, 64, allocator),
        references = make([dynamic]Reference, 0, 64, allocator),
        next_label = Label(1),
    }
}

label_state_destroy :: proc(state: ^Label_State) {
    delete(state.labels)
    delete(state.references)
}

label_create :: proc(state: ^Label_State) -> Label {
    l := state.next_label
    state.next_label = Label(u32(state.next_label) + 1)
    return l
}

label_define :: proc(state: ^Label_State, label: Label, offset: u32) {
    state.labels[label] = offset
}

label_reference :: proc(state: ^Label_State, reference: Reference) {
    append(&state.references, reference)
}

// Resolve all references. Returns false if any label is undefined or
// out of range for the reference kind.
labels_resolve :: proc(state: ^Label_State, code: []u8) -> bool {
    for reference in state.references {
        target_offset, ok := state.labels[reference.target]
        if !ok {
            return false
        }

        patch_offset := reference.offset + u32(reference.ref_offset)

        switch reference.kind {
        case .REL8:
            relative := i32(target_offset) - i32(reference.offset) - i32(reference.size)
            if relative < -128 || relative > 127 {
                return false
            }
            code[patch_offset] = u8(i8(relative))

        case .REL32:
            relative := i32(target_offset) - i32(reference.offset) - i32(reference.size)
            (cast(^i32)&code[patch_offset])^ = relative

        case .ABS64:
            (cast(^u64)&code[patch_offset])^ = u64(target_offset)
        }
    }
    return true
}

// -----------------------------------------------------------------------------
// Array-index model (used by encode/decode hot paths)
// -----------------------------------------------------------------------------

// Label_Definition maps a label ID to:
//   - the instruction index where it's defined (as input to encode), then
//   - the byte offset of that instruction (rewritten in place by encode).
Label_Definition :: distinct u32

LABEL_UNDEFINED :: Label_Definition(0xFFFFFFFF)

// Define a label at the current instruction position. Parametric on $T so
// any arch's Instruction type works.
label :: #force_inline proc(labels: ^[dynamic]Label_Definition, instructions: ^[dynamic]$T) -> u32 {
    id := u32(len(labels))
    append(labels, Label_Definition(len(instructions)))
    return id
}

// Reserve a label slot for forward references.
label_forward :: #force_inline proc(labels: ^[dynamic]Label_Definition) -> u32 {
    id := u32(len(labels))
    append(labels, LABEL_UNDEFINED)
    return id
}

// Label_Map: named labels.
Label_Map :: struct {
    labels: [dynamic]Label_Definition,
    names:  map[string]u32,
}

label_map_init :: #force_inline proc(lm: ^Label_Map, allocator := context.allocator) {
    lm.labels = make([dynamic]Label_Definition, allocator)
    lm.names  = make(map[string]u32, allocator = allocator)
}

label_map_destroy :: #force_inline proc(lm: ^Label_Map) {
    delete(lm.labels)
    delete(lm.names)
}

// Define a named label at the current instruction position.
label_named :: #force_inline proc(lm: ^Label_Map, name: string, instructions: ^[dynamic]$T) -> u32 {
    id := u32(len(lm.labels))
    append(&lm.labels, Label_Definition(len(instructions)))
    lm.names[name] = id
    return id
}

// Reserve a named label for forward reference.
label_reserve :: #force_inline proc(lm: ^Label_Map, name: string) -> u32 {
    id := u32(len(lm.labels))
    append(&lm.labels, LABEL_UNDEFINED)
    lm.names[name] = id
    return id
}

// Define a previously reserved named label's position.
label_set :: #force_inline proc(lm: ^Label_Map, name: string, instructions: ^[dynamic]$T) {
    lm.labels[lm.names[name]] = Label_Definition(len(instructions))
}

// -----------------------------------------------------------------------------
// Encoder helper: rewrite label_defs from instruction indices to byte
// offsets in place. Called between pass 1 (encoding) and pass 2
// (relocation resolution). Pure bookkeeping, arch-independent.
// -----------------------------------------------------------------------------

rewrite_label_defs_to_offsets :: #force_inline proc(
    label_defs: []Label_Definition, inst_offsets: []u32,
) {
    for &label in label_defs {
        if label != LABEL_UNDEFINED {
            inst_idx := u32(label)
            if inst_idx < u32(len(inst_offsets)) {
                label = Label_Definition(inst_offsets[inst_idx])
            } else {
                label = LABEL_UNDEFINED
            }
        }
    }
}

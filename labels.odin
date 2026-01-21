package x64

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
    REL8,      // 8-bit PC-relative (short jumps)
    REL32,     // 32-bit PC-relative (near jumps, RIP-relative)
    ABS64,     // 64-bit absolute (movabs)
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
// SECTION: 5.3 Label State Management
// -----------------------------------------------------------------------------

Label_State :: struct {
    labels: map[Label]u32,           // label -> offset (only defined labels)
    references: [dynamic]Reference,   // unresolved references
    next_label: Label,
}

label_state_init :: proc(allocator := context.allocator) -> Label_State {
    return Label_State{
        labels = make(map[Label]u32, 64, allocator),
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

// -----------------------------------------------------------------------------
// SECTION: 5.4 Label Resolution
// -----------------------------------------------------------------------------

// Resolve all references. Returns false if any label is undefined.
labels_resolve :: proc(state: ^Label_State, code: []u8) -> bool {
    for reference in state.references {
        target_offset, ok := state.labels[reference.target]
        if !ok {
            return false  // undefined label
        }

        patch_offset := reference.offset + u32(reference.ref_offset)

        switch reference.kind {
        case .REL8:
            // relative offset from end of instruction
            relative := i32(target_offset) - i32(reference.offset) - i32(reference.size)
            if relative < -128 || relative > 127 {
                return false  // out of range for rel8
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
// SECTION: 7.3 Label Definition
// -----------------------------------------------------------------------------

// Label_Definition maps a label ID to the instruction index where it's defined.
// User provides array where label_defs[label_id] = instruction index.
// During encoding, this is converted in-place to byte offsets for resolution.
// After encode() returns, label_defs contains byte offsets (not instruction indices).
Label_Definition :: distinct u32

LABEL_UNDEFINED :: Label_Definition(0xFFFFFFFF)

// -----------------------------------------------------------------------------
// SECTION: 7.10 Dynamic Array Builders
// -----------------------------------------------------------------------------

// Define a label at the current instruction position (dynamic array version)
label :: #force_inline proc(labels: ^[dynamic]Label_Definition, instructions: ^[dynamic]Instruction) -> u32 {
    id := u32(len(labels))
    append(labels, Label_Definition(len(instructions)))
    return id
}

// Reserve a label slot for forward references (dynamic array version)
label_forward :: #force_inline proc(labels: ^[dynamic]Label_Definition) -> u32 {
    id := u32(len(labels))
    append(labels, LABEL_UNDEFINED)
    return id
}

// Label map for named labels - maps string names to label IDs
Label_Map :: struct {
    labels: [dynamic]Label_Definition,
    names:  map[string]u32,
}

// Initialize a label map
label_map_init :: #force_inline proc(lm: ^Label_Map, allocator := context.allocator) {
    lm.labels = make([dynamic]Label_Definition, allocator)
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
    append(&lm.labels, Label_Definition(len(instructions)))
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
    lm.labels[lm.names[name]] = Label_Definition(len(instructions))
}

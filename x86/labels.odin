package x86

// =============================================================================
// LABELS (re-exported from isa)
// =============================================================================
//
// All label/reference bookkeeping is architecture-independent and lives
// in the isa package. This file re-exports the types and procedures so
// users of x64 see them under the x64.* namespace.

import "../isa"

// Types
Label             :: isa.Label
Reference_Kind    :: isa.Reference_Kind
Reference         :: isa.Reference
Label_State       :: isa.Label_State
Label_Definition  :: isa.Label_Definition
Label_Map         :: isa.Label_Map

// Constants
LABEL_UNDEFINED   :: isa.LABEL_UNDEFINED

// Stateful model
label_state_init    :: isa.label_state_init
label_state_destroy :: isa.label_state_destroy
label_create        :: isa.label_create
label_define        :: isa.label_define
label_reference     :: isa.label_reference
labels_resolve      :: isa.labels_resolve

// Array-index model
label             :: isa.label
label_forward     :: isa.label_forward

// Label_Map (named)
label_map_init    :: isa.label_map_init
label_map_destroy :: isa.label_map_destroy
label_named       :: isa.label_named
label_reserve     :: isa.label_reserve
label_set         :: isa.label_set

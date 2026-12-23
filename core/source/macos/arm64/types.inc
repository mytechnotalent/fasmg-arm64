; FILE: types.inc
;
; DESCRIPTION:
; AArch64 native engine types for fasmg. Defines the shared structures used
; across the ported engine modules with 64-bit fields.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 23, 2026
; UPDATE DATE: December 23, 2026

; @brief Two-pointer workspace range.
struct Workspace
  memory_start dq ?                                   ; start of the workspace
  memory_end dq ?                                     ; end of the workspace
ends

; @brief Recognition context.
struct RecognitionContext
  base_namespace dq ?                                 ; base namespace
  base_label dq ?                                     ; base label
ends

; @brief Generic engine value.
struct Value
  type dq ?                                           ; value type
  value dq ?                                          ; numeric value or pointer
ends

; @brief Source context header.
struct SourceContext
  number_of_entries dq ?                              ; number of source entries
ends

; @brief Source context entry.
struct SourceEntry
  type db ?                                           ; SOURCE_#
  flags db ?                                          ; SRCF_#
  saved_result db ?                                   ; saved result
  reserved db ?                                       ; reserved
  name dq ?                                           ; source name
  name_length dq ?                                    ; source name length
  text dq ?                                           ; source text
  offset dq ?                                         ; source offset
  line_number dq ?                                    ; current line number
  number_of_attached_lines dq ?                       ; attached line count
  line_offset dq ?                                    ; line offset
  local_namespace dq ?                                ; local namespace
ends

; @brief Line embedding record.
struct LineEmbedding
  previous_pointer dq ?                               ; previous embedding
  previous_end dq ?                                   ; previous line end
  recognition_context dq ?                            ; recognition context
  definition dq ?                                     ; line definition
  whitespace dq ?                                     ; leading whitespace
ends

; @brief Registered error record, followed by a SourceContext.
struct Error
  flags dq ?                                          ; ERR_#
  message dq ?                                        ; message pointer
  symbol dq ?                                         ; related symbol
  preprocessed_data dq ?                              ; preprocessed text
  preprocessed_length dq ?                            ; preprocessed length
  next dq ?                                           ; next error
ends

; @brief Symbol tree namespace root.
struct SymbolTree_Root
  attributes db ?                                     ; SYMTREE_#
  flags db ?                                          ; NAMESPACE_#
  parameters db ?                                     ; SPECPARM_#
  reserved db ?                                       ; reserved
  parent_branch dq ?                                  ; parent namespace foliage
  current_label dq ?                                  ; selected foliage
  chain dq ?                                          ; next symbol tree root
ends

; @brief Symbol tree foliage record.
struct SymbolTree_Foliage
  name_kind db ?                                      ; NAME_#
  flags db ?                                          ; FOLIAGE_#
  reserved dw ?                                       ; reserved
  name_length dq ?                                    ; name length
  name_data dq ?                                      ; name data
  root dq ?                                           ; owning symbol tree root
  next dq ?                                           ; next foliage
  child_namespace dq ?                                ; descendant namespace
ends

; @brief Symbol tree leaf record.
struct SymbolTree_Leaf
  class db ?                                          ; SYMCLASS_#
  flags db ?                                          ; SYM_#
  extra_flags db ?                                    ; SYMX_#
  reserved db ?                                       ; reserved
  definition dq ?                                     ; value definition
  retired_definition dq ?                             ; retired definition
  last_use_pass dq ?                                  ; last use pass
  next dq ?                                           ; next leaf
  branch dq ?                                         ; owning foliage
  fallback_neighbour dq ?                             ; fallback neighbour
  fallback_parent dq ?                                ; fallback parent
ends

; @brief Symbol value definition.
struct ValueDefinition
  type db ?                                           ; VALTYPE_#
  flags db ?                                          ; VAL_#
  attribute db ?                                      ; value attribute
  reserved db ?                                       ; reserved
  pass dq ?                                           ; defining pass
  value dq ?                                          ; value or pointer
  value_length dq ?                                   ; value length
  block_length dq ?                                   ; block length
  reference_count dq ?                                ; reference count
  previous dq ?                                       ; previous definition
  interlink dq ?                                      ; interlinked definition
ends

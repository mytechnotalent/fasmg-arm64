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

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

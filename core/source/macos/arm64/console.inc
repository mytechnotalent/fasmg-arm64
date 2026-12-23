; FILE: console.inc
;
; DESCRIPTION:
; AArch64 console display for fasmg. Formats error messages and symbol
; names for the diagnostic output.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 23, 2026
; UPDATE DATE: December 23, 2026

; @brief   Displays an error message.
;
; @details Expands the %s and %i placeholders in the message text.
;
; @param   x0  Error
; @retval  None
show_error_message:
.show_error_message_Prologue:
  sub   sp, sp, #48                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the error record
.show_error_message_Prefix:
  adr   x20, _error_prefix                            ; default error prefix
  ldr   x10, [x19, Error.flags]                       ; load the error flags
  tst   x10, #ERR_CUSTOM                              ; is it a custom error?
  beq   .show_error_message_Display_Prefix            ; branch if not
  adr   x20, _custom_error_prefix                     ; custom error prefix
.show_error_message_Display_Prefix:
  mov   x0, x20                                       ; prefix string
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the prefix
  ldr   x0, [x19, Error.message]                      ; load the message
  ldr   x10, [x19, Error.flags]                       ; load the error flags
  tst   x10, #ERR_CUSTOM                              ; is it a custom error?
  beq   .show_error_message_Start_Format              ; branch if not
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the raw message
  b     .show_error_message_Finish                    ; finish the message
.show_error_message_Start_Format:
  mov   x21, x0                                       ; message cursor
.show_error_message_Format:
  mov   x22, x21                                      ; segment start
.show_error_message_Cut:
  ldrb  w10, [x21]                                    ; load a character
  add   x21, x21, #1                                  ; advance the cursor
  cbz   w10, .show_error_message_Segment              ; branch at the terminator
  cmp   w10, #25h                                     ; is it a placeholder?
  bne   .show_error_message_Cut                       ; branch if not
.show_error_message_Segment:
  sub   x21, x21, #1                                  ; back to the delimiter
  mov   x1, x21                                       ; segment end
  sub   x1, x1, x22                                   ; segment length
  mov   x0, x22                                       ; segment start
  bl    display_error_string                          ; write the segment
  ldrb  w10, [x21]                                    ; load the delimiter
  add   x21, x21, #1                                  ; advance past it
  cbz   w10, .show_error_message_Finish               ; branch at the terminator
  ldrb  w10, [x21]                                    ; load the format character
  add   x21, x21, #1                                  ; advance past it
  cmp   w10, #73h                                     ; string placeholder?
  beq   .show_error_message_Insert_String             ; branch if it is
  cmp   w10, #69h                                     ; symbol placeholder?
  bne   .show_error_message_Format                    ; branch if it is unknown
  ldr   x0, [x19, Error.symbol]                       ; load the symbol leaf
  ldr   x0, [x0, SymbolTree_Leaf.branch]              ; load the symbol foliage
  bl    show_symbol_name                              ; write the symbol name
  b     .show_error_message_Format                    ; continue formatting
.show_error_message_Insert_String:
  ldr   x0, [x19, Error.symbol]                       ; load the string
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the string
  b     .show_error_message_Format                    ; continue formatting
.show_error_message_Finish:
  adr   x0, _message_suffix                           ; message suffix
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the suffix
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #48                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Displays a composed symbol name.
;
; @details Walks the symbol tree from the foliage to the root, composing the
;          name segments backwards and reversing them before display.
;
; @param   x0  SymbolTree_Foliage, may be zero
; @retval  None
show_symbol_name:
.show_symbol_name_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the foliage
  cbz   x19, .show_symbol_name_Shown                  ; branch if there is no symbol
  adr   x9, identifier_workspace                      ; workspace address
  ldr   x21, [x9, Workspace.memory_start]             ; load the workspace cursor
  ldrb  w10, [x19, SymbolTree_Foliage.name_kind]      ; load the name kind
  cmp   w10, #NAME_NUMERIC                            ; numeric name?
  beq   .show_symbol_name_Next_Segment                ; branch if it is
.show_symbol_name_Compose:
  ldr   x23, [x19, SymbolTree_Foliage.name_length]    ; load the name length
  adr   x22, identifier_workspace                     ; workspace address
  ldrb  w10, [x19, SymbolTree_Foliage.name_kind]      ; load the name kind
  cmp   w10, #NAME_CASESENSITIVE                      ; case-sensitive name?
  beq   .show_symbol_name_To_Copy                     ; branch if it is
  cmp   w10, #NAME_ABSTRACT                           ; abstract name?
  beq   .show_symbol_name_Copied                      ; branch if it is
  cmp   w10, #NAME_NUMERIC                            ; numeric name?
  beq   .show_symbol_name_Dot_Label                   ; branch if it is
  mov   w10, #3Fh                                     ; unknown name marker
  strb  w10, [x21]                                    ; store the marker
  add   x21, x21, #1                                  ; advance the cursor
.show_symbol_name_To_Copy:
  add   x1, x23, #2                                   ; requested workspace
  mov   x0, x22                                       ; workspace address
  bl    reserve_workspace                             ; reserve workspace space
  ldr   x22, [x19, SymbolTree_Foliage.name_data]      ; load the name data
.show_symbol_name_Copy:
  cbz   x23, .show_symbol_name_Copied                 ; branch when copied
  sub   x23, x23, #1                                  ; previous character
  ldrb  w10, [x22, x23]                               ; load the character
  strb  w10, [x21]                                    ; store the character
  add   x21, x21, #1                                  ; advance the cursor
  b     .show_symbol_name_Copy                        ; copy the next character
.show_symbol_name_Dot_Label:
  ldr   x22, [x19, SymbolTree_Foliage.name_data]      ; load the name data
  mov   x24, #0                                       ; dot count
.show_symbol_name_Read_Dots:
  cbz   x23, .show_symbol_name_Dots_Read              ; branch when read
  sub   x23, x23, #1                                  ; previous character
  lsl   x24, x24, #8                                  ; shift the count
  ldrb  w10, [x22, x23]                               ; load the character
  orr   x24, x24, x10                                 ; include the character
  b     .show_symbol_name_Read_Dots                   ; read the next character
.show_symbol_name_Dots_Read:
  add   x1, x24, #2                                   ; requested workspace
  mov   x0, x22                                       ; workspace address
  bl    reserve_workspace                             ; reserve workspace space
  mov   x23, x24                                      ; dot count
  mov   w10, #2Eh                                     ; dot character
.show_symbol_name_Dot_Loop:
  cbz   x23, .show_symbol_name_Copied                 ; branch when written
  strb  w10, [x21]                                    ; store the dot
  add   x21, x21, #1                                  ; advance the cursor
  sub   x23, x23, #1                                  ; count the dot
  b     .show_symbol_name_Dot_Loop                    ; write the next dot
.show_symbol_name_Copied:
  ldr   x22, [x19, SymbolTree_Foliage.root]           ; load the owning root
  ldr   x19, [x22, SymbolTree_Root.parent_branch]     ; load the parent foliage
  ldrb  w10, [x22, SymbolTree_Root.flags]             ; load the namespace flags
  tst   w10, #NAMESPACE_LOCAL                         ; is it a local namespace?
  bne   .show_symbol_name_Mark_Local                  ; branch if it is
  tst   w10, #NAMESPACE_CALM                          ; is it a CALM namespace?
  bne   .show_symbol_name_Mark_Local                  ; branch if it is
  cbz   x19, .show_symbol_name_Ready                  ; branch at the root
.show_symbol_name_Next_Segment:
  mov   w10, #2Eh                                     ; segment separator
  strb  w10, [x21]                                    ; store the separator
  add   x21, x21, #1                                  ; advance into the delimiter
  b     .show_symbol_name_Compose                     ; compose the next segment
.show_symbol_name_Mark_Local:
  mov   w10, #3Ah                                     ; local marker
  strb  w10, [x21]                                    ; store the marker
  add   x21, x21, #1                                  ; advance the cursor
  ldrb  w10, [x22, SymbolTree_Root.flags]             ; load the namespace flags
  tst   w10, #NAMESPACE_CALM                          ; is it a CALM namespace?
  beq   .show_symbol_name_Ready                       ; branch if not
  ldr   x24, [x19, SymbolTree_Foliage.name_data]      ; load the name data
  ldr   x19, [x24, SymbolTree_Leaf.branch]            ; load the next foliage
  cbnz  x19, .show_symbol_name_Compose                ; branch if there is one
.show_symbol_name_Ready:
  adr   x9, identifier_workspace                      ; workspace address
  ldr   x9, [x9, Workspace.memory_start]              ; load the workspace start
  sub   x10, x21, x9                                  ; composed length
  cbz   x10, .show_symbol_name_Shown                  ; branch if nothing composed
  mov   x11, x9                                       ; reverse start
  mov   x12, x21                                      ; reverse end
.show_symbol_name_Reverse:
  sub   x12, x12, #1                                  ; previous end byte
  cmp   x11, x12                                      ; check for the middle
  bhs   .show_symbol_name_Display                     ; branch when reversed
  ldrb  w13, [x11]                                    ; load the first byte
  ldrb  w14, [x12]                                    ; load the last byte
  strb  w14, [x11]                                    ; store the last byte first
  strb  w13, [x12]                                    ; store the first byte last
  add   x11, x11, #1                                  ; advance the start
  b     .show_symbol_name_Reverse                     ; reverse the next pair
.show_symbol_name_Display:
  mov   x0, x9                                        ; string address
  mov   x1, x10                                       ; string length
  bl    display_error_string                          ; write the symbol name
.show_symbol_name_Shown:
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #64                                   ; release the stack frame
  ret                                                 ; return to caller

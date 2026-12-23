; FILE: display.inc
;
; DESCRIPTION:
; AArch64 display buffer for fasmg. Accumulates formatted output and
; writes it to the console.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 23, 2026
; UPDATE DATE: December 23, 2026

; @brief   Reserves space in the display buffer.
;
; @details Grows the buffer when the reserved space exceeds its capacity.
;
; @param   x0  number of bytes
; @retval  x0  destination address
reserve_display_buffer:
.reserve_display_buffer_Prologue:
  sub   sp, sp, #32                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the requested length
  adr   x9, display_data_length                       ; used length address
  ldr   x20, [x9]                                     ; load the used length
  add   x10, x20, x19                                 ; new used length
  str   x10, [x9]                                     ; store the used length
  adr   x9, display_buffer                            ; buffer address
  ldr   x11, [x9]                                     ; load the buffer
  adr   x9, display_buffer_length                     ; capacity address
  ldr   x1, [x9]                                      ; load the capacity
  cmp   x10, x1                                       ; check the capacity
  bls   .reserve_display_buffer_Ready                 ; branch if it fits
  mov   x0, x11                                       ; current buffer
  mov   x1, x10                                       ; requested capacity
  bl    grow_stack                                    ; grow the buffer
  adr   x9, display_buffer                            ; buffer address
  str   x0, [x9]                                      ; store the new buffer
  adr   x9, display_buffer_length                     ; capacity address
  str   x1, [x9]                                      ; store the new capacity
  mov   x11, x0                                       ; keep the new buffer
.reserve_display_buffer_Ready:
  add   x0, x11, x20                                  ; destination address
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #32                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Appends a length-prefixed string to the display buffer.
;
; @details In trace mode the string is written directly to the console.
;
; @param   x0  length-prefixed string data
; @retval  None
display_string_data:
.display_string_data_Prologue:
  sub   sp, sp, #48                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the string data
  adr   x9, trace_mode                                ; trace mode address
  ldrb  w10, [x9]                                     ; load the trace mode
  tst   w10, #TRACE_DISPLAY                           ; is display tracing enabled?
  bne   .display_string_data_Bypass                   ; branch if it is
  adr   x9, next_pass_needed                          ; pass flag address
  ldrb  w10, [x9]                                     ; load the pass flag
  cbnz  w10, .display_string_data_Epilogue            ; branch if another pass is needed
  ldr   w20, [x19]                                    ; load the string length
  add   x21, x19, #4                                  ; string data address
  mov   x0, x20                                       ; requested length
  bl    reserve_display_buffer                        ; reserve buffer space
  mov   x1, x0                                        ; destination address
  mov   x2, #0                                        ; copy index
.display_string_data_Copy:
  cmp   x2, x20                                       ; check the length
  bhs   .display_string_data_Epilogue                 ; branch when copied
  ldrb  w3, [x21, x2]                                 ; load a character
  strb  w3, [x1, x2]                                  ; store the character
  add   x2, x2, #1                                    ; advance the index
  b     .display_string_data_Copy                     ; copy the next character
.display_string_data_Bypass:
  ldr   w20, [x19]                                    ; load the string length
  add   x0, x19, #4                                   ; string data address
  mov   x1, x20                                       ; string length
  bl    display_string                                ; write the string directly
.display_string_data_Epilogue:
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #48                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Appends a length-prefixed numeric value to the display buffer.
;
; @details The value is fitted to a single byte. In trace mode the byte is
;          written directly to the console.
;
; @param   x0  length-prefixed numeric data
; @retval  None
display_single_byte_data:
.display_single_byte_data_Prologue:
  sub   sp, sp, #48                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the numeric data
  adr   x9, trace_mode                                ; trace mode address
  ldrb  w10, [x9]                                     ; load the trace mode
  tst   w10, #TRACE_DISPLAY                           ; is display tracing enabled?
  bne   .display_single_byte_data_Bypass              ; branch if it is
  adr   x9, next_pass_needed                          ; pass flag address
  ldrb  w10, [x9]                                     ; load the pass flag
  cbnz  w10, .display_single_byte_data_Epilogue       ; branch if another pass is needed
  mov   x0, #1                                        ; requested length
  bl    reserve_display_buffer                        ; reserve buffer space
  mov   x1, #1                                        ; value size
  mov   x2, x19                                       ; numeric data
  bl    fit_value                                     ; fit the value
  cbnz  x0, .display_single_byte_data_Out_Of_Range    ; branch on range error
  b     .display_single_byte_data_Epilogue
.display_single_byte_data_Bypass:
  adr   x0, displayed_byte                            ; displayed byte storage
  mov   x1, #1                                        ; value size
  mov   x2, x19                                       ; numeric data
  bl    fit_value                                     ; fit the value
  cbnz  x0, .display_single_byte_data_Out_Of_Range    ; branch on range error
  adr   x0, displayed_byte                            ; displayed byte storage
  mov   x1, #1                                        ; value length
  bl    display_string                                ; write the byte directly
  b     .display_single_byte_data_Epilogue
.display_single_byte_data_Out_Of_Range:
  adr   x0, _value_out_of_range                       ; range error message
  mov   x1, #0                                        ; no formatting data
  bl    register_error                                ; register the error
.display_single_byte_data_Epilogue:
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #48                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Writes the display buffer to the console.
;
; @param   None
; @retval  None
show_display_data:
.show_display_data_Prologue:
  sub   sp, sp, #32                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  adr   x9, trace_mode                                ; trace mode address
  ldrb  w10, [x9]                                     ; load the trace mode
  tst   w10, #TRACE_DISPLAY                           ; is display tracing enabled?
  bne   .show_display_data_Line_Feed                  ; branch if it is
  adr   x9, display_data_length                       ; used length address
  ldr   x20, [x9]                                     ; load the used length
  cbz   x20, .show_display_data_Epilogue              ; branch if there is nothing to show
  adr   x9, display_buffer                            ; buffer address
  ldr   x0, [x9]                                      ; load the buffer
  mov   x1, x20                                       ; used length
  bl    display_string                                ; write the buffer
.show_display_data_Line_Feed:
  adr   x0, _new_line                                 ; newline string
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_string                                ; write the newline
.show_display_data_Epilogue:
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #32                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Converts an unsigned number to decimal.
;
; @param   x0  number
; @retval  x0  string address
; @retval  x1  string length
itoa:
  adr   x2, temporary_value                           ; scratch buffer
  add   x2, x2, #32                                   ; end of the scratch buffer
  mov   x3, #0                                        ; digit count
  mov   x4, #10                                       ; decimal base
.itoa_Loop:
  udiv  x5, x0, x4                                    ; quotient
  msub  x6, x5, x4, x0                                ; remainder
  add   w6, w6, #30h                                  ; convert to a digit
  sub   x2, x2, #1                                    ; move back one byte
  strb  w6, [x2]                                      ; store the digit
  add   x3, x3, #1                                    ; count the digit
  mov   x0, x5                                        ; continue with the quotient
  cbnz  x0, .itoa_Loop                                ; loop until the quotient is zero
  mov   x0, x2                                        ; return the string
  mov   x1, x3                                        ; return the length
  ret                                                 ; return to caller

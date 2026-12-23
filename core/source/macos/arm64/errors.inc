; FILE: errors.inc
;
; DESCRIPTION:
; AArch64 error handling for fasmg. Registers, formats, chains, and
; discards assembler errors with 64-bit fields.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 23, 2026
; UPDATE DATE: December 23, 2026

ERR_CUSTOM = 1                                        ; custom message flag

; @brief   Registers a volatile error.
;
; @details The message is a 32-bit length followed by the string data.
;
; @param   x0  length-prefixed message
; @param   x1  data for message formatting
; @retval  x0  error record, or zero when ignored
register_volatile_error:
.register_volatile_error_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  adr   x2, next_pass_needed                          ; pass flag address
  ldrb  w2, [x2]                                      ; load the pass flag
  cbnz  w2, errors_Ignored                            ; branch if another pass is needed
  mov   x19, x0                                       ; keep the message
  mov   x20, x1                                       ; keep the formatting data
  mov   x21, #0                                       ; no source context
  adr   x2, message_volatile                          ; volatile flag address
  mov   w3, #1                                        ; mark the message volatile
  strb  w3, [x2]                                      ; store the volatile flag
  b     errors_Get_Error_Line                         ; continue with the line

; @brief   Registers a delayed error.
;
; @param   x0  error message
; @param   x1  source context
; @param   x2  data for message formatting
; @retval  x0  error record, or zero when ignored
register_delayed_error:
.register_delayed_error_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  adr   x2, next_pass_needed                          ; pass flag address
  ldrb  w2, [x2]                                      ; load the pass flag
  cbnz  w2, errors_Ignored                            ; branch if another pass is needed
  mov   x19, x0                                       ; keep the message
  mov   x21, x1                                       ; keep the source context
  mov   x20, x2                                       ; keep the formatting data
  adr   x2, message_volatile                          ; volatile flag address
  strb  wzr, [x2]                                     ; clear the volatile flag
  adr   x2, error_line_start                          ; line start address
  str   xzr, [x2]                                     ; clear the line start
  adr   x2, error_line_end                            ; line end address
  str   xzr, [x2]                                     ; clear the line end
  b     errors_Add_Error                              ; register the error

; @brief   Registers an error.
;
; @param   x0  error message
; @param   x1  data for message formatting
; @retval  x0  error record, or zero when ignored
register_error:
.register_error_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  adr   x2, next_pass_needed                          ; pass flag address
  ldrb  w2, [x2]                                      ; load the pass flag
  cbnz  w2, errors_Ignored                            ; branch if another pass is needed
  mov   x19, x0                                       ; keep the message
  mov   x20, x1                                       ; keep the formatting data
  mov   x21, #0                                       ; no source context
  adr   x2, message_volatile                          ; volatile flag address
  strb  wzr, [x2]                                     ; clear the volatile flag
errors_Get_Error_Line:
  adr   x2, line_start                                ; line start address
  ldr   x3, [x2]                                      ; load the line start
  adr   x2, error_line_start                          ; error line start address
  str   x3, [x2]                                      ; store the error line start
  adr   x2, line_end                                  ; line end address
  ldr   x4, [x2]                                      ; load the line end
  adr   x2, number_of_line_embeddings                 ; embedding count address
  ldr   x5, [x2]                                      ; load the embedding count
  cbz   x5, errors_Line_End_Ok                        ; branch if there are no embeddings
  adr   x2, line_embeddings                           ; embedding table address
  ldr   x2, [x2]                                      ; load the embedding table
  ldr   x4, [x2, LineEmbedding.previous_end]          ; load the previous line end
errors_Line_End_Ok:
  adr   x2, error_line_end                            ; error line end address
  str   x4, [x2]                                      ; store the error line end
errors_Add_Error:
  adr   x2, error_symbol                              ; error symbol address
  str   x20, [x2]                                     ; store the error symbol
  adr   x22, first_error                              ; error list address
  mov   x23, #0                                       ; error count
errors_Find_Last:
  ldr   x2, [x22]                                     ; load the next error slot
  cbz   x2, errors_Last_Found                         ; branch at the end of the list
  add   x22, x2, #Error.next                          ; next error slot
  add   x23, x23, #1                                  ; count the error
  adr   x3, maximum_number_of_errors                  ; error limit address
  ldr   x3, [x3]                                      ; load the error limit
  cmp   x23, x3                                       ; check the error limit
  blo  errors_Find_Last                               ; branch if more errors are allowed
  mov   x0, #0                                        ; report an ignored error
  b     errors_Epilogue                               ; return the error record
errors_Last_Found:
  adr   x2, message_volatile                          ; volatile flag address
  ldrb  w2, [x2]                                      ; load the volatile flag
  cbnz  w2, errors_Prepare_Volatile                   ; branch for a volatile message
  cbnz  x21, errors_Prepare                           ; branch if the context is ready
  adr   x2, source_context                            ; source context address
  ldr   x21, [x2]                                     ; load the source context
errors_Prepare:
  ldr   x3, [x21, SourceContext.number_of_entries]    ; load the entry count
  mov   x4, #sizeof.SourceEntry                       ; entry size
  mul   x3, x3, x4                                    ; context entries size
  add   x3, x3, #sizeof.SourceContext                 ; include the context header
  sub   x4, x3, #sizeof.SourceEntry                   ; last entry offset
  add   x4, x21, x4                                   ; last entry address
  ldrb  w5, [x4, SourceEntry.type]                    ; load the entry type
  cmp   w5, #SOURCE_CALM                              ; is this a CALM source?
  bne   errors_Source_Ready                           ; branch if not
  adr   x5, calm_instruction_number                   ; CALM instruction address
  ldr   x5, [x5]                                      ; load the instruction number
  str   x5, [x4, SourceEntry.line_number]             ; store the line number
  bl    errors_Calm_Text                              ; select the CALM text
errors_Source_Ready:
  add   x1, x3, #sizeof.Error                         ; error record size
  adr   x2, error_line_end                            ; line end address
  ldr   x4, [x2]                                      ; load the line end
  adr   x2, error_line_start                          ; line start address
  ldr   x5, [x2]                                      ; load the line start
  add   x1, x1, x4                                    ; include the line end
  sub   x1, x1, x5                                    ; line length
  mov   x0, x1                                        ; requested size
  bl    malloc                                        ; allocate the error record
  str   x0, [x22]                                     ; link the error record
  str   x19, [x0, Error.message]                      ; store the message
  adr   x2, error_symbol                              ; error symbol address
  ldr   x2, [x2]                                      ; load the error symbol
  str   x2, [x0, Error.symbol]                        ; store the error symbol
  str   xzr, [x0, Error.flags]                        ; clear the error flags
  str   xzr, [x0, Error.next]                         ; terminate the error list
  add   x24, x0, #sizeof.Error                        ; context destination
  mov   x0, x24                                       ; destination
  mov   x1, x21                                       ; source context
  bl    clone_source_context                          ; copy the source context
  mov   x24, x0                                       ; keep the advanced pointer
  ldr   x23, [x22]                                    ; reload the error record
  b     errors_Store_Preprocessed                     ; store the preprocessed text
errors_Calm_Text:
  adr   x2, calm_preprocessed_source                  ; CALM source address
  ldr   x3, [x2]                                      ; load the CALM source
  adr   x2, error_line_start                          ; line start address
  str   x3, [x2]                                      ; store the line start
  adr   x2, error_line_end                            ; line end address
  str   x3, [x2]                                      ; store the line end
  cbz   x3, errors_Calm_Text_Ready                    ; branch if there is no CALM text
  adr   x2, preprocessing_workspace.memory_start      ; workspace address
  ldr   x4, [x2]                                      ; load the workspace
  adr   x2, calm_preprocessed_source_offset           ; CALM offset address
  ldr   x5, [x2]                                      ; load the CALM offset
  add   x4, x4, x5                                    ; CALM text address
  adr   x2, error_line_end                            ; line end address
  ldr   x3, [x2]                                      ; load the line end
  add   x3, x3, x4                                    ; apply the CALM offset
  str   x3, [x2]                                      ; store the line end
  adr   x2, error_line_start                          ; line start address
  str   x4, [x2]                                      ; store the line start
errors_Calm_Text_Ready:
  ret                                                 ; return to the caller
errors_Prepare_Volatile:
  mov   x21, x19                                      ; message data
  adr   x2, source_context                            ; source context address
  ldr   x2, [x2]                                      ; load the source context
  ldr   x3, [x2, SourceContext.number_of_entries]     ; load the entry count
  mov   x4, #sizeof.SourceEntry                       ; entry size
  mul   x3, x3, x4                                    ; context entries size
  add   x3, x3, #sizeof.SourceContext                 ; include the context header
  sub   x4, x3, #sizeof.SourceEntry                   ; last entry offset
  add   x4, x2, x4                                    ; last entry address
  ldrb  w5, [x4, SourceEntry.type]                    ; load the entry type
  cmp   w5, #SOURCE_CALM                              ; is this a CALM source?
  bne   errors_Volatile_Ready                         ; branch if not
  adr   x5, calm_instruction_number                   ; CALM instruction address
  ldr   x5, [x5]                                      ; load the instruction number
  str   x5, [x4, SourceEntry.line_number]             ; store the line number
  bl    errors_Calm_Text                              ; select the CALM text
errors_Volatile_Ready:
  add   x1, x3, #sizeof.Error                         ; error record size
  adr   x2, error_line_end                            ; line end address
  ldr   x4, [x2]                                      ; load the line end
  adr   x2, error_line_start                          ; line start address
  ldr   x5, [x2]                                      ; load the line start
  add   x1, x1, x4                                    ; include the line end
  sub   x1, x1, x5                                    ; line length
  mov   x24, x1                                       ; keep the layout size
  ldr   w2, [x19]                                     ; load the message length
  add   x1, x1, x2                                    ; include the message
  add   x1, x1, #1                                    ; include the terminator
  mov   x0, x1                                        ; requested size
  bl    malloc                                        ; allocate the error record
  add   x24, x24, x0                                  ; message destination
  str   x0, [x22]                                     ; link the error record
  mov   x23, x0                                       ; keep the error record
  str   x24, [x23, Error.message]                     ; store the message pointer
  str   xzr, [x23, Error.next]                        ; terminate the error list
  str   xzr, [x23, Error.flags]                       ; clear the error flags
  ldr   w2, [x19]                                     ; load the message length
  add   x19, x19, #4                                  ; skip the length prefix
  mov   x5, #0                                        ; copy index
errors_Volatile_Copy:
  cmp   x5, x2                                        ; check the message length
  bhs   errors_Volatile_Copy_Done                     ; branch when copied
  ldrb  w6, [x19, x5]                                 ; load a message byte
  strb  w6, [x24, x5]                                 ; store the message byte
  add   x5, x5, #1                                    ; advance the index
  b     errors_Volatile_Copy                          ; copy the next byte
errors_Volatile_Copy_Done:
  add   x24, x24, x2                                  ; advance past the message
  strb  wzr, [x24]                                    ; terminate the message
  add   x24, x24, #1                                  ; advance past the terminator
  adr   x2, source_context                            ; source context address
  ldr   x21, [x2]                                     ; load the source context
  add   x0, x23, #sizeof.Error                        ; context destination
  mov   x1, x21                                       ; source context
  bl    clone_source_context                          ; copy the source context
  mov   x24, x0                                       ; keep the advanced pointer
errors_Store_Preprocessed:
  str   x24, [x23, Error.preprocessed_data]           ; store the preprocessed text
  adr   x2, error_line_start                          ; line start address
  ldr   x3, [x2]                                      ; load the line start
  adr   x2, error_line_end                            ; line end address
  ldr   x4, [x2]                                      ; load the line end
  sub   x4, x4, x3                                    ; line length
  str   x4, [x23, Error.preprocessed_length]          ; store the line length
  mov   x5, #0                                        ; copy index
errors_Store_Copy:
  cmp   x5, x4                                        ; check the line length
  bhs   errors_Store_Done                             ; branch when copied
  ldrb  w6, [x3, x5]                                  ; load a line byte
  strb  w6, [x24, x5]                                 ; store the line byte
  add   x5, x5, #1                                    ; advance the index
  b     errors_Store_Copy                             ; copy the next byte
errors_Store_Done:
  mov   x0, x23                                       ; return the error record
  b     errors_Epilogue                               ; return to the caller
errors_Ignored:
  mov   x0, #0                                        ; report an ignored error
errors_Epilogue:
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #64                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Discards all registered errors.
;
; @param   None
; @retval  None
discard_errors:
.discard_errors_Prologue:
  sub   sp, sp, #32                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  adr   x9, first_error                               ; error list address
  ldr   x19, [x9]                                     ; load the first error
  cbz   x19, .discard_errors_Epilogue                 ; branch if there is none
.discard_errors_Loop:
  add   x0, x19, #sizeof.Error                        ; source context address
  bl    release_source_context                        ; release the source context
  ldr   x20, [x19, Error.next]                        ; load the next error
  mov   x0, x19                                       ; error record address
  bl    mfree                                         ; release the error record
  mov   x19, x20                                      ; advance to the next error
  cbnz  x19, .discard_errors_Loop                     ; branch if there is one
  adr   x9, first_error                               ; error list address
  str   xzr, [x9]                                     ; clear the error list
.discard_errors_Epilogue:
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #32                                   ; release the stack frame
  ret                                                 ; return to caller

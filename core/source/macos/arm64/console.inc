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

; @brief   Displays the text of a source entry.
;
; @param   x0  SourceEntry
; @retval  None
show_line_content:
.show_line_content_Prologue:
  sub   sp, sp, #48                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the source entry
  ldrb  w10, [x19, SourceEntry.type]                  ; load the entry type
  cmp   w10, #SOURCE_MACRO                            ; is it a macro source?
  beq   .show_line_content_From_Macro                 ; branch if it is
  ldr   x20, [x19, SourceEntry.text]                  ; load the token stream
  ldr   x10, [x19, SourceEntry.line_offset]           ; load the line offset
  add   x20, x20, x10                                 ; apply the line offset
  ldr   x10, [x19, SourceEntry.number_of_attached_lines] ; load the attached lines
  add   x10, x10, #1                                  ; include the current line
  adr   x9, number_of_lines                           ; line count address
  str   x10, [x9]                                     ; store the line count
.show_line_content_Token:
  ldrb  w10, [x20]                                    ; load the token type
  cbz   w10, .show_line_content_Shown                 ; branch at the end
  cmp   w10, #0Ah                                     ; end of line?
  beq   .show_line_content_Shown                      ; branch if it is
  cmp   w10, #1Ah                                     ; name token?
  beq   .show_line_content_Name_Token                 ; branch if it is
  cmp   w10, #22h                                     ; string token?
  beq   .show_line_content_String_Token               ; branch if it is
  cmp   w10, #27h                                     ; quoted string token?
  beq   .show_line_content_String_Token               ; branch if it is
  cmp   w10, #5Ch                                     ; line continuation?
  bne   .show_line_content_Basic_Token                ; branch if not
  ldrb  w11, [x20, #1]                                ; load the next character
  cmp   w11, #0Ah                                     ; is it a line feed?
  bne   .show_line_content_Basic_Token                ; branch if not
  adr   x9, number_of_lines                           ; line count address
  ldr   x10, [x9]                                     ; load the line count
  sub   x10, x10, #1                                  ; count the attached line
  str   x10, [x9]                                     ; store the line count
  cbnz  x10, .show_line_content_Attached_Line         ; branch if more lines remain
.show_line_content_Basic_Token:
  mov   x0, x20                                       ; token address
  mov   x1, #1                                        ; token length
  bl    display_error_string                          ; write the token
  add   x20, x20, #1                                  ; advance the cursor
  b     .show_line_content_Token                      ; process the next token
.show_line_content_Name_Token:
  add   x20, x20, #5                                  ; skip the token header
  sub   x9, x20, #4                                   ; length field address
  ldr   w1, [x9]                                      ; load the name length
  mov   x0, x20                                       ; name address
  bl    display_error_string                          ; write the name
  sub   x9, x20, #4                                   ; length field address
  ldr   w10, [x9]                                     ; load the name length
  add   x20, x20, x10                                 ; skip the name
  add   x20, x20, #12                                 ; skip the hash block
  b     .show_line_content_Token                      ; process the next token
.show_line_content_String_Token:
  mov   x21, x20                                      ; keep the token start
  ldrb  w2, [x21]                                     ; load the token type
  add   x0, x20, #1                                   ; length field address
  bl    show_string_token_content                     ; write the string
  add   x20, x21, #1                                  ; length field address
  ldr   w10, [x20]                                    ; load the string length
  add   x20, x20, #4                                  ; skip the length
  add   x20, x20, x10                                 ; skip the content
  b     .show_line_content_Token                      ; process the next token
.show_line_content_Attached_Line:
  mov   x0, x20                                       ; continuation address
  mov   x1, #1                                        ; continuation length
  bl    display_error_string                          ; write the continuation
  add   x21, x20, #2                                  ; next line address
  adr   x0, _line_segment_prefix                      ; line segment prefix
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the prefix
  mov   x20, x21                                      ; advance the cursor
  b     .show_line_content_Token                      ; process the next token
.show_line_content_From_Macro:
  ldr   x10, [x19, SourceEntry.text]                  ; load the value definition
  ldr   x0, [x10, ValueDefinition.value]              ; load the preprocessed tokens
  ldr   x1, [x10, ValueDefinition.value_length]       ; load the token length
  ldr   x11, [x19, SourceEntry.line_offset]           ; load the line offset
  add   x0, x0, x11                                   ; apply the line offset
  sub   x1, x1, x11                                   ; remaining length
  cmp   x1, #0                                        ; check the remaining length
  bls   .show_line_content_Shown                      ; branch if there is none
  bl    show_preprocessed_line                        ; write the preprocessed line
.show_line_content_Shown:
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #48                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Displays the contents of a string token.
;
; @param   x0  length field address
; @retval  None
show_string_token_content:
.show_string_token_content_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  mov   w23, w2                                       ; keep the token type
  mov   x19, x0                                       ; keep the length field address
  ldr   w21, [x19]                                    ; load the content length
  add   x20, x19, #4                                  ; content address
.show_string_token_content_Segment:
  adr   x0, _single_quote                             ; opening quote
  mov   x1, #1                                        ; quote length
  bl    display_error_string                          ; write the quote
  cbz   x21, .show_string_token_content_End           ; branch when no content remains
  mov   x22, x21                                      ; keep the segment length
.show_string_token_content_Scan:
  cbz   x21, .show_string_token_content_Scanned       ; branch when the segment ends
  ldrb  w10, [x20]                                    ; load a character
  add   x20, x20, #1                                  ; advance the cursor
  sub   x21, x21, #1                                  ; count the character
  cmp   w10, #27h                                     ; is it a quote?
  bne   .show_string_token_content_Scan               ; branch if not
.show_string_token_content_Scanned:
  sub   x22, x22, x21                                 ; length up to the quote
  sub   x0, x20, x22                                  ; segment start
  mov   x1, x22                                       ; segment length
  bl    display_error_string                          ; write the segment
  cbnz  x21, .show_string_token_content_Segment       ; branch if content remains
.show_string_token_content_End:
  cmp   w23, #27h                                     ; is it a quoted string?


  beq   .show_string_token_content_Shown              ; branch if it is
  adr   x0, _single_quote                             ; closing quote
  mov   x1, #1                                        ; quote length
  bl    display_error_string                          ; write the quote
.show_string_token_content_Shown:
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #64                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Displays a preprocessed token stream.
;
; @param   x0  preprocessed tokens
; @param   x1  total length of the tokens
; @retval  None
show_preprocessed_line:
.show_preprocessed_line_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  mov   x19, x0                                       ; token cursor
  add   x20, x0, x1                                   ; end of the tokens
  adr   x9, preprocessed_text_end                     ; end storage address
  str   x20, [x9]                                     ; store the end
.show_preprocessed_line_Token:
  cmp   x19, x20                                      ; check for the end
  bhs   .show_preprocessed_line_Shown                 ; branch when done
  ldrb  w10, [x19]                                    ; load the token type
  cbz   w10, .show_preprocessed_line_Shown            ; branch at the terminator
  cmp   w10, #1Ah                                     ; name token?
  beq   .show_preprocessed_line_Name_Token            ; branch if it is
  cmp   w10, #22h                                     ; string token?
  beq   .show_preprocessed_line_String_Token          ; branch if it is
  cmp   w10, #27h                                     ; quoted string token?
  beq   .show_preprocessed_line_String_Token          ; branch if it is
  cmp   w10, #30h                                     ; internal number?
  beq   .show_preprocessed_line_Internal_Number       ; branch if it is
  cmp   w10, #40h                                     ; context token?
  beq   .show_preprocessed_line_Context_Token         ; branch if it is
  mov   x0, x19                                       ; token address
  mov   x1, #1                                        ; token length
  bl    display_error_string                          ; write the token
  add   x19, x19, #1                                  ; advance the cursor
  b     .show_preprocessed_line_Token                 ; process the next token
.show_preprocessed_line_Name_Token:
  add   x19, x19, #1                                  ; skip the token type
  ldr   x10, [x19]                                    ; load the string pointer
  add   x19, x19, #8                                  ; skip the pointer
  mov   x0, x10                                       ; string pointer
  ldr   w1, [x0]                                      ; load the string length
  add   x0, x0, #4                                    ; string data address
  bl    display_error_string                          ; write the name
  b     .show_preprocessed_line_Token                 ; process the next token
.show_preprocessed_line_String_Token:
  mov   x21, x19                                      ; keep the token start
  ldr   x0, [x19, #1]                                 ; load the string pointer
  ldrb  w2, [x19]                                     ; load the token type
  bl    show_string_token_content                     ; write the string
  add   x19, x21, #9                                  ; skip the token
  b     .show_preprocessed_line_Token                 ; process the next token
.show_preprocessed_line_Internal_Number:
  add   x19, x19, #1                                  ; skip the token type
  mov   x22, x19                                      ; keep the length address
  mov   x0, x19                                       ; number address
  bl    convert_number_back                           ; convert to decimal digits
  add   x0, x22, #4                                   ; digits address
  ldr   w1, [x22]                                     ; digit count
  bl    display_error_string                          ; write the number
  ldr   w10, [x22]                                    ; load the data length
  add   x19, x19, x10                                 ; skip the data
  add   x19, x19, #4                                  ; skip the length field
  b     .show_preprocessed_line_Token                 ; process the next token
.show_preprocessed_line_Context_Token:
  add   x19, x19, #1                                  ; skip the token type
  add   x19, x19, #sizeof.RecognitionContext          ; skip the context
  b     .show_preprocessed_line_Token                 ; process the next token
.show_preprocessed_line_Shown:
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #64                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Displays the registered errors.
;
; @details Walks every error, shows its source context from the innermost
;          entry outwards, and prints the formatted message.
;
; @param   None
; @retval  None
show_errors:
.show_errors_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  adr   x9, first_error                               ; error list address
  ldr   x19, [x9]                                     ; load the first error
.show_errors_Display:
  cbz   x19, .show_errors_Epilogue                    ; branch when done
  ldr   x10, [x19, #sizeof.Error]                     ; load the entry count
  cbz   x10, .show_errors_Message                     ; branch if there is no context
  add   x20, x19, #sizeof.Error                       ; first entry address
  add   x20, x20, #sizeof.SourceContext               ; skip the context header
  sub   x23, x10, #1                                  ; last entry index
  mov   x24, #sizeof.SourceEntry                      ; entry size
  mul   x23, x23, x24                                 ; last entry offset
  add   x21, x20, x23                                 ; last entry address
  adr   x9, last_source_entry                         ; last entry storage
  str   x21, [x9]                                     ; store the last entry
  adr   x9, trace_mode                                ; trace mode address
  ldrb  w10, [x9]                                     ; load the trace mode
  tst   w10, #TRACE_ERROR_STACK                       ; is stack tracing enabled?
  bne   .show_errors_Context                          ; branch if it is
  adr   x9, last_file_source_entry                    ; last file entry storage
  str   xzr, [x9]                                     ; clear the last file entry
.show_errors_Find_File:
  ldrb  w10, [x21, SourceEntry.type]                  ; load the entry type
  cmp   w10, #SOURCE_FILE                             ; is it a file source?
  beq   .show_errors_File_Found                       ; branch if it is
  cmp   x21, x20                                      ; was this the first entry?
  beq   .show_errors_Context                          ; branch if it was
  sub   x21, x21, #sizeof.SourceEntry                 ; previous entry
  b     .show_errors_Find_File                        ; check the previous entry
.show_errors_File_Found:
  adr   x9, last_file_source_entry                    ; last file entry storage
  str   x21, [x9]                                     ; store the last file entry
.show_errors_Context:
  ldrb  w10, [x20, SourceEntry.type]                  ; load the entry type
  cmp   w10, #SOURCE_MEMORY                           ; is it a memory source?
  beq   .show_errors_Memory                           ; branch if it is
  cmp   w10, #SOURCE_MACRO                            ; is it a macro source?
  bne   .show_errors_Name                             ; branch if not
  adr   x0, _macro_source                             ; macro source prefix
  ldrb  w10, [x20, SourceEntry.flags]                 ; load the entry flags
  tst   w10, #SRCF_PREPROCESSED                       ; is it preprocessed?
  beq   .show_errors_Type                             ; branch if not
  adr   x0, _preprocessed_source                      ; preprocessed source prefix
.show_errors_Type:
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the prefix
.show_errors_Name:
  ldr   x0, [x20, SourceEntry.name]                   ; load the source name
  cbz   x0, .show_errors_Unnamed                      ; branch if there is none
  ldr   x1, [x20, SourceEntry.name_length]            ; load the name length
  mvn   x10, xzr                                      ; unknown length sentinel
  cmp   x1, x10                                       ; is it a symbol name?
  beq   .show_errors_Symbol                           ; branch if it is
  bl    display_error_string                          ; write the source name
  b     .show_errors_Line_Number                      ; show the line number
.show_errors_Symbol:
  bl    show_symbol_name                              ; write the symbol name
  b     .show_errors_Line_Number                      ; show the line number
.show_errors_Unnamed:
  adr   x0, _unnamed_source                           ; unnamed source prefix
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the prefix
  b     .show_errors_Line_Number                      ; show the line number
.show_errors_Memory:
  adr   x0, _memory_source                            ; memory source prefix
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the prefix
.show_errors_Line_Number:
  adr   x0, _line_number_prefix                       ; line number prefix
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the prefix
  ldr   x0, [x20, SourceEntry.line_number]            ; load the line number
  bl    itoa                                          ; convert to decimal
  bl    display_error_string                          ; write the line number
  adr   x0, _line_number_suffix                       ; line number suffix
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the suffix
  ldr   x10, [x20, SourceEntry.line_number]           ; load the line number
  cbz   x10, .show_errors_Skip                        ; branch if there is no line
  adr   x9, trace_mode                                ; trace mode address
  ldrb  w10, [x9]                                     ; load the trace mode
  tst   w10, #TRACE_ERROR_STACK                       ; is stack tracing enabled?
  bne   .show_errors_Line                             ; branch if it is
  adr   x9, last_source_entry                         ; last entry address
  ldr   x10, [x9]                                     ; load the last entry
  cmp   x20, x10                                      ; is this the last entry?
  beq   .show_errors_Last_Content                     ; branch if it is
  adr   x9, last_file_source_entry                    ; last file entry address
  ldr   x10, [x9]                                     ; load the last file entry
  cmp   x20, x10                                      ; is this the last file entry?
  beq   .show_errors_Line                             ; branch if it is
.show_errors_Skip:
  adr   x0, _space                                    ; separator space
  b     .show_errors_Next                             ; show the separator
.show_errors_Last_Content:
  ldr   x10, [x19, Error.flags]                       ; load the error flags
  tst   x10, #ERR_CUSTOM                              ; is it a custom error?
  bne   .show_errors_Skip                             ; branch if it is
.show_errors_Line:
  ldrb  w10, [x20, SourceEntry.type]                  ; load the entry type
  cmp   w10, #SOURCE_CALM                             ; is it a CALM source?
  beq   .show_errors_Calm                             ; branch if it is
  adr   x0, _line_content_prefix                      ; line content prefix
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the prefix
  mov   x0, x20                                       ; source entry
  bl    show_line_content                             ; write the line content
  adr   x0, _new_line                                 ; separator newline
  b     .show_errors_Next                             ; show the separator
.show_errors_Calm:
  adr   x0, _calm_source                              ; CALM source prefix
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the prefix
  adr   x0, _new_line                                 ; separator newline
.show_errors_Next:
  mov   x22, x0                                       ; keep the separator
.show_errors_Find_Next:
  adr   x9, last_source_entry                         ; last entry address
  ldr   x10, [x9]                                     ; load the last entry
  cmp   x20, x10                                      ; is this the last entry?
  beq   .show_errors_Shown                            ; branch if it is
  add   x20, x20, #sizeof.SourceEntry                 ; next entry
  adr   x9, trace_mode                                ; trace mode address
  ldrb  w10, [x9]                                     ; load the trace mode
  tst   w10, #TRACE_ERROR_STACK                       ; is stack tracing enabled?
  bne   .show_errors_Display_Separator                ; branch if it is
  ldrb  w10, [x20, SourceEntry.flags]                 ; load the entry flags
  tst   w10, #SRCF_PREPROCESSED                       ; is it preprocessed?
  bne   .show_errors_Find_Next                        ; branch if it is
.show_errors_Display_Separator:
  mov   x0, x22                                       ; separator string
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the separator
  b     .show_errors_Context                          ; show the next entry
.show_errors_Shown:
  adr   x0, _new_line                                 ; separator newline
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the separator
  ldrb  w10, [x20, SourceEntry.type]                  ; load the last entry type
  cmp   w10, #SOURCE_CALM                             ; is it a CALM source?
  beq   .show_errors_Preprocessed                     ; branch if it is
  ldr   x10, [x19, Error.flags]                       ; load the error flags
  tst   x10, #ERR_CUSTOM                              ; is it a custom error?
  bne   .show_errors_Message                          ; branch if it is
.show_errors_Preprocessed:
  ldr   x10, [x19, Error.preprocessed_length]         ; load the preprocessed length
  cbz   x10, .show_errors_Message                     ; branch if there is none
  adr   x0, _preprocessed_text_prefix                 ; preprocessed text prefix
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the prefix
  ldr   x0, [x19, Error.preprocessed_data]            ; load the preprocessed text
  ldr   x1, [x19, Error.preprocessed_length]          ; load the text length
  bl    show_preprocessed_line                        ; write the text
  adr   x0, _new_line                                 ; separator newline
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_error_string                          ; write the separator
.show_errors_Message:
  mov   x0, x19                                       ; error record
  bl    show_error_message                            ; write the message
  ldr   x19, [x19, Error.next]                        ; load the next error
  b     .show_errors_Display                          ; display the next error
.show_errors_Epilogue:
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #64                                   ; release the stack frame
  ret                                                 ; return to caller

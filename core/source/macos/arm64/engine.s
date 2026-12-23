/**
 * FILE: engine.s
 *
 * DESCRIPTION:
 * AArch64 assembler engine for fasmg. Processes source lines, defines
 * symbols, and emits directive data.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ SYMBOL_TYPE, 0                                   // symbol type field
.equ SYMBOL_VALUE, 8                                  // symbol value field

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Initializes the assembler engine.
 *
 * @param   x0  output buffer size
 * @retval  x0  zero on success
 */
.global _Engine_Initialize                            // export the routine
_Engine_Initialize:
.Engine_Initialize_Prologue:
  stp   x29, x30, [sp, #-32]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  mov   x19, x0                                       // keep the buffer size
  mov   x0, #8                                        // hash bits
  bl    _Symbol_Initialize                            // initialize the symbols
  mov   x0, x19                                       // requested buffer size
  bl    _Memory_Allocate                              // allocate the output buffer
  adrp  x9, engine_output@PAGE                        // output page
  add   x9, x9, engine_output@PAGEOFF                 // output address
  str   x0, [x9]                                      // store the buffer
  adrp  x9, engine_capacity@PAGE                      // capacity page
  add   x9, x9, engine_capacity@PAGEOFF               // capacity address
  str   x1, [x9]                                      // store the capacity
  adrp  x9, engine_used@PAGE                          // used page
  add   x9, x9, engine_used@PAGEOFF                   // used address
  str   xzr, [x9]                                     // no output yet
  adrp  x9, engine_address@PAGE                       // address page
  add   x9, x9, engine_address@PAGEOFF                // address address
  str   xzr, [x9]                                     // start at zero
  mov   x0, #0                                        // report success
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #32                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Assembles an ASCIIZ source line.
 *
 * @param   x0  source line
 * @retval  x0  zero on success, one on error
 */
.global _Engine_Assemble_String                       // export the routine
_Engine_Assemble_String:
.Engine_Assemble_String_Prologue:
  mov   x1, #0                                        // line length
.Engine_Assemble_String_Measure:
  ldrb  w2, [x0, x1]                                  // load a character
  cbz   w2, .Engine_Assemble_String_Ready             // stop at the terminator
  add   x1, x1, #1                                    // count the character
  b     .Engine_Assemble_String_Measure               // measure the next character
.Engine_Assemble_String_Ready:
  b     _Engine_Assemble_Line                         // assemble the line

/**
 * @brief   Assembles one source line.
 *
 * @details Supports symbol definitions (`name = expression`), labels
 *          (`name:`), and the `db`, `dq`, and `org` directives.
 *
 * @param   x0  line text
 * @param   x1  line length
 * @retval  x0  zero on success, one on error
 */
.global _Engine_Assemble_Line                         // export the routine
_Engine_Assemble_Line:
.Engine_Assemble_Line_Prologue:
  stp   x29, x30, [sp, #-64]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
  mov   x19, x0                                       // line cursor
  add   x20, x0, x1                                   // line end
.Engine_Assemble_Line_Skip:
  bl    engine_skip_spaces                            // skip leading spaces
  cmp   x19, x20                                      // check for the end
  b.hs  .Engine_Assemble_Line_Success                 // branch if the line is empty
.Engine_Assemble_Line_Name:
  mov   x21, x19                                      // name start
.Engine_Assemble_Line_Name_Loop:
  cmp   x19, x20                                      // check for the end
  b.hs  .Engine_Assemble_Line_Name_Done               // branch at the end
  ldrb  w9, [x19]                                     // load the character
  cmp   w9, #'_'                                      // underscore?
  b.eq  .Engine_Assemble_Line_Name_Accept             // accept it
  cmp   w9, #'.'                                      // dot?
  b.eq  .Engine_Assemble_Line_Name_Accept             // accept it
  cmp   w9, #'0'                                      // digit range?
  b.lo  .Engine_Assemble_Line_Name_Letter             // branch if below
  cmp   w9, #'9'                                      // digit range?
  b.hi  .Engine_Assemble_Line_Name_Letter             // branch if above
  b     .Engine_Assemble_Line_Name_Accept             // accept the digit
.Engine_Assemble_Line_Name_Letter:
  orr   w10, w9, #0x20                                // fold to lowercase
  cmp   w10, #'a'                                     // letter range?
  b.lo  .Engine_Assemble_Line_Name_Done               // stop if below
  cmp   w10, #'z'                                     // letter range?
  b.hi  .Engine_Assemble_Line_Name_Done               // stop if above
.Engine_Assemble_Line_Name_Accept:
  add   x19, x19, #1                                  // advance the cursor
  b     .Engine_Assemble_Line_Name_Loop               // scan the next character
.Engine_Assemble_Line_Name_Done:
  sub   x22, x19, x21                                 // name length
  cbz   x22, .Engine_Assemble_Line_Error              // branch if there is no name
  bl    engine_skip_spaces                            // skip spaces
  mov   x0, x21                                       // name address
  mov   x1, x22                                       // name length
  mov   x2, x19                                       // line cursor
  mov   x3, x20                                       // line end
  bl    engine_condition_line                         // handle conditional directives
  cbnz  x0, .Engine_Assemble_Line_Success             // branch if handled
  cmp   x19, x20                                      // check for the end
  bhs   .Engine_Assemble_Line_Error                   // branch if the line is incomplete
  ldrb  w9, [x19]                                     // load the character
  cmp   w9, #'='                                      // assignment?
  beq   .Engine_Assemble_Line_Equ                     // branch if it is
  cmp   w9, #':'                                      // label?
  beq   .Engine_Assemble_Line_Label                   // branch if it is
  b     .Engine_Assemble_Line_Directive               // otherwise a directive
.Engine_Assemble_Line_Equ:
  add   x19, x19, #1                                  // skip the equals sign
  mov   x0, x19                                       // expression text
  sub   x1, x20, x19                                  // expression length
  bl    _Expression_Evaluate                          // evaluate the expression
  cbnz  x1, .Engine_Assemble_Line_Error               // branch on error
  mov   x3, x0                                        // symbol value
  mov   x0, x21                                       // name address
  mov   x1, x22                                       // name length
  mov   x2, #0                                        // symbol type
  bl    _Symbol_Insert                                // define the symbol
  b     .Engine_Assemble_Line_Success                 // done
.Engine_Assemble_Line_Label:
  add   x19, x19, #1                                  // skip the colon
  mov   x0, x21                                       // name address
  mov   x1, x22                                       // name length
  mov   x2, #0                                        // symbol type
  adrp  x3, engine_address@PAGE                       // address page
  add   x3, x3, engine_address@PAGEOFF                // address address
  ldr   x3, [x3]                                      // current address
  bl    _Symbol_Insert                                // define the label
  b     .Engine_Assemble_Line_Skip                    // process the rest of the line
.Engine_Assemble_Line_Directive:
  cmp   x22, #2                                       // two-character directive?
  b.ne  .Engine_Assemble_Line_Check_Org               // branch if not
  mov   x0, x21                                       // name address
  adrp  x1, dir_db@PAGE                               // directive page
  add   x1, x1, dir_db@PAGEOFF                        // directive address
  mov   x2, #2                                        // name length
  bl    _Memory_Compare                               // compare the names
  cbz   x0, .Engine_Assemble_Line_Emit_Byte           // branch if it matches
  mov   x0, x21                                       // name address
  adrp  x1, dir_dq@PAGE                               // directive page
  add   x1, x1, dir_dq@PAGEOFF                        // directive address
  mov   x2, #2                                        // name length
  bl    _Memory_Compare                               // compare the names
  cbz   x0, .Engine_Assemble_Line_Emit_Qword          // branch if it matches
  mov   x0, x21                                       // name address
  adrp  x1, dir_dw@PAGE                               // directive page
  add   x1, x1, dir_dw@PAGEOFF                        // directive address
  mov   x2, #2                                        // name length
  bl    _Memory_Compare                               // compare the names
  cbz   x0, .Engine_Assemble_Line_Emit_Word           // branch if it matches
  mov   x0, x21                                       // name address
  adrp  x1, dir_dd@PAGE                               // directive page
  add   x1, x1, dir_dd@PAGEOFF                        // directive address
  mov   x2, #2                                        // name length
  bl    _Memory_Compare                               // compare the names
  cbz   x0, .Engine_Assemble_Line_Emit_Dword          // branch if it matches
  mov   x0, x21                                       // name address
  adrp  x1, dir_rb@PAGE                               // directive page
  add   x1, x1, dir_rb@PAGEOFF                        // directive address
  mov   x2, #2                                        // name length
  bl    _Memory_Compare                               // compare the names
  cbz   x0, .Engine_Assemble_Line_Reserve_Byte        // branch if it matches
  mov   x0, x21                                       // name address
  adrp  x1, dir_rw@PAGE                               // directive page
  add   x1, x1, dir_rw@PAGEOFF                        // directive address
  mov   x2, #2                                        // name length
  bl    _Memory_Compare                               // compare the names
  cbz   x0, .Engine_Assemble_Line_Reserve_Word        // branch if it matches
  mov   x0, x21                                       // name address
  adrp  x1, dir_rd@PAGE                               // directive page
  add   x1, x1, dir_rd@PAGEOFF                        // directive address
  mov   x2, #2                                        // name length
  bl    _Memory_Compare                               // compare the names
  cbz   x0, .Engine_Assemble_Line_Reserve_Dword       // branch if it matches
  mov   x0, x21                                       // name address
  adrp  x1, dir_rq@PAGE                               // directive page
  add   x1, x1, dir_rq@PAGEOFF                        // directive address
  mov   x2, #2                                        // name length
  bl    _Memory_Compare                               // compare the names
  cbz   x0, .Engine_Assemble_Line_Reserve_Qword       // branch if it matches
  b     .Engine_Assemble_Line_Error                   // unknown directive
.Engine_Assemble_Line_Check_Org:
  cmp   x22, #3                                       // three-character directive?
  b.ne  .Engine_Assemble_Line_Error                   // branch if not
  mov   x0, x21                                       // name address
  adrp  x1, dir_org@PAGE                              // directive page
  add   x1, x1, dir_org@PAGEOFF                       // directive address
  mov   x2, #3                                        // name length
  bl    _Memory_Compare                               // compare the names
  cbnz  x0, .Engine_Assemble_Line_Error               // branch if it does not match
  mov   x0, x19                                       // expression text
  sub   x1, x20, x19                                  // expression length
  bl    _Expression_Evaluate                          // evaluate the address
  cbnz  x1, .Engine_Assemble_Line_Error               // branch on error
  adrp  x9, engine_address@PAGE                       // address page
  add   x9, x9, engine_address@PAGEOFF                // address address
  str   x0, [x9]                                      // set the address
  b     .Engine_Assemble_Line_Success                 // done
.Engine_Assemble_Line_Emit_Byte:
  mov   x23, #1                                       // element size
  b     .Engine_Assemble_Line_Emit
.Engine_Assemble_Line_Emit_Qword:
  mov   x23, #8                                       // element size
.Engine_Assemble_Line_Emit:
  mov   x0, x19                                       // expression text
  sub   x1, x20, x19                                  // expression length
  bl    _Expression_Evaluate_Prefix                   // evaluate one value
  cbnz  x1, .Engine_Assemble_Line_Error               // branch on error
  mov   x24, x2                                       // keep the end cursor
  bl    engine_emit                                   // emit the value
  cbnz  x0, .Engine_Assemble_Line_Error               // branch on error
  mov   x19, x24                                      // continue after the value
  bl    engine_skip_spaces                            // skip spaces
  cmp   x19, x20                                      // check for the end
  b.hs  .Engine_Assemble_Line_Success                 // branch when done
  ldrb  w9, [x19]                                     // load the character
  cmp   w9, #','                                      // separator?
  b.ne  .Engine_Assemble_Line_Error                   // branch if not
  add   x19, x19, #1                                  // skip the separator
  b     .Engine_Assemble_Line_Emit                    // emit the next value
.Engine_Assemble_Line_Emit_Word:
  mov   x23, #2                                       // element size
  b     .Engine_Assemble_Line_Emit                    // emit the value
.Engine_Assemble_Line_Emit_Dword:
  mov   x23, #4                                       // element size
  b     .Engine_Assemble_Line_Emit                    // emit the value
.Engine_Assemble_Line_Reserve_Byte:
  mov   x23, #1                                       // element size
  b     .Engine_Assemble_Line_Reserve                 // reserve the space
.Engine_Assemble_Line_Reserve_Word:
  mov   x23, #2                                       // element size
  b     .Engine_Assemble_Line_Reserve                 // reserve the space
.Engine_Assemble_Line_Reserve_Dword:
  mov   x23, #4                                       // element size
  b     .Engine_Assemble_Line_Reserve                 // reserve the space
.Engine_Assemble_Line_Reserve_Qword:
  mov   x23, #8                                       // element size
.Engine_Assemble_Line_Reserve:
  mov   x0, x19                                       // expression text
  sub   x1, x20, x19                                  // expression length
  bl    _Expression_Evaluate                          // evaluate the element count
  cbnz  x1, .Engine_Assemble_Line_Error               // branch on error
  mul   x0, x0, x23                                   // bytes to reserve
  adrp  x9, engine_used@PAGE                          // used page
  add   x9, x9, engine_used@PAGEOFF                   // used address
  ldr   x10, [x9]                                     // used length
  add   x11, x10, x0                                  // new used length
  adrp  x12, engine_capacity@PAGE                     // capacity page
  add   x12, x12, engine_capacity@PAGEOFF             // capacity address
  ldr   x13, [x12]                                    // capacity
  cmp   x11, x13                                      // check the capacity
  b.hi  .Engine_Assemble_Line_Error                   // branch on overflow
  adrp  x12, engine_output@PAGE                       // output page
  add   x12, x12, engine_output@PAGEOFF               // output address
  ldr   x12, [x12]                                    // output buffer
  add   x12, x12, x10                                 // destination
  mov   x14, #0                                       // byte index
.Engine_Assemble_Line_Reserve_Loop:
  cmp   x14, x0                                       // check the size
  bhs   .Engine_Assemble_Line_Reserve_Done            // branch when done
  strb  wzr, [x12, x14]                               // clear the byte
  add   x14, x14, #1                                  // advance the index
  b     .Engine_Assemble_Line_Reserve_Loop            // clear the next byte
.Engine_Assemble_Line_Reserve_Done:
  str   x11, [x9]                                     // store the used length
  b     .Engine_Assemble_Line_Success                 // done
.Engine_Assemble_Line_Success:
  mov   x0, #0                                        // report success
  b     .Engine_Assemble_Line_Epilogue
.Engine_Assemble_Line_Error:
  mov   x0, #1                                        // report an error
.Engine_Assemble_Line_Epilogue:
  ldp   x23, x24, [sp, #48]                           // restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #64                           // restore frame pointer and link register
  ret                                                 // return to caller

; @brief   Skips spaces and tabs.
;
; @param   x19 cursor (updated)
; @param   x20 line end
; @retval  None
engine_skip_spaces:
.engine_skip_spaces_Loop:
  cmp   x19, x20                                      // check for the end
  b.hs  .engine_skip_spaces_Done                      // branch at the end
  ldrb  w9, [x19]                                     // load the character
  cmp   w9, #' '                                      // space?
  b.eq  .engine_skip_spaces_Advance                   // branch if it is
  cmp   w9, #9                                        // tab?
  b.ne  .engine_skip_spaces_Done                      // branch if not
.engine_skip_spaces_Advance:
  add   x19, x19, #1                                  // advance the cursor
  b     .engine_skip_spaces_Loop                      // check the next character
.engine_skip_spaces_Done:
  ret                                                 // return to caller

; @brief   Emits a value into the output buffer.
;
; @param   x0  value
; @param   x23 element size in bytes
; @retval  x0  zero on success, one on error
engine_emit:
.engine_emit_Prologue:
  adrp  x9, engine_used@PAGE                          // used page
  add   x9, x9, engine_used@PAGEOFF                   // used address
  ldr   x10, [x9]                                     // used length
  add   x11, x10, x23                                 // new used length
  adrp  x12, engine_capacity@PAGE                     // capacity page
  add   x12, x12, engine_capacity@PAGEOFF             // capacity address
  ldr   x13, [x12]                                    // capacity
  cmp   x11, x13                                      // check the capacity
  b.hi  .engine_emit_Overflow                         // branch on overflow
  adrp  x12, engine_output@PAGE                       // output page
  add   x12, x12, engine_output@PAGEOFF               // output address
  ldr   x12, [x12]                                    // output buffer
  add   x12, x12, x10                                 // destination
  mov   x14, #0                                       // byte index
.engine_emit_Loop:
  cmp   x14, x23                                      // check the size
  b.hs  .engine_emit_Done                             // branch when done
  lsl   x15, x14, #3                                  // bit offset
  lsr   x15, x0, x15                                  // extract the byte
  strb  w15, [x12, x14]                               // store the byte
  add   x14, x14, #1                                  // advance the index
  b     .engine_emit_Loop                             // emit the next byte
.engine_emit_Done:
  str   x11, [x9]                                     // store the used length
  mov   x0, #0                                        // report success
  ret                                                 // return to caller
.engine_emit_Overflow:
  mov   x0, #1                                        // report an error
  ret                                                 // return to caller

/**
 * Test data and constants.
 * The data section is used for static data.
 */
.section __DATA,__data                                // data section

dir_db:
  .ascii "db"                                         // byte data directive
dir_dq:
  .ascii "dq"                                         // qword data directive
dir_dw:
  .ascii "dw"                                         // word data directive
dir_dd:
  .ascii "dd"                                         // dword data directive
dir_rb:
  .ascii "rb"                                         // byte reserve directive
dir_rw:
  .ascii "rw"                                         // word reserve directive
dir_rd:
  .ascii "rd"                                         // dword reserve directive
dir_rq:
  .ascii "rq"                                         // qword reserve directive
dir_org:
  .ascii "org"                                        // address directive

/**
 * Uninitialized global data.
 * The .bss section is used for uninitialized global or static variables.
 */
.section __DATA,__bss                                 // BSS section
.p2align 3                                            // align to 8-byte boundary

.global engine_output, engine_used, engine_address    // export the state

engine_output:
  .zero 8                                             // output buffer
engine_capacity:
  .zero 8                                             // output capacity
engine_used:
  .zero 8                                             // output length
engine_address:
  .zero 8                                             // current address

.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Assembles a block of source text.
 *
 * @details Splits the text into lines and assembles each one.
 *
 * @param   x0  source text
 * @param   x1  text length
 * @retval  x0  zero on success, one on error
 */
.global _Engine_Assemble_Text                         // export the routine
_Engine_Assemble_Text:
.Engine_Assemble_Text_Prologue:
  stp   x29, x30, [sp, #-64]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
  mov   x19, x0                                       // text cursor
  add   x20, x0, x1                                   // text end
  mov   x21, x0                                       // line start
.Engine_Assemble_Text_Loop:
  cmp   x19, x20                                      // check for the end
  b.hs  .Engine_Assemble_Text_Last                    // branch at the end
  ldrb  w9, [x19]                                     // load the character
  cmp   w9, #0x0A                                     // end of line?
  b.ne  .Engine_Assemble_Text_Advance                 // branch if not
  mov   x1, x19                                       // line end
  sub   x1, x1, x21                                   // line length
  cbz   x1, .Engine_Assemble_Text_Next                // branch if the line is empty
  sub   x9, x19, #1                                   // previous character
  ldrb  w10, [x9]                                     // load the previous character
  cmp   w10, #0x0D                                    // carriage return?
  b.ne  .Engine_Assemble_Text_Line                    // branch if not
  sub   x1, x1, #1                                    // drop the carriage return
.Engine_Assemble_Text_Line:
  mov   x0, x21                                       // line start
  bl    _Engine_Assemble_Line                         // assemble the line
  cbnz  x0, .Engine_Assemble_Text_Error               // branch on error
.Engine_Assemble_Text_Next:
  add   x21, x19, #1                                  // next line start
.Engine_Assemble_Text_Advance:
  add   x19, x19, #1                                  // advance the cursor
  b     .Engine_Assemble_Text_Loop                    // process the next character
.Engine_Assemble_Text_Last:
  mov   x1, x19                                       // line end
  sub   x1, x1, x21                                   // line length
  cbz   x1, .Engine_Assemble_Text_Success             // branch if the line is empty
  mov   x0, x21                                       // line start
  bl    _Engine_Assemble_Line                         // assemble the last line
  cbnz  x0, .Engine_Assemble_Text_Error               // branch on error
.Engine_Assemble_Text_Success:
  mov   x0, #0                                        // report success
  b     .Engine_Assemble_Text_Epilogue
.Engine_Assemble_Text_Error:
  mov   x0, #1                                        // report an error
.Engine_Assemble_Text_Epilogue:
  ldp   x23, x24, [sp, #48]                           // restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #64                           // restore frame pointer and link register
  ret                                                 // return to caller


// @brief Matches a symbol name against a directive.
engine_match_name:
engine_match_name_Prologue:
  stp   x29, x30, [sp, #-16]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  cmp   x1, x3                                        // compare the lengths
  b.ne  engine_match_name_No                          // branch if they differ
  mov   x9, x0                                        // keep the name
  mov   x10, x1                                       // keep the length
  mov   x0, x9                                        // name address
  mov   x1, x2                                        // literal address
  mov   x2, x10                                       // name length
  bl    _Memory_Compare                               // compare the bytes
  cbz   x0, engine_match_name_Yes                     // branch if equal
engine_match_name_No:
  mov   x0, #0                                        // report no match
  b     engine_match_name_Done                        // return
engine_match_name_Yes:
  mov   x0, #1                                        // report a match
engine_match_name_Done:
  ldp   x29, x30, [sp], #16                           // restore frame pointer and link register
  ret                                                 // return to caller

; @brief   Returns whether assembly is currently skipping.
;
; @retval  x0  one when skipping, zero otherwise
engine_condition_skipping:
  adrp  x9, engine_condition_depth@PAGE
  add   x9, x9, engine_condition_depth@PAGEOFF
  ldr   x10, [x9]
  cbz   x10, engine_condition_skipping_Active
  adrp  x11, engine_condition_stack@PAGE
  add   x11, x11, engine_condition_stack@PAGEOFF
  sub   x12, x10, #1
  ldrb  w13, [x11, x12]
  cbz   w13, engine_condition_skipping_Active
  mov   x0, #1
  ret
engine_condition_skipping_Active:
  mov   x0, #0
  ret

; @brief   Pushes a condition state.
;
; @param   x0  state
; @retval  None
engine_condition_push:
  adrp  x9, engine_condition_depth@PAGE
  add   x9, x9, engine_condition_depth@PAGEOFF
  ldr   x10, [x9]
  cmp   x10, #256
  b.hs  engine_condition_push_Done
  adrp  x11, engine_condition_stack@PAGE
  add   x11, x11, engine_condition_stack@PAGEOFF
  strb  w0, [x11, x10]
  add   x10, x10, #1
  str   x10, [x9]
engine_condition_push_Done:
  ret

; @brief   Pops a condition state.
;
; @retval  x0  state, or -1 when the stack is empty
engine_condition_pop:
  adrp  x9, engine_condition_depth@PAGE
  add   x9, x9, engine_condition_depth@PAGEOFF
  ldr   x10, [x9]
  cbz   x10, engine_condition_pop_Empty
  sub   x10, x10, #1
  str   x10, [x9]
  adrp  x11, engine_condition_stack@PAGE
  add   x11, x11, engine_condition_stack@PAGEOFF
  ldrb  w0, [x11, x10]
  ret
engine_condition_pop_Empty:
  mvn   x0, xzr
  ret

; @brief   Reads the top condition state.
;
; @retval  x0  state, or -1 when the stack is empty
engine_condition_top:
  adrp  x9, engine_condition_depth@PAGE
  add   x9, x9, engine_condition_depth@PAGEOFF
  ldr   x10, [x9]
  cbz   x10, engine_condition_top_Empty
  sub   x10, x10, #1
  adrp  x11, engine_condition_stack@PAGE
  add   x11, x11, engine_condition_stack@PAGEOFF
  ldrb  w0, [x11, x10]
  ret
engine_condition_top_Empty:
  mvn   x0, xzr
  ret

; @brief   Replaces the top condition state.
;
; @param   x0  state
; @retval  None
engine_condition_set:
  adrp  x9, engine_condition_depth@PAGE
  add   x9, x9, engine_condition_depth@PAGEOFF
  ldr   x10, [x9]
  cbz   x10, engine_condition_set_Done
  sub   x10, x10, #1
  adrp  x11, engine_condition_stack@PAGE
  add   x11, x11, engine_condition_stack@PAGEOFF
  strb  w0, [x11, x10]
engine_condition_set_Done:
  ret

; @brief   Handles conditional directives for one line.
;
; @param   x0  name address
; @param   x1  name length
; @param   x2  line cursor
; @param   x3  line end
; @retval  x0  one when the line was handled, zero otherwise
engine_condition_line:
engine_condition_line_Prologue:
  stp   x29, x30, [sp, #-64]!
  mov   x29, sp
  stp   x19, x20, [sp, #16]
  stp   x21, x22, [sp, #32]
  stp   x23, x24, [sp, #48]
  mov   x19, x0
  mov   x20, x1
  mov   x21, x2
  mov   x22, x3
  mov   x23, #0
  mov   x0, x19
  mov   x1, x20
  adrp  x2, dir_if@PAGE
  add   x2, x2, dir_if@PAGEOFF
  mov   x3, #2
  bl    engine_match_name
  cbnz  x0, engine_condition_line_If
  mov   x0, x19
  mov   x1, x20
  adrp  x2, dir_else@PAGE
  add   x2, x2, dir_else@PAGEOFF
  mov   x3, #4
  bl    engine_match_name
  cbnz  x0, engine_condition_line_Else
  mov   x0, x19
  mov   x1, x20
  adrp  x2, dir_end@PAGE
  add   x2, x2, dir_end@PAGEOFF
  mov   x3, #3
  bl    engine_match_name
  cbnz  x0, engine_condition_line_End
  b     engine_condition_line_Matched
engine_condition_line_If:
  mov   x23, #1
  b     engine_condition_line_Matched
engine_condition_line_Else:
  mov   x23, #2
  b     engine_condition_line_Matched
engine_condition_line_End:
  mov   x23, #3
engine_condition_line_Matched:
  bl    engine_condition_skipping
  cbnz  x0, engine_condition_line_Skipping
  cbz   x23, engine_condition_line_Not_Handled
  cmp   x23, #1
  b.eq  engine_condition_line_Active_If
  cmp   x23, #2
  b.eq  engine_condition_line_Active_Else
  b     engine_condition_line_Active_End
engine_condition_line_Skipping:
  cmp   x23, #1
  b.eq  engine_condition_line_Skip_If
  cmp   x23, #2
  b.eq  engine_condition_line_Skip_Else
  cmp   x23, #3
  b.eq  engine_condition_line_Skip_End
  b     engine_condition_line_Handled
engine_condition_line_Active_If:
  cmp   x21, x22
  b.hs  engine_condition_line_Active_If_False
  mov   x0, x21
  sub   x1, x22, x21
  bl    _Expression_Evaluate
  cbnz  x1, engine_condition_line_Handled
  cbz   x0, engine_condition_line_Active_If_False
  mov   x0, #0
  b     engine_condition_line_Active_If_Push
engine_condition_line_Active_If_False:
  mov   x0, #1
engine_condition_line_Active_If_Push:
  bl    engine_condition_push
  b     engine_condition_line_Handled
engine_condition_line_Skip_If:
  mov   x0, #2
  bl    engine_condition_push
  b     engine_condition_line_Handled
engine_condition_line_Active_Else:
  bl    engine_condition_top
  mvn   x1, xzr
  cmp   x0, x1
  b.eq  engine_condition_line_Handled
  cbz   x0, engine_condition_line_Active_Else_Deactivate
  cmp   x0, #1
  b.ne  engine_condition_line_Handled
  mov   x0, #0
  bl    engine_condition_set
  b     engine_condition_line_Handled
engine_condition_line_Active_Else_Deactivate:
  mov   x0, #2
  bl    engine_condition_set
  b     engine_condition_line_Handled
engine_condition_line_Skip_Else:
  bl    engine_condition_top
  mvn   x1, xzr
  cmp   x0, x1
  b.eq  engine_condition_line_Handled
  cmp   x0, #1
  b.ne  engine_condition_line_Handled
  mov   x0, #0
  bl    engine_condition_set
  b     engine_condition_line_Handled
engine_condition_line_Active_End:
engine_condition_line_Skip_End:
  bl    engine_condition_pop
  mvn   x1, xzr
  cmp   x0, x1
  b.eq  engine_condition_line_Handled
  b     engine_condition_line_Handled
engine_condition_line_Not_Handled:
  mov   x0, #0
  b     engine_condition_line_Epilogue
engine_condition_line_Handled:
  mov   x0, #1
engine_condition_line_Epilogue:
  ldp   x23, x24, [sp, #48]
  ldp   x21, x22, [sp, #32]
  ldp   x19, x20, [sp, #16]
  ldp   x29, x30, [sp], #64
  ret

.section __DATA,__data
dir_if:
  .ascii "if"
dir_else:
  .ascii "else"
dir_end:
  .ascii "end"

.section __DATA,__bss
.p2align 3
engine_condition_depth:
  .zero 8
engine_condition_stack:
  .zero 256

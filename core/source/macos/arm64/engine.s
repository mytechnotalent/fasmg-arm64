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

.equ MACRO_DESC_COUNT, 0                              // parameter count field
.equ MACRO_DESC_BODY, 8                               // body pointer field
.equ MACRO_DESC_PARAMS, 16                            // parameter array field
.equ MACRO_DESC_HEADER, 24                            // descriptor header size
.equ MACRO_PARAM_ENTRY, 16                            // parameter entry size
.equ MACRO_MAX_PARAMS, 16                             // maximum parameters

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
  mov   x0, #8                                        // hash bits
  bl    _Map_Create                                   // create the macro map
  adrp  x9, engine_macro_table@PAGE                   // macro table page
  add   x9, x9, engine_macro_table@PAGEOFF            // macro table address
  str   x0, [x9]                                      // store the macro map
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
  bhs   .Engine_Assemble_Line_Instruction             // branch if the line is incomplete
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
  b     .Engine_Assemble_Line_Instruction             // unknown directive
.Engine_Assemble_Line_Check_Org:
  cmp   x22, #3                                       // three-character directive?
  b.ne  .Engine_Assemble_Line_Check_Align             // branch if not
  mov   x0, x21                                       // name address
  adrp  x1, dir_org@PAGE                              // directive page
  add   x1, x1, dir_org@PAGEOFF                       // directive address
  mov   x2, #3                                        // name length
  bl    _Memory_Compare                               // compare the names
  cbnz  x0, .Engine_Assemble_Line_Instruction         // branch if it does not match
  mov   x0, x19                                       // expression text
  sub   x1, x20, x19                                  // expression length
  bl    _Expression_Evaluate                          // evaluate the address
  cbnz  x1, .Engine_Assemble_Line_Error               // branch on error
  adrp  x9, engine_address@PAGE                       // address page
  add   x9, x9, engine_address@PAGEOFF                // address address
  str   x0, [x9]                                      // set the address
  b     .Engine_Assemble_Line_Success                 // done
.Engine_Assemble_Line_Check_Align:
  cmp   x22, #5                                       // five-character directive?
  b.ne  .Engine_Assemble_Line_Check_Include           // branch if not
  mov   x0, x21                                       // name address
  adrp  x1, dir_align@PAGE                            // directive page
  add   x1, x1, dir_align@PAGEOFF                     // directive address
  mov   x2, #5                                        // name length
  bl    _Memory_Compare                               // compare the names
  cbnz  x0, .Engine_Assemble_Line_Check_Include       // branch if it does not match
  mov   x0, x19                                       // expression text
  sub   x1, x20, x19                                  // expression length
  bl    _Expression_Evaluate                          // evaluate the boundary
  cbnz  x1, .Engine_Assemble_Line_Error               // branch on error
  cbz   x0, .Engine_Assemble_Line_Error               // branch on a zero boundary
  adrp  x9, engine_used@PAGE                          // used page
  add   x9, x9, engine_used@PAGEOFF                   // used address
  ldr   x10, [x9]                                     // used length
  udiv  x11, x10, x0                                  // full boundary count
  mul   x11, x11, x0                                  // aligned length
  sub   x11, x10, x11                                 // misalignment
  cbz   x11, .Engine_Assemble_Line_Success            // branch when aligned
  sub   x0, x0, x11                                   // bytes to pad
  mov   x23, #1                                       // element size
  b     .Engine_Assemble_Line_Reserve_Bytes           // reserve the padding
.Engine_Assemble_Line_Emit_Byte:
  mov   x23, #1                                       // element size
  b     .Engine_Assemble_Line_Emit
.Engine_Assemble_Line_Emit_Qword:
  mov   x23, #8                                       // element size
.Engine_Assemble_Line_Emit:
  cmp   x23, #1                                       // byte data?
  b.ne  .Engine_Assemble_Line_Emit_Value              // branch if not
  ldrb  w9, [x19]                                     // load the character
  cmp   w9, #'"'                                      // string literal?
  b.ne  .Engine_Assemble_Line_Emit_Value              // branch if not
  add   x19, x19, #1                                  // skip the quote
.Engine_Assemble_Line_Emit_String:
  cmp   x19, x20                                      // check for the end
  bhs   .Engine_Assemble_Line_Error                   // branch if unterminated
  ldrb  w9, [x19]                                     // load a character
  add   x19, x19, #1                                  // advance the cursor
  cmp   w9, #'"'                                      // closing quote?
  beq   .Engine_Assemble_Line_Emit_String_Done        // branch if it is
  mov   x0, x9                                        // character value
  mov   x23, #1                                       // element size
  bl    engine_emit                                   // emit the character
  cbnz  x0, .Engine_Assemble_Line_Error               // branch on error
  b     .Engine_Assemble_Line_Emit_String             // emit the next character
.Engine_Assemble_Line_Emit_String_Done:
  bl    engine_skip_spaces                            // skip spaces
  cmp   x19, x20                                      // check for the end
  bhs   .Engine_Assemble_Line_Success                 // branch when done
  ldrb  w9, [x19]                                     // load the character
  cmp   w9, #','                                      // separator?
  b.ne  .Engine_Assemble_Line_Error                   // branch if not
  add   x19, x19, #1                                  // skip the separator
  b     .Engine_Assemble_Line_Emit                    // emit the next value
.Engine_Assemble_Line_Emit_Value:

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
.Engine_Assemble_Line_Reserve_Bytes:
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
  .Engine_Assemble_Line_Check_Include:
  cmp   x22, #7                                       // seven-character directive?
  b.ne  .Engine_Assemble_Line_Instruction             // branch if not
  mov   x0, x21                                       // name address
  adrp  x1, dir_include@PAGE                          // directive page
  add   x1, x1, dir_include@PAGEOFF                   // directive address
  mov   x2, #7                                        // name length
  bl    _Memory_Compare                               // compare the names
  cbnz  x0, .Engine_Assemble_Line_Instruction         // branch if it does not match
  // parse the quoted filename
  bl    .Engine_Assemble_Line_Skip_Include_Spaces     // skip spaces
  cmp   x19, x20                                      // check for the end
  b.hs  .Engine_Assemble_Line_Error                   // branch if missing
  ldrb  w9, [x19]                                     // load the character
  cmp   w9, #'"'                                      // opening quote?
  b.ne  .Engine_Assemble_Line_Error                   // branch if not
  add   x19, x19, #1                                  // skip the quote
  mov   x21, x19                                      // filename start
.Engine_Assemble_Line_Include_Scan:
  cmp   x19, x20                                      // check for the end
  b.hs  .Engine_Assemble_Line_Error                   // branch if unterminated
  ldrb  w9, [x19]                                     // load the character
  cmp   w9, #'"'                                      // closing quote?
  b.eq  .Engine_Assemble_Line_Include_Found           // branch if it is
  add   x19, x19, #1                                  // advance the cursor
  b     .Engine_Assemble_Line_Include_Scan            // scan the next character
.Engine_Assemble_Line_Include_Found:
  sub   x22, x19, x21                                 // filename length
  add   x19, x19, #1                                  // skip the closing quote
  // allocate a null-terminated filename buffer
  add   x0, x22, #1                                   // filename length plus terminator
  bl    _Memory_Allocate                              // allocate the buffer
  cbz   x0, .Engine_Assemble_Line_Error               // branch on error
  mov   x23, x0                                       // keep the buffer
  mov   x0, x23                                       // destination
  mov   x1, x21                                       // source
  mov   x2, x22                                       // byte count
  bl    _Memory_Copy                                  // copy the filename
  strb  wzr, [x23, x22]                               // terminate the filename
  // read the file
  mov   x0, x23                                       // filename
  mov   x1, #0                                        // read-only
  mov   x2, #0                                        // no mode
  bl    _Runtime_Open                                 // open the file
  mvn   x9, xzr                                       // failure sentinel
  cmp   x0, x9                                        // check the descriptor
  b.eq  .Engine_Assemble_Line_Error                   // branch if missing
  mov   x24, x0                                       // keep the descriptor
  mov   x0, x24                                       // file descriptor
  mov   x1, #0                                        // offset
  mov   x2, #2                                        // whence: end of file
  bl    _Runtime_Lseek                                // measure the file
  mvn   x9, xzr                                       // failure sentinel
  cmp   x0, x9                                        // check the result
  b.eq  .Engine_Assemble_Line_Error                   // branch on error
  mov   x21, x0                                       // keep the file size
  mov   x0, x24                                       // file descriptor
  mov   x1, #0                                        // offset
  mov   x2, #0                                        // whence: start of file
  bl    _Runtime_Lseek                                // rewind the file
  mvn   x9, xzr                                       // failure sentinel
  cmp   x0, x9                                        // check the result
  b.eq  .Engine_Assemble_Line_Error                   // branch on error
  add   x0, x21, #1                                   // text length with terminator
  bl    _Memory_Allocate                              // allocate the text buffer
  cbz   x0, .Engine_Assemble_Line_Error               // branch on error
  mov   x19, x0                                       // keep the text buffer
  add   x9, x19, x21                                  // terminator position
  strb  wzr, [x9]                                     // terminate the text
  mov   x0, x24                                       // file descriptor
  mov   x1, x19                                       // text buffer
  mov   x2, x21                                       // file size
  bl    _Runtime_Read                                 // read the source
  cmp   x0, x21                                       // check the byte count
  b.ne  .Engine_Assemble_Line_Error                   // branch on error
  mov   x0, x24                                       // file descriptor
  bl    _Runtime_Close                                // close the file
  mov   x0, x19                                       // text buffer
  mov   x1, x21                                       // text length
  bl    _Engine_Assemble_Text                         // assemble the included text
  cbnz  x0, .Engine_Assemble_Line_Error               // branch on error
  b     .Engine_Assemble_Line_Success                 // done
.Engine_Assemble_Line_Skip_Include_Spaces:
  cmp   x19, x20                                      // check for the end
  b.hs  .Engine_Assemble_Line_Skip_Include_Spaces_Done // branch at the end
  ldrb  w9, [x19]                                     // load the character
  cmp   w9, #' '                                      // space?
  b.eq  .Engine_Assemble_Line_Skip_Include_Spaces_Advance // branch if it is
  cmp   w9, #9                                        // tab?
  b.ne  .Engine_Assemble_Line_Skip_Include_Spaces_Done // branch if not
.Engine_Assemble_Line_Skip_Include_Spaces_Advance:
  add   x19, x19, #1                                  // advance the cursor
  b     .Engine_Assemble_Line_Skip_Include_Spaces     // skip the next character
.Engine_Assemble_Line_Skip_Include_Spaces_Done:
  ret                                                 // return to caller

.Engine_Assemble_Line_Instruction:
  mov   x0, x21                                       // mnemonic address
  mov   x1, x22                                       // mnemonic length
  mov   x2, x19                                       // operands start
  mov   x3, x20                                       // operands end
  adrp  x9, engine_address@PAGE                       // address page
  add   x9, x9, engine_address@PAGEOFF                // address variable
  ldr   x4, [x9]                                      // current address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Engine_Assemble_Line_Error               // branch on error
  mov   x23, x2                                       // instruction size
  bl    engine_emit                                   // emit the encoding
  cbnz  x0, .Engine_Assemble_Line_Error               // branch on error
  b     .Engine_Assemble_Line_Success                 // done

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
dir_align:
  .ascii "align"                                      // alignment directive
dir_include:
  .ascii "include"                                    // include directive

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
engine_macro_table:
  .zero 8                                             // macro table
engine_macro_depth:
  .zero 8                                             // macro recursion depth
engine_expansion:
  .zero 8                                             // expansion buffer
engine_expansion_used:
  .zero 8                                             // expansion length
engine_expansion_capacity:
  .zero 8                                             // expansion capacity
engine_expansion_src:
  .zero 8                                             // current expansion source
engine_expansion_src_len:
  .zero 8                                             // current expansion length
engine_macro_list:
  .zero 1536
engine_macro_count:
  .zero 8                                             // macro count
engine_while_body:
  .zero 8
engine_while_body_len:
  .zero 8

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
  mov   x23, x1                                       // keep the line length
  mov   x0, x21                                       // line start
  mov   x2, x19                                       // cursor after the line
  mov   x3, x20                                       // text end
  bl    engine_macro_line                             // handle macros
  cbnz  x0, .Engine_Assemble_Text_Error               // branch on error
  cbz   x1, .Engine_Assemble_Text_Normal              // branch if not handled
  mov   x19, x2                                       // continue after the handled text
  mov   x21, x19                                      // next line start
  b     .Engine_Assemble_Text_Loop                    // process the next line
.Engine_Assemble_Text_Normal:
  mov   x0, x21                                       // line start
  mov   x1, x23                                       // line length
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
dir_macro:
  .ascii "macro"                                      // macro directive
dir_repeat:
  .ascii "repeat"                                     // repeat directive
dir_while:
  .ascii "while"                                      // while directive

.section __DATA,__bss
.p2align 3
engine_condition_depth:
  .zero 8
engine_condition_stack:
  .zero 256

.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

// @brief Parses the first name of a line.
// @param x0 line start
// @param x1 line end
// @retval x0 name start
// @retval x1 name length
// @retval x2 cursor after the name
engine_first_name:
engine_first_name_Prologue:
  stp   x29, x30, [sp, #-16]!
  mov   x29, sp
engine_first_name_Skip:
  cmp   x0, x1
  b.hs  engine_first_name_Empty
  ldrb  w9, [x0]
  cmp   w9, #' '
  b.eq  engine_first_name_Skip_Space
  cmp   w9, #9
  b.ne  engine_first_name_Start
engine_first_name_Skip_Space:
  add   x0, x0, #1
  b     engine_first_name_Skip
engine_first_name_Start:
  mov   x2, x0
engine_first_name_Loop:
  cmp   x0, x1
  b.hs  engine_first_name_Done
  ldrb  w9, [x0]
  cmp   w9, #'_'
  b.eq  engine_first_name_Accept
  cmp   w9, #'.'
  b.eq  engine_first_name_Accept
  cmp   w9, #'0'
  b.lo  engine_first_name_Letter
  cmp   w9, #'9'
  b.hi  engine_first_name_Letter
  b     engine_first_name_Accept
engine_first_name_Letter:
  orr   w10, w9, #0x20
  cmp   w10, #'a'
  b.lo  engine_first_name_Done
  cmp   w10, #'z'
  b.hi  engine_first_name_Done
engine_first_name_Accept:
  add   x0, x0, #1
  b     engine_first_name_Loop
engine_first_name_Done:
  mov   x9, x0
  sub   x1, x0, x2
  mov   x0, x2
  mov   x2, x9
  ldp   x29, x30, [sp], #16
  ret
engine_first_name_Empty:
  mov   x1, #0
  mov   x2, x0
  ldp   x29, x30, [sp], #16
  ret

// @brief Checks whether a line is "end macro".
// @param x0 line start
// @param x1 line end
// @retval x0 one when it matches, zero otherwise
engine_end_macro_line:
engine_end_macro_line_Prologue:
  stp   x29, x30, [sp, #-48]!
  mov   x29, sp
  stp   x19, x20, [sp, #16]
  stp   x21, x22, [sp, #32]
  mov x19, x0
  mov x20, x1
  bl engine_first_name
  mov x21, x2
  mov x9, x0
  mov x10, x1
  adrp x2, dir_end@PAGE
  add x2, x2, dir_end@PAGEOFF
  mov x0, x9
  mov x1, x10
  mov x3, #3
  bl engine_match_name
  cbz x0, engine_end_macro_line_No
  mov x0, x21
  mov x1, x20
  bl engine_first_name
  mov x9, x0
  mov x10, x1
  adrp x2, dir_macro@PAGE
  add x2, x2, dir_macro@PAGEOFF
  mov x0, x9
  mov x1, x10
  mov x3, #5
  bl engine_match_name
  b engine_end_macro_line_Epilogue
engine_end_macro_line_No:
  mov x0, #0
engine_end_macro_line_Epilogue:
  ldp x21, x22, [sp, #32]
  ldp x19, x20, [sp, #16]
  ldp x29, x30, [sp], #48
  ret

// @brief Checks whether a line is "end repeat".
// @param x0 line start
// @param x1 line end
// @retval x0 one when it matches, zero otherwise
engine_end_repeat_line:
engine_end_repeat_line_Prologue:
  stp   x29, x30, [sp, #-48]!
  mov   x29, sp
  stp   x19, x20, [sp, #16]
  stp   x21, x22, [sp, #32]
  mov   x19, x0
  mov   x20, x1
  bl    engine_first_name
  mov   x21, x2
  mov   x9, x0
  mov   x10, x1
  adrp  x2, dir_end@PAGE
  add   x2, x2, dir_end@PAGEOFF
  mov   x0, x9
  mov   x1, x10
  mov   x3, #3
  bl    engine_match_name
  cbz   x0, engine_end_repeat_line_No
  mov   x0, x21
  mov   x1, x20
  bl    engine_first_name
  mov   x9, x0
  mov   x10, x1
  adrp  x2, dir_repeat@PAGE
  add   x2, x2, dir_repeat@PAGEOFF
  mov   x0, x9
  mov   x1, x10
  mov   x3, #6
  bl    engine_match_name
  b     engine_end_repeat_line_Epilogue
engine_end_repeat_line_No:
  mov   x0, #0
engine_end_repeat_line_Epilogue:
  ldp   x21, x22, [sp, #32]
  ldp   x19, x20, [sp, #16]
  ldp   x29, x30, [sp], #48
  ret

// @brief Checks whether a line is "end while".
// @param x0 line start
// @param x1 line end
// @retval x0 one when it matches, zero otherwise
engine_end_while_line:
engine_end_while_line_Prologue:
  stp   x29, x30, [sp, #-48]!
  mov   x29, sp
  stp   x19, x20, [sp, #16]
  stp   x21, x22, [sp, #32]
  mov   x19, x0
  mov   x20, x1
  bl    engine_first_name
  mov   x21, x2
  mov   x9, x0
  mov   x10, x1
  adrp  x2, dir_end@PAGE
  add   x2, x2, dir_end@PAGEOFF
  mov   x0, x9
  mov   x1, x10
  mov   x3, #3
  bl    engine_match_name
  cbz   x0, engine_end_while_line_No
  mov   x0, x21
  mov   x1, x20
  bl    engine_first_name
  mov   x9, x0
  mov   x10, x1
  adrp  x2, dir_while@PAGE
  add   x2, x2, dir_while@PAGEOFF
  mov   x0, x9
  mov   x1, x10
  mov   x3, #5
  bl    engine_match_name
  b     engine_end_while_line_Epilogue
engine_end_while_line_No:
  mov   x0, #0
engine_end_while_line_Epilogue:
  ldp   x21, x22, [sp, #32]
  ldp   x19, x20, [sp, #16]
  ldp   x29, x30, [sp], #48
  ret

// @brief Parses one comma-separated argument or parameter name.
// @param x0 cursor
// @param x1 line end
// @retval x0 token start
// @retval x1 token length
// @retval x2 cursor after the token
// @retval x3 zero on success, one when there is no token
engine_macro_arg:
  mov   x9, x0
engine_macro_arg_Skip:
  cmp   x9, x1
  b.hs  engine_macro_arg_Empty
  ldrb  w10, [x9]
  cmp   w10, #' '
  b.eq  engine_macro_arg_Advance
  cmp   w10, #9
  b.ne  engine_macro_arg_Start
engine_macro_arg_Advance:
  add   x9, x9, #1
  b     engine_macro_arg_Skip
engine_macro_arg_Start:
  mov   x11, x9
engine_macro_arg_Scan:
  cmp   x9, x1
  b.hs  engine_macro_arg_Trim
  ldrb  w10, [x9]
  cmp   w10, #','
  b.eq  engine_macro_arg_Comma
  add   x9, x9, #1
  b     engine_macro_arg_Scan
engine_macro_arg_Comma:
  mov   x12, x9
  add   x13, x9, #1
  b     engine_macro_arg_Trim_Start
engine_macro_arg_Trim:
  mov   x12, x9
  mov   x13, x9
engine_macro_arg_Trim_Start:
  cmp   x12, x11
  b.ls  engine_macro_arg_Empty
engine_macro_arg_Trim_Loop:
  sub   x14, x12, #1
  ldrb  w10, [x14]
  cmp   w10, #' '
  b.eq  engine_macro_arg_Trim_Back
  cmp   w10, #9
  b.ne  engine_macro_arg_Done
engine_macro_arg_Trim_Back:
  mov   x12, x14
  cmp   x12, x11
  b.hi  engine_macro_arg_Trim_Loop
engine_macro_arg_Done:
  sub   x1, x12, x11
  mov   x0, x11
  mov   x2, x13
  mov   x3, #0
  ret
engine_macro_arg_Empty:
  mov   x0, x9
  mov   x1, #0
  mov   x2, x9
  mov   x3, #1
  ret

// @brief Appends bytes to the expansion buffer.
// @param x0 source address
// @param x1 source length
// @retval x0 zero on success, one on error
engine_macro_append:
  stp   x29, x30, [sp, #-64]!
  mov   x29, sp
  stp   x19, x20, [sp, #16]
  stp   x21, x22, [sp, #32]
  stp   x23, x24, [sp, #48]
  mov   x19, x0                                       // source
  mov   x20, x1                                       // length
  adrp  x9, engine_expansion_used@PAGE
  add   x9, x9, engine_expansion_used@PAGEOFF
  ldr   x21, [x9]                                     // used
  add   x0, x21, x20
  add   x0, x0, #1
  bl    _Memory_Allocate
  cbz   x0, engine_macro_append_Error
  mov   x22, x0                                       // new buffer
  adrp  x9, engine_expansion@PAGE
  add   x9, x9, engine_expansion@PAGEOFF
  ldr   x23, [x9]                                     // old buffer
  cbz   x23, engine_macro_append_CopyNew
  mov   x0, x22
  mov   x1, x23
  mov   x2, x21
  bl    _Memory_Copy
engine_macro_append_CopyNew:
  add   x0, x22, x21
  mov   x1, x19
  mov   x2, x20
  bl    _Memory_Copy
  add   x9, x22, x21
  add   x10, x9, x20
  strb  wzr, [x10]
  adrp  x9, engine_expansion@PAGE
  add   x9, x9, engine_expansion@PAGEOFF
  str   x22, [x9]
  adrp  x9, engine_expansion_used@PAGE
  add   x9, x9, engine_expansion_used@PAGEOFF
  add   x21, x21, x20
  str   x21, [x9]
  mov   x0, #0
  b     engine_macro_append_Epilogue
engine_macro_append_Error:
  mov   x0, #1
engine_macro_append_Epilogue:
  ldp   x23, x24, [sp, #48]
  ldp   x21, x22, [sp, #32]
  ldp   x19, x20, [sp, #16]
  ldp   x29, x30, [sp], #64
  ret

engine_macro_define:
  stp   x29, x30, [sp, #-144]!
  mov   x29, sp
  stp   x19, x20, [sp, #16]
  stp   x21, x22, [sp, #32]
  stp   x23, x24, [sp, #48]
  stp   x25, x26, [sp, #64]
  stp   x27, x28, [sp, #80]
  mov   x19, x0
  mov   x20, x1
  mov   x21, x2
  mov   x22, x3
  mov   x23, x4
  mov   x24, x5
  str   x19, [sp, #96]
  str   x20, [sp, #104]
  str   x21, [sp, #112]
  str   x22, [sp, #120]
  mov   x28, x4
  mov   x25, #0
  mov   x26, #0
engine_macro_define_Count:
  cmp   x23, x24
  b.hs  engine_macro_define_Allocate
  mov   x0, x23
  mov   x1, x24
  bl    engine_macro_arg
  cbnz  x3, engine_macro_define_Allocate
  add   x25, x25, #1
  cmp   x25, #MACRO_MAX_PARAMS
  b.hi  engine_macro_define_Error
  add   x26, x26, x1
  add   x26, x26, #1
  mov   x23, x2
  b     engine_macro_define_Count
engine_macro_define_Allocate:
  mov   x9, x25
  lsl   x9, x9, #4
  add   x0, x9, #MACRO_DESC_HEADER
  add   x0, x0, x26
  add   x0, x0, x22
  add   x0, x0, #1
  bl    _Memory_Allocate
  cbz   x0, engine_macro_define_Error
  mov   x27, x0
  str   x25, [x27, #MACRO_DESC_COUNT]
  add   x9, x27, #MACRO_DESC_HEADER
  str   x9, [x27, #MACRO_DESC_PARAMS]
  add   x20, x9, x25, lsl #4
  add   x21, x20, x26
  str   x21, [x27, #MACRO_DESC_BODY]
  mov   x23, x28
  mov   x19, #0
engine_macro_define_Copy_Param:
  cmp   x19, x25
  b.hs  engine_macro_define_Copy_Body
  mov   x0, x23
  mov   x1, x24
  bl    engine_macro_arg
  cbnz  x3, engine_macro_define_Error
  add   x12, x27, #MACRO_DESC_HEADER
  add   x12, x12, x19, lsl #4
  str   x20, [x12]
  str   x1, [x12, #8]
  mov   x15, x0
  mov   x14, x1
  mov   x16, x2
  mov   x0, x20
  mov   x1, x15
  mov   x2, x14
  bl    _Memory_Copy
  add   x20, x20, x14
  strb  wzr, [x20], #1
  mov   x23, x16
  add   x19, x19, #1
  b     engine_macro_define_Copy_Param
engine_macro_define_Copy_Body:
  ldr   x1, [sp, #112]
  ldr   x2, [sp, #120]
  mov   x0, x21
  bl    _Memory_Copy
  add   x9, x21, x2
  strb  wzr, [x9]
  adrp  x9, engine_macro_count@PAGE
  add   x9, x9, engine_macro_count@PAGEOFF
  ldr   x10, [x9]
  cmp   x10, #64
  b.hs  engine_macro_define_Error
  adrp  x11, engine_macro_list@PAGE
  add   x11, x11, engine_macro_list@PAGEOFF
  lsl   x12, x10, #3
  add   x12, x12, x10, lsl #4                         // x12 = x10 * 24
  add   x11, x11, x12
  ldr   x1, [sp, #96]
  ldr   x2, [sp, #104]
  str   x1, [x11]                                     // name ptr
  str   x2, [x11, #8]                                 // name len
  str   x27, [x11, #16]                               // descriptor
  add   x10, x10, #1
  adrp  x9, engine_macro_count@PAGE
  add   x9, x9, engine_macro_count@PAGEOFF
  str   x10, [x9]
  mov   x0, #0
  b     engine_macro_define_Epilogue
engine_macro_define_Error:
  mov   x0, #1
engine_macro_define_Epilogue:
  ldp   x27, x28, [sp, #80]
  ldp   x25, x26, [sp, #64]
  ldp   x23, x24, [sp, #48]
  ldp   x21, x22, [sp, #32]
  ldp   x19, x20, [sp, #16]
  ldp   x29, x30, [sp], #144
  ret

// @brief Finds a macro descriptor.
// @param x0 name address
// @param x1 name length
// @retval x0 descriptor address, or zero

// @brief Finds a macro descriptor.
// @param x0 name address
// @param x1 name length
// @retval x0 descriptor address, or zero
engine_macro_find:
  stp   x29, x30, [sp, #-32]!
  mov   x29, sp
  stp   x19, x20, [sp, #16]
  mov   x19, x0                                       // name
  mov   x20, x1                                       // name length
  adrp  x9, engine_macro_count@PAGE
  add   x9, x9, engine_macro_count@PAGEOFF
  ldr   x10, [x9]                                     // count
  mov   x11, #0                                       // index
  adrp  x12, engine_macro_list@PAGE
  add   x12, x12, engine_macro_list@PAGEOFF
engine_macro_find_Loop:
  cmp   x11, x10
  b.hs  engine_macro_find_Absent
  lsl   x9, x11, #3
  add   x9, x9, x11, lsl #4                           // x9 = index * 24
  add   x9, x12, x9
  ldr   x0, [x9, #8]                                  // stored name length
  cmp   x0, x20
  b.ne  engine_macro_find_Next
  ldr   x0, [x9]                                      // stored name ptr
  mov   x1, x19
  mov   x2, x20
  bl    _Memory_Compare
  cbnz  x0, engine_macro_find_Next
  ldr   x0, [x9, #16]                                 // descriptor
  b     engine_macro_find_Epilogue
engine_macro_find_Next:
  add   x11, x11, #1
  b     engine_macro_find_Loop
engine_macro_find_Absent:
  mov   x0, #0
engine_macro_find_Epilogue:
  ldp   x19, x20, [sp, #16]
  ldp   x29, x30, [sp], #32
  ret

// @brief Handles a macro definition or invocation line.
// @param x0 line start
// @param x1 line length
// @param x2 cursor after the line
// @param x3 text end
// @retval x0 zero on success, one on error
// @retval x1 one when the line was handled
// @retval x2 cursor after the handled text
engine_macro_line:
engine_macro_line_Prologue:
  stp   x29, x30, [sp, #-64]!
  mov   x29, sp
  stp   x19, x20, [sp, #16]
  stp   x21, x22, [sp, #32]
  stp   x23, x24, [sp, #48]
  mov   x19, x0
  mov   x21, x2                                       // line end
  mov   x20, x3                                       // text end
  mov   x0, x19
  mov   x1, x21
  bl    engine_first_name
  mov   x22, x0
  mov   x23, x1
  mov   x19, x2                                       // cursor after the name
  mov   x0, x22
  mov   x1, x23
  mov   x1, x23
  adrp  x2, dir_macro@PAGE
  add   x2, x2, dir_macro@PAGEOFF
  mov   x3, #5
  bl    engine_match_name
  cbnz  x0, engine_macro_line_Definition
  // repeat directive?
  mov   x0, x22
  mov   x1, x23
  adrp  x2, dir_repeat@PAGE
  add   x2, x2, dir_repeat@PAGEOFF
  mov   x3, #6
  bl    engine_match_name
  cbnz  x0, engine_macro_line_Repeat
  // while directive?
  mov   x0, x22
  mov   x1, x23
  adrp  x2, dir_while@PAGE
  add   x2, x2, dir_while@PAGEOFF
  mov   x3, #5
  bl    engine_match_name
  cbnz  x0, engine_macro_line_While
  mov   x0, x22
  mov   x1, x23
  bl    engine_macro_find
  cbz   x0, engine_macro_line_Not_Handled
  mov   x24, x0                                       // macro descriptor
  ldr   x9, [x24, #MACRO_DESC_COUNT]
  cbz   x9, engine_macro_line_Expand                  // parameterless macro
  // parameterized macro invocation
  adrp  x9, engine_macro_depth@PAGE
  add   x9, x9, engine_macro_depth@PAGEOFF
  ldr   x10, [x9]
  cmp   x10, #64
  b.hs  engine_macro_line_Error
  add   x10, x10, #1
  str   x10, [x9]
  adrp  x9, engine_expansion_used@PAGE
  add   x9, x9, engine_expansion_used@PAGEOFF
  str   xzr, [x9]
  ldr   x11, [x24, #MACRO_DESC_BODY]
  mov   x0, x11
  bl    _String_Length
  mov   x12, x0
  adrp  x9, engine_expansion_src@PAGE
  add   x9, x9, engine_expansion_src@PAGEOFF
  str   x11, [x9]
  adrp  x9, engine_expansion_src_len@PAGE
  add   x9, x9, engine_expansion_src_len@PAGEOFF
  str   x12, [x9]
  mov   x23, #0                                       // parameter index
  mov   x25, x21                                      // keep the line end
engine_macro_line_Invoke_Loop:
  ldr   x9, [x24, #MACRO_DESC_COUNT]
  cmp   x23, x9
  b.hs  engine_macro_line_Invoke_Assemble
  mov   x0, x19
  mov   x1, x25
  bl    engine_macro_arg
  cbnz  x3, engine_macro_line_Invoke_Error
  mov   x15, x0                                       // argument start
  mov   x16, x1                                       // argument length
  mov   x17, x2                                       // cursor after the argument
  ldr   x9, [x24, #MACRO_DESC_PARAMS]
  add   x9, x9, x23, lsl #4
  ldr   x0, [x9]                                      // parameter name
  ldr   x1, [x9, #8]                                  // parameter length
  adrp  x9, engine_expansion_src@PAGE
  add   x9, x9, engine_expansion_src@PAGEOFF
  ldr   x2, [x9]                                      // body start
  adrp  x9, engine_expansion_src_len@PAGE
  add   x9, x9, engine_expansion_src_len@PAGEOFF
  ldr   x3, [x9]                                      // body length
  add   x4, x15, x16                                  // argument end
  mov   x5, x4
  mov   x4, x15
  bl    _Macro_Expand
  cbnz  x2, engine_macro_line_Invoke_Error
  // copy the expansion into a fresh heap buffer (replace, not append)
  mov   x19, x0                                       // expansion source
  mov   x20, x1                                       // expansion length
  add   x0, x20, #1
  bl    _Memory_Allocate
  cbz   x0, engine_macro_line_Invoke_Error
  mov   x22, x0                                       // new buffer
  mov   x0, x22
  mov   x1, x19
  mov   x2, x20
  bl    _Memory_Copy
  add   x9, x22, x20
  strb  wzr, [x9]
  adrp  x9, engine_expansion@PAGE
  add   x9, x9, engine_expansion@PAGEOFF
  str   x22, [x9]
  adrp  x9, engine_expansion_used@PAGE
  add   x9, x9, engine_expansion_used@PAGEOFF
  str   x20, [x9]
  adrp  x9, engine_expansion_src@PAGE
  add   x9, x9, engine_expansion_src@PAGEOFF
  str   x22, [x9]
  adrp  x9, engine_expansion_src_len@PAGE
  add   x9, x9, engine_expansion_src_len@PAGEOFF
  str   x20, [x9]
  mov   x19, x17
  add   x23, x23, #1
  cmp   x23, #64
  b.hs  engine_macro_line_Invoke_Error
  b     engine_macro_line_Invoke_Loop
engine_macro_line_Invoke_Assemble:
  adrp  x9, engine_expansion@PAGE
  add   x9, x9, engine_expansion@PAGEOFF
  ldr   x0, [x9]
  adrp  x9, engine_expansion_used@PAGE
  add   x9, x9, engine_expansion_used@PAGEOFF
  ldr   x1, [x9]
  bl    _Engine_Assemble_Text
  mov   x23, x0
  adrp  x9, engine_macro_depth@PAGE
  add   x9, x9, engine_macro_depth@PAGEOFF
  ldr   x10, [x9]
  sub   x10, x10, #1
  str   x10, [x9]
  cbnz  x23, engine_macro_line_Error
  mov   x1, #1
  mov   x2, x25
  b     engine_macro_line_Epilogue
engine_macro_line_Invoke_Error:
  adrp  x9, engine_macro_depth@PAGE
  add   x9, x9, engine_macro_depth@PAGEOFF
  ldr   x10, [x9]
  sub   x10, x10, #1
  str   x10, [x9]
  mov   x21, x25
  b     engine_macro_line_Error
engine_macro_line_Expand:
  adrp  x9, engine_macro_depth@PAGE
  add   x9, x9, engine_macro_depth@PAGEOFF
  ldr   x10, [x9]
  cmp   x10, #64
  b.hs  engine_macro_line_Error
  add   x10, x10, #1
  str   x10, [x9]
  ldr   x0, [x24, #MACRO_DESC_BODY]
  mov   x1, #0
engine_macro_line_Measure:
  ldrb  w2, [x0, x1]
  cbz   w2, engine_macro_line_Expand_Ready
  add   x1, x1, #1
  b     engine_macro_line_Measure
engine_macro_line_Expand_Ready:
  bl    _Engine_Assemble_Text
  adrp  x9, engine_macro_depth@PAGE
  add   x9, x9, engine_macro_depth@PAGEOFF
  ldr   x10, [x9]
  sub   x10, x10, #1
  str   x10, [x9]
  cbnz  x0, engine_macro_line_Error
  mov   x1, #1
  mov   x2, x21
  b     engine_macro_line_Epilogue
engine_macro_line_Definition:
  mov   x0, x19
  mov   x1, x21
  bl    engine_first_name
  cbz   x1, engine_macro_line_Error
  mov   x22, x0
  mov   x23, x1
  mov   x25, x2                                       // parameter list start
  mov   x26, x21                                      // parameter list end
  mov   x24, x21                                      // body start
engine_macro_line_Scan:
  cmp   x21, x20
  b.hs  engine_macro_line_Error
  mov   x9, x21
engine_macro_line_Scan_Nl:
  cmp   x9, x20
  b.hs  engine_macro_line_Scan_Last
  ldrb  w10, [x9]
  cmp   w10, #0x0A
  b.eq  engine_macro_line_Scan_Line
  add   x9, x9, #1
  b     engine_macro_line_Scan_Nl
engine_macro_line_Scan_Line:
  mov   x19, x9
  mov   x0, x21
  mov   x1, x19
  bl    engine_end_macro_line
  cbnz  x0, engine_macro_line_Define
  add   x21, x19, #1
  b     engine_macro_line_Scan
engine_macro_line_Scan_Last:
  mov   x0, x21
  mov   x1, x20
  bl    engine_end_macro_line
  cbnz  x0, engine_macro_line_Define_Last
  b     engine_macro_line_Error
engine_macro_line_Define:
  mov   x2, x24
  sub   x3, x21, x24
  add   x21, x19, #1
  b     engine_macro_line_Define_Finish
engine_macro_line_Define_Last:
  mov   x2, x24
  sub   x3, x20, x24
  mov   x21, x20
engine_macro_line_Define_Finish:
  mov   x0, x22
  mov   x1, x23
  mov   x4, x25
  mov   x5, x26
  bl    engine_macro_define
  cbnz  x0, engine_macro_line_Error
  mov   x1, #1
  mov   x2, x21
  b     engine_macro_line_Epilogue
engine_macro_line_Repeat:
  mov   x0, x19
  sub   x1, x21, x19
  bl    _Expression_Evaluate
  cbnz  x1, engine_macro_line_Error
  mov   x24, x0
  mov   x25, x21
engine_macro_line_Repeat_Scan:
  cmp   x21, x20
  b.hs  engine_macro_line_Error
  mov   x9, x21
engine_macro_line_Repeat_Scan_Nl:
  cmp   x9, x20
  b.hs  engine_macro_line_Repeat_Scan_Last
  ldrb  w10, [x9]
  cmp   w10, #0x0A
  b.eq  engine_macro_line_Repeat_Scan_Line
  add   x9, x9, #1
  b     engine_macro_line_Repeat_Scan_Nl
engine_macro_line_Repeat_Scan_Line:
  mov   x19, x9
  mov   x0, x21
  mov   x1, x19
  bl    engine_end_repeat_line
  cbnz  x0, engine_macro_line_Repeat_Define
  add   x21, x19, #1
  b     engine_macro_line_Repeat_Scan
engine_macro_line_Repeat_Scan_Last:
  mov   x0, x21
  mov   x1, x20
  bl    engine_end_repeat_line
  cbnz  x0, engine_macro_line_Repeat_Define_Last
  b     engine_macro_line_Error
engine_macro_line_Repeat_Define:
  mov   x26, x25
  sub   x27, x21, x25
  add   x21, x19, #1
  b     engine_macro_line_Repeat_Run
engine_macro_line_Repeat_Define_Last:
  mov   x26, x25
  sub   x27, x20, x25
  mov   x21, x20
engine_macro_line_Repeat_Run:
  cbz   x24, engine_macro_line_Repeat_Done
engine_macro_line_Repeat_Loop:
  mov   x0, x26
  mov   x1, x27
  bl    _Engine_Assemble_Text
  cbnz  x0, engine_macro_line_Error
  sub   x24, x24, #1
  cbnz  x24, engine_macro_line_Repeat_Loop
engine_macro_line_Repeat_Done:
  mov   x1, #1
  mov   x2, x21
  b     engine_macro_line_Epilogue
engine_macro_line_While:
  // condition text = operands (x19..x21)
  mov   x26, x19                                      // condition start
  sub   x27, x21, x19                                 // condition length
  mov   x25, x21                                      // body start (line end of header)
engine_macro_line_While_Scan:
  cmp   x21, x20
  b.hs  engine_macro_line_Error
  mov   x9, x21
engine_macro_line_While_Scan_Nl:
  cmp   x9, x20
  b.hs  engine_macro_line_While_Scan_Last
  ldrb  w10, [x9]
  cmp   w10, #0x0A
  b.eq  engine_macro_line_While_Scan_Line
  add   x9, x9, #1
  b     engine_macro_line_While_Scan_Nl
engine_macro_line_While_Scan_Line:
  mov   x19, x9
  mov   x0, x21
  mov   x1, x19
  bl    engine_end_while_line
  cbnz  x0, engine_macro_line_While_Define
  add   x21, x19, #1
  b     engine_macro_line_While_Scan
engine_macro_line_While_Scan_Last:
  mov   x0, x21
  mov   x1, x20
  bl    engine_end_while_line
  cbnz  x0, engine_macro_line_While_Define_Last
  b     engine_macro_line_Error
engine_macro_line_While_Define:
  mov   x9, x25                                       // body start
  adrp  x10, engine_while_body@PAGE
  add   x10, x10, engine_while_body@PAGEOFF
  str   x9, [x10]
  sub   x9, x21, x25                                  // body length
  adrp  x10, engine_while_body_len@PAGE
  add   x10, x10, engine_while_body_len@PAGEOFF
  str   x9, [x10]
  add   x21, x19, #1                                  // cursor after block
  b     engine_macro_line_While_Run
engine_macro_line_While_Define_Last:
  adrp  x9, engine_while_body@PAGE
  add   x9, x9, engine_while_body@PAGEOFF
  str   x25, [x9]
  adrp  x9, engine_while_body_len@PAGE
  add   x9, x9, engine_while_body_len@PAGEOFF
  sub   x10, x20, x25
  str   x10, [x9]
  mov   x21, x20
engine_macro_line_While_Run:
engine_macro_line_While_Loop:
  // evaluate condition
  mov   x0, x26
  mov   x1, x27
  bl    _Expression_Evaluate
  cbnz  x1, engine_macro_line_Error
  cbz   x0, engine_macro_line_While_Done
  adrp  x9, engine_while_body@PAGE
  add   x9, x9, engine_while_body@PAGEOFF
  ldr   x0, [x9]
  adrp  x9, engine_while_body_len@PAGE
  add   x9, x9, engine_while_body_len@PAGEOFF
  ldr   x1, [x9]
  bl    _Engine_Assemble_Text
  cbnz  x0, engine_macro_line_Error
  b     engine_macro_line_While_Loop
engine_macro_line_While_Done:
  mov   x1, #1
  mov   x2, x21
  b     engine_macro_line_Epilogue
engine_macro_line_Not_Handled:
  mov   x1, #0
  mov   x2, x21
  b     engine_macro_line_Epilogue
engine_macro_line_Error:
  mov   x0, #1
  mov   x1, #1
  mov   x2, x21
  b     engine_macro_line_Epilogue
engine_macro_line_Epilogue:
  ldp   x23, x24, [sp, #48]
  ldp   x21, x22, [sp, #32]
  ldp   x19, x20, [sp, #16]
  ldp   x29, x30, [sp], #64
  ret

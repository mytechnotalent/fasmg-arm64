/**
 * FILE: engine_test.s
 *
 * DESCRIPTION:
 * AArch64 assembler engine test. Assembles a small source with symbol
 * definitions, a label, an origin, and byte and qword data.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ OUTPUT_SIZE, 0x1000                              // output buffer size
.equ OUTPUT_LENGTH, 11                                // expected output length
.equ PROGRAM_LENGTH, 246                              // multi-line program length
.equ ORIGIN_ADDRESS, 0x100                            // expected origin
.equ SYMBOL_TYPE, 0                                   // symbol type field
.equ SYMBOL_VALUE, 8                                  // symbol value field

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Entry point.
 *
 * @param   None
 * @retval  None
 */
.global _Engine_Test_Start                            // export the entry point
_Engine_Test_Start:
.Engine_Test_Start_Initialize:
  mov   x21, #1                                       ; failure stage
  mov   x0, #OUTPUT_SIZE                              // output buffer size
  bl    _Engine_Initialize                            // initialize the engine
.Engine_Test_Start_Value:
  mov   x21, #2                                       ; failure stage
  adrp  x0, line_value@PAGE
  add   x0, x0, line_value@PAGEOFF                    // source line
  bl    _Engine_Assemble_String                       // assemble it
  cbnz  x0, .Engine_Test_Start_Failed                 // branch on error
.Engine_Test_Start_Count:
  mov   x21, #3                                       ; failure stage
  adrp  x0, line_count@PAGE
  add   x0, x0, line_count@PAGEOFF                    // source line
  bl    _Engine_Assemble_String                       // assemble it
  cbnz  x0, .Engine_Test_Start_Failed                 // branch on error
.Engine_Test_Start_Origin:
  mov   x21, #4                                       ; failure stage
  adrp  x0, line_origin@PAGE
  add   x0, x0, line_origin@PAGEOFF                   // source line
  bl    _Engine_Assemble_String                       // assemble it
  cbnz  x0, .Engine_Test_Start_Failed                 // branch on error
.Engine_Test_Start_Label:
  mov   x21, #5                                       ; failure stage
  adrp  x0, line_label@PAGE
  add   x0, x0, line_label@PAGEOFF                    // source line
  bl    _Engine_Assemble_String                       // assemble it
  cbnz  x0, .Engine_Test_Start_Failed                 // branch on error
.Engine_Test_Start_Data:
  mov   x21, #6                                       ; failure stage
  adrp  x0, line_data@PAGE
  add   x0, x0, line_data@PAGEOFF                     // source line
  bl    _Engine_Assemble_String                       // assemble it
  cbnz  x0, .Engine_Test_Start_Failed                 // branch on error
.Engine_Test_Start_Qword:
  mov   x21, #7                                       ; failure stage
  adrp  x0, line_qword@PAGE
  add   x0, x0, line_qword@PAGEOFF                    // source line
  bl    _Engine_Assemble_String                       // assemble it
  cbnz  x0, .Engine_Test_Start_Failed                 // branch on error
.Engine_Test_Start_Check_Value:
  mov   x21, #8                                       ; failure stage
  adrp  x0, name_value@PAGE
  add   x0, x0, name_value@PAGEOFF                    // symbol name
  mov   x1, #5                                        // name length
  bl    _Symbol_Find                                  // look the symbol up
  cbz   x0, .Engine_Test_Start_Failed                 // branch if missing
  ldr   x10, [x0, #SYMBOL_VALUE]                      // symbol value
  cmp   x10, #5                                       // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
.Engine_Test_Start_Check_Count:
  mov   x21, #9                                       ; failure stage
  adrp  x0, name_count@PAGE
  add   x0, x0, name_count@PAGEOFF                    // symbol name
  mov   x1, #5                                        // name length
  bl    _Symbol_Find                                  // look the symbol up
  cbz   x0, .Engine_Test_Start_Failed                 // branch if missing
  ldr   x10, [x0, #SYMBOL_VALUE]                      // symbol value
  cmp   x10, #15                                      // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
.Engine_Test_Start_Check_Start:
  mov   x21, #10                                       ; failure stage
  adrp  x0, name_start@PAGE
  add   x0, x0, name_start@PAGEOFF                    // symbol name
  mov   x1, #5                                        // name length
  bl    _Symbol_Find                                  // look the symbol up
  cbz   x0, .Engine_Test_Start_Failed                 // branch if missing
  ldr   x10, [x0, #SYMBOL_VALUE]                      // symbol value
  cmp   x10, #ORIGIN_ADDRESS                          // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
.Engine_Test_Start_Check_Output:
  mov   x21, #11                                       ; failure stage
  adrp  x9, engine_output@PAGE                        // output page
  add   x9, x9, engine_output@PAGEOFF                 // output address
  ldr   x9, [x9]                                      // output buffer
  ldrb  w10, [x9]                                     // first byte
  cmp   w10, #5                                       // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x9, #1]                                 // second byte
  cmp   w10, #15                                      // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x9, #2]                                 // third byte
  cmp   w10, #0xFF                                    // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  ldr   x10, [x9, #3]                                 // qword data
  cmp   x10, #20                                      // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
.Engine_Test_Start_Check_Length:
  mov   x21, #12                                       ; failure stage
  adrp  x9, engine_used@PAGE                          // used page
  add   x9, x9, engine_used@PAGEOFF                   // used address
  ldr   x10, [x9]                                     // used length
  cmp   x10, #OUTPUT_LENGTH                           // check the length
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
.Engine_Test_Start_Text:
  mov   x21, #14                                       ; failure stage
  adrp  x0, line_program@PAGE                         // program page
  add   x0, x0, line_program@PAGEOFF                  // program address
  mov   x1, #PROGRAM_LENGTH                           // program length
  bl    _Engine_Assemble_Text                         // assemble the program
  cbnz  x0, .Engine_Test_Start_Failed                 // branch on error
.Engine_Test_Start_Check_A:
  adrp  x0, name_a@PAGE                               // symbol page
  add   x0, x0, name_a@PAGEOFF                        // symbol address
  mov   x1, #1                                        // name length
  bl    _Symbol_Find                                  // look the symbol up
  cbz   x0, .Engine_Test_Start_Failed                 // branch if missing
  ldr   x10, [x0, #SYMBOL_VALUE]                      // symbol value
  cmp   x10, #2                                       // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
.Engine_Test_Start_Check_B:
  adrp  x0, name_b@PAGE                               // symbol page
  add   x0, x0, name_b@PAGEOFF                        // symbol address
  mov   x1, #1                                        // name length
  bl    _Symbol_Find                                  // look the symbol up
  cbz   x0, .Engine_Test_Start_Failed                 // branch if missing
  ldr   x10, [x0, #SYMBOL_VALUE]                      // symbol value
  cmp   x10, #5                                       // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
.Engine_Test_Start_Check_Label2:
  adrp  x0, name_label2@PAGE                          // symbol page
  add   x0, x0, name_label2@PAGEOFF                   // symbol address
  mov   x1, #6                                        // name length
  bl    _Symbol_Find                                  // look the symbol up
  cbz   x0, .Engine_Test_Start_Failed                 // branch if missing
  ldr   x10, [x0, #SYMBOL_VALUE]                      // symbol value
  cmp   x10, #0x40                                    // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
.Engine_Test_Start_Check_Text_Output:
  adrp  x9, engine_output@PAGE                        // output page
  add   x9, x9, engine_output@PAGEOFF                 // output address
  ldr   x9, [x9]                                      // output buffer
  ldrb  w10, [x9, #11]                                // appended byte
  cmp   w10, #5                                       // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x9, #12]                                // word low byte
  cmp   w10, #0x34                                    // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x9, #14]                                // dword low byte
  cmp   w10, #0xBC                                    // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x9, #17]                                // dword high byte
  cmp   w10, #0x56                                    // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x9, #20]                                // reserved byte
  cbnz  w10, .Engine_Test_Start_Failed                // branch if not cleared
  adrp  x9, engine_used@PAGE                          // used page
  add   x9, x9, engine_used@PAGEOFF                   // used address
  ldr   x10, [x9]                                     // used length
  cmp   x10, #43                                      // check the length
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  adrp  x9, engine_output@PAGE                        // output page
  add   x9, x9, engine_output@PAGEOFF                 // output address
  ldr   x9, [x9]                                      // output buffer
  ldrb  w10, [x9, #32]                                // string byte
  cmp   w10, #'h'                                     // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x9, #33]                                // string byte
  cmp   w10, #'i'                                     // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x9, #34]                                // string terminator
  cbnz  w10, .Engine_Test_Start_Failed                // branch if not cleared
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  adrp  x9, engine_output@PAGE                        // output page
  add   x9, x9, engine_output@PAGEOFF                 // output address
  ldr   x9, [x9]                                      // output buffer
  ldrb  w10, [x9, #21]                                // first conditional byte
  cmp   w10, #0x11                                    // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x9, #22]                                // second conditional byte
  cmp   w10, #0x44                                    // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x9, #23]                                // first macro byte
  cmp   w10, #0xAA                                    // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x9, #24]                                // second macro byte
  cmp   w10, #0xAA                                    // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch

  adrp  x9, engine_output@PAGE                        // output page
  add   x9, x9, engine_output@PAGEOFF                 // output address
  ldr   x9, [x9]                                      // output buffer
  ldrb  w10, [x9, #35]                                // nop byte
  cmp   w10, #0x1F                                    // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x9, #38]                                // nop byte
  cmp   w10, #0xD5                                    // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x9, #42]                                // ret byte
  cmp   w10, #0xD6                                    // check the value
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch

.Engine_Test_Start_Error:
  mov   x21, #13                                       ; failure stage
  adrp  x0, line_error@PAGE
  add   x0, x0, line_error@PAGEOFF                    // invalid source line
  bl    _Engine_Assemble_String                       // assemble it
  cmp   x0, #1                                        // expect an error
  b.ne  .Engine_Test_Start_Failed                     // branch on mismatch
.Engine_Test_Start_Success:
  mov   x0, #0                                        // success status
  b     .Engine_Test_Start_Exit
.Engine_Test_Start_Failed:
  mov   x0, x21                                       // failure stage
.Engine_Test_Start_Exit:
  bl    _Runtime_Exit                                 // exit the process

/**
 * Test data and constants.
 * The data section is used for static data.
 */
.section __DATA,__data                                // data section

line_program:
.ascii "a = 2\nb = a + 3\norg 0x40\nlabel2:\ndb b\ndw 0x1234\ndd 0x56789ABC\nrb 3\nif a\ndb 0x11\nelse\ndb 0x22\nend if\nif 0\ndb 0x33\nelse\ndb 0x44\nend if\nif 0\nif 1\ndb 0x55\nend if\ndb 0x66\nend if\nmacro double\ndb 0xAA\nend macro\ndouble\ndouble\nalign 16\ndb \"hi\", 0\nnop\nret\n" // multi-line program
name_a:
  .ascii "a"                                          // a symbol name
name_b:
  .ascii "b"                                          // b symbol name
name_label2:
  .ascii "label2"                                     // label2 symbol name
line_value:
  .asciz "value = 5"                                  // symbol assignment
line_count:
  .asciz "count = value * 3"                          // symbol expression
line_origin:
  .asciz "org 0x100"                                  // origin directive
line_label:
  .asciz "start:"                                     // label definition
line_data:
  .asciz "db value, count, 0xFF"                      // byte data
line_qword:
  .asciz "dq value+count"                             // qword data
line_error:
  .asciz "bogus 1"                                    // invalid directive
name_value:
  .ascii "value"                                      // value symbol name
name_count:
  .ascii "count"                                      // count symbol name
name_start:
  .ascii "start"                                      // start symbol name

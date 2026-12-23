/**
 * FILE: macro_engine_test.s
 *
 * DESCRIPTION:
 * Regression test for parameterized macros in the assembler engine.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ OUTPUT_SIZE, 0x1000                              // output buffer size
.equ PROGRAM_LENGTH, 154                               // program length
.equ EXPECTED_LENGTH, 9                               // expected output length
.equ MOVZ_SEVEN, 0xD28000E0                           // mov x0, #7 encoding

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
.global _Macro_Engine_Test_Start                      // export the entry point
_Macro_Engine_Test_Start:
  mov   x21, #1                                       // failure stage
  mov   x0, #OUTPUT_SIZE                              // output buffer size
  bl    _Engine_Initialize                            // initialize the engine
  mov   x21, #2                                       // failure stage
  adrp  x0, program@PAGE                              // program page
  add   x0, x0, program@PAGEOFF                       // program address
  mov   x1, #PROGRAM_LENGTH                           // program length
  bl    _Engine_Assemble_Text                         // assemble the program
  cbnz  x0, .Macro_Engine_Test_Start_Failed           // branch on error
  mov   x21, #3                                       // failure stage
  adrp  x9, engine_used@PAGE                          // used page
  add   x9, x9, engine_used@PAGEOFF                   // used address
  ldr   x10, [x9]                                     // output length
  cmp   x10, #EXPECTED_LENGTH                         // check the length
  b.ne  .Macro_Engine_Test_Start_Failed               // branch on mismatch
  mov   x21, #4                                       // failure stage
  adrp  x9, engine_output@PAGE                        // output page
  add   x9, x9, engine_output@PAGEOFF                 // output address
  ldr   x9, [x9]                                      // output buffer
  ldrb  w10, [x9, #0]                                 // first byte
  cmp   w10, #0x12                                    // check the value
  b.ne  .Macro_Engine_Test_Start_Failed               // branch on mismatch
  ldrb  w10, [x9, #1]                                 // second byte
  cmp   w10, #0x34                                    // check the value
  b.ne  .Macro_Engine_Test_Start_Failed               // branch on mismatch
  ldrb  w10, [x9, #2]                                 // third byte
  cmp   w10, #0x56                                    // check the value
  b.ne  .Macro_Engine_Test_Start_Failed               // branch on mismatch
  ldrb  w10, [x9, #3]                                 // fourth byte
  cmp   w10, #0x78                                    // check the value
  b.ne  .Macro_Engine_Test_Start_Failed               // branch on mismatch
  mov   x21, #5                                       // failure stage
  ldr   w10, [x9, #4]                                 // mov x0, #7 encoding
  movz  w11, #(MOVZ_SEVEN & 0xFFFF)                   // expected low half
  movk  w11, #((MOVZ_SEVEN >> 16) & 0xFFFF), lsl 16   // expected high half
  cmp   w10, w11                                      // compare the encodings
  b.ne  .Macro_Engine_Test_Start_Failed               // branch on mismatch
  mov   x21, #6                                       // failure stage
  ldrb  w10, [x9, #8]                                 // parameterless macro byte
  cmp   w10, #0xEE                                    // check the value
  b.ne  .Macro_Engine_Test_Start_Failed               // branch on mismatch
  mov   x0, #0                                        // report success
  b     .Macro_Engine_Test_Start_Exit
.Macro_Engine_Test_Start_Failed:
  mov   x0, x21                                       // report the failure stage
.Macro_Engine_Test_Start_Exit:
  bl    _Runtime_Exit                                 // exit the process

/**
 * Test data.
 * The data section is used for static data.
 */
.section __DATA,__data                                // data section
.p2align 3                                            // align to 8-byte boundary
program:
  .ascii "macro put val, extra\ndb val\ndb extra\nend macro\nput 0x12, 0x34\nput 0x56, 0x78\nmacro load v\nmov x0, #v\nend macro\nload 7\nmacro fixed\ndb 0xEE\nend macro\nfixed\n"

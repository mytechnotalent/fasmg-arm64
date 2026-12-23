/**
 * FILE: macro_expand_test.s
 *
 * DESCRIPTION:
 * Regression test for parameterized macro expansion.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Entry point for the macro expansion test.
 */
.global _Macro_Expand_Test_Start                      // export the entry point
_Macro_Expand_Test_Start:
.Macro_Expand_Test_Start_Basic:
  mov   x23, #1                                       // failure stage
  adrp  x0, param@PAGE                                // parameter page
  add   x0, x0, param@PAGEOFF                         // parameter address
  mov   x1, #1                                        // parameter length
  adrp  x2, body@PAGE                                 // body page
  add   x2, x2, body@PAGEOFF                          // body address
  mov   x3, #5                                        // body length
  adrp  x4, args@PAGE                                 // argument page
  add   x4, x4, args@PAGEOFF                          // argument address
  add   x5, x4, #4                                    // argument end
  bl    _Macro_Expand                                 // expand the body
  cbnz  x2, .Macro_Expand_Test_Start_Failed           // branch on error
  cmp   x1, #8                                        // expected length?
  b.ne  .Macro_Expand_Test_Start_Failed               // branch on mismatch
  adrp  x9, expect@PAGE                               // expected text page
  add   x9, x9, expect@PAGEOFF                        // expected text address
  mov   x10, #0                                       // byte index
.Macro_Expand_Test_Start_Loop:
  cmp   x10, x1                                       // check the length
  b.hs  .Macro_Expand_Test_Start_Ok                   // branch when done
  ldrb  w11, [x0, x10]                                // load the expanded byte
  ldrb  w12, [x9, x10]                                // load the expected byte
  cmp   w11, w12                                      // compare the bytes
  b.ne  .Macro_Expand_Test_Start_Failed               // branch on mismatch
  add   x10, x10, #1                                  // advance the index
  b     .Macro_Expand_Test_Start_Loop                 // check the next byte
.Macro_Expand_Test_Start_Boundaries:
  mov   x23, #2                                       // failure stage
  adrp  x0, param_val@PAGE                            // parameter page
  add   x0, x0, param_val@PAGEOFF                     // parameter address
  mov   x1, #3                                        // parameter length
  adrp  x2, body_bound@PAGE                           // body page
  add   x2, x2, body_bound@PAGEOFF                    // body address
  mov   x3, #24                                       // body length
  adrp  x4, arg_nine@PAGE                             // argument page
  add   x4, x4, arg_nine@PAGEOFF                      // argument address
  add   x5, x4, #1                                    // argument end
  bl    _Macro_Expand                                 // expand the body
  cbnz  x2, .Macro_Expand_Test_Start_Failed           // branch on error
  cmp   x1, #22                                       // expected length?
  b.ne  .Macro_Expand_Test_Start_Failed               // branch on mismatch
  adrp  x9, expect_bound@PAGE                         // expected text page
  add   x9, x9, expect_bound@PAGEOFF                  // expected text address
  mov   x10, #0                                       // byte index
.Macro_Expand_Test_Start_Boundaries_Loop:
  cmp   x10, x1                                       // check the length
  b.hs  .Macro_Expand_Test_Start_Multiple             // branch when done
  ldrb  w11, [x0, x10]                                // load the expanded byte
  ldrb  w12, [x9, x10]                                // load the expected byte
  cmp   w11, w12                                      // compare the bytes
  b.ne  .Macro_Expand_Test_Start_Failed               // branch on mismatch
  add   x10, x10, #1                                  // advance the index
  b     .Macro_Expand_Test_Start_Boundaries_Loop      // check the next byte
.Macro_Expand_Test_Start_Multiple:
  mov   x23, #3                                       // failure stage
  adrp  x0, param_x@PAGE                              // parameter page
  add   x0, x0, param_x@PAGEOFF                       // parameter address
  mov   x1, #1                                        // parameter length
  adrp  x2, body_multi@PAGE                           // body page
  add   x2, x2, body_multi@PAGEOFF                    // body address
  mov   x3, #10                                       // body length
  adrp  x4, arg_hex@PAGE                              // argument page
  add   x4, x4, arg_hex@PAGEOFF                       // argument address
  add   x5, x4, #4                                    // argument end
  bl    _Macro_Expand                                 // expand the body
  cbnz  x2, .Macro_Expand_Test_Start_Failed           // branch on error
  cmp   x1, #19                                       // expected length?
  b.ne  .Macro_Expand_Test_Start_Failed               // branch on mismatch
  adrp  x9, expect_multi@PAGE                         // expected text page
  add   x9, x9, expect_multi@PAGEOFF                  // expected text address
  mov   x10, #0                                       // byte index
.Macro_Expand_Test_Start_Multiple_Loop:
  cmp   x10, x1                                       // check the length
  b.hs  .Macro_Expand_Test_Start_Ok                   // branch when done
  ldrb  w11, [x0, x10]                                // load the expanded byte
  ldrb  w12, [x9, x10]                                // load the expected byte
  cmp   w11, w12                                      // compare the bytes
  b.ne  .Macro_Expand_Test_Start_Failed               // branch on mismatch
  add   x10, x10, #1                                  // advance the index
  b     .Macro_Expand_Test_Start_Multiple_Loop        // check the next byte
.Macro_Expand_Test_Start_Ok:
  mov   x0, #0                                        // report success
  b     .Macro_Expand_Test_Start_Exit                 // exit
.Macro_Expand_Test_Start_Failed:
  mov   x0, x23                                       // report the failure stage
.Macro_Expand_Test_Start_Exit:
  bl    _Runtime_Exit                                 // exit the process

/**
 * Test data.
 * The data section is used for static data.
 */
.section __DATA,__data                                // data section
.p2align 3                                            // align to 8-byte boundary
param:
  .ascii "p"                                          // parameter name
body:
  .ascii "db p\n"                                     // macro body
args:
  .ascii "0x5A"                                       // argument text
expect:
  .ascii "db 0x5A\n"                                 // expected expansion
param_val:
  .ascii "val"                                        // parameter name
body_bound:
  .ascii "add x0, sval, val2, val\n"                 // macro body
arg_nine:
  .ascii "9"                                          // argument text
expect_bound:
  .ascii "add x0, sval, val2, 9\n"                   // expected expansion
param_x:
  .ascii "x"                                          // parameter name
body_multi:
  .ascii "x + x + x\n"                               // macro body
arg_hex:
  .ascii "0x10"                                       // argument text
expect_multi:
  .ascii "0x10 + 0x10 + 0x10\n"                      // expected expansion

/**
 * FILE: expression_test.s
 *
 * DESCRIPTION:
 * AArch64 integer expression evaluator test. Runs a table of expressions
 * with expected values and error states.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ TEST_CASE_COUNT, 13                              // number of test cases
.equ TEST_CASE_SIZE, 32                               // test case entry size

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
.global _Expression_Test_Start                        // export the entry point
_Expression_Test_Start:
.Expression_Test_Start_Symbols:
  mov   x0, #8                                        // hash bits
  bl    _Symbol_Initialize                            // initialize the symbol table
  adrp  x0, name_alpha@PAGE                           // name page
  add   x0, x0, name_alpha@PAGEOFF                    // name address
  mov   x1, #5                                        // name length
  mov   x2, #0                                        // type
  mov   x3, #5                                        // value
  bl    _Symbol_Insert                                // insert alpha
  adrp  x0, name_beta@PAGE                            // name page
  add   x0, x0, name_beta@PAGEOFF                     // name address
  mov   x1, #4                                        // name length
  mov   x2, #0                                        // type
  mov   x3, #10                                       // value
  bl    _Symbol_Insert                                // insert beta
.Expression_Test_Start_Table:
  adrp  x19, test_cases@PAGE                          // table page
  add   x19, x19, test_cases@PAGEOFF                  // table address
  mov   x20, #TEST_CASE_COUNT                         // remaining cases
  mov   x21, #0                                       // case index
.Expression_Test_Start_Loop:
  cbz   x20, .Expression_Test_Start_Success           // branch when done
  ldr   x0, [x19]                                     // expression address
  ldr   x1, [x19, #8]                                 // expression length
  bl    _Expression_Evaluate                          // evaluate it
  ldr   x9, [x19, #24]                                 // expected status
  cmp   x1, x9                                        // compare the status
  b.ne  .Expression_Test_Start_Failed                  // branch on mismatch
  cbnz  x1, .Expression_Test_Start_Next                 // skip the value on error
  ldr   x9, [x19, #16]                                // expected value
  cmp   x0, x9                                        // compare the value
  b.ne  .Expression_Test_Start_Failed                 // branch on mismatch
.Expression_Test_Start_Next:
  add   x21, x21, #1                                  // count the case
  add   x19, x19, #TEST_CASE_SIZE                     // next case
  sub   x20, x20, #1                                  // count the case
  b     .Expression_Test_Start_Loop                   // run the next case
.Expression_Test_Start_Success:
  mov   x0, #0                                        // success status
  b     .Expression_Test_Start_Exit                   // exit the process
.Expression_Test_Start_Failed:
  mov   x0, x21                                       // failing case index
.Expression_Test_Start_Exit:
  bl    _Runtime_Exit                                 // exit the process

/**
 * Test data and constants.
 * The data section is used for static data.
 */
.section __DATA,__data                                // data section
.p2align 3                                            // align to 8-byte boundary

expr_1:
  .ascii "1+2*3"                                      // precedence
expr_2:
  .ascii "(1+2)*3"                                    // parentheses
expr_3:
  .ascii "10/2-3"                                     // division
expr_4:
  .ascii "0x10+1"                                     // hexadecimal
expr_5:
  .ascii "-5+8"                                       // unary minus
expr_6:
  .ascii "2*(3+4)-5"                                  // mixed
expr_7:
  .ascii "1+"                                         // missing operand
expr_8:
  .ascii "1/0"                                        // division by zero
expr_9:
  .ascii "1 2"                                        // trailing text
expr_10:
  .ascii "alpha+beta*2"                               // symbol arithmetic
expr_11:
  .ascii "alpha*beta"                                 // symbol multiplication
expr_12:
  .ascii "unknown"                                    // undefined symbol
expr_13:
  .ascii " 5"                                         // leading space
name_alpha:
  .ascii "alpha"                                      // alpha name
name_beta:
  .ascii "beta"                                       // beta name

.p2align 3                                            // align to 8-byte boundary

test_cases:
  .quad expr_1, 5, 7, 0                               // 1+2*3
  .quad expr_2, 7, 9, 0                               // (1+2)*3
  .quad expr_3, 6, 2, 0                               // 10/2-3
  .quad expr_4, 6, 17, 0                              // 0x10+1
  .quad expr_5, 4, 3, 0                               // -5+8
  .quad expr_6, 9, 9, 0                               // 2*(3+4)-5
  .quad expr_7, 2, 0, 1                               // 1+
  .quad expr_8, 3, 0, 1                               // 1/0
  .quad expr_9, 3, 0, 1                               // 1 2
  .quad expr_10, 12, 25, 0                            // alpha+beta*2
  .quad expr_11, 10, 50, 0                            // alpha*beta
  .quad expr_12, 7, 0, 1                              // unknown
  .quad expr_13, 2, 5, 0                              // leading space

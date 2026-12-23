/**
 * FILE: symbol_test.s
 *
 * DESCRIPTION:
 * AArch64 symbol table test. Exercises insertion, lookup, update, removal,
 * and destruction.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ HASH_BITS, 8                                     // hash table bits
.equ ALPHA_LENGTH, 5                                  // alpha name length
.equ BETA_LENGTH, 4                                   // beta name length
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
.global _Symbol_Test_Start                            // export the entry point
_Symbol_Test_Start:
.Symbol_Test_Start_Initialize:
  mov   x0, #HASH_BITS                                // hash bits
  bl    _Symbol_Initialize                            // initialize the table
.Symbol_Test_Start_Insert:
  adrp  x0, name_alpha@PAGE                           // name page
  add   x0, x0, name_alpha@PAGEOFF                    // name address
  mov   x1, #ALPHA_LENGTH                             // name length
  mov   x2, #1                                        // type
  mov   x3, #10                                       // value
  bl    _Symbol_Insert                                // insert the symbol
  cbz   x0, .Symbol_Test_Start_Failed                 // branch on error
  mov   x19, x0                                       // keep the record
.Symbol_Test_Start_Find:
  adrp  x0, name_alpha@PAGE                           // name page
  add   x0, x0, name_alpha@PAGEOFF                    // name address
  mov   x1, #ALPHA_LENGTH                             // name length
  bl    _Symbol_Find                                  // look the symbol up
  cmp   x0, x19                                       // same record?
  b.ne  .Symbol_Test_Start_Failed                     // branch on mismatch
  ldr   x10, [x19, #SYMBOL_VALUE]                     // load the value
  cmp   x10, #10                                      // check the value
  b.ne  .Symbol_Test_Start_Failed                     // branch on mismatch
.Symbol_Test_Start_Update:
  adrp  x0, name_alpha@PAGE                           // name page
  add   x0, x0, name_alpha@PAGEOFF                    // name address
  mov   x1, #ALPHA_LENGTH                             // name length
  mov   x2, #1                                        // type
  mov   x3, #20                                       // new value
  bl    _Symbol_Insert                                // update the symbol
  cmp   x0, x19                                       // same record?
  b.ne  .Symbol_Test_Start_Failed                     // branch on mismatch
  ldr   x10, [x19, #SYMBOL_VALUE]                     // load the value
  cmp   x10, #20                                      // check the value
  b.ne  .Symbol_Test_Start_Failed                     // branch on mismatch
.Symbol_Test_Start_Insert_Beta:
  adrp  x0, name_beta@PAGE                            // name page
  add   x0, x0, name_beta@PAGEOFF                     // name address
  mov   x1, #BETA_LENGTH                              // name length
  mov   x2, #2                                        // type
  mov   x3, #30                                       // value
  bl    _Symbol_Insert                                // insert the symbol
  cbz   x0, .Symbol_Test_Start_Failed                 // branch on error
.Symbol_Test_Start_Remove:
  adrp  x0, name_beta@PAGE                            // name page
  add   x0, x0, name_beta@PAGEOFF                     // name address
  mov   x1, #BETA_LENGTH                              // name length
  bl    _Symbol_Remove                                // remove the symbol
  cbnz  x0, .Symbol_Test_Start_Failed                 // branch on error
.Symbol_Test_Start_Find_Removed:
  adrp  x0, name_beta@PAGE                            // name page
  add   x0, x0, name_beta@PAGEOFF                     // name address
  mov   x1, #BETA_LENGTH                              // name length
  bl    _Symbol_Find                                  // look the symbol up
  cbnz  x0, .Symbol_Test_Start_Failed                 // branch if still present
.Symbol_Test_Start_Destroy:
  bl    _Symbol_Destroy                               // destroy the table
.Symbol_Test_Start_Success:
  mov   x0, #0                                        // success status
  b     .Symbol_Test_Start_Exit                       // exit the process
.Symbol_Test_Start_Failed:
  mov   x0, #1                                        // failure status
.Symbol_Test_Start_Exit:
  bl    _Runtime_Exit                                 // exit the process

/**
 * Test data and constants.
 * The data section is used for static data.
 */
.section __DATA,__data                                // data section

name_alpha:
  .ascii "alpha"                                      // alpha name
name_beta:
  .ascii "beta"                                       // beta name

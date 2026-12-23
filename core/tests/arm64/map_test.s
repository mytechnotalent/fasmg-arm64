/**
 * FILE: map_test.s
 *
 * DESCRIPTION:
 * AArch64 string map test. Exercises creation, insertion, lookup,
 * iteration, removal, and destruction.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ HASH_BITS, 4                                     // hash table bits
.equ ALPHA_LENGTH, 5                                  // alpha key length
.equ BETA_LENGTH, 4                                   // beta key length
.equ GAMMA_LENGTH, 5                                  // gamma key length
.equ DELTA_LENGTH, 5                                  // delta key length
.equ MISSING_LENGTH, 7                                // missing key length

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
.global _Map_Test_Start                               // export the entry point
_Map_Test_Start:
.Map_Test_Start_Create:
  mov   x0, #HASH_BITS                                // hash bits
  bl    _Map_Create                                   // create the map
  cbz   x0, .Map_Test_Start_Failed                    // branch on error
  mov   x19, x0                                       // keep the map
.Map_Test_Start_Insert:
  mov   x0, x19                                       // map
  adrp  x1, key_alpha@PAGE                            // key page
  add   x1, x1, key_alpha@PAGEOFF                     // key address
  mov   x2, #ALPHA_LENGTH                             // key length
  mov   x3, #1                                        // value
  bl    _Map_Insert                                   // insert the entry
  mov   x0, x19                                       // map
  adrp  x1, key_beta@PAGE                             // key page
  add   x1, x1, key_beta@PAGEOFF                      // key address
  mov   x2, #BETA_LENGTH                              // key length
  mov   x3, #2                                        // value
  bl    _Map_Insert                                   // insert the entry
  mov   x0, x19                                       // map
  adrp  x1, key_gamma@PAGE                            // key page
  add   x1, x1, key_gamma@PAGEOFF                     // key address
  mov   x2, #GAMMA_LENGTH                             // key length
  mov   x3, #3                                        // value
  bl    _Map_Insert                                   // insert the entry
.Map_Test_Start_Find:
  mov   x0, x19                                       // map
  adrp  x1, key_alpha@PAGE                            // key page
  add   x1, x1, key_alpha@PAGEOFF                     // key address
  mov   x2, #ALPHA_LENGTH                             // key length
  bl    _Map_Find                                     // look up the entry
  cmp   x0, #1                                        // check the value
  b.ne  .Map_Test_Start_Failed                        // branch on mismatch
  cbnz  x2, .Map_Test_Start_Failed                    // branch if not found
.Map_Test_Start_Find_Missing:
  mov   x0, x19                                       // map
  adrp  x1, key_missing@PAGE                          // key page
  add   x1, x1, key_missing@PAGEOFF                   // key address
  mov   x2, #MISSING_LENGTH                           // key length
  bl    _Map_Find                                     // look up the entry
  cbz   x2, .Map_Test_Start_Failed                    // branch if found
.Map_Test_Start_Iterate:
  adrp  x9, entry_count@PAGE                          // counter page
  add   x9, x9, entry_count@PAGEOFF                   // counter address
  str   xzr, [x9]                                     // clear the counter
  mov   x0, x19                                       // map
  adrp  x1, count_callback@PAGE                       // callback page
  add   x1, x1, count_callback@PAGEOFF                // callback address
  bl    _Map_Iterate                                  // visit every entry
  adrp  x9, entry_count@PAGE                          // counter page
  add   x9, x9, entry_count@PAGEOFF                   // counter address
  ldr   x10, [x9]                                     // load the counter
  cmp   x10, #3                                       // check the count
  b.ne  .Map_Test_Start_Failed                        // branch on mismatch
.Map_Test_Start_Remove:
  mov   x0, x19                                       // map
  adrp  x1, key_beta@PAGE                             // key page
  add   x1, x1, key_beta@PAGEOFF                      // key address
  mov   x2, #BETA_LENGTH                              // key length
  bl    _Map_Remove                                   // remove the entry
  cbnz  x0, .Map_Test_Start_Failed                    // branch on error
.Map_Test_Start_Find_Removed:
  mov   x0, x19                                       // map
  adrp  x1, key_beta@PAGE                             // key page
  add   x1, x1, key_beta@PAGEOFF                      // key address
  mov   x2, #BETA_LENGTH                              // key length
  bl    _Map_Find                                     // look up the entry
  cbz   x2, .Map_Test_Start_Failed                    // branch if found
.Map_Test_Start_Insert_Delta:
  mov   x0, x19                                       // map
  adrp  x1, key_delta@PAGE                            // key page
  add   x1, x1, key_delta@PAGEOFF                     // key address
  mov   x2, #DELTA_LENGTH                             // key length
  mov   x3, #4                                        // value
  bl    _Map_Insert                                   // insert the entry
.Map_Test_Start_Iterate_Again:
  adrp  x9, entry_count@PAGE                          // counter page
  add   x9, x9, entry_count@PAGEOFF                   // counter address
  str   xzr, [x9]                                     // clear the counter
  mov   x0, x19                                       // map
  adrp  x1, count_callback@PAGE                       // callback page
  add   x1, x1, count_callback@PAGEOFF                // callback address
  bl    _Map_Iterate                                  // visit every entry
  adrp  x9, entry_count@PAGE                          // counter page
  add   x9, x9, entry_count@PAGEOFF                   // counter address
  ldr   x10, [x9]                                     // load the counter
  cmp   x10, #3                                       // check the count
  b.ne  .Map_Test_Start_Failed                        // branch on mismatch
.Map_Test_Start_Destroy:
  mov   x0, x19                                       // map
  bl    _Map_Destroy                                  // destroy the map
.Map_Test_Start_Success:
  mov   x0, #0                                        // success status
  b     .Map_Test_Start_Exit                          // exit the process
.Map_Test_Start_Failed:
  mov   x0, #1                                        // failure status
.Map_Test_Start_Exit:
  bl    _Runtime_Exit                                 // exit the process

/**
 * @brief   Counts map entries during iteration.
 *
 * @param   x0  stored value
 * @param   x1  key string
 * @param   x2  key length
 * @param   x3  entry address
 * @retval  None
 */
count_callback:
.Count_Callback_Count:
  adrp  x9, entry_count@PAGE                          // counter page
  add   x9, x9, entry_count@PAGEOFF                   // counter address
  ldr   x10, [x9]                                     // load the counter
  add   x10, x10, #1                                  // count the entry
  str   x10, [x9]                                     // store the counter
  ret                                                 // return to caller

/**
 * Test data and constants.
 * The data section is used for static data.
 */
.section __DATA,__data                                // data section

key_alpha:
  .ascii "alpha"                                      // alpha key
key_beta:
  .ascii "beta"                                       // beta key
key_gamma:
  .ascii "gamma"                                      // gamma key
key_delta:
  .ascii "delta"                                      // delta key
key_missing:
  .ascii "missing"                                    // missing key

/**
 * Uninitialized global data.
 * The .bss section is used for uninitialized global or static variables.
 */
.section __DATA,__bss                                 // BSS section
.p2align 3                                            // align to 8-byte boundary

entry_count:
  .zero 8                                             // iteration counter

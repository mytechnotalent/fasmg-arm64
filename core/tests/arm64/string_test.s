/**
 * FILE: string_test.s
 *
 * DESCRIPTION:
 * AArch64 string and memory primitive test. Exercises length, copy, fill,
 * and comparison routines.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ BUFFER_SIZE, 0x10                                // test buffer size
.equ FILL_BYTE, 0xAA                                  // fill pattern

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Entry point.
 *
 * @details Exercises the string and memory primitives and exits with zero
 *          on success.
 *
 * @param   None
 * @retval  None
 */
.global _String_Test_Start                            // export the entry point
_String_Test_Start:
.String_Test_Start_Length:
  adrp  x0, string_hello@PAGE                         // string page
  add   x0, x0, string_hello@PAGEOFF                  // string address
  bl    _String_Length                                // measure the string
  cmp   x0, #5                                        // check the length
  b.ne  .String_Test_Start_Failed                     // branch on mismatch
.String_Test_Start_Compare_Equal:
  adrp  x0, string_abc@PAGE                           // string page
  add   x0, x0, string_abc@PAGEOFF                    // string address
  mov   x1, x0                                        // same string
  mov   x2, #3                                        // byte count
  bl    _Memory_Compare                               // compare the strings
  cbnz  x0, .String_Test_Start_Failed                 // branch on mismatch
.String_Test_Start_Compare_Different:
  adrp  x0, string_abc@PAGE                           // string page
  add   x0, x0, string_abc@PAGEOFF                    // string address
  adrp  x1, string_abd@PAGE                           // string page
  add   x1, x1, string_abd@PAGEOFF                    // string address
  mov   x2, #3                                        // byte count
  bl    _Memory_Compare                               // compare the strings
  cbz   x0, .String_Test_Start_Failed                 // branch on match
.String_Test_Start_Fill:
  adrp  x0, fill_buffer@PAGE                          // buffer page
  add   x0, x0, fill_buffer@PAGEOFF                   // buffer address
  mov   x1, #FILL_BYTE                                // fill byte
  mov   x2, #4                                        // byte count
  bl    _Memory_Set                                   // fill the buffer
  mov   x3, #0                                        // verification index
.String_Test_Start_Fill_Loop:
  cmp   x3, #4                                        // check the length
  b.hs  .String_Test_Start_Copy                       // branch when done
  ldrb  w4, [x0, x3]                                  // load the filled byte
  cmp   w4, #FILL_BYTE                                // check the byte
  b.ne  .String_Test_Start_Failed                     // branch on mismatch
  add   x3, x3, #1                                    // advance the index
  b     .String_Test_Start_Fill_Loop                  // verify the next byte
.String_Test_Start_Copy:
  adrp  x0, copy_buffer@PAGE                          // buffer page
  add   x0, x0, copy_buffer@PAGEOFF                   // buffer address
  adrp  x1, string_hello@PAGE                         // string page
  add   x1, x1, string_hello@PAGEOFF                  // string address
  mov   x2, #5                                        // byte count
  bl    _Memory_Copy                                  // copy the string
  adrp  x0, copy_buffer@PAGE                          // buffer page
  add   x0, x0, copy_buffer@PAGEOFF                   // buffer address
  adrp  x1, string_hello@PAGE                         // string page
  add   x1, x1, string_hello@PAGEOFF                  // string address
  mov   x2, #5                                        // byte count
  bl    _Memory_Compare                               // compare the copy
  cbnz  x0, .String_Test_Start_Failed                 // branch on mismatch
.String_Test_Start_String_Compare:
  adrp  x0, string_abc@PAGE                           // string page
  add   x0, x0, string_abc@PAGEOFF                    // string address
  adrp  x1, string_abx@PAGE                           // string page
  add   x1, x1, string_abx@PAGEOFF                    // string address
  mov   x2, #3                                        // byte count
  bl    _String_Compare                               // compare the strings
  cbz   x0, .String_Test_Start_Failed                 // branch on match
.String_Test_Start_Success:
  mov   x0, #0                                        // success status
  b     .String_Test_Start_Exit                       // exit the process
.String_Test_Start_Failed:
  mov   x0, #1                                        // failure status
.String_Test_Start_Exit:
  bl    _Runtime_Exit                                 // exit the process

/**
 * Test data and constants.
 * The read-only section is used for constants and static data.
 */
.section __DATA,__data                                // data section

string_hello:
  .asciz "hello"                                      // sample string
string_abc:
  .ascii "abc"                                        // comparison string
string_abd:
  .ascii "abd"                                        // comparison string
string_abx:
  .ascii "abx"                                        // comparison string

/**
 * Uninitialized global data.
 * The .bss section is used for uninitialized global or static variables.
 */
.section __DATA,__bss                                 // BSS section
.p2align 3                                            // align to 8-byte boundary

fill_buffer:
  .zero BUFFER_SIZE                                   // fill test buffer
copy_buffer:
  .zero BUFFER_SIZE                                   // copy test buffer

/**
 * FILE: string.s
 *
 * DESCRIPTION:
 * AArch64 string and memory primitives for fasmg. Provides explicit
 * length, copy, fill, and comparison routines without macros.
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
 * @brief   Measures an ASCIIZ string.
 *
 * @param   x0  string address
 * @retval  x0  string length
 */
.global _String_Length                                // export the routine
_String_Length:
.String_Length_Start:
  mov   x2, x0                                        // keep the start address
.String_Length_Loop:
  ldrb  w1, [x0]                                      // load the current byte
  cbz   w1, .String_Length_Done                       // stop at the terminator
  add   x0, x0, #1                                    // advance the cursor
  b     .String_Length_Loop                           // measure the next byte
.String_Length_Done:
  sub   x0, x0, x2                                    // compute the length
  ret                                                 // return to caller

/**
 * @brief   Compares two byte sequences.
 *
 * @param   x0  first address
 * @param   x1  second address
 * @param   x2  byte count
 * @retval  x0  zero when equal, byte difference otherwise
 */
.global _Memory_Compare                               // export the routine
_Memory_Compare:
.Memory_Compare_Index:
  mov   x3, #0                                        // comparison index
.Memory_Compare_Loop:
  cmp   x3, x2                                        // check the length
  b.hs  .Memory_Compare_Equal                         // branch when done
  ldrb  w4, [x0, x3]                                  // load the first byte
  ldrb  w5, [x1, x3]                                  // load the second byte
  subs  w6, w4, w5                                    // compare the bytes
  b.ne  .Memory_Compare_Different                     // branch on mismatch
  add   x3, x3, #1                                    // advance the index
  b     .Memory_Compare_Loop                          // compare the next byte
.Memory_Compare_Different:
  mov   w0, w6                                        // return the difference
  ret                                                 // return to caller
.Memory_Compare_Equal:
  mov   x0, #0                                        // report equality
  ret                                                 // return to caller

/**
 * @brief   Compares two strings.
 *
 * @param   x0  first address
 * @param   x1  second address
 * @param   x2  byte count
 * @retval  x0  zero when equal, byte difference otherwise
 */
.global _String_Compare                               // export the routine
_String_Compare:
.String_Compare_Forward:
  b     _Memory_Compare                               // reuse the byte comparison

/**
 * @brief   Copies bytes.
 *
 * @param   x0  destination address
 * @param   x1  source address
 * @param   x2  byte count
 * @retval  x0  destination address
 */
.global _Memory_Copy                                  // export the routine
_Memory_Copy:
.Memory_Copy_Index:
  mov   x3, #0                                        // copy index
.Memory_Copy_Loop:
  cmp   x3, x2                                        // check the length
  b.hs  .Memory_Copy_Done                             // branch when done
  ldrb  w4, [x1, x3]                                  // load a source byte
  strb  w4, [x0, x3]                                  // store the byte
  add   x3, x3, #1                                    // advance the index
  b     .Memory_Copy_Loop                             // copy the next byte
.Memory_Copy_Done:
  ret                                                 // return to caller

/**
 * @brief   Fills bytes.
 *
 * @param   x0  destination address
 * @param   x1  fill byte
 * @param   x2  byte count
 * @retval  x0  destination address
 */
.global _Memory_Set                                   // export the routine
_Memory_Set:
.Memory_Set_Index:
  mov   x3, #0                                        // fill index
.Memory_Set_Loop:
  cmp   x3, x2                                        // check the length
  b.hs  .Memory_Set_Done                              // branch when done
  strb  w1, [x0, x3]                                  // store the fill byte
  add   x3, x3, #1                                    // advance the index
  b     .Memory_Set_Loop                              // fill the next byte
.Memory_Set_Done:
  ret                                                 // return to caller

/**
 * Initialized global data.
 * The .data section is used for initialized global or static variables.
 */
.section __DATA,__data                                // data section

/**
 * Uninitialized global data.
 * The .bss section is used for uninitialized global or static variables.
 */
.section __DATA,__bss                                 // BSS section

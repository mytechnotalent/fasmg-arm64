/**
 * FILE: macro_expand.s
 *
 * DESCRIPTION:
 * AArch64 parameterized macro argument substitution for fasmg.
 * Replaces identifier-boundary occurrences of a parameter name in a macro
 * body with the corresponding argument text.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ MACRO_EXPANSION_CAPACITY, 4096                   // expansion buffer size

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Checks whether a character can appear in an identifier.
 *
 * @param   w9  character
 * @retval  x0  zero when not an identifier character, one otherwise
 */
macro_expand_is_ident:
  cmp   w9, #'_'                                      // underscore?
  b.eq  .macro_expand_is_ident_Yes                    // accept it
  cmp   w9, #'.'                                      // dot?
  b.eq  .macro_expand_is_ident_Yes                    // accept it
  cmp   w9, #'0'                                      // digit range?
  b.lo  .macro_expand_is_ident_Letter                 // branch if below
  cmp   w9, #'9'                                      // digit range?
  b.hi  .macro_expand_is_ident_Letter                 // branch if above
  b     .macro_expand_is_ident_Yes                    // accept the digit
.macro_expand_is_ident_Letter:
  orr   w11, w9, #0x20                                // fold to lowercase
  cmp   w11, #'a'                                     // letter range?
  b.lo  .macro_expand_is_ident_No                     // branch if below
  cmp   w11, #'z'                                     // letter range?
  b.hi  .macro_expand_is_ident_No                     // branch if above
.macro_expand_is_ident_Yes:
  mov   x0, #1                                        // identifier character
  ret                                                 // return to caller
.macro_expand_is_ident_No:
  mov   x0, #0                                        // not an identifier character
  ret                                                 // return to caller

/**
 * @brief   Expands a macro body by substituting one parameter.
 *
 * @param   x0  parameter name
 * @param   x1  parameter name length
 * @param   x2  macro body
 * @param   x3  macro body length
 * @param   x4  argument start
 * @param   x5  argument end
 * @retval  x0  expanded body address
 * @retval  x1  expanded body length
 * @retval  x2  zero on success, one on error
 */
.global _Macro_Expand                                 // export the routine
_Macro_Expand:
.Macro_Expand_Prologue:
  stp   x29, x30, [sp, #-96]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
  stp   x25, x26, [sp, #64]                           // save callee-saved registers
  stp   x27, x28, [sp, #80]                           // save callee-saved registers
  mov   x19, x0                                       // parameter name
  mov   x20, x1                                       // parameter length
  mov   x21, x2                                       // body cursor
  add   x22, x2, x3                                   // body end
  mov   x23, x4                                       // argument start
  mov   x24, x5                                       // argument end
  adrp  x25, macro_expansion_buffer@PAGE              // expansion page
  add   x25, x25, macro_expansion_buffer@PAGEOFF      // expansion buffer
  mov   x26, #0                                       // output length
  adrp  x27, macro_expand_body_start@PAGE             // body start page
  add   x27, x27, macro_expand_body_start@PAGEOFF     // body start variable
  str   x21, [x27]                                    // store the body start
.Macro_Expand_Loop:
  cmp   x21, x22                                      // check the body
  b.hs  .Macro_Expand_Success                         // branch when done
  mov   x0, x21                                       // body cursor
  mov   x1, x22                                       // body end
  mov   x2, x19                                       // parameter name
  mov   x3, x20                                       // parameter length
  adrp  x27, macro_expand_body_start@PAGE             // body start page
  add   x27, x27, macro_expand_body_start@PAGEOFF     // body start variable
  ldr   x4, [x27]                                     // body start
  bl    macro_expand_match                            // check for a match
  cbz  x0, .Macro_Expand_Copy                          // branch if not
  cmp   x26, #MACRO_EXPANSION_CAPACITY                // check the capacity
  b.hs  .Macro_Expand_Error                           // branch if full
  mov   x9, x23                                       // argument cursor
.Macro_Expand_Arg_Loop:
  cmp   x9, x24                                       // check the argument
  b.hs  .Macro_Expand_Arg_Done                        // branch when done
  ldrb  w10, [x9]                                     // load the byte
  strb  w10, [x25, x26]                               // store the byte
  add   x26, x26, #1                                  // advance the output
  add   x9, x9, #1                                    // advance the argument
  b     .Macro_Expand_Arg_Loop                        // copy the next byte
.Macro_Expand_Arg_Done:
  add   x21, x21, x20                                 // skip the parameter name
  b     .Macro_Expand_Loop                            // continue expanding
.Macro_Expand_Copy:
  cmp   x26, #MACRO_EXPANSION_CAPACITY                // check the capacity
  b.hs  .Macro_Expand_Error                           // branch if full
  ldrb  w10, [x21]                                    // load the byte
  strb  w10, [x25, x26]                               // store the byte
  add   x26, x26, #1                                  // advance the output
  add   x21, x21, #1                                  // advance the body
  b     .Macro_Expand_Loop                            // continue expanding
.Macro_Expand_Success:
  mov   x0, x25                                       // return the buffer
  mov   x1, x26                                       // return the length
  mov   x2, #0                                        // report success
  b     .Macro_Expand_Epilogue
.Macro_Expand_Error:
  mov   x0, x25                                       // return the buffer
  mov   x1, #0                                        // no length
  mov   x2, #1                                        // report an error
.Macro_Expand_Epilogue:
  ldp   x27, x28, [sp, #80]                           // restore callee-saved registers
  ldp   x25, x26, [sp, #64]                           // restore callee-saved registers
  ldp   x23, x24, [sp, #48]                           // restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #96                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Matches a parameter name at a body cursor.
 *
 * @param   x0  body cursor
 * @param   x1  body end
 * @param   x2  parameter name
 * @param   x3  parameter length
 * @retval  x0  one when the identifier matches, zero otherwise
 */
macro_expand_match:
.Macro_Expand_Match_Prologue:
  stp   x29, x30, [sp, #-16]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  mov   x9, x0                                        // body cursor
  mov   x14, x0                                       // save the body cursor
  cmp   x9, x1                                        // check the body
  b.hs  .macro_expand_match_No                        // branch at the end
  cmp   x9, x4                                        // at the body start?
  b.eq  .macro_expand_match_Check                     // start is a boundary
  sub   x10, x9, #1                                   // preceding character
  ldrb  w9, [x10]                                     // load the preceding byte
  bl    macro_expand_is_ident                         // identifier character?
  cbnz  x0, .macro_expand_match_No                    // branch if identifier
.macro_expand_match_Check:
  mov   x9, x14                                       // restore the body cursor
  mov   x10, #0                                       // character index
.macro_expand_match_Loop:
  cmp   x10, x3                                       // check the length
  b.hs  .macro_expand_match_Boundary                  // branch when matched
  add   x11, x9, x10                                  // body position
  cmp   x11, x1                                       // check the body
  b.hs  .macro_expand_match_No                        // branch at the end
  ldrb  w12, [x11]                                    // load the body byte
  ldrb  w13, [x2, x10]                                // load the name byte
  cmp   w12, w13                                      // compare the bytes
  b.ne  .macro_expand_match_No                        // branch if they differ
  add   x10, x10, #1                                  // advance the index
  b     .macro_expand_match_Loop                      // compare the next byte
.macro_expand_match_Boundary:
  add   x11, x9, x3                                   // following character
  cmp   x11, x1                                       // check the body
  b.hs  .macro_expand_match_Yes                       // end of body is a boundary
  ldrb  w9, [x11]                                     // load the following byte
  bl    macro_expand_is_ident                         // identifier character?
  cbnz  x0, .macro_expand_match_No                    // branch if identifier
.macro_expand_match_Yes:
  mov   x0, #1                                        // report a match
  b     .Macro_Expand_Match_Epilogue                   // restore the frame
.macro_expand_match_No:
  mov   x0, #0                                        // report no match
.Macro_Expand_Match_Epilogue:
  ldp   x29, x30, [sp], #16                           // restore frame pointer and link register
  ret                                                 // return to caller

.section __DATA,__data                                // data section
.p2align 3                                            // align to 8-byte boundary
macro_expansion_buffer:
  .skip MACRO_EXPANSION_CAPACITY                      // expansion buffer
macro_expand_body_start:
  .quad 0                                             // current body start

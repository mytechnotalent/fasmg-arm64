/**
 * FILE: expression.s
 *
 * DESCRIPTION:
 * AArch64 integer expression evaluator for fasmg. Parses arithmetic with
 * precedence, parentheses, unary signs, and hexadecimal numbers.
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
 * @brief   Evaluates an integer expression.
 *
 * @param   x0  expression text
 * @param   x1  text length
 * @retval  x0  result
 * @retval  x1  zero on success, one on error
 */
.global _Expression_Evaluate                          // export the routine
_Expression_Evaluate:
.Expression_Evaluate_Prologue:
  stp   x29, x30, [sp, #-48]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  mov   x19, x0                                       // cursor
  add   x20, x0, x1                                   // end of the text
  bl    expression_parse_add_sub                      // parse the expression
  cbnz  x1, .Expression_Evaluate_Epilogue             // branch on error
  bl    expression_skip_spaces                        // skip trailing spaces
  cmp   x19, x20                                      // check for trailing text
  b.hs  .Expression_Evaluate_Epilogue                 // branch if none
  mov   x1, #1                                        // report an error
.Expression_Evaluate_Epilogue:
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #48                           // restore frame pointer and link register
  ret                                                 // return to caller

expression_skip_spaces:
.expression_skip_spaces_Loop:
  cmp   x19, x20                                      // check for the end
  b.hs  .expression_skip_spaces_Done                  // branch at the end
  ldrb  w9, [x19]                                     // load the character
  cmp   w9, #' '                                      // space?
  b.eq  .expression_skip_spaces_Advance               // branch if it is
  cmp   w9, #9                                        // tab?
  b.ne  .expression_skip_spaces_Done                  // branch if not
.expression_skip_spaces_Advance:
  add   x19, x19, #1                                  // advance the cursor
  b     .expression_skip_spaces_Loop                  // check the next character
.expression_skip_spaces_Done:
  ret                                                 // return to caller

expression_parse_add_sub:
.expression_parse_add_sub_Prologue:
  stp   x29, x30, [sp, #-48]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  bl    expression_parse_mul_div                      // parse the first term
  cbnz  x1, .expression_parse_add_sub_Epilogue        // branch on error
.expression_parse_add_sub_Loop:
  mov   x21, x0                                       // keep the accumulator
  bl    expression_skip_spaces                        // skip spaces
  cmp   x19, x20                                      // check for the end
  b.hs  .expression_parse_add_sub_Restore             // branch at the end
  ldrb  w9, [x19]                                     // load the operator
  cmp   w9, #'+'                                      // addition?
  b.eq  .expression_parse_add_sub_Add                 // branch if it is
  cmp   w9, #'-'                                      // subtraction?
  b.ne  .expression_parse_add_sub_Restore             // branch if not
.expression_parse_add_sub_Subtract:
  add   x19, x19, #1                                  // skip the operator
  bl    expression_parse_mul_div                      // parse the next term
  cbnz  x1, .expression_parse_add_sub_Epilogue        // branch on error
  sub   x0, x21, x0                                   // subtract the term
  b     .expression_parse_add_sub_Loop                // parse the next operator
.expression_parse_add_sub_Add:
  add   x19, x19, #1                                  // skip the operator
  bl    expression_parse_mul_div                      // parse the next term
  cbnz  x1, .expression_parse_add_sub_Epilogue        // branch on error
  add   x0, x21, x0                                   // add the term
  b     .expression_parse_add_sub_Loop                // parse the next operator
.expression_parse_add_sub_Restore:
  mov   x0, x21                                       // restore the accumulator
.expression_parse_add_sub_Epilogue:
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #48                           // restore frame pointer and link register
  ret                                                 // return to caller

expression_parse_mul_div:
.expression_parse_mul_div_Prologue:
  stp   x29, x30, [sp, #-48]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  bl    expression_parse_unary                        // parse the first factor
  cbnz  x1, .expression_parse_mul_div_Epilogue        // branch on error
.expression_parse_mul_div_Loop:
  mov   x21, x0                                       // keep the accumulator
  bl    expression_skip_spaces                        // skip spaces
  cmp   x19, x20                                      // check for the end
  b.hs  .expression_parse_mul_div_Restore             // branch at the end
  ldrb  w9, [x19]                                     // load the operator
  cmp   w9, #'*'                                      // multiplication?
  b.eq  .expression_parse_mul_div_Multiply            // branch if it is
  cmp   w9, #'/'                                      // division?
  b.ne  .expression_parse_mul_div_Restore             // branch if not
.expression_parse_mul_div_Divide:
  add   x19, x19, #1                                  // skip the operator
  bl    expression_parse_unary                        // parse the next factor
  cbnz  x1, .expression_parse_mul_div_Epilogue        // branch on error
  cbz   x0, .expression_parse_mul_div_Error           // branch on division by zero
  sdiv  x0, x21, x0                                   // divide the accumulator
  b     .expression_parse_mul_div_Loop                // parse the next operator
.expression_parse_mul_div_Multiply:
  add   x19, x19, #1                                  // skip the operator
  bl    expression_parse_unary                        // parse the next factor
  cbnz  x1, .expression_parse_mul_div_Epilogue        // branch on error
  mul   x0, x21, x0                                   // multiply the accumulator
  b     .expression_parse_mul_div_Loop                // parse the next operator
.expression_parse_mul_div_Restore:
  mov   x0, x21                                       // restore the accumulator
  b     .expression_parse_mul_div_Epilogue
.expression_parse_mul_div_Error:
  mov   x1, #1                                        // report an error
.expression_parse_mul_div_Epilogue:
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #48                           // restore frame pointer and link register
  ret                                                 // return to caller

expression_parse_unary:
.expression_parse_unary_Prologue:
  stp   x29, x30, [sp, #-48]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  bl    expression_skip_spaces                        // skip spaces
  cmp   x19, x20                                      // check for the end
  b.hs  .expression_parse_unary_Missing               // branch at the end
  ldrb  w9, [x19]                                     // load the character
  cmp   w9, #'-'                                      // negation?
  b.eq  .expression_parse_unary_Negate                // branch if it is
  cmp   w9, #'+'                                      // unary plus?
  b.eq  .expression_parse_unary_Plus                  // branch if it is
  cmp   w9, #'('                                      // subexpression?
  b.eq  .expression_parse_unary_Subexpression         // branch if it is
  b     .expression_parse_unary_Number                // parse a number
.expression_parse_unary_Negate:
  add   x19, x19, #1                                  // skip the sign
  bl    expression_parse_unary                        // parse the operand
  cbnz  x1, .expression_parse_unary_Epilogue          // branch on error
  neg   x0, x0                                        // negate the value
  b     .expression_parse_unary_Epilogue
.expression_parse_unary_Plus:
  add   x19, x19, #1                                  // skip the sign
  bl    expression_parse_unary                        // parse the operand
  b     .expression_parse_unary_Epilogue
.expression_parse_unary_Subexpression:
  add   x19, x19, #1                                  // skip the parenthesis
  bl    expression_parse_add_sub                      // parse the subexpression
  cbnz  x1, .expression_parse_unary_Epilogue          // branch on error
  bl    expression_skip_spaces                        // skip spaces
  cmp   x19, x20                                      // check for the end
  b.hs  .expression_parse_unary_Missing               // branch at the end
  ldrb  w9, [x19]                                     // load the character
  cmp   w9, #')'                                      // closing parenthesis?
  b.ne  .expression_parse_unary_Missing               // branch if not
  add   x19, x19, #1                                  // skip the parenthesis
  b     .expression_parse_unary_Epilogue
.expression_parse_unary_Number:
  bl    expression_parse_number                       // parse the number
  b     .expression_parse_unary_Epilogue
.expression_parse_unary_Missing:
  mov   x1, #1                                        // report an error
.expression_parse_unary_Epilogue:
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #48                           // restore frame pointer and link register
  ret                                                 // return to caller

expression_parse_number:
.expression_parse_number_Prologue:
  stp   x29, x30, [sp, #-32]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  mov   x0, #0                                        // parsed value
  mov   x9, #0                                        // digit count
  cmp   x19, x20                                      // check for the end
  b.hs  .expression_parse_number_Missing              // branch at the end
  ldrb  w10, [x19]                                    // load the character
  cmp   w10, #'0'                                     // possible hexadecimal prefix?
  b.ne  .expression_parse_number_Decimal              // branch if not
  add   x11, x19, #1                                  // next character
  cmp   x11, x20                                      // check for the end
  b.hs  .expression_parse_number_Decimal              // branch at the end
  ldrb  w12, [x11]                                    // load the next character
  cmp   w12, #'x'                                     // hexadecimal prefix?
  b.ne  .expression_parse_number_Decimal              // branch if not
  add   x19, x19, #2                                  // skip the prefix
.expression_parse_number_Hex_Loop:
  cmp   x19, x20                                      // check for the end
  b.hs  .expression_parse_number_Check                // branch at the end
  ldrb  w10, [x19]                                    // load the character
  mov   w11, #0                                       // digit value
  cmp   w10, #'0'                                     // digit?
  b.lo  .expression_parse_number_Check                // branch if not
  cmp   w10, #'9'                                     // decimal digit?
  b.hi  .expression_parse_number_Hex_Letter           // branch if a letter
  sub   w11, w10, #'0'                                // digit value
  b     .expression_parse_number_Hex_Store            // store the digit
.expression_parse_number_Hex_Letter:
  orr   w10, w10, #0x20                               // fold to lowercase
  cmp   w10, #'a'                                     // hexadecimal letter?
  b.lo  .expression_parse_number_Check                // branch if not
  cmp   w10, #'f'                                     // hexadecimal letter?
  b.hi  .expression_parse_number_Check                // branch if not
  sub   w11, w10, #'a'-10                             // digit value
.expression_parse_number_Hex_Store:
  lsl   x0, x0, #4                                    // shift the value
  add   x0, x0, x11                                   // include the digit
  add   x19, x19, #1                                  // advance the cursor
  add   x9, x9, #1                                    // count the digit
  b     .expression_parse_number_Hex_Loop             // parse the next digit
.expression_parse_number_Decimal:
.expression_parse_number_Decimal_Loop:
  cmp   x19, x20                                      // check for the end
  b.hs  .expression_parse_number_Check                // branch at the end
  ldrb  w10, [x19]                                    // load the character
  cmp   w10, #'0'                                     // digit?
  b.lo  .expression_parse_number_Check                // branch if not
  cmp   w10, #'9'                                     // digit?
  b.hi  .expression_parse_number_Check                // branch if not
  sub   w11, w10, #'0'                                // digit value
  mov   x12, #10                                      // decimal base
  mul   x0, x0, x12                                   // shift the value
  add   x0, x0, x11                                   // include the digit
  add   x19, x19, #1                                  // advance the cursor
  add   x9, x9, #1                                    // count the digit
  b     .expression_parse_number_Decimal_Loop         // parse the next digit
.expression_parse_number_Check:
  cbnz  x9, .expression_parse_number_Done             // branch if digits were read
.expression_parse_number_Missing:
  mov   x1, #1                                        // report an error
  b     .expression_parse_number_Epilogue
.expression_parse_number_Done:
  mov   x1, #0                                        // report success
.expression_parse_number_Epilogue:
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #32                           // restore frame pointer and link register
  ret                                                 // return to caller

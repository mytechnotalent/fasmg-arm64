/**
 * FILE: instruction.s
 *
 * DESCRIPTION:
 * AArch64 instruction encoder for fasmg. Encodes the instructions supported
 * by the native engine into machine words.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ FIXED_ENTRY_SIZE, 24                             // fixed instruction entry
.equ FIXED_NAME, 0                                    // mnemonic address
.equ FIXED_LENGTH, 8                                  // mnemonic length
.equ FIXED_WORD, 16                                   // encoded word

.equ SVC_BASE, 0xD4000001                             // svc encoding base
.equ INSTRUCTION_SIZE, 4                              // instruction size

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Encodes one AArch64 instruction.
 *
 * @param   x0  mnemonic address
 * @param   x1  mnemonic length
 * @param   x2  operands start
 * @param   x3  operands end
 * @param   x4  current address
 * @retval  x0  encoded word
 * @retval  x1  zero on success, one on error
 * @retval  x2  instruction size
 */
.global _Instruction_Assemble                         // export the routine
_Instruction_Assemble:
.Instruction_Assemble_Prologue:
  stp   x29, x30, [sp, #-96]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
  stp   x25, x26, [sp, #64]                           // save callee-saved registers
  stp   x27, x28, [sp, #80]                           // save callee-saved registers
  mov   x19, x0                                       // keep the mnemonic
  mov   x20, x1                                       // keep the mnemonic length
  mov   x21, x2                                       // keep the operands start
  mov   x22, x3                                       // keep the operands end
  mov   x23, x4                                       // keep the address
.Instruction_Assemble_Fixed:
  adrp  x24, fixed_instructions@PAGE                  // table page
  add   x24, x24, fixed_instructions@PAGEOFF          // table address
  mov   x9, #0                                        // table index
.Instruction_Assemble_Fixed_Loop:
  mov   x10, #FIXED_COUNT                             // table entry count
  cmp   x9, x10                                       // check the index
  b.hs  .Instruction_Assemble_Adrp                    // branch when done
  mov   x10, #FIXED_ENTRY_SIZE                        // entry size
  mul   x10, x9, x10                                  // entry offset
  add   x11, x24, x10                                 // entry address
  ldr   x1, [x11, #FIXED_LENGTH]                      // entry mnemonic length
  cmp   x20, x1                                       // compare the lengths
  b.ne  .Instruction_Assemble_Fixed_Next              // branch if they differ
  ldr   x1, [x11, #FIXED_NAME]                        // entry mnemonic
  mov   x0, x19                                       // mnemonic address
  mov   x2, x20                                       // mnemonic length
  bl    _Memory_Compare                               // compare the mnemonics
  cbnz  x0, .Instruction_Assemble_Fixed_Next          // branch if they differ
  ldr   x0, [x11, #FIXED_WORD]                        // encoded word
  mov   x1, #0                                        // report success
  mov   x2, #INSTRUCTION_SIZE                         // instruction size
  b     .Instruction_Assemble_Epilogue
.Instruction_Assemble_Fixed_Next:
  add   x9, x9, #1                                    // next table entry
  b     .Instruction_Assemble_Fixed_Loop              // check the next entry
.Instruction_Assemble_Adrp:
  cmp   x20, #4                                       // four characters?
  b.ne  .Instruction_Assemble_AddSub                  // branch if not
  ldrb  w9, [x19]                                     // load the first character
  cmp   w9, #'a'                                      // starts with a?
  b.ne  .Instruction_Assemble_AddSub                  // branch if not
  adrp  x10, mnemonic_adrp@PAGE                       // mnemonic page
  add   x10, x10, mnemonic_adrp@PAGEOFF               // mnemonic address
  mov   x0, x19                                       // mnemonic address
  mov   x1, x10                                       // expected mnemonic
  mov   x2, #4                                        // mnemonic length
  bl    _Memory_Compare                               // compare the mnemonics
  cbnz  x0, .Instruction_Assemble_AddSub              // branch if they differ
  // parse Rd
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Adrp_Rd
  add   x21, x21, #1
  b     .Instruction_Assemble_Adrp
.Instruction_Assemble_Adrp_Rd:
  cmp   w9, #'x'
  b.eq  .Instruction_Assemble_Adrp_Rd_Prefix_Ok
  cmp   w9, #'w'
  b.ne  .Instruction_Assemble_Error
.Instruction_Assemble_Adrp_Rd_Prefix_Ok:
  add   x21, x21, #1
  mov   x24, #0
.Instruction_Assemble_Adrp_Rd_Digits:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Adrp_Rd_Done
  ldrb  w9, [x21]
  cmp   w9, #'0'
  b.lo  .Instruction_Assemble_Adrp_Rd_Done
  cmp   w9, #'9'
  b.hi  .Instruction_Assemble_Adrp_Rd_Done
  sub   w9, w9, #'0'
  mov   w10, #10
  mul   w24, w24, w10
  add   w24, w24, w9
  add   x21, x21, #1
  b     .Instruction_Assemble_Adrp_Rd_Digits
.Instruction_Assemble_Adrp_Rd_Done:
  cmp   w24, #30
  b.hi  .Instruction_Assemble_Error
.Instruction_Assemble_Adrp_Comma:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Adrp_Comma_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Adrp_Comma
.Instruction_Assemble_Adrp_Comma_Char:
  cmp   w9, #','
  b.ne  .Instruction_Assemble_Error
  add   x21, x21, #1
.Instruction_Assemble_Adrp_Target:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Adrp_Expr
  add   x21, x21, #1
  b     .Instruction_Assemble_Adrp_Target
.Instruction_Assemble_Adrp_Expr:
  mov   x0, x21
  sub   x1, x22, x21
  bl    _Expression_Evaluate
  cbnz  x1, .Instruction_Assemble_Error
  // page delta
  lsr   x9, x23, #12                                  // pc page
  lsl   x9, x9, #12                                   // align pc page
  lsr   x10, x0, #12                                  // target page
  lsl   x10, x10, #12                                 // align target page
  sub   x0, x10, x9                                   // page delta
  asr   x0, x0, #12                                   // page units
  mov   x9, #0x100000                                 // 21-bit range
  neg   x10, x9
  cmp   x0, x10
  b.lt  .Instruction_Assemble_Error
  cmp   x0, x9
  b.ge  .Instruction_Assemble_Error
  and   x0, x0, #0x1FFFFF                             // imm21
  and   x10, x0, #0x3                                 // immlo
  lsr   x11, x0, #2                                   // immhi
  lsl   x10, x10, #29                                 // place immlo
  lsl   x11, x11, #5                                  // place immhi
  movz  x12, #0x9000, lsl 16                          // adrp base
  orr   x12, x12, x10                                 // include immlo
  orr   x12, x12, x11                                 // include immhi
  orr   x0, x12, x24                                  // include Rd
  mov   x1, #0
  mov   x2, #INSTRUCTION_SIZE
  b     .Instruction_Assemble_Epilogue

.Instruction_Assemble_AddSub:
  cmp   x20, #3                                       // three characters?
  b.ne  .Instruction_Assemble_Cbz                     // branch if not
  ldrb  w9, [x19]                                     // load the first character
  cmp   w9, #'a'                                      // add?
  b.eq  .Instruction_Assemble_AddSub_Add
  cmp   w9, #'s'                                      // sub?
  b.ne  .Instruction_Assemble_Cbz                     // branch if not
  adrp  x10, mnemonic_sub@PAGE                        // mnemonic page
  add   x10, x10, mnemonic_sub@PAGEOFF                // mnemonic address
  movz  w25, #0xD100                                  // sub immediate base
  b     .Instruction_Assemble_AddSub_Name
.Instruction_Assemble_AddSub_Add:
  adrp  x10, mnemonic_add@PAGE                        // mnemonic page
  add   x10, x10, mnemonic_add@PAGEOFF                // mnemonic address
  movz  w25, #0x9100                                  // add immediate base
.Instruction_Assemble_AddSub_Name:
  mov   x0, x19                                       // mnemonic address
  mov   x1, x10                                       // expected mnemonic
  mov   x2, #3                                        // mnemonic length
  bl    _Memory_Compare                               // compare the mnemonics
  cbnz  x0, .Instruction_Assemble_Cbz                 // branch if they differ
.Instruction_Assemble_AddSub_Rd:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Error                   // branch if empty
  ldrb  w9, [x21]                                     // load the character
  cmp   w9, #' '                                      // leading space?
  b.ne  .Instruction_Assemble_AddSub_Rd_Prefix        // branch if not
  add   x21, x21, #1                                  // skip the space
  b     .Instruction_Assemble_AddSub_Rd               // check the next character
.Instruction_Assemble_AddSub_Rd_Prefix:
  cmp   w9, #'x'                                      // 64-bit register?
  b.eq  .Instruction_Assemble_Mov_Register_Prefix_Ok
  cmp   w9, #'w'                                      // 32-bit register?
  b.ne  .Instruction_Assemble_Error                   // branch if not
.Instruction_Assemble_Mov_Register_Prefix_Ok:
  add   x21, x21, #1                                  // skip the register prefix
  mov   x24, #0                                       // Rd number
.Instruction_Assemble_AddSub_Rd_Digits:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_AddSub_Rd_Done          // branch when done
  ldrb  w9, [x21]                                     // load a digit
  cmp   w9, #'0'                                      // digit range?
  b.lo  .Instruction_Assemble_AddSub_Rd_Done          // branch if below
  cmp   w9, #'9'                                      // digit range?
  b.hi  .Instruction_Assemble_AddSub_Rd_Done          // branch if above
  sub   w9, w9, #'0'                                  // digit value
  mov   w10, #10                                      // decimal base
  mul   w24, w24, w10                                 // shift the register number
  add   w24, w24, w9                                  // include the digit
  add   x21, x21, #1                                  // advance the cursor
  b     .Instruction_Assemble_AddSub_Rd_Digits        // parse the next digit
.Instruction_Assemble_AddSub_Rd_Done:
  cmp   w24, #30                                      // check the register number
  b.hi  .Instruction_Assemble_Error                   // branch if out of range
.Instruction_Assemble_AddSub_Comma1:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Error                   // branch if empty
  ldrb  w9, [x21]                                     // load the character
  cmp   w9, #' '                                      // leading space?
  b.ne  .Instruction_Assemble_AddSub_Comma1_Char      // branch if not
  add   x21, x21, #1                                  // skip the space
  b     .Instruction_Assemble_AddSub_Comma1           // continue
.Instruction_Assemble_AddSub_Comma1_Char:
  cmp   w9, #','                                      // comma?
  b.ne  .Instruction_Assemble_Error                   // branch if not
  add   x21, x21, #1                                  // skip the separator
.Instruction_Assemble_AddSub_Rn:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Error                   // branch if empty
  ldrb  w9, [x21]                                     // load the character
  cmp   w9, #' '                                      // leading space?
  b.ne  .Instruction_Assemble_AddSub_Rn_Prefix        // branch if not
  add   x21, x21, #1                                  // skip the space
  b     .Instruction_Assemble_AddSub_Rn               // check the next character
.Instruction_Assemble_AddSub_Rn_Prefix:
  cmp   w9, #'x'                                      // 64-bit register?
  b.eq  .Instruction_Assemble_AddSub_Rn_Prefix_Ok
  cmp   w9, #'w'                                      // 32-bit register?
  b.ne  .Instruction_Assemble_Error                   // branch if not
.Instruction_Assemble_AddSub_Rn_Prefix_Ok:
  add   x21, x21, #1                                  // skip the register prefix
  mov   x26, #0                                       // Rn number
.Instruction_Assemble_AddSub_Rn_Digits:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_AddSub_Rn_Done          // branch when done
  ldrb  w9, [x21]                                     // load a digit
  cmp   w9, #'0'                                      // digit range?
  b.lo  .Instruction_Assemble_AddSub_Rn_Done          // branch if below
  cmp   w9, #'9'                                      // digit range?
  b.hi  .Instruction_Assemble_AddSub_Rn_Done          // branch if above
  sub   w9, w9, #'0'                                  // digit value
  mov   w10, #10                                      // decimal base
  mul   w26, w26, w10                                 // shift the register number
  add   w26, w26, w9                                  // include the digit
  add   x21, x21, #1                                  // advance the cursor
  b     .Instruction_Assemble_AddSub_Rn_Digits        // parse the next digit
.Instruction_Assemble_AddSub_Rn_Done:
  cmp   w26, #30                                      // check the register number
  b.hi  .Instruction_Assemble_Error                   // branch if out of range
.Instruction_Assemble_AddSub_Comma2:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Error                   // branch if empty
  ldrb  w9, [x21]                                     // load the character
  cmp   w9, #' '                                      // leading space?
  b.ne  .Instruction_Assemble_AddSub_Comma2_Char      // branch if not
  add   x21, x21, #1                                  // skip the space
  b     .Instruction_Assemble_AddSub_Comma2           // continue
.Instruction_Assemble_AddSub_Comma2_Char:
  cmp   w9, #','                                      // comma?
  b.ne  .Instruction_Assemble_Error                   // branch if not
  add   x21, x21, #1                                  // skip the separator
.Instruction_Assemble_AddSub_Imm:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Error                   // branch if empty
  ldrb  w9, [x21]                                     // load the character
  cmp   w9, #' '                                      // leading space?
  b.ne  .Instruction_Assemble_AddSub_Hash             // branch if not
  add   x21, x21, #1                                  // skip the space
  b     .Instruction_Assemble_AddSub_Imm              // continue
.Instruction_Assemble_AddSub_Hash:
  cmp   w9, #'#'                                      // immediate marker?
  b.ne  .Instruction_Assemble_Error                   // branch if not
  add   x0, x21, #1                                   // immediate text
  sub   x1, x22, x0                                   // immediate length
  bl    _Expression_Evaluate                          // evaluate the immediate
  cbnz  x1, .Instruction_Assemble_Error               // branch on error
  cmp   x0, #0x1000                                   // 12-bit immediate
  b.hs  .Instruction_Assemble_Error                   // branch if out of range
  lsl   w25, w25, #16                                 // place opcode
  lsl   x10, x0, #10                                  // place imm12
  lsl   x11, x26, #5                                  // place Rn
  orr   x10, x10, x11                                 // include Rn
  orr   x10, x10, x24                                 // include Rd
  orr   x0, x25, x10                                  // encode the instruction
  mov   x1, #0                                        // report success
  mov   x2, #INSTRUCTION_SIZE                         // instruction size
  b     .Instruction_Assemble_Epilogue

.Instruction_Assemble_Cbz:
  ldrb  w9, [x19]                                     // load the first character
  cmp   w9, #'c'                                      // starts with c?
  b.ne  .Instruction_Assemble_Mem                     // branch if not
  cmp   x20, #3                                       // three characters?
  b.ne  .Instruction_Assemble_Cbnz                    // branch if not
  ldrb  w9, [x19, #1]                                 // second character
  cmp   w9, #'m'                                      // m?
  b.ne  .Instruction_Assemble_Cbz_Check               // branch if not cmp
  ldrb  w9, [x19, #2]                                 // third character
  cmp   w9, #'p'                                      // p?
  b.ne  .Instruction_Assemble_Cbz_Check               // branch if not cmp
  b     .Instruction_Assemble_Cmp                     // branch if cmp
.Instruction_Assemble_Cbz_Check:
  adrp  x10, mnemonic_cbz@PAGE                        // mnemonic page
  add   x10, x10, mnemonic_cbz@PAGEOFF                // mnemonic address
  mov   x0, x19                                       // mnemonic address
  mov   x1, x10                                       // expected mnemonic
  mov   x2, #3                                        // mnemonic length
  bl    _Memory_Compare                               // compare the mnemonics
  cbnz  x0, .Instruction_Assemble_Branch              // branch if they differ
  movz  w25, #0xB400                                  // cbz base
  b     .Instruction_Assemble_Cbz_Name_Ok
.Instruction_Assemble_Cbnz:
  cmp   x20, #4                                       // cbnz length?
  b.ne  .Instruction_Assemble_Branch                  // branch if not
  adrp  x10, mnemonic_cbnz@PAGE                       // mnemonic page
  add   x10, x10, mnemonic_cbnz@PAGEOFF               // mnemonic address
  mov   x0, x19                                       // mnemonic address
  mov   x1, x10                                       // expected mnemonic
  mov   x2, #4                                        // mnemonic length
  bl    _Memory_Compare                               // compare the mnemonics
  cbnz  x0, .Instruction_Assemble_Branch              // branch if they differ
  movz  w25, #0xB500                                  // cbnz base
.Instruction_Assemble_Cbz_Name_Ok:
  // parse Rt
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Error                   // branch if empty
  ldrb  w9, [x21]                                     // load the character
  cmp   w9, #' '                                      // leading space?
  b.ne  .Instruction_Assemble_Cbz_Reg                 // branch if not
  add   x21, x21, #1                                  // skip the space
  b     .Instruction_Assemble_Cbz_Name_Ok             // continue
.Instruction_Assemble_Cbz_Reg:
  cmp   w9, #'x'                                      // 64-bit register?
  b.eq  .Instruction_Assemble_Cbz_Prefix_Ok
  cmp   w9, #'w'                                      // 32-bit register?
  b.ne  .Instruction_Assemble_Error                   // branch if not
.Instruction_Assemble_Cbz_Prefix_Ok:
  add   x21, x21, #1                                  // skip the register prefix
  mov   x24, #0                                       // Rt number
.Instruction_Assemble_Cbz_Digits:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Cbz_Done                // branch when done
  ldrb  w9, [x21]                                     // load a digit
  cmp   w9, #'0'                                      // digit range?
  b.lo  .Instruction_Assemble_Cbz_Done                // branch if below
  cmp   w9, #'9'                                      // digit range?
  b.hi  .Instruction_Assemble_Cbz_Done                // branch if above
  sub   w9, w9, #'0'                                  // digit value
  mov   w10, #10                                      // decimal base
  mul   w24, w24, w10                                 // shift the register number
  add   w24, w24, w9                                  // include the digit
  add   x21, x21, #1                                  // advance the cursor
  b     .Instruction_Assemble_Cbz_Digits              // parse the next digit
.Instruction_Assemble_Cbz_Done:
  cmp   w24, #30                                      // check the register number
  b.hi  .Instruction_Assemble_Error                   // branch if out of range
.Instruction_Assemble_Cbz_Comma:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Error                   // branch if empty
  ldrb  w9, [x21]                                     // load the character
  cmp   w9, #' '                                      // leading space?
  b.ne  .Instruction_Assemble_Cbz_Comma_Char          // branch if not
  add   x21, x21, #1                                  // skip the space
  b     .Instruction_Assemble_Cbz_Comma               // continue
.Instruction_Assemble_Cbz_Comma_Char:
  cmp   w9, #','                                      // comma?
  b.ne  .Instruction_Assemble_Error                   // branch if not
  add   x21, x21, #1                                  // skip the separator
.Instruction_Assemble_Cbz_Target:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Error                   // branch if empty
  ldrb  w9, [x21]                                     // load the character
  cmp   w9, #' '                                      // leading space?
  b.ne  .Instruction_Assemble_Cbz_Expr                // branch if not
  add   x21, x21, #1                                  // skip the space
  b     .Instruction_Assemble_Cbz_Target              // continue
.Instruction_Assemble_Cbz_Expr:
  mov   x0, x21                                       // expression start
  sub   x1, x22, x21                                  // expression length
  bl    _Expression_Evaluate                          // evaluate the target
  cbnz  x1, .Instruction_Assemble_Error               // branch on error
  sub   x0, x0, x23                                   // compute the offset
  asr   x0, x0, #2                                    // convert to words
  mov   x9, #0x40000                                  // 19-bit range
  neg   x10, x9                                       // negative range
  cmp   x0, x10                                       // check the lower bound
  b.lt  .Instruction_Assemble_Error                   // branch if out of range
  cmp   x0, x9                                        // check the upper bound
  b.ge  .Instruction_Assemble_Error                   // branch if out of range
  and   x0, x0, #0x7FFFF                              // mask imm19
  lsl   w25, w25, #16                                 // place opcode
  lsl   x10, x0, #5                                   // place imm19
  orr   x10, x10, x24                                 // include Rt
  orr   x0, x25, x10                                  // encode the instruction
  mov   x1, #0                                        // report success
  mov   x2, #INSTRUCTION_SIZE                         // instruction size
  b     .Instruction_Assemble_Epilogue

.Instruction_Assemble_Cmp:
  // check mnemonic length 3 and starts with 'c'
  // parse Rd
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Cmp_Rd
  add   x21, x21, #1
  b     .Instruction_Assemble_Cmp
.Instruction_Assemble_Cmp_Rd:
  cmp   w9, #'x'
  b.eq  .Instruction_Assemble_Cmp_Rd_Prefix_Ok
  cmp   w9, #'w'
  b.ne  .Instruction_Assemble_Error
.Instruction_Assemble_Cmp_Rd_Prefix_Ok:
  cmp   w9, #'w'
  b.ne  .Instruction_Assemble_Cmp_Rd_64
  mov   w27, #1                                       // 32-bit flag
  b     .Instruction_Assemble_Cmp_Rd_Digits
.Instruction_Assemble_Cmp_Rd_64:
  mov   w27, #0                                       // 64-bit flag
.Instruction_Assemble_Cmp_Rd_Digits:
  add   x21, x21, #1
  mov   x24, #0
.Instruction_Assemble_Cmp_Rd_Digits_Loop:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Cmp_Rd_Done
  ldrb  w9, [x21]
  cmp   w9, #'0'
  b.lo  .Instruction_Assemble_Cmp_Rd_Done
  cmp   w9, #'9'
  b.hi  .Instruction_Assemble_Cmp_Rd_Done
  sub   w9, w9, #'0'
  mov   w10, #10
  mul   w24, w24, w10
  add   w24, w24, w9
  add   x21, x21, #1
  b     .Instruction_Assemble_Cmp_Rd_Digits_Loop
.Instruction_Assemble_Cmp_Rd_Done:
  cmp   w24, #30
  b.hi  .Instruction_Assemble_Error
.Instruction_Assemble_Cmp_Comma:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Cmp_Comma_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Cmp_Comma
.Instruction_Assemble_Cmp_Comma_Char:
  cmp   w9, #','
  b.ne  .Instruction_Assemble_Error
  add   x21, x21, #1
.Instruction_Assemble_Cmp_Second:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Cmp_Second_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Cmp_Second
.Instruction_Assemble_Cmp_Second_Char:
  cmp   w9, #'#'
  b.eq  .Instruction_Assemble_Cmp_Imm
  // register form
  cmp   w9, #'x'
  b.eq  .Instruction_Assemble_Cmp_Reg_Prefix_Ok
  cmp   w9, #'w'
  b.ne  .Instruction_Assemble_Error
.Instruction_Assemble_Cmp_Reg_Prefix_Ok:
  add   x21, x21, #1
  mov   x26, #0
.Instruction_Assemble_Cmp_Reg_Digits:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Cmp_Reg_Done
  ldrb  w9, [x21]
  cmp   w9, #'0'
  b.lo  .Instruction_Assemble_Cmp_Reg_Done
  cmp   w9, #'9'
  b.hi  .Instruction_Assemble_Cmp_Reg_Done
  sub   w9, w9, #'0'
  mov   w10, #10
  mul   w26, w26, w10
  add   w26, w26, w9
  add   x21, x21, #1
  b     .Instruction_Assemble_Cmp_Reg_Digits
.Instruction_Assemble_Cmp_Reg_Done:
  cmp   w26, #30
  b.hi  .Instruction_Assemble_Error
  // encode subs xzr, xn, xm
  cbnz  w27, .Instruction_Assemble_Cmp_Reg_32
  movz  w0, #0xEB00, lsl 16
  movk  w0, #0x001F
  lsl   w9, w26, #16
  orr   w0, w0, w9
  lsl   w9, w24, #5
  orr   w0, w0, w9
  mov   x1, #0
  mov   x2, #INSTRUCTION_SIZE
  b     .Instruction_Assemble_Epilogue
.Instruction_Assemble_Cmp_Reg_32:
  movz  w0, #0x6B00, lsl 16
  movk  w0, #0x001F
  lsl   w9, w26, #16
  orr   w0, w0, w9
  lsl   w9, w24, #5
  orr   w0, w0, w9
  mov   x1, #0
  mov   x2, #INSTRUCTION_SIZE
  b     .Instruction_Assemble_Epilogue
.Instruction_Assemble_Cmp_Imm:
  add   x0, x21, #1
  sub   x1, x22, x0
  bl    _Expression_Evaluate
  cbnz  x1, .Instruction_Assemble_Error
  cmp   x0, #0x1000
  b.hs  .Instruction_Assemble_Error
  cbnz  w27, .Instruction_Assemble_Cmp_Imm_32
  movz  w9, #0xF100, lsl 16
  movk  w9, #0x001F
  lsl   w10, w0, #10
  orr   w9, w9, w10
  lsl   w10, w24, #5
  orr   w0, w9, w10
  mov   x1, #0
  mov   x2, #INSTRUCTION_SIZE
  b     .Instruction_Assemble_Epilogue
.Instruction_Assemble_Cmp_Imm_32:
  movz  w9, #0x7100, lsl 16
  movk  w9, #0x001F
  lsl   w10, w0, #10
  orr   w9, w9, w10
  lsl   w10, w24, #5
  orr   w0, w9, w10
  mov   x1, #0
  mov   x2, #INSTRUCTION_SIZE
  b     .Instruction_Assemble_Epilogue

.Instruction_Assemble_Adr:
  // adr xN, target
  // parse Rd
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Adr_Rd
  add   x21, x21, #1
  b     .Instruction_Assemble_Adr
.Instruction_Assemble_Adr_Rd:
  cmp   w9, #'x'
  b.ne  .Instruction_Assemble_Error
  add   x21, x21, #1
  mov   x24, #0
.Instruction_Assemble_Adr_Rd_Digits:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Adr_Rd_Done
  ldrb  w9, [x21]
  cmp   w9, #'0'
  b.lo  .Instruction_Assemble_Adr_Rd_Done
  cmp   w9, #'9'
  b.hi  .Instruction_Assemble_Adr_Rd_Done
  sub   w9, w9, #'0'
  mov   w10, #10
  mul   w24, w24, w10
  add   w24, w24, w9
  add   x21, x21, #1
  b     .Instruction_Assemble_Adr_Rd_Digits
.Instruction_Assemble_Adr_Rd_Done:
  cmp   w24, #30
  b.hi  .Instruction_Assemble_Error
.Instruction_Assemble_Adr_Target:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Adr_Expr
  add   x21, x21, #1
  b     .Instruction_Assemble_Adr_Target
.Instruction_Assemble_Adr_Expr:
  mov   x0, x21
  sub   x1, x22, x21
  bl    _Expression_Evaluate
  cbnz  x1, .Instruction_Assemble_Error
  sub   x0, x0, x23
  mov   x9, #0x100000
  neg   x10, x9
  cmp   x0, x10
  b.lt  .Instruction_Assemble_Error
  cmp   x0, x9
  b.ge  .Instruction_Assemble_Error
  and   x10, x0, #0x3
  lsr   x11, x0, #2
  lsl   x10, x10, #29
  and   x11, x11, #0x7FFFF
  lsl   x11, x11, #5
  movz  w0, #0x1000, lsl 16
  orr   w0, w0, w10
  orr   w0, w0, w11
  orr   w0, w0, w24
  mov   x1, #0
  mov   x2, #INSTRUCTION_SIZE
  b     .Instruction_Assemble_Epilogue

.Instruction_Assemble_Logical:
  // handle and/orr/eor register form: op xN, xN, xN
  cmp   x20, #3                                       // three characters?
  b.ne  .Instruction_Assemble_Mem                     // branch if not
  ldrb  w9, [x19]                                     // first char
  cmp   w9, #'a'                                      // a?
  b.ne  .Instruction_Assemble_Logical_CheckO
  ldrb  w9, [x19, #1]                                 // second char
  cmp   w9, #'d'                                      // adr?
  b.eq  .Instruction_Assemble_Adr
  // and
  movz  w25, #0x8A00, lsl 16                          // and base
  b     .Instruction_Assemble_Logical_Name
.Instruction_Assemble_Logical_CheckO:
  cmp   w9, #'o'                                      // orr?
  b.eq  .Instruction_Assemble_Logical_Orr
  cmp   w9, #'e'                                      // eor?
  b.ne  .Instruction_Assemble_Mem                     // branch if not
  movz  w25, #0xCA00, lsl 16                          // eor base
  b     .Instruction_Assemble_Logical_Name
.Instruction_Assemble_Logical_And:
  movz  w25, #0x8A00, lsl 16                          // and base
  b     .Instruction_Assemble_Logical_Name
.Instruction_Assemble_Logical_Orr:
  movz  w25, #0xAA00, lsl 16                          // orr base
.Instruction_Assemble_Logical_Name:
  // parse Rd
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Logical_Rd
  add   x21, x21, #1
  b     .Instruction_Assemble_Logical_Name
.Instruction_Assemble_Logical_Rd:
  cmp   w9, #'x'
  b.eq  .Instruction_Assemble_Logical_Rd_Prefix_Ok
  cmp   w9, #'w'
  b.ne  .Instruction_Assemble_Error
.Instruction_Assemble_Logical_Rd_Prefix_Ok:
  add   x21, x21, #1
  mov   x24, #0
.Instruction_Assemble_Logical_Rd_Digits:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Logical_Rd_Done
  ldrb  w9, [x21]
  cmp   w9, #'0'
  b.lo  .Instruction_Assemble_Logical_Rd_Done
  cmp   w9, #'9'
  b.hi  .Instruction_Assemble_Logical_Rd_Done
  sub   w9, w9, #'0'
  mov   w10, #10
  mul   w24, w24, w10
  add   w24, w24, w9
  add   x21, x21, #1
  b     .Instruction_Assemble_Logical_Rd_Digits
.Instruction_Assemble_Logical_Rd_Done:
  cmp   w24, #30
  b.hi  .Instruction_Assemble_Error
.Instruction_Assemble_Logical_Comma1:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Logical_Comma1_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Logical_Comma1
.Instruction_Assemble_Logical_Comma1_Char:
  cmp   w9, #','
  b.ne  .Instruction_Assemble_Error
  add   x21, x21, #1
.Instruction_Assemble_Logical_Rn:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Logical_Rn_Prefix
  add   x21, x21, #1
  b     .Instruction_Assemble_Logical_Rn
.Instruction_Assemble_Logical_Rn_Prefix:
  cmp   w9, #'x'
  b.eq  .Instruction_Assemble_Logical_Rn_Prefix_Ok
  cmp   w9, #'w'
  b.ne  .Instruction_Assemble_Error
.Instruction_Assemble_Logical_Rn_Prefix_Ok:
  add   x21, x21, #1
  mov   x26, #0
.Instruction_Assemble_Logical_Rn_Digits:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Logical_Rn_Done
  ldrb  w9, [x21]
  cmp   w9, #'0'
  b.lo  .Instruction_Assemble_Logical_Rn_Done
  cmp   w9, #'9'
  b.hi  .Instruction_Assemble_Logical_Rn_Done
  sub   w9, w9, #'0'
  mov   w10, #10
  mul   w26, w26, w10
  add   w26, w26, w9
  add   x21, x21, #1
  b     .Instruction_Assemble_Logical_Rn_Digits
.Instruction_Assemble_Logical_Rn_Done:
  cmp   w26, #30
  b.hi  .Instruction_Assemble_Error
.Instruction_Assemble_Logical_Comma2:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Logical_Comma2_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Logical_Comma2
.Instruction_Assemble_Logical_Comma2_Char:
  cmp   w9, #','
  b.ne  .Instruction_Assemble_Error
  add   x21, x21, #1
.Instruction_Assemble_Logical_Rm:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Logical_Rm_Prefix
  add   x21, x21, #1
  b     .Instruction_Assemble_Logical_Rm
.Instruction_Assemble_Logical_Rm_Prefix:
  cmp   w9, #'x'
  b.eq  .Instruction_Assemble_Logical_Rm_Prefix_Ok
  cmp   w9, #'w'
  b.ne  .Instruction_Assemble_Error
.Instruction_Assemble_Logical_Rm_Prefix_Ok:
  add   x21, x21, #1
  mov   x9, #0
.Instruction_Assemble_Logical_Rm_Digits:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Logical_Rm_Done
  ldrb  w10, [x21]
  cmp   w10, #'0'
  b.lo  .Instruction_Assemble_Logical_Rm_Done
  cmp   w10, #'9'
  b.hi  .Instruction_Assemble_Logical_Rm_Done
  sub   w10, w10, #'0'
  mov   w11, #10
  mul   w9, w9, w11
  add   w9, w9, w10
  add   x21, x21, #1
  b     .Instruction_Assemble_Logical_Rm_Digits
.Instruction_Assemble_Logical_Rm_Done:
  cmp   w9, #30
  b.hi  .Instruction_Assemble_Error
  // encode: op Rd, Rn, Rm (register, no shift)
  mov   w10, w25
  lsl   w10, w10, #16
  orr   w10, w10, w9, lsl #16
  orr   w10, w10, w26, lsl #5
  orr   w0, w10, w24
  mov   x1, #0
  mov   x2, #INSTRUCTION_SIZE
  b     .Instruction_Assemble_Epilogue

.Instruction_Assemble_Mem:
  cmp   x20, #3                                       // three characters?
  b.ne  .Instruction_Assemble_Mem_Char                // branch if not
  ldrb  w9, [x19]                                     // load the first character
  cmp   w9, #'a'                                      // and?
  b.eq  .Instruction_Assemble_Logical                 // branch if logical
  cmp   w9, #'o'                                      // orr?
  b.eq  .Instruction_Assemble_Logical                 // branch if logical
  cmp   w9, #'e'                                      // eor?
  b.eq  .Instruction_Assemble_Logical                 // branch if logical
.Instruction_Assemble_Mem_Char:
  ldrb  w9, [x19]                                     // load the first character
  cmp   w9, #'l'                                      // ldr/ldrb?
  b.eq  .Instruction_Assemble_Mem_L
  cmp   w9, #'s'                                      // str?
  b.ne  .Instruction_Assemble_Branch                  // branch if not
  cmp   x20, #3
  b.ne  .Instruction_Assemble_Branch
  adrp  x10, mnemonic_str@PAGE
  add   x10, x10, mnemonic_str@PAGEOFF
  mov   x0, x19
  mov   x1, x10
  mov   x2, #3
  bl    _Memory_Compare
  cbnz  x0, .Instruction_Assemble_Branch
  movz  w25, #0xF900, lsl 16                          // str x base
  mov   w27, #0                                       // not byte
  b     .Instruction_Assemble_Mem_Parse
.Instruction_Assemble_Mem_L:
  cmp   x20, #3
  b.eq  .Instruction_Assemble_Mem_Ldr
  cmp   x20, #4
  b.ne  .Instruction_Assemble_Branch
  adrp  x10, mnemonic_ldrb@PAGE
  add   x10, x10, mnemonic_ldrb@PAGEOFF
  mov   x0, x19
  mov   x1, x10
  mov   x2, #4
  bl    _Memory_Compare
  cbnz  x0, .Instruction_Assemble_Branch
  movz  w25, #0x3860, lsl 16                          // ldrb reg base
  movk  w25, #0x6800                                  // ldrb reg base low
  mov   w27, #1                                       // byte
  b     .Instruction_Assemble_Mem_Parse
.Instruction_Assemble_Mem_Ldr:
  adrp  x10, mnemonic_ldr@PAGE
  add   x10, x10, mnemonic_ldr@PAGEOFF
  mov   x0, x19
  mov   x1, x10
  mov   x2, #3
  bl    _Memory_Compare
  cbnz  x0, .Instruction_Assemble_Branch
  movz  w25, #0xF940, lsl 16                          // ldr x base
  mov   w27, #0                                       // not byte
.Instruction_Assemble_Mem_Parse:
  // parse Rt
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Mem_Rt
  add   x21, x21, #1
  b     .Instruction_Assemble_Mem_Parse
.Instruction_Assemble_Mem_Rt:
  cmp   w9, #'x'
  b.eq  .Instruction_Assemble_Mem_Rt_Ok
  cmp   w9, #'w'
  b.ne  .Instruction_Assemble_Error
.Instruction_Assemble_Mem_Rt_Ok:
  add   x21, x21, #1
  mov   x24, #0
.Instruction_Assemble_Mem_Rt_Digits:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Mem_Rt_Done
  ldrb  w9, [x21]
  cmp   w9, #'0'
  b.lo  .Instruction_Assemble_Mem_Rt_Done
  cmp   w9, #'9'
  b.hi  .Instruction_Assemble_Mem_Rt_Done
  sub   w9, w9, #'0'
  mov   w10, #10
  mul   w24, w24, w10
  add   w24, w24, w9
  add   x21, x21, #1
  b     .Instruction_Assemble_Mem_Rt_Digits
.Instruction_Assemble_Mem_Rt_Done:
  cmp   w24, #30
  b.hi  .Instruction_Assemble_Error
  // comma
.Instruction_Assemble_Mem_Comma:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Mem_Comma_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Mem_Comma
.Instruction_Assemble_Mem_Comma_Char:
  cmp   w9, #','
  b.ne  .Instruction_Assemble_Error
  add   x21, x21, #1
  // bracket
.Instruction_Assemble_Mem_Bracket:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Mem_Bracket_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Mem_Bracket
.Instruction_Assemble_Mem_Bracket_Char:
  cmp   w9, #'['
  b.ne  .Instruction_Assemble_Error
  add   x21, x21, #1
  // Rn
.Instruction_Assemble_Mem_Rn:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Mem_Rn_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Mem_Rn
.Instruction_Assemble_Mem_Rn_Char:
  cmp   w9, #'x'
  b.eq  .Instruction_Assemble_Mem_Rn_Ok
  cmp   w9, #'w'
  b.ne  .Instruction_Assemble_Error
.Instruction_Assemble_Mem_Rn_Ok:
  add   x21, x21, #1
  mov   x26, #0
.Instruction_Assemble_Mem_Rn_Digits:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Mem_Rn_Done
  ldrb  w9, [x21]
  cmp   w9, #'0'
  b.lo  .Instruction_Assemble_Mem_Rn_Done
  cmp   w9, #'9'
  b.hi  .Instruction_Assemble_Mem_Rn_Done
  sub   w9, w9, #'0'
  mov   w10, #10
  mul   w26, w26, w10
  add   w26, w26, w9
  add   x21, x21, #1
  b     .Instruction_Assemble_Mem_Rn_Digits
.Instruction_Assemble_Mem_Rn_Done:
  cmp   w26, #30
  b.hi  .Instruction_Assemble_Error
  // next: , or ]
.Instruction_Assemble_Mem_Next:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Mem_Next_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Mem_Next
.Instruction_Assemble_Mem_Next_Char:
  cmp   w9, #']'
  b.eq  .Instruction_Assemble_Mem_Close
  cmp   w9, #','
  b.ne  .Instruction_Assemble_Error
  add   x21, x21, #1
  // second operand: #imm or xRm
.Instruction_Assemble_Mem_Second:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Mem_Second_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Mem_Second
.Instruction_Assemble_Mem_Second_Char:
  cmp   w9, #'#'
  b.eq  .Instruction_Assemble_Mem_Imm
  cmp   w9, #'x'
  b.eq  .Instruction_Assemble_Mem_Rm
  cmp   w9, #'w'
  b.ne  .Instruction_Assemble_Error
.Instruction_Assemble_Mem_Rm:
  add   x21, x21, #1
  mov   x28, #0
.Instruction_Assemble_Mem_Rm_Digits:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Mem_Rm_Done
  ldrb  w9, [x21]
  cmp   w9, #'0'
  b.lo  .Instruction_Assemble_Mem_Rm_Done
  cmp   w9, #'9'
  b.hi  .Instruction_Assemble_Mem_Rm_Done
  sub   w9, w9, #'0'
  mov   w10, #10
  mul   w28, w28, w10
  add   w28, w28, w9
  add   x21, x21, #1
  b     .Instruction_Assemble_Mem_Rm_Digits
.Instruction_Assemble_Mem_Rm_Done:
  cmp   w28, #30
  b.hi  .Instruction_Assemble_Error
  // expect ]
.Instruction_Assemble_Mem_Rm_Close:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Mem_Rm_Close_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Mem_Rm_Close
.Instruction_Assemble_Mem_Rm_Close_Char:
  cmp   w9, #']'
  b.ne  .Instruction_Assemble_Error
  add   x21, x21, #1
  // encode register offset: ldrb wRt,[xRn,xRm] => 0x38606800 | (Rm<<16)|(Rn<<5)|Rt
  cmp   w27, #1
  b.ne  .Instruction_Assemble_Error                   // only ldrb reg form for now
  movz  w0, #0x3860, lsl 16
  movk  w0, #0x6800
  lsl   w9, w28, #16
  orr   w0, w0, w9
  lsl   w9, w26, #5
  orr   w0, w0, w9
  orr   w0, w0, w24
  mov   x1, #0
  mov   x2, #INSTRUCTION_SIZE
  b     .Instruction_Assemble_Epilogue
.Instruction_Assemble_Mem_Imm:
  add   x0, x21, #1
  sub   x1, x22, x0
  // find closing bracket
  mov   x10, x0
.Instruction_Assemble_Mem_Imm_Find:
  cmp   x10, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x10]
  cmp   w9, #']'
  b.eq  .Instruction_Assemble_Mem_Imm_Eval
  add   x10, x10, #1
  b     .Instruction_Assemble_Mem_Imm_Find
.Instruction_Assemble_Mem_Imm_Eval:
  sub   x1, x10, x0
  bl    _Expression_Evaluate
  cbnz  x1, .Instruction_Assemble_Error
  add   x21, x10, #1                                  // past ]
  // encode unsigned immediate: for x regs scale=8, imm12 = imm/8
  cbnz  w27, .Instruction_Assemble_Error              // byte imm form not handled here
  lsr   x0, x0, #3                                    // scale by 8
  cmp   x0, #0x1000
  b.hs  .Instruction_Assemble_Error
  lsl   x10, x0, #10
  lsl   x11, x26, #5
  orr   x10, x10, x11
  orr   x10, x10, x24
  orr   x0, x25, x10
  mov   x1, #0
  mov   x2, #INSTRUCTION_SIZE
  b     .Instruction_Assemble_Epilogue
.Instruction_Assemble_Mem_Close:
  add   x21, x21, #1
  // zero offset
  cbnz  w27, .Instruction_Assemble_Error
  lsl   x11, x26, #5
  orr   x10, x11, x24
  orr   x0, x25, x10
  mov   x1, #0
  mov   x2, #INSTRUCTION_SIZE
  b     .Instruction_Assemble_Epilogue

.Instruction_Assemble_Branch_Cond:
  // check mnemonic starts with "b."
  cmp   x20, #3                                       // at least 3 chars?
  b.lt  .Instruction_Assemble_Branch                  // branch if not
  ldrb  w9, [x19]                                     // first char
  cmp   w9, #'b'                                      // b?
  b.ne  .Instruction_Assemble_Branch                  // branch if not
  ldrb  w9, [x19, #1]                                 // second char
  cmp   w9, #'.'                                      // dot?
  b.ne  .Instruction_Assemble_Branch                  // branch if not
  // determine condition code
  ldrb  w9, [x19, #2]                                 // third char
  cmp   w9, #'e'                                      // eq/ne?
  b.eq  .Instruction_Assemble_Branch_Cond_EqNe
  cmp   w9, #'n'                                      // ne?
  b.eq  .Instruction_Assemble_Branch_Cond_Ne
  cmp   w9, #'l'                                      // lt/le/ls?
  b.eq  .Instruction_Assemble_Branch_Cond_L
  cmp   w9, #'g'                                      // gt/ge?
  b.eq  .Instruction_Assemble_Branch_Cond_G
  cmp   w9, #'h'                                      // hi/hs?
  b.eq  .Instruction_Assemble_Branch_Cond_H
  cmp   w9, #'c'                                      // cs/cc?
  b.eq  .Instruction_Assemble_Branch_Cond_C
  cmp   w9, #'m'                                      // mi?
  b.eq  .Instruction_Assemble_Branch_Cond_Mi
  cmp   w9, #'p'                                      // pl?
  b.eq  .Instruction_Assemble_Branch_Cond_Pl
  cmp   w9, #'v'                                      // vs/vc?
  b.eq  .Instruction_Assemble_Branch_Cond_V
  cmp   w9, #'a'                                      // al?
  b.eq  .Instruction_Assemble_Branch_Cond_Al
  cmp   w9, #'n'                                      // nv?
  b.eq  .Instruction_Assemble_Branch_Cond_Nv
  b     .Instruction_Assemble_Branch                  // unknown
.Instruction_Assemble_Branch_Cond_EqNe:
  ldrb  w9, [x19, #3]                                 // fourth char
  cmp   w9, #'q'                                      // eq?
  b.eq  .Instruction_Assemble_Branch_Cond_Eq
  cmp   w9, #'e'                                      // ne?
  b.ne  .Instruction_Assemble_Branch                  // unknown
  mov   w24, #1                                       // ne
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_Eq:
  mov   w24, #0                                       // eq
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_Ne:
  // "ne" already handled above? n could be ne
  mov   w24, #1                                       // ne
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_L:
  ldrb  w9, [x19, #3]                                 // fourth char
  cmp   w9, #'t'                                      // lt?
  b.eq  .Instruction_Assemble_Branch_Cond_Lt
  cmp   w9, #'e'                                      // le/ls?
  b.eq  .Instruction_Assemble_Branch_Cond_LeLs
  cmp   w9, #'s'                                      // ls?
  b.eq  .Instruction_Assemble_Branch_Cond_Ls
  b     .Instruction_Assemble_Branch                  // unknown
.Instruction_Assemble_Branch_Cond_Lt:
  mov   w24, #11                                      // lt
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_LeLs:
  ldrb  w9, [x19, #4]                                 // fifth char
  cmp   w9, #'s'                                      // ls?
  b.eq  .Instruction_Assemble_Branch_Cond_Ls2
  mov   w24, #13                                      // le
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_Ls2:
  mov   w24, #9                                       // ls
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_Ls:
  mov   w24, #9                                       // ls
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_G:
  ldrb  w9, [x19, #3]                                 // fourth char
  cmp   w9, #'t'                                      // gt?
  b.eq  .Instruction_Assemble_Branch_Cond_Gt
  cmp   w9, #'e'                                      // ge?
  b.eq  .Instruction_Assemble_Branch_Cond_Ge
  b     .Instruction_Assemble_Branch                  // unknown
.Instruction_Assemble_Branch_Cond_Gt:
  mov   w24, #12                                      // gt
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_Ge:
  mov   w24, #10                                      // ge
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_H:
  ldrb  w9, [x19, #3]                                 // fourth char
  cmp   w9, #'i'                                      // hi?
  b.eq  .Instruction_Assemble_Branch_Cond_Hi
  cmp   w9, #'s'                                      // hs?
  b.eq  .Instruction_Assemble_Branch_Cond_Hs
  b     .Instruction_Assemble_Branch                  // unknown
.Instruction_Assemble_Branch_Cond_Hi:
  mov   w24, #8                                       // hi
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_Hs:
  mov   w24, #2                                       // hs/cs
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_C:
  ldrb  w9, [x19, #3]                                 // fourth char
  cmp   w9, #'s'                                      // cs?
  b.eq  .Instruction_Assemble_Branch_Cond_Cs
  cmp   w9, #'c'                                      // cc?
  b.eq  .Instruction_Assemble_Branch_Cond_Cc
  b     .Instruction_Assemble_Branch                  // unknown
.Instruction_Assemble_Branch_Cond_Cs:
  mov   w24, #2                                       // cs
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_Cc:
  mov   w24, #3                                       // cc
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_Mi:
  mov   w24, #4                                       // mi
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_Pl:
  mov   w24, #5                                       // pl
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_V:
  ldrb  w9, [x19, #3]                                 // fourth char
  cmp   w9, #'s'                                      // vs?
  b.eq  .Instruction_Assemble_Branch_Cond_Vs
  mov   w24, #7                                       // vc
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_Vs:
  mov   w24, #6                                       // vs
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_Al:
  mov   w24, #14                                      // al
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_Nv:
  mov   w24, #15                                      // nv
  b     .Instruction_Assemble_Branch_Cond_Operand
.Instruction_Assemble_Branch_Cond_Operand:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Error                   // branch if empty
.Instruction_Assemble_Branch_Cond_Skip:
  ldrb  w9, [x21]                                     // load the character
  cmp   w9, #' '                                      // leading space?
  b.ne  .Instruction_Assemble_Branch_Cond_Expr        // branch if not
  add   x21, x21, #1                                  // skip the space
  b     .Instruction_Assemble_Branch_Cond_Operand     // check the next character
.Instruction_Assemble_Branch_Cond_Expr:
  mov   x0, x21                                       // expression start
  sub   x1, x22, x21                                  // expression length
  bl    _Expression_Evaluate                          // evaluate the target
  cbnz  x1, .Instruction_Assemble_Error               // branch on error
  sub   x0, x0, x23                                   // compute the offset
  asr   x0, x0, #2                                    // convert to words
  mov   x9, #0x40000                                  // 19-bit range
  neg   x10, x9                                       // negative range
  cmp   x0, x10                                       // check the lower bound
  b.lt  .Instruction_Assemble_Error                   // branch if out of range
  cmp   x0, x9                                        // check the upper bound
  b.ge  .Instruction_Assemble_Error                   // branch if out of range
  and   x0, x0, #0x7FFFF                             // keep 19 bits
  lsl   x0, x0, #5                                    // place imm19
  orr   x0, x0, x24                                  // include cond
  movz  x9, #0x5400, lsl 16                          // b.cond base
  orr   x0, x0, x9                                    // encode
  mov   x1, #0                                        // report success
  mov   x2, #INSTRUCTION_SIZE                         // instruction size
  b     .Instruction_Assemble_Epilogue

.Instruction_Assemble_Branch:
  cmp   x20, #3                                       // at least 3 characters?
  b.lt  .Instruction_Assemble_Branch_Orig             // branch if not
  ldrb  w9, [x19]                                     // first character
  cmp   w9, #'b'                                      // b?
  b.ne  .Instruction_Assemble_Branch_Orig             // branch if not
  ldrb  w9, [x19, #1]                                 // second character
  cmp   w9, #'.'                                      // dot?
  b.eq  .Instruction_Assemble_Branch_Cond             // branch if conditional
.Instruction_Assemble_Branch_Orig:
  cmp   x20, #1                                       // "b" has one character?
  b.ne  .Instruction_Assemble_Branch_Bl               // branch if not
  ldrb  w9, [x19]                                     // load the mnemonic
  cmp   w9, #'b'                                      // b mnemonic?
  b.ne  .Instruction_Assemble_Service                 // branch if not
  mov   w24, #0x14                                    // b opcode (high byte)
  b     .Instruction_Assemble_Branch_Operand          // parse the operand
.Instruction_Assemble_Branch_Bl:
  cmp   x20, #2                                       // "bl" has two characters?
  b.ne  .Instruction_Assemble_Service                 // branch if not
  ldrb  w9, [x19]                                     // load the first character
  cmp   w9, #'b'                                      // starts with b?
  b.ne  .Instruction_Assemble_Service                 // branch if not
  ldrb  w9, [x19, #1]                                 // load the second character
  cmp   w9, #'l'                                      // ends with l?
  b.ne  .Instruction_Assemble_Service                 // branch if not
  mov   w24, #0x94                                    // bl opcode (high byte)
.Instruction_Assemble_Branch_Operand:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Error                   // branch if empty
.Instruction_Assemble_Branch_Skip:
  ldrb  w9, [x21]                                     // load the character
  cmp   w9, #' '                                      // leading space?
  b.ne  .Instruction_Assemble_Branch_Expr             // branch if not
  add   x21, x21, #1                                  // skip the space
  b     .Instruction_Assemble_Branch_Operand          // check the next character
.Instruction_Assemble_Branch_Expr:
  mov   x0, x21                                       // expression start
  sub   x1, x22, x21                                  // expression length
  bl    _Expression_Evaluate                          // evaluate the target
  cbnz  x1, .Instruction_Assemble_Error               // branch on error
  sub   x0, x0, x23                                   // compute the offset
  asr   x0, x0, #2                                    // convert to words
  mov   x9, #0x2000000                                // 26-bit range
  neg   x10, x9                                       // negative range
  cmp   x0, x10                                       // check the lower bound
  b.lt  .Instruction_Assemble_Error                   // branch if out of range
  cmp   x0, x9                                        // check the upper bound
  b.ge  .Instruction_Assemble_Error                   // branch if out of range
  lsl   w0, w0, #6                                    // mask the immediate
  lsr   w0, w0, #6                                    // keep lower 26 bits
  lsl   w9, w24, #24                                  // place the opcode
  orr   w0, w0, w9                                    // encode the instruction
  mov   x1, #0                                        // report success
  mov   x2, #INSTRUCTION_SIZE                         // instruction size
  b     .Instruction_Assemble_Epilogue

.Instruction_Assemble_Service:
  cmp   x20, #4                                       // four characters?
  b.ne  .Instruction_Assemble_Service_Three           // branch if not
  ldrb  w9, [x19]                                     // first character
  cmp   w9, #'m'                                      // m?
  b.ne  .Instruction_Assemble_Error                   // branch if not
  ldrb  w9, [x19, #1]                                 // second character
  cmp   w9, #'o'                                      // o?
  b.ne  .Instruction_Assemble_Error                   // branch if not
  ldrb  w9, [x19, #2]                                 // third character
  cmp   w9, #'v'                                      // v?
  b.ne  .Instruction_Assemble_Error                   // branch if not
  ldrb  w9, [x19, #3]                                 // fourth character
  cmp   w9, #'k'                                      // k? (movk)
  b.eq  .Instruction_Assemble_Movk
  cmp   w9, #'n'                                      // n? (movn)
  b.eq  .Instruction_Assemble_Movn
  b     .Instruction_Assemble_Error                   // unknown
.Instruction_Assemble_Service_Three:
  cmp   x20, #3                                       // "svc" has three characters
  b.ne  .Instruction_Assemble_Error                   // branch if not
  adrp  x9, mnemonic_mov@PAGE                         // mnemonic page
  add   x9, x9, mnemonic_mov@PAGEOFF                  // mnemonic address
  mov   x0, x19                                       // mnemonic address
  mov   x1, x9                                        // expected mnemonic
  mov   x2, #3                                        // mnemonic length
  bl    _Memory_Compare                               // compare the mnemonics
  cbz   x0, .Instruction_Assemble_Mov                 // branch if it matches
  adrp  x9, mnemonic_svc@PAGE                         // mnemonic page
  add   x9, x9, mnemonic_svc@PAGEOFF                  // mnemonic address
  mov   x0, x19                                       // mnemonic address
  mov   x1, x9                                        // expected mnemonic
  mov   x2, #3                                        // mnemonic length
  bl    _Memory_Compare                               // compare the mnemonics
  cbnz  x0, .Instruction_Assemble_Error               // branch if they differ
.Instruction_Assemble_Service_Operand:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Error                   // branch if empty
  ldrb  w9, [x21]                                     // load the first character
  cmp   w9, #'#'                                      // immediate marker?
  b.ne  .Instruction_Assemble_Error                   // branch if not
  add   x0, x21, #1                                   // immediate text
  sub   x1, x22, x0                                   // immediate length
  bl    _Expression_Evaluate                          // evaluate the immediate
  cbnz  x1, .Instruction_Assemble_Error               // branch on error
  cmp   x0, #0x10000                                  // check the immediate range
  b.hs  .Instruction_Assemble_Error                   // branch if out of range
  lsl   x0, x0, #5                                    // place the immediate
  movz  x9, #(SVC_BASE & 0xFFFF)                      // svc base, low half
  movk  x9, #((SVC_BASE >> 16) & 0xFFFF), lsl 16      // svc base, high half
  orr   x0, x0, x9                                    // encode the instruction
  mov   x1, #0                                        // report success
  mov   x2, #INSTRUCTION_SIZE                         // instruction size
  b     .Instruction_Assemble_Epilogue
  .Instruction_Assemble_Movk:
  // movk xN, #imm (, lsl #shift) - handle lsl #0/#16/#32/#48
  // parse Rd
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Movk_Rd
  add   x21, x21, #1
  b     .Instruction_Assemble_Movk
.Instruction_Assemble_Movk_Rd:
  cmp   w9, #'x'
  b.ne  .Instruction_Assemble_Error
  add   x21, x21, #1
  mov   x24, #0
.Instruction_Assemble_Movk_Rd_Digits:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Movk_Rd_Done
  ldrb  w9, [x21]
  cmp   w9, #'0'
  b.lo  .Instruction_Assemble_Movk_Rd_Done
  cmp   w9, #'9'
  b.hi  .Instruction_Assemble_Movk_Rd_Done
  sub   w9, w9, #'0'
  mov   w10, #10
  mul   w24, w24, w10
  add   w24, w24, w9
  add   x21, x21, #1
  b     .Instruction_Assemble_Movk_Rd_Digits
.Instruction_Assemble_Movk_Rd_Done:
  cmp   w24, #30
  b.hi  .Instruction_Assemble_Error
.Instruction_Assemble_Movk_Comma1:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Movk_Comma1_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Movk_Comma1
.Instruction_Assemble_Movk_Comma1_Char:
  cmp   w9, #','
  b.ne  .Instruction_Assemble_Error
  add   x21, x21, #1
.Instruction_Assemble_Movk_Hash:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Movk_Hash_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Movk_Hash
.Instruction_Assemble_Movk_Hash_Char:
  cmp   w9, #'#'
  b.ne  .Instruction_Assemble_Error
  add   x0, x21, #1
  sub   x1, x22, x0
  // trim trailing " , lsl ..." - find comma or end
  mov   x9, x0
  mov   x10, x0
  add   x11, x0, x1
.Instruction_Assemble_Movk_Imm_Scan:
  cmp   x10, x11
  b.hs  .Instruction_Assemble_Movk_Imm_Eval
  ldrb  w12, [x10]
  cmp   w12, #','
  b.eq  .Instruction_Assemble_Movk_Imm_Found
  add   x10, x10, #1
  b     .Instruction_Assemble_Movk_Imm_Scan
.Instruction_Assemble_Movk_Imm_Found:
  mov   x11, x10
.Instruction_Assemble_Movk_Imm_Eval:
  sub   x1, x11, x0
  bl    _Expression_Evaluate
  cbnz  x1, .Instruction_Assemble_Error
  mov   x26, x0                                       // immediate
  // shift: default 0
  mov   x27, #0                                       // hw
  // check if there's ", lsl #shift"
  cmp   x10, x22
  b.hs  .Instruction_Assemble_Movk_Encode
  // skip comma and spaces
  add   x21, x10, #1
.Instruction_Assemble_Movk_Lsl_Skip:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Movk_Encode
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Movk_Lsl_Check
  add   x21, x21, #1
  b     .Instruction_Assemble_Movk_Lsl_Skip
.Instruction_Assemble_Movk_Lsl_Check:
  // expect 'l','s','l'
  ldrb  w9, [x21]
  cmp   w9, #'l'
  b.ne  .Instruction_Assemble_Movk_Encode
  ldrb  w9, [x21, #1]
  cmp   w9, #'s'
  b.ne  .Instruction_Assemble_Movk_Encode
  ldrb  w9, [x21, #2]
  cmp   w9, #'l'
  b.ne  .Instruction_Assemble_Movk_Encode
  add   x21, x21, #3
  // skip spaces
.Instruction_Assemble_Movk_Lsl_Hash:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Movk_Encode
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Movk_Lsl_Hash_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Movk_Lsl_Hash
.Instruction_Assemble_Movk_Lsl_Hash_Char:
  cmp   w9, #'#'
  b.ne  .Instruction_Assemble_Movk_Encode
  add   x0, x21, #1
  sub   x1, x22, x0
  bl    _Expression_Evaluate
  cbnz  x1, .Instruction_Assemble_Error
  lsr   x27, x0, #4
  // hw = shift/16
.Instruction_Assemble_Movk_Encode:
  movz  w0, #0xF280, lsl 16                          // movk base
  mov   w9, w27                                       // hw
  and   w9, w9, #3
  lsl   w9, w9, #21
  orr   w0, w0, w9
  mov   w9, w26                                       // imm16
  and   w9, w9, #0xFFFF
  lsl   w9, w9, #5
  orr   w0, w0, w9
  orr   w0, w0, w24                                   // Rd
  mov   x1, #0
  mov   x2, #INSTRUCTION_SIZE
  b     .Instruction_Assemble_Epilogue

  .Instruction_Assemble_Movn:
  // movn xN, #imm (, lsl #shift) - similar to movk but base 0x92800000
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Movn_Rd
  add   x21, x21, #1
  b     .Instruction_Assemble_Movn
.Instruction_Assemble_Movn_Rd:
  cmp   w9, #'x'
  b.ne  .Instruction_Assemble_Error
  add   x21, x21, #1
  mov   x24, #0
.Instruction_Assemble_Movn_Rd_Digits:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Movn_Rd_Done
  ldrb  w9, [x21]
  cmp   w9, #'0'
  b.lo  .Instruction_Assemble_Movn_Rd_Done
  cmp   w9, #'9'
  b.hi  .Instruction_Assemble_Movn_Rd_Done
  sub   w9, w9, #'0'
  mov   w10, #10
  mul   w24, w24, w10
  add   w24, w24, w9
  add   x21, x21, #1
  b     .Instruction_Assemble_Movn_Rd_Digits
.Instruction_Assemble_Movn_Rd_Done:
  cmp   w24, #30
  b.hi  .Instruction_Assemble_Error
.Instruction_Assemble_Movn_Comma1:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Movn_Comma1_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Movn_Comma1
.Instruction_Assemble_Movn_Comma1_Char:
  cmp   w9, #','
  b.ne  .Instruction_Assemble_Error
  add   x21, x21, #1
.Instruction_Assemble_Movn_Hash:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Error
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Movn_Hash_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Movn_Hash
.Instruction_Assemble_Movn_Hash_Char:
  cmp   w9, #'#'
  b.ne  .Instruction_Assemble_Error
  add   x0, x21, #1
  sub   x1, x22, x0
  mov   x9, x0
  mov   x10, x0
  add   x11, x0, x1
.Instruction_Assemble_Movn_Imm_Scan:
  cmp   x10, x11
  b.hs  .Instruction_Assemble_Movn_Imm_Eval
  ldrb  w12, [x10]
  cmp   w12, #','
  b.eq  .Instruction_Assemble_Movn_Imm_Found
  add   x10, x10, #1
  b     .Instruction_Assemble_Movn_Imm_Scan
.Instruction_Assemble_Movn_Imm_Found:
  mov   x11, x10
.Instruction_Assemble_Movn_Imm_Eval:
  sub   x1, x11, x0
  bl    _Expression_Evaluate
  cbnz  x1, .Instruction_Assemble_Error
  mov   x26, x0
  mov   x27, #0
  cmp   x10, x22
  b.hs  .Instruction_Assemble_Movn_Encode
  add   x21, x10, #1
.Instruction_Assemble_Movn_Lsl_Skip:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Movn_Encode
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Movn_Lsl_Check
  add   x21, x21, #1
  b     .Instruction_Assemble_Movn_Lsl_Skip
.Instruction_Assemble_Movn_Lsl_Check:
  ldrb  w9, [x21]
  cmp   w9, #'l'
  b.ne  .Instruction_Assemble_Movn_Encode
  ldrb  w9, [x21, #1]
  cmp   w9, #'s'
  b.ne  .Instruction_Assemble_Movn_Encode
  ldrb  w9, [x21, #2]
  cmp   w9, #'l'
  b.ne  .Instruction_Assemble_Movn_Encode
  add   x21, x21, #3
.Instruction_Assemble_Movn_Lsl_Hash:
  cmp   x21, x22
  b.hs  .Instruction_Assemble_Movn_Encode
  ldrb  w9, [x21]
  cmp   w9, #' '
  b.ne  .Instruction_Assemble_Movn_Lsl_Hash_Char
  add   x21, x21, #1
  b     .Instruction_Assemble_Movn_Lsl_Hash
.Instruction_Assemble_Movn_Lsl_Hash_Char:
  cmp   w9, #'#'
  b.ne  .Instruction_Assemble_Movn_Encode
  add   x0, x21, #1
  sub   x1, x22, x0
  bl    _Expression_Evaluate
  cbnz  x1, .Instruction_Assemble_Error
  lsr   x27, x0, #4
.Instruction_Assemble_Movn_Encode:
  movz  w0, #0x9280, lsl 16                          // movn base
  mov   w9, w27
  and   w9, w9, #3
  lsl   w9, w9, #21
  orr   w0, w0, w9
  mov   w9, w26
  and   w9, w9, #0xFFFF
  lsl   w9, w9, #5
  orr   w0, w0, w9
  orr   w0, w0, w24
  mov   x1, #0
  mov   x2, #INSTRUCTION_SIZE
  b     .Instruction_Assemble_Epilogue

.Instruction_Assemble_Mov:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Error                   // branch if empty
  ldrb  w9, [x21]                                     // load the first character
  cmp   w9, #' '                                      // leading space?
  b.ne  .Instruction_Assemble_Mov_Register            // branch if not
  add   x21, x21, #1                                  // skip the space
  b     .Instruction_Assemble_Mov                     // check the next character
.Instruction_Assemble_Mov_Register:
  cmp   w9, #'x'                                      // 64-bit register?
  b.ne  .Instruction_Assemble_Error                   // branch if not
  add   x21, x21, #1                                  // skip the register prefix
  mov   x24, #0                                       // register number
.Instruction_Assemble_Mov_Digits:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Mov_Register_Done       // branch when done
  ldrb  w9, [x21]                                     // load a digit
  cmp   w9, #'0'                                      // digit range?
  b.lo  .Instruction_Assemble_Mov_Register_Done       // branch if below
  cmp   w9, #'9'                                      // digit range?
  b.hi  .Instruction_Assemble_Mov_Register_Done       // branch if above
  sub   w9, w9, #'0'                                  // digit value
  mov   w10, #10                                      // decimal base
  mul   w24, w24, w10                                 // shift the register number
  add   w24, w24, w9                                  // include the digit
  add   x21, x21, #1                                  // advance the cursor
  b     .Instruction_Assemble_Mov_Digits              // parse the next digit
.Instruction_Assemble_Mov_Register_Done:
  cmp   w24, #30                                      // check the register number
  b.hi  .Instruction_Assemble_Error                   // branch if out of range
.Instruction_Assemble_Mov_Comma:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Error                   // branch if empty
  ldrb  w9, [x21]                                     // load the character
  cmp   w9, #','                                      // separator?
  b.ne  .Instruction_Assemble_Error                   // branch if not
  add   x21, x21, #1                                  // skip the separator
.Instruction_Assemble_Mov_Immediate:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Error                   // branch if empty
  ldrb  w9, [x21]                                     // load the character
  cmp   w9, #' '                                      // leading space?
  b.ne  .Instruction_Assemble_Mov_Hash                // branch if not
  add   x21, x21, #1                                  // skip the space
  b     .Instruction_Assemble_Mov_Immediate           // check the next character
.Instruction_Assemble_Mov_Hash:
  cmp   w9, #'#'                                      // immediate marker?
  b.eq  .Instruction_Assemble_Mov_Immediate_Value     // branch if immediate
  cmp   w9, #'x'                                      // source register?
  b.eq  .Instruction_Assemble_Mov_Src_Prefix_Ok
  cmp   w9, #'w'                                      // source register?
  b.ne  .Instruction_Assemble_Error                   // branch if not
.Instruction_Assemble_Mov_Src_Prefix_Ok:
  add   x21, x21, #1                                  // skip the register prefix
  mov   x25, #0                                       // source register number
.Instruction_Assemble_Mov_Src_Digits:
  cmp   x21, x22                                      // check the operands
  b.hs  .Instruction_Assemble_Mov_Src_Done            // branch when done
  ldrb  w9, [x21]                                     // load a digit
  cmp   w9, #'0'                                      // digit range?
  b.lo  .Instruction_Assemble_Mov_Src_Done            // branch if below
  cmp   w9, #'9'                                      // digit range?
  b.hi  .Instruction_Assemble_Mov_Src_Done            // branch if above
  sub   w9, w9, #'0'                                  // digit value
  mov   w10, #10                                      // decimal base
  mul   w25, w25, w10                                 // shift the register number
  add   w25, w25, w9                                  // include the digit
  add   x21, x21, #1                                  // advance the cursor
  b     .Instruction_Assemble_Mov_Src_Digits          // parse the next digit
.Instruction_Assemble_Mov_Src_Done:
  cmp   w25, #30                                      // check the register number
  b.hi  .Instruction_Assemble_Error                   // branch if out of range
  movz  x9, #0xAA00, lsl 16                           // orr encoding base
  orr   x9, x9, #0x3E0                                // include xzr
  lsl   x10, x25, #16                                 // place the source register
  orr   x9, x9, x10                                   // include the source
  orr   x0, x9, x24                                   // include the destination
  mov   x1, #0                                        // report success
  mov   x2, #INSTRUCTION_SIZE                         // instruction size
  b     .Instruction_Assemble_Epilogue
.Instruction_Assemble_Mov_Immediate_Value:
  add   x0, x21, #1                                   // immediate text
  sub   x1, x22, x0                                   // immediate length
  bl    _Expression_Evaluate                          // evaluate the immediate
  cbnz  x1, .Instruction_Assemble_Error               // branch on error
  cmp   x0, #0x10000                                  // check the immediate range
  b.hs  .Instruction_Assemble_Error                   // branch if out of range
  movz  x9, #0xD280, lsl 16                           // movz encoding base
  lsl   x10, x0, #5                                   // place the immediate
  orr   x10, x10, x24                                 // include the register
  orr   x0, x9, x10                                   // encode the instruction
  mov   x1, #0                                        // report success
  mov   x2, #INSTRUCTION_SIZE                         // instruction size
  b     .Instruction_Assemble_Epilogue

.Instruction_Assemble_Error:
  mov   x1, #1                                        // report an error
.Instruction_Assemble_Epilogue:
  ldp   x27, x28, [sp, #80]                           // restore callee-saved registers
  ldp   x25, x26, [sp, #64]                           // restore callee-saved registers
  ldp   x23, x24, [sp, #48]                           // restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #96                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * Test data and constants.
 * The data section is used for static data.
 */
.section __DATA,__data                                // data section
.p2align 3                                            // align to 8-byte boundary

mnemonic_nop:
  .ascii "nop"                                        // nop mnemonic
mnemonic_ret:
  .ascii "ret"                                        // ret mnemonic
mnemonic_isb:
  .ascii "isb"                                        // isb mnemonic
mnemonic_dsb:
  .ascii "dsb"                                        // dsb mnemonic
mnemonic_dmb:
  .ascii "dmb"                                        // dmb mnemonic
mnemonic_yield:
  .ascii "yield"                                      // yield mnemonic
mnemonic_wfe:
  .ascii "wfe"                                        // wfe mnemonic
mnemonic_wfi:
  .ascii "wfi"                                        // wfi mnemonic
mnemonic_sev:
  .ascii "sev"                                        // sev mnemonic
mnemonic_mov:
  .ascii "mov"                                        // mov mnemonic
mnemonic_adrp:
  .ascii "adrp"                                       // adrp mnemonic
mnemonic_ldr:
  .ascii "ldr"                                        // ldr mnemonic
mnemonic_ldrb:
  .ascii "ldrb"                                       // ldrb mnemonic
mnemonic_str:
  .ascii "str"                                        // str mnemonic
mnemonic_add:
  .ascii "add"                                        // add mnemonic
mnemonic_sub:
  .ascii "sub"                                        // sub mnemonic
mnemonic_b:
  .ascii "b"                                          // b mnemonic
mnemonic_bl:
  .ascii "bl"                                         // bl mnemonic
mnemonic_cbz:
  .ascii "cbz"                                        // cbz mnemonic
mnemonic_cbnz:
  .ascii "cbnz"                                       // cbnz mnemonic
mnemonic_svc:
  .ascii "svc"                                        // svc mnemonic

.p2align 3                                            // align to 8-byte boundary
fixed_instructions:
  .quad mnemonic_isb, 3, 0xD5033FDF                   // isb encoding
  .quad mnemonic_dsb, 3, 0xD5033F9F                   // dsb encoding
  .quad mnemonic_dmb, 3, 0xD5033FBF                   // dmb encoding
  .quad mnemonic_yield, 5, 0xD503203F                 // yield encoding
  .quad mnemonic_wfe, 3, 0xD503205F                   // wfe encoding
  .quad mnemonic_wfi, 3, 0xD503207F                   // wfi encoding
  .quad mnemonic_sev, 3, 0xD503209F                   // sev encoding
  .quad mnemonic_nop, 3, 0xD503201F                   // nop encoding
  .quad mnemonic_ret, 3, 0xD65F03C0                   // ret encoding
.equ FIXED_COUNT, 9                                   // fixed instruction count

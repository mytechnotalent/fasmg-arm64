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
  stp   x29, x30, [sp, #-64]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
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
  b.hs  .Instruction_Assemble_AddSub                  // branch when done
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
  movz  w14, #0xD100                                  // sub immediate base
  b     .Instruction_Assemble_AddSub_Name
.Instruction_Assemble_AddSub_Add:
  adrp  x10, mnemonic_add@PAGE                        // mnemonic page
  add   x10, x10, mnemonic_add@PAGEOFF                // mnemonic address
  movz  w14, #0x9100                                  // add immediate base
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
  b.ne  .Instruction_Assemble_Error                   // branch if not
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
  b.ne  .Instruction_Assemble_Error                   // branch if not
  add   x21, x21, #1                                  // skip the register prefix
  mov   x13, #0                                       // Rn number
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
  mul   w13, w13, w10                                 // shift the register number
  add   w13, w13, w9                                  // include the digit
  add   x21, x21, #1                                  // advance the cursor
  b     .Instruction_Assemble_AddSub_Rn_Digits        // parse the next digit
.Instruction_Assemble_AddSub_Rn_Done:
  cmp   w13, #30                                      // check the register number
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
  lsl   w14, w14, #16                                 // place opcode
  lsl   x10, x0, #10                                  // place imm12
  lsl   x11, x13, #5                                  // place Rn
  orr   x10, x10, x11                                 // include Rn
  orr   x10, x10, x24                                 // include Rd
  orr   x0, x14, x10                                  // encode the instruction
  mov   x1, #0                                        // report success
  mov   x2, #INSTRUCTION_SIZE                         // instruction size
  b     .Instruction_Assemble_Epilogue

.Instruction_Assemble_Cbz:
  ldrb  w9, [x19]                                     // load the first character
  cmp   w9, #'c'                                      // starts with c?
  b.ne  .Instruction_Assemble_Branch                  // branch if not
  cmp   x20, #3                                       // cbz length?
  b.ne  .Instruction_Assemble_Cbnz                    // branch if not
  adrp  x10, mnemonic_cbz@PAGE                        // mnemonic page
  add   x10, x10, mnemonic_cbz@PAGEOFF                // mnemonic address
  mov   x0, x19                                       // mnemonic address
  mov   x1, x10                                       // expected mnemonic
  mov   x2, #3                                        // mnemonic length
  bl    _Memory_Compare                               // compare the mnemonics
  cbnz  x0, .Instruction_Assemble_Branch              // branch if they differ
  movz  w14, #0xB400                                  // cbz base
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
  movz  w14, #0xB500                                  // cbnz base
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
  b.ne  .Instruction_Assemble_Error                   // branch if not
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
  lsl   w14, w14, #16                                 // place opcode
  lsl   x10, x0, #5                                   // place imm19
  orr   x10, x10, x24                                 // include Rt
  orr   x0, x14, x10                                  // encode the instruction
  mov   x1, #0                                        // report success
  mov   x2, #INSTRUCTION_SIZE                         // instruction size
  b     .Instruction_Assemble_Epilogue

.Instruction_Assemble_Branch:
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
  b.ne  .Instruction_Assemble_Error                   // branch if not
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
  ldp   x23, x24, [sp, #48]                           // restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #64                           // restore frame pointer and link register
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

/**
 * FILE: instruction_test.s
 *
 * DESCRIPTION:
 * AArch64 instruction encoder test. Verifies fixed-form and svc encodings
 * and the rejection of unknown mnemonics.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ NOP_WORD, 0xD503201F                             // expected nop word
.equ RET_WORD, 0xD65F03C0                             // expected ret word
.equ SVC_WORD, 0xD4001001                             // expected svc word
.equ SVC_OPERANDS_LENGTH, 5                           // "#0x80" length
.equ ISB_WORD, 0xD5033FDF                             // expected isb word
.equ MOV_WORD, 0xD2824680                             // expected mov word
.equ MOV_OPERANDS_LENGTH, 11                          // "x0, #0x1234" length
.equ MOV_REG_WORD, 0xAA0103E2                         // expected mov reg word
.equ MOV_REG_OPERANDS_LENGTH, 6                       // "x2, x1" length
.equ ADD_WORD, 0x91002820                             // expected add word
.equ SUB_WORD, 0xD1001021                             // expected sub word
.equ ADD_OPERANDS_LENGTH, 11                          // "x0, x1, #10" length
.equ CBZ_WORD, 0xB4000081                             // expected cbz word
.equ CBNZ_WORD, 0xB5000082                            // expected cbnz word
.equ CBZ_OPERANDS_LENGTH, 9                           // "x1, 0x110" length
.equ ADRP_WORD, 0xB0000000                            // expected adrp word
.equ ADRP_OPERANDS_LENGTH, 10                         // "x0, 0x1000" length
.equ LDR_WORD, 0xF9400420                             // expected ldr word
.equ STR_WORD, 0xF9000420                             // expected str word
.equ LDRB_WORD, 0x38626823                            // expected ldrb word
.equ LDR_OPERANDS_LENGTH, 12                          // "x0, [x1, #8]" length
.equ LDRB_OPERANDS_LENGTH, 12                         // "w3, [x1, x2]" length
.equ SUB_OPERANDS_LENGTH, 10                          // "x1, x1, #4" length
.equ B_WORD, 0x14000004                               // expected b word
.equ BL_WORD, 0x94000004                              // expected bl word
.equ CMP_REG_WORD, 0xEB01001F                          // expected cmp reg word
.equ CMP_IMM_WORD, 0xF100141F                          // expected cmp imm word
.equ BEQ_WORD, 0x54000080                              // expected b.eq word
.equ BRANCH_OPERANDS_LENGTH, 5                        // "0x110" length
.equ CMP_REG_OPERANDS_LENGTH, 6                         // "x0, x1" length
.equ CMP_IMM_OPERANDS_LENGTH, 6                         // "x0, #5" length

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
.global _Instruction_Test_Start                       // export the entry point
_Instruction_Test_Start:
.Instruction_Test_Start_Nop:
  mov   x23, #1                                       // failure stage
  adrp  x0, name_nop@PAGE                             // mnemonic page
  add   x0, x0, name_nop@PAGEOFF                      // mnemonic address
  mov   x1, #3                                        // mnemonic length
  mov   x2, #0                                        // no operands
  mov   x3, #0                                        // no operands
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(NOP_WORD & 0xFFFF)                      // expected low half
  movk  w9, #((NOP_WORD >> 16) & 0xFFFF), lsl 16      // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
  cmp   x2, #4                                        // instruction size
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Ret:
  mov   x23, #2                                       // failure stage
  adrp  x0, name_ret@PAGE                             // mnemonic page
  add   x0, x0, name_ret@PAGEOFF                      // mnemonic address
  mov   x1, #3                                        // mnemonic length
  mov   x2, #0                                        // no operands
  mov   x3, #0                                        // no operands
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(RET_WORD & 0xFFFF)                      // expected low half
  movk  w9, #((RET_WORD >> 16) & 0xFFFF), lsl 16      // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Svc:
  mov   x23, #3                                       // failure stage
  adrp  x0, name_svc@PAGE                             // mnemonic page
  add   x0, x0, name_svc@PAGEOFF                      // mnemonic address
  mov   x1, #3                                        // mnemonic length
  adrp  x2, svc_operands@PAGE                         // operands page
  add   x2, x2, svc_operands@PAGEOFF                  // operands address
  add   x3, x2, #SVC_OPERANDS_LENGTH                  // operands end
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(SVC_WORD & 0xFFFF)                      // expected low half
  movk  w9, #((SVC_WORD >> 16) & 0xFFFF), lsl 16      // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Isb:
  mov   x23, #5                                       // failure stage
  adrp  x0, name_isb@PAGE                             // mnemonic page
  add   x0, x0, name_isb@PAGEOFF                      // mnemonic address
  mov   x1, #3                                        // mnemonic length
  mov   x2, #0                                        // no operands
  mov   x3, #0                                        // no operands
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(ISB_WORD & 0xFFFF)                      // expected low half
  movk  w9, #((ISB_WORD >> 16) & 0xFFFF), lsl 16      // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Mov:
  mov   x23, #6                                       // failure stage
  adrp  x0, name_mov@PAGE                             // mnemonic page
  add   x0, x0, name_mov@PAGEOFF                      // mnemonic address
  mov   x1, #3                                        // mnemonic length
  adrp  x2, mov_operands@PAGE                         // operands page
  add   x2, x2, mov_operands@PAGEOFF                  // operands address
  add   x3, x2, #MOV_OPERANDS_LENGTH                  // operands end
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(MOV_WORD & 0xFFFF)                      // expected low half
  movk  w9, #((MOV_WORD >> 16) & 0xFFFF), lsl 16      // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_B:
  mov   x23, #7                                       // failure stage
  adrp  x0, name_b@PAGE                               // mnemonic page
  add   x0, x0, name_b@PAGEOFF                        // mnemonic address
  mov   x1, #1                                        // mnemonic length
  adrp  x2, branch_operands@PAGE                      // operands page
  add   x2, x2, branch_operands@PAGEOFF               // operands address
  add   x3, x2, #BRANCH_OPERANDS_LENGTH               // operands end
  mov   x4, #0x100                                    // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(B_WORD & 0xFFFF)                        // expected low half
  movk  w9, #((B_WORD >> 16) & 0xFFFF), lsl 16        // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Bl:
  mov   x23, #8                                       // failure stage
  adrp  x0, name_bl@PAGE                              // mnemonic page
  add   x0, x0, name_bl@PAGEOFF                       // mnemonic address
  mov   x1, #2                                        // mnemonic length
  adrp  x2, branch_operands@PAGE                      // operands page
  add   x2, x2, branch_operands@PAGEOFF               // operands address
  add   x3, x2, #BRANCH_OPERANDS_LENGTH               // operands end
  mov   x4, #0x100                                    // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(BL_WORD & 0xFFFF)                       // expected low half
  movk  w9, #((BL_WORD >> 16) & 0xFFFF), lsl 16       // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Mov_Reg:
  mov   x23, #9                                       // failure stage
  adrp  x0, name_mov@PAGE                             // mnemonic page
  add   x0, x0, name_mov@PAGEOFF                      // mnemonic address
  mov   x1, #3                                        // mnemonic length
  adrp  x2, mov_reg_operands@PAGE                     // operands page
  add   x2, x2, mov_reg_operands@PAGEOFF              // operands address
  add   x3, x2, #MOV_REG_OPERANDS_LENGTH              // operands end
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(MOV_REG_WORD & 0xFFFF)                  // expected low half
  movk  w9, #((MOV_REG_WORD >> 16) & 0xFFFF), lsl 16  // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Add:
  mov   x23, #10                                      // failure stage
  adrp  x0, name_add@PAGE                             // mnemonic page
  add   x0, x0, name_add@PAGEOFF                      // mnemonic address
  mov   x1, #3                                        // mnemonic length
  adrp  x2, add_operands@PAGE                         // operands page
  add   x2, x2, add_operands@PAGEOFF                  // operands address
  add   x3, x2, #ADD_OPERANDS_LENGTH                  // operands end
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(ADD_WORD & 0xFFFF)                      // expected low half
  movk  w9, #((ADD_WORD >> 16) & 0xFFFF), lsl 16      // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Sub:
  mov   x23, #11                                      // failure stage
  adrp  x0, name_sub@PAGE                             // mnemonic page
  add   x0, x0, name_sub@PAGEOFF                      // mnemonic address
  mov   x1, #3                                        // mnemonic length
  adrp  x2, sub_operands@PAGE                         // operands page
  add   x2, x2, sub_operands@PAGEOFF                  // operands address
  add   x3, x2, #SUB_OPERANDS_LENGTH                  // operands end
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(SUB_WORD & 0xFFFF)                      // expected low half
  movk  w9, #((SUB_WORD >> 16) & 0xFFFF), lsl 16      // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Cmp_Reg:
  mov   x23, #20                                      // failure stage
  adrp  x0, name_cmp@PAGE                             // mnemonic page
  add   x0, x0, name_cmp@PAGEOFF                      // mnemonic address
  mov   x1, #3                                        // mnemonic length
  adrp  x2, cmp_reg_operands@PAGE                     // operands page
  add   x2, x2, cmp_reg_operands@PAGEOFF              // operands address
  add   x3, x2, #CMP_REG_OPERANDS_LENGTH              // operands end
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(CMP_REG_WORD & 0xFFFF)                  // expected low half
  movk  w9, #((CMP_REG_WORD >> 16) & 0xFFFF), lsl 16  // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Cmp_Imm:
  mov   x23, #21                                      // failure stage
  adrp  x0, name_cmp@PAGE                             // mnemonic page
  add   x0, x0, name_cmp@PAGEOFF                      // mnemonic address
  mov   x1, #3                                        // mnemonic length
  adrp  x2, cmp_imm_operands@PAGE                     // operands page
  add   x2, x2, cmp_imm_operands@PAGEOFF              // operands address
  add   x3, x2, #CMP_IMM_OPERANDS_LENGTH              // operands end
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(CMP_IMM_WORD & 0xFFFF)                 // expected low half
  movk  w9, #((CMP_IMM_WORD >> 16) & 0xFFFF), lsl 16 // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Beq:
  mov   x23, #22                                      // failure stage
  adrp  x0, name_beq@PAGE                             // mnemonic page
  add   x0, x0, name_beq@PAGEOFF                      // mnemonic address
  mov   x1, #4                                        // mnemonic length
  adrp  x2, branch_operands@PAGE                      // operands page
  add   x2, x2, branch_operands@PAGEOFF               // operands address
  add   x3, x2, #BRANCH_OPERANDS_LENGTH               // operands end
  mov   x4, #0x100                                    // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(BEQ_WORD & 0xFFFF)                      // expected low half
  movk  w9, #((BEQ_WORD >> 16) & 0xFFFF), lsl 16     // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Cbz:
  mov   x23, #12                                      // failure stage
  adrp  x0, name_cbz@PAGE                             // mnemonic page
  add   x0, x0, name_cbz@PAGEOFF                      // mnemonic address
  mov   x1, #3                                        // mnemonic length
  adrp  x2, cbz_operands@PAGE                         // operands page
  add   x2, x2, cbz_operands@PAGEOFF                  // operands address
  add   x3, x2, #CBZ_OPERANDS_LENGTH                  // operands end
  mov   x4, #0x100                                    // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(CBZ_WORD & 0xFFFF)                      // expected low half
  movk  w9, #((CBZ_WORD >> 16) & 0xFFFF), lsl 16      // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Cbnz:
  mov   x23, #13                                      // failure stage
  adrp  x0, name_cbnz@PAGE                            // mnemonic page
  add   x0, x0, name_cbnz@PAGEOFF                     // mnemonic address
  mov   x1, #4                                        // mnemonic length
  adrp  x2, cbnz_operands@PAGE                        // operands page
  add   x2, x2, cbnz_operands@PAGEOFF                 // operands address
  add   x3, x2, #CBZ_OPERANDS_LENGTH                  // operands end
  mov   x4, #0x100                                    // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(CBNZ_WORD & 0xFFFF)                     // expected low half
  movk  w9, #((CBNZ_WORD >> 16) & 0xFFFF), lsl 16     // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Adrp:
  mov   x23, #14                                      // failure stage
  adrp  x0, name_adrp@PAGE                            // mnemonic page
  add   x0, x0, name_adrp@PAGEOFF                     // mnemonic address
  mov   x1, #4                                        // mnemonic length
  adrp  x2, adrp_operands@PAGE                        // operands page
  add   x2, x2, adrp_operands@PAGEOFF                 // operands address
  add   x3, x2, #ADRP_OPERANDS_LENGTH                 // operands end
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(ADRP_WORD & 0xFFFF)                     // expected low half
  movk  w9, #((ADRP_WORD >> 16) & 0xFFFF), lsl 16     // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Ldr:
  mov   x23, #15                                      // failure stage
  adrp  x0, name_ldr@PAGE                             // mnemonic page
  add   x0, x0, name_ldr@PAGEOFF                      // mnemonic address
  mov   x1, #3                                        // mnemonic length
  adrp  x2, ldr_operands@PAGE                         // operands page
  add   x2, x2, ldr_operands@PAGEOFF                  // operands address
  add   x3, x2, #LDR_OPERANDS_LENGTH                  // operands end
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(LDR_WORD & 0xFFFF)                      // expected low half
  movk  w9, #((LDR_WORD >> 16) & 0xFFFF), lsl 16      // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Str:
  mov   x23, #16                                      // failure stage
  adrp  x0, name_str@PAGE                             // mnemonic page
  add   x0, x0, name_str@PAGEOFF                      // mnemonic address
  mov   x1, #3                                        // mnemonic length
  adrp  x2, str_operands@PAGE                         // operands page
  add   x2, x2, str_operands@PAGEOFF                  // operands address
  add   x3, x2, #LDR_OPERANDS_LENGTH                  // operands end
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(STR_WORD & 0xFFFF)                      // expected low half
  movk  w9, #((STR_WORD >> 16) & 0xFFFF), lsl 16      // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Ldrb:
  mov   x23, #17                                      // failure stage
  adrp  x0, name_ldrb@PAGE                            // mnemonic page
  add   x0, x0, name_ldrb@PAGEOFF                     // mnemonic address
  mov   x1, #4                                        // mnemonic length
  adrp  x2, ldrb_operands@PAGE                        // operands page
  add   x2, x2, ldrb_operands@PAGEOFF                 // operands address
  add   x3, x2, #LDRB_OPERANDS_LENGTH                 // operands end
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbnz  x1, .Instruction_Test_Start_Failed            // branch on error
  movz  w9, #(LDRB_WORD & 0xFFFF)                     // expected low half
  movk  w9, #((LDRB_WORD >> 16) & 0xFFFF), lsl 16     // expected high half
  cmp   w0, w9                                        // compare the encodings
  b.ne  .Instruction_Test_Start_Failed                // branch on mismatch
.Instruction_Test_Start_Unknown:
  mov   x23, #4                                       // failure stage
  adrp  x0, name_bogus@PAGE                           // mnemonic page
  add   x0, x0, name_bogus@PAGEOFF                    // mnemonic address
  mov   x1, #5                                        // mnemonic length
  mov   x2, #0                                        // no operands
  mov   x3, #0                                        // no operands
  mov   x4, #0                                        // address
  bl    _Instruction_Assemble                         // encode the instruction
  cbz   x1, .Instruction_Test_Start_Failed            // branch if it succeeded
.Instruction_Test_Start_Success:
  mov   x0, #0                                        // success status
  b     .Instruction_Test_Start_Exit
.Instruction_Test_Start_Failed:
  mov   x0, x23                                       // failure stage
.Instruction_Test_Start_Exit:
  bl    _Runtime_Exit                                 // exit the process

/**
 * Test data and constants.
 * The data section is used for static data.
 */
.section __DATA,__data                                // data section

name_nop:
  .ascii "nop"                                        // nop mnemonic
name_ret:
  .ascii "ret"                                        // ret mnemonic
name_svc:
  .ascii "svc"                                        // svc mnemonic
name_isb:
  .ascii "isb"                                        // isb mnemonic
name_mov:
  .ascii "mov"                                        // mov mnemonic
mov_operands:
  .ascii "x0, #0x1234"                                // mov operands
name_b:
  .ascii "b"                                          // b mnemonic
name_bl:
  .ascii "bl"                                         // bl mnemonic
name_cmp:
  .ascii "cmp"                                      // cmp mnemonic
name_beq:
  .ascii "b.eq"                                     // b.eq mnemonic
branch_operands:
  .ascii "0x110"                                      // branch target
cmp_reg_operands:
  .ascii "x0, x1"                                     // cmp reg operands
cmp_imm_operands:
  .ascii "x0, #5"                                     // cmp imm operands
mov_reg_operands:
  .ascii "x2, x1"                                     // mov register operands
add_operands:
  .ascii "x0, x1, #10"                                // add operands
sub_operands:
  .ascii "x1, x1, #4"                                 // sub operands
cbz_operands:
  .ascii "x1, 0x110"                                  // cbz operands
cbnz_operands:
  .ascii "x2, 0x110"                                  // cbnz operands
adrp_operands:
  .ascii "x0, 0x1000"                                 // adrp operands
ldr_operands:
  .ascii "x0, [x1, #8]"                               // ldr operands
str_operands:
  .ascii "x0, [x1, #8]"                               // str operands
ldrb_operands:
  .ascii "w3, [x1, x2]"                               // ldrb operands
name_add:
  .ascii "add"                                        // add mnemonic
name_sub:
  .ascii "sub"                                        // sub mnemonic
name_cbz:
  .ascii "cbz"                                        // cbz mnemonic
name_cbnz:
  .ascii "cbnz"                                       // cbnz mnemonic
name_adrp:
  .ascii "adrp"                                       // adrp mnemonic
name_ldr:
  .ascii "ldr"                                        // ldr mnemonic
name_str:
  .ascii "str"                                        // str mnemonic
name_ldrb:
  .ascii "ldrb"                                       // ldrb mnemonic
name_bogus:
  .ascii "bogus"                                      // unknown mnemonic
svc_operands:
  .ascii "#0x80"                                      // svc immediate

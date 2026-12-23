/**
 * FILE: tokenizer.s
 *
 * DESCRIPTION:
 * AArch64 source tokenizer for fasmg. Converts source text into the token
 * stream consumed by the assembler: character, string, and name tokens.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ TOKEN_NAME, 0x1A                                 // name token marker
.equ TOKEN_STRING, 0x22                               // string token marker
.equ TOKEN_BROKEN, 0x27                               // broken string marker
.equ TOKEN_HEADER, 5                                  // token header size
.equ TOKEN_HASH, 12                                   // name hash block size
.equ TOKEN_RESERVE, 18                                // minimum reserve
.equ CONTROL_CLASS, 0x20                              // control character class

.equ FNV_OFFSET, 0x811C9DC5                           // FNV offset basis
.equ FNV_PRIME, 0x01000193                            // FNV prime

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Tokenizes source text.
 *
 * @details The caller-provided character table classifies each byte: 0x20
 *          for control characters, zero for ordinary characters, and any
 *          other value for name characters (the folded character value).
 *
 * @param   x0  source text
 * @param   x1  source length, including the terminating zero
 * @param   x2  character classification table
 * @retval  x0  token buffer, or zero on error
 * @retval  x1  token stream length
 * @retval  x2  token buffer size
 */
.global _Tokenize_Source                              // export the routine
_Tokenize_Source:
.Tokenize_Source_Prologue:
  stp   x29, x30, [sp, #-96]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
  stp   x25, x26, [sp, #64]                           // save callee-saved registers
  stp   x27, x28, [sp, #80]                           // save callee-saved registers
  mov   x19, x0                                       // keep the source text
  mov   x20, x1                                       // keep the source length
  mov   x25, x2                                       // keep the character table
.Tokenize_Source_Allocate:
  lsl   x0, x20, #1                                   // worst-case expansion
  add   x0, x0, #TOKEN_RESERVE                        // reserve the headers
  bl    _Memory_Allocate                              // allocate the token buffer
  cbz   x0, .Tokenize_Source_Failed                   // branch on error
  mov   x21, x0                                       // keep the buffer
  mov   x22, x1                                       // keep the buffer size
  add   x9, x21, x22                                  // end of the buffer
  sub   x9, x9, x19                                   // relative to the input
  sub   x9, x9, x20                                   // reserve the remaining input
  adrp  x10, tokenizer_end_offset@PAGE                // offset page
  add   x10, x10, tokenizer_end_offset@PAGEOFF        // offset address
  str   x9, [x10]                                     // store the end offset
  mov   x23, x19                                      // input cursor
  mov   x24, x21                                      // output cursor
  adrp  x9, tokenizer_last_token@PAGE                 // token page
  add   x9, x9, tokenizer_last_token@PAGEOFF          // token address
  mov   w10, #0x0A                                    // start of line marker
  strb  w10, [x9]                                     // initialize the last token
.Tokenize_Source_Loop:
  adrp  x9, tokenizer_end_offset@PAGE                 // offset page
  add   x9, x9, tokenizer_end_offset@PAGEOFF          // offset address
  ldr   x9, [x9]                                      // end offset
  add   x9, x9, x23                                   // relative to the cursor
  sub   x9, x9, x24                                   // remaining space
  cmp   x9, #TOKEN_RESERVE                            // check the reserve
  b.hs  .Tokenize_Source_Reserve_Ok                   // branch if enough space
.Tokenize_Source_Grow:
  sub   x1, x23, x19                                  // consumed input
  mov   x2, x20                                       // source length
  mul   x2, x2, x22                                   // proportional target
  udiv  x2, x2, x1                                    // scale by the consumed input
  add   x2, x2, #TOKEN_RESERVE                        // reserve the headers
  mov   x0, x21                                       // current buffer
  mov   x1, x2                                        // requested size
  bl    _Memory_Resize                                // resize the buffer
  cbz   x0, .Tokenize_Source_Failed                   // branch on error
  sub   x24, x24, x21                                 // rebase the output cursor
  add   x24, x24, x0                                  // apply the new buffer
  mov   x21, x0                                       // keep the new buffer
  mov   x22, x1                                       // keep the new size
  add   x9, x21, x22                                  // end of the buffer
  sub   x9, x9, x19                                   // relative to the input
  sub   x9, x9, x20                                   // reserve the remaining input
  adrp  x10, tokenizer_end_offset@PAGE                // offset page
  add   x10, x10, tokenizer_end_offset@PAGEOFF        // offset address
  str   x9, [x10]                                     // store the end offset
.Tokenize_Source_Reserve_Ok:
  ldrb  w26, [x23]                                    // load the next character
  add   x23, x23, #1                                  // advance the input
  ldrb  w27, [x25, x26]                               // classify the character
  cmp   w27, #CONTROL_CLASS                           // is it a control character?
  b.eq  .Tokenize_Source_Control                      // branch if it is
  cbnz  w27, .Tokenize_Source_Name                    // branch if it is a name character
.Tokenize_Source_Character:
  strb  w26, [x24]                                    // store the character token
  add   x24, x24, #1                                  // advance the output
  adrp  x9, tokenizer_last_token@PAGE                 // token page
  add   x9, x9, tokenizer_last_token@PAGEOFF          // token address
  strb  w26, [x9]                                     // remember the token
  b     .Tokenize_Source_Loop                         // process the next character
.Tokenize_Source_String:
  mov   w10, w26                                      // keep the quote character
  strb  w10, [x24]                                    // store the string marker
  adrp  x9, tokenizer_last_token@PAGE                 // token page
  add   x9, x9, tokenizer_last_token@PAGEOFF          // token address
  strb  w10, [x9]                                     // remember the token
  add   x24, x24, #TOKEN_HEADER                       // reserve the header
  mov   x28, #0                                       // string length
.Tokenize_Source_Copy_String:
  ldrb  w26, [x23]                                    // load a character
  cmp   w26, #0x0D                                    // carriage return?
  b.eq  .Tokenize_Source_Broken_String                // branch if it is
  cmp   w26, #0x0A                                    // line feed?
  b.eq  .Tokenize_Source_Broken_String                // branch if it is
  cmp   w26, #TOKEN_NAME                              // token marker?
  b.eq  .Tokenize_Source_Broken_String                // branch if it is
  cbz   w26, .Tokenize_Source_Broken_String           // branch at the terminator
  add   x23, x23, #1                                  // advance the input
  cmp   w26, w10                                      // closing quote?
  b.ne  .Tokenize_Source_Copy_String_Character        // branch if not
  ldrb   w11, [x23]                                   // load the next character
  cmp   w11, w26                                      // doubled quote?
  b.ne  .Tokenize_Source_Finish_String                // branch if not
  add   x23, x23, #1                                  // skip the escaped quote
.Tokenize_Source_Copy_String_Character:
  strb  w26, [x24, x28]                               // store the character
  add   x28, x28, #1                                  // count the character
  b     .Tokenize_Source_Copy_String                  // copy the next character
.Tokenize_Source_Broken_String:
  sub   x9, x24, #TOKEN_HEADER                        // header address
  mov   w11, #TOKEN_BROKEN                            // broken string marker
  strb  w11, [x9]                                     // mark the string broken
.Tokenize_Source_Finish_String:
  sub   x9, x24, #4                                   // length field address
  str   w28, [x9]                                     // store the string length
  add   x24, x24, x28                                 // advance past the string
  b     .Tokenize_Source_Loop                         // process the next character
.Tokenize_Source_Name:
  cmp   w26, #0x22                                    // double quote?
  b.eq  .Tokenize_Source_String                       // branch if it is
  cmp   w26, #0x27                                    // single quote?
  b.eq  .Tokenize_Source_String                       // branch if it is
  mov   w10, #TOKEN_NAME                              // name token marker
  strb  w10, [x24]                                    // store the marker
  adrp  x9, tokenizer_last_token@PAGE                 // token page
  add   x9, x9, tokenizer_last_token@PAGEOFF          // token address
  strb  w10, [x9]                                     // remember the token
  add   x24, x24, #TOKEN_HEADER                       // reserve the header
  mov   x28, #0                                       // name length
  movz  w2, #(FNV_OFFSET & 0xFFFF)                    // FNV offset, low half
  movk  w2, #((FNV_OFFSET >> 16) & 0xFFFF), lsl 16    // FNV offset, high half
  movz  w5, #(FNV_PRIME & 0xFFFF)                     // FNV prime, low half
  movk  w5, #((FNV_PRIME >> 16) & 0xFFFF), lsl 16     // FNV prime, high half
  mov   w3, w2                                        // second hash seed
.Tokenize_Source_Hash_Name:
  strb  w26, [x24, x28]                               // store the name character
  add   x28, x28, #1                                  // count the character
  eor   w2, w2, w26                                   // mix the character
  eor   w3, w3, w27                                   // mix the classification
  mul   w2, w2, w5                                    // multiply by the prime
  mul   w3, w3, w5                                    // multiply by the prime
  ldrb  w26, [x23]                                    // load the next character
  add   x23, x23, #1                                  // advance the input
  ldrb  w27, [x25, x26]                               // classify the character
  cmp   w27, #CONTROL_CLASS                           // is it a control character?
  b.eq  .Tokenize_Source_Finish_Name                  // branch if it is
  cbnz  w27, .Tokenize_Source_Hash_Name               // hash the next name character
.Tokenize_Source_Finish_Name:
  sub   x9, x24, #4                                   // length field address
  str   w28, [x9]                                     // store the name length
  add   x24, x24, x28                                 // advance past the name
  str   w2, [x24]                                     // store the first hash
  str   w3, [x24, #4]                                 // store the second hash
  str   wzr, [x24, #8]                                // clear the reserved word
  add   x24, x24, #TOKEN_HASH                         // advance past the hash block
  cmp   w27, #CONTROL_CLASS                           // is it a control character?
  b.ne  .Tokenize_Source_Character                    // branch if it is punctuation
.Tokenize_Source_Control:
  cmp   w26, #0x20                                    // space?
  b.eq  .Tokenize_Source_Whitespace                   // branch if it is
  cmp   w26, #9                                       // tab?
  b.eq  .Tokenize_Source_Whitespace                   // branch if it is
  adrp  x9, tokenizer_last_token@PAGE                 // token page
  add   x9, x9, tokenizer_last_token@PAGEOFF          // token address
  ldrb  w10, [x9]                                     // load the last token
  cmp   w10, #0x20                                    // was it a space?
  b.eq  .Tokenize_Source_Mark_End_Of_Line             // branch if it was
  add   x24, x24, #1                                  // reserve the line marker
.Tokenize_Source_Mark_End_Of_Line:
  sub   x9, x24, #1                                   // marker address
  mov   w10, #0x0A                                    // line marker
  strb  w10, [x9]                                     // store the line marker
  adrp  x9, tokenizer_last_token@PAGE                 // token page
  add   x9, x9, tokenizer_last_token@PAGEOFF          // token address
  strb  w10, [x9]                                     // remember the marker
  cmp   w26, #0x0D                                    // carriage return?
  b.eq  .Tokenize_Source_Cr                           // branch if it is
  cmp   w26, #0x0A                                    // line feed?
  b.eq  .Tokenize_Source_Lf                           // branch if it is
.Tokenize_Source_Finish:
  strb  wzr, [x24]                                    // terminate the token stream
  add   x24, x24, #1                                  // include the terminator
  sub   x1, x24, x21                                  // token stream length
  mov   x0, x21                                       // return the buffer
  mov   x2, x22                                       // return the buffer size
  b     .Tokenize_Source_Epilogue                     // return the result
.Tokenize_Source_Cr:
  ldrb  w10, [x23]                                    // load the next character
  cmp   w10, #0x0A                                    // line feed follows?
  b.ne  .Tokenize_Source_Loop                         // branch if not
  add   x23, x23, #1                                  // skip the pair
  b     .Tokenize_Source_Loop                         // process the next character
.Tokenize_Source_Lf:
  ldrb  w10, [x23]                                    // load the next character
  cmp   w10, #0x0D                                    // carriage return precedes?
  b.ne  .Tokenize_Source_Loop                         // branch if not
  add   x23, x23, #1                                  // skip the pair
  b     .Tokenize_Source_Loop                         // process the next character
.Tokenize_Source_Whitespace:
  adrp  x9, tokenizer_last_token@PAGE                 // token page
  add   x9, x9, tokenizer_last_token@PAGEOFF          // token address
  ldrb  w10, [x9]                                     // load the last token
  cmp   w10, #0x0A                                    // at the start of a line?
  b.eq  .Tokenize_Source_Loop                         // branch if it is
  cmp   w10, #0x20                                    // after a space?
  b.eq  .Tokenize_Source_Loop                         // branch if it is
  mov   w10, #0x20                                    // space token
  strb  w10, [x24]                                    // store the space
  add   x24, x24, #1                                  // advance the output
  strb  w10, [x9]                                     // remember the token
  b     .Tokenize_Source_Loop                         // process the next character
.Tokenize_Source_Failed:
  mov   x0, #0                                        // report an error
  mov   x1, #0                                        // report an error
  mov   x2, #0                                        // report an error
.Tokenize_Source_Epilogue:
  ldp   x27, x28, [sp, #80]                           // restore callee-saved registers
  ldp   x25, x26, [sp, #64]                           // restore callee-saved registers
  ldp   x23, x24, [sp, #48]                           // restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #96                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * Uninitialized global data.
 * The .bss section is used for uninitialized global or static variables.
 */
.section __DATA,__bss                                 // BSS section
.p2align 3                                            // align to 8-byte boundary

tokenizer_end_offset:
  .zero 8                                             // token buffer end offset
tokenizer_last_token:
  .zero 8                                             // last emitted token

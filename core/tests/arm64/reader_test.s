/**
 * FILE: reader_test.s
 *
 * DESCRIPTION:
 * AArch64 source tokenizer test. Exercises character, name, and control
 * token generation and verifies the first name token.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ TEST_TEXT_LENGTH, 11                             // text length with terminator
.equ TOKEN_NAME, 0x1A                                 // name token marker
.equ CONTROL_CLASS, 0x20                              // control character class
.equ TABLE_SIZE, 0x100                                // character table size
.equ COMMA, 0x2C                                      // comma character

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
.global _Reader_Test_Start                            // export the entry point
_Reader_Test_Start:
.Reader_Test_Start_Characters:
  adrp  x0, characters@PAGE                           // table page
  add   x0, x0, characters@PAGEOFF                    // table address
  mov   x1, #0                                        // table index
.Reader_Test_Start_Characters_Loop:
  mov   w2, #0                                        // default class
  cmp   x1, #CONTROL_CLASS                            // control range?
  b.hi  .Reader_Test_Start_Characters_Ordinary        // branch if not
  mov   w2, #CONTROL_CLASS                            // control class
  b     .Reader_Test_Start_Characters_Store           // store the class
.Reader_Test_Start_Characters_Ordinary:
  cmp   x1, #COMMA                                    // comma?
  b.eq  .Reader_Test_Start_Characters_Store           // branch if it is
  mov   w2, w1                                        // name character class
.Reader_Test_Start_Characters_Store:
  strb  w2, [x0, x1]                                  // store the class
  add   x1, x1, #1                                    // advance the index
  cmp   x1, #TABLE_SIZE                               // check the table size
  b.lo  .Reader_Test_Start_Characters_Loop            // fill the next entry
.Reader_Test_Start_Tokenize:
  adrp  x0, test_text@PAGE                            // text page
  add   x0, x0, test_text@PAGEOFF                     // text address
  mov   x1, #TEST_TEXT_LENGTH                         // text length
  adrp  x2, characters@PAGE                           // table page
  add   x2, x2, characters@PAGEOFF                    // table address
  bl    _Tokenize_Source                              // tokenize the text
  cbz   x0, .Reader_Test_Start_Failed                 // branch on error
  mov   x19, x0                                       // keep the token buffer
.Reader_Test_Start_Check:
  ldrb  w10, [x19]                                    // token type
  cmp   w10, #TOKEN_NAME                              // name token?
  b.ne  .Reader_Test_Start_Failed                     // branch on mismatch
  ldr   w10, [x19, #1]                                // name length
  cmp   w10, #3                                       // three characters?
  b.ne  .Reader_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x19, #5]                                // first character
  cmp   w10, #'m'                                     // 'm'?
  b.ne  .Reader_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x19, #6]                                // second character
  cmp   w10, #'o'                                     // 'o'?
  b.ne  .Reader_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x19, #7]                                // third character
  cmp   w10, #'v'                                     // 'v'?
  b.ne  .Reader_Test_Start_Failed                     // branch on mismatch
.Reader_Test_Start_Release:
  mov   x0, x19                                       // token buffer
  bl    _Memory_Release                               // release the buffer
.Reader_Test_Start_Success:
  mov   x0, #0                                        // success status
  b     .Reader_Test_Start_Exit                       // exit the process
.Reader_Test_Start_Failed:
  mov   x0, #1                                        // failure status
.Reader_Test_Start_Exit:
  bl    _Runtime_Exit                                 // exit the process

/**
 * Test data and constants.
 * The data section is used for static data.
 */
.section __DATA,__data                                // data section

test_text:
  .asciz "mov x0, 1\n"                                // sample source text

/**
 * Uninitialized global data.
 * The .bss section is used for uninitialized global or static variables.
 */
.section __DATA,__bss                                 // BSS section
.p2align 3                                            // align to 8-byte boundary

characters:
  .zero TABLE_SIZE                                    // character classification

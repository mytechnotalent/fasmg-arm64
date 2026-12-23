/**
 * FILE: reader_test.s
 *
 * DESCRIPTION:
 * AArch64 source reader test. Exercises tokenization and the file, memory,
 * and metadata caches.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ TEST_TEXT_LENGTH, 10                             // text length with terminator
.equ OPEN_FLAGS, 0x602                                // create, truncate, read/write
.equ OPEN_MODE, 0x1A4                                 // permissions 0644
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
.Reader_Test_Start_Initialize:
  bl    _Reader_Initialize                            // initialize the caches
.Reader_Test_Start_Create:
  adrp  x0, test_path@PAGE                            // path page
  add   x0, x0, test_path@PAGEOFF                     // path address
  mov   x1, #OPEN_FLAGS                               // open flags
  mov   x2, #OPEN_MODE                                // file mode
  bl    _Runtime_Open                                 // create the test file
  mvn   x9, xzr                                       // failure sentinel
  cmp   x0, x9                                        // check the descriptor
  b.eq  .Reader_Test_Start_Failed                     // branch on error
  mov   x19, x0                                       // keep the descriptor
  mov   x0, x19                                       // file descriptor
  adrp  x1, test_text@PAGE                            // text page
  add   x1, x1, test_text@PAGEOFF                     // text address
  mov   x2, #TEST_TEXT_LENGTH                         // text length
  bl    _Runtime_Write                                // write the text
  mvn   x9, xzr                                       // failure sentinel
  cmp   x0, x9                                        // check the result
  b.eq  .Reader_Test_Start_Failed                     // branch on error
  mov   x0, x19                                       // file descriptor
  bl    _Runtime_Close                                // close the file
.Reader_Test_Start_Read_Source:
  adrp  x0, test_path@PAGE                            // path page
  add   x0, x0, test_path@PAGEOFF                     // path address
  bl    _Reader_Read_Source                           // read and tokenize
  cbz   x0, .Reader_Test_Start_Failed                 // branch on error
  mov   x19, x0                                       // keep the token stream
.Reader_Test_Start_Check_Token:
  ldrb  w10, [x19]                                    // token type
  cmp   w10, #TOKEN_NAME                              // name token?
  b.ne  .Reader_Test_Start_Failed                     // branch on mismatch
  ldr   w10, [x19, #1]                                // name length
  cmp   w10, #3                                       // three characters?
  b.ne  .Reader_Test_Start_Failed                     // branch on mismatch
  ldrb  w10, [x19, #5]                                // first character
  cmp   w10, #'m'                                     // 'm'?
  b.ne  .Reader_Test_Start_Failed                     // branch on mismatch
.Reader_Test_Start_Read_Source_Again:
  adrp  x0, test_path@PAGE                            // path page
  add   x0, x0, test_path@PAGEOFF                     // path address
  bl    _Reader_Read_Source                           // read the cached source
  cmp   x0, x19                                       // same token stream?
  b.ne  .Reader_Test_Start_Failed                     // branch on mismatch
.Reader_Test_Start_Use_Source:
  adrp  x0, test_text@PAGE                            // text page
  add   x0, x0, test_text@PAGEOFF                     // text address
  bl    _Reader_Use_Source                            // tokenize memory source
  cbz   x0, .Reader_Test_Start_Failed                 // branch on error
  mov   x20, x0                                       // keep the token stream
  adrp  x0, test_text@PAGE                            // text page
  add   x0, x0, test_text@PAGEOFF                     // text address
  bl    _Reader_Use_Source                            // tokenize it again
  cmp   x0, x20                                       // same token stream?
  b.ne  .Reader_Test_Start_Failed                     // branch on mismatch
.Reader_Test_Start_File_Data:
  adrp  x0, test_path@PAGE                            // path page
  add   x0, x0, test_path@PAGEOFF                     // path address
  bl    _Reader_Get_File_Data                         // obtain the metadata
  cbz   x0, .Reader_Test_Start_Failed                 // branch on error
  mov   x21, x0                                       // keep the metadata
  ldr   x9, [x21]                                     // file length
  cmp   x9, #TEST_TEXT_LENGTH                         // check the length
  b.ne  .Reader_Test_Start_Failed                     // branch on mismatch
  adrp  x0, test_path@PAGE                            // path page
  add   x0, x0, test_path@PAGEOFF                     // path address
  bl    _Reader_Get_File_Data                         // obtain it again
  cmp   x0, x21                                       // same metadata?
  b.ne  .Reader_Test_Start_Failed                     // branch on mismatch
.Reader_Test_Start_Read_Data:
  adrp  x0, test_path@PAGE                            // path page
  add   x0, x0, test_path@PAGEOFF                     // path address
  mov   x1, x21                                       // metadata
  adrp  x2, read_buffer@PAGE                          // buffer page
  add   x2, x2, read_buffer@PAGEOFF                   // buffer address
  mov   x3, #0                                        // offset
  mov   x4, #TEST_TEXT_LENGTH                         // byte count
  bl    _Reader_Read_File_Data                        // read the file
  cbnz  x0, .Reader_Test_Start_Failed                 // branch on error
.Reader_Test_Start_Compare:
  mov   x22, #0                                       // comparison index
.Reader_Test_Start_Compare_Loop:
  cmp   x22, #TEST_TEXT_LENGTH                        // check the length
  b.hs  .Reader_Test_Start_Read_Chunk                 // branch when done
  adrp  x9, test_text@PAGE                            // text page
  add   x9, x9, test_text@PAGEOFF                     // text address
  ldrb  w10, [x9, x22]                                // expected byte
  adrp  x9, read_buffer@PAGE                          // buffer page
  add   x9, x9, read_buffer@PAGEOFF                   // buffer address
  ldrb  w11, [x9, x22]                                // stored byte
  cmp   w10, w11                                      // compare the bytes
  b.ne  .Reader_Test_Start_Failed                     // branch on mismatch
  add   x22, x22, #1                                  // advance the index
  b     .Reader_Test_Start_Compare_Loop               // compare the next byte
.Reader_Test_Start_Read_Chunk:
  adrp  x0, test_path@PAGE                            // path page
  add   x0, x0, test_path@PAGEOFF                     // path address
  mov   x1, x21                                       // metadata
  adrp  x2, read_buffer@PAGE                          // buffer page
  add   x2, x2, read_buffer@PAGEOFF                   // buffer address
  mov   x3, #3                                        // offset
  mov   x4, #3                                        // byte count
  bl    _Reader_Read_File_Data                        // read a middle chunk
  cbnz  x0, .Reader_Test_Start_Failed                 // branch on error
  mov   x22, #0                                       // comparison index
.Reader_Test_Start_Chunk_Loop:
  cmp   x22, #3                                       // check the length
  b.hs  .Reader_Test_Start_Success                    // branch when done
  adrp  x9, test_text@PAGE                            // text page
  add   x9, x9, test_text@PAGEOFF                     // text address
  add   x9, x9, #3                                    // chunk start
  ldrb  w10, [x9, x22]                                // expected byte
  adrp  x9, read_buffer@PAGE                          // buffer page
  add   x9, x9, read_buffer@PAGEOFF                   // buffer address
  ldrb  w11, [x9, x22]                                // stored byte
  cmp   w10, w11                                      // compare the bytes
  b.ne  .Reader_Test_Start_Failed                     // branch on mismatch
  add   x22, x22, #1                                  // advance the index
  b     .Reader_Test_Start_Chunk_Loop                 // compare the next byte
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

test_path:
  .asciz "/tmp/fasmg_arm64_reader_cache_test.txt"     // test file path
test_text:
  .asciz "mov x0 1\n"                                 // sample source text

/**
 * Uninitialized global data.
 * The .bss section is used for uninitialized global or static variables.
 */
.section __DATA,__bss                                 // BSS section
.p2align 3                                            // align to 8-byte boundary

read_buffer:
  .zero 16                                            // read-back buffer

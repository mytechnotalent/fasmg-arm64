/**
 * FILE: runtime_test.s
 *
 * DESCRIPTION:
 * AArch64 macOS runtime interface test. Exercises file I/O and memory
 * mapping through the explicit Darwin system call wrappers.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ OPEN_FLAGS, 0x602                                // create, truncate, read/write
.equ OPEN_MODE, 0x1A4                                 // permissions 0644
.equ PROT_READ_WRITE, 3                               // read and write protection
.equ MAP_PRIVATE_ANON, 0x1002                         // private anonymous mapping
.equ MAPPING_SIZE, 0x1000                             // one page
.equ TEST_DATA_LENGTH, 17                             // test data length

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Entry point.
 *
 * @details Opens a temporary file, writes and reads it back, maps memory,
 *          and exits with zero on success.
 *
 * @param   None
 * @retval  None
 */
.global _Runtime_Test_Start                           // export the entry point
_Runtime_Test_Start:
.Runtime_Test_Start_Open:
  adrp  x0, test_path@PAGE                            // path page
  add   x0, x0, test_path@PAGEOFF                     // path address
  mov   x1, #OPEN_FLAGS                               // open flags
  mov   x2, #OPEN_MODE                                // file mode
  bl    _Runtime_Open                                 // open the test file
  mvn   x9, xzr                                       // failure sentinel
  cmp   x0, x9                                        // check the descriptor
  b.eq  .Runtime_Test_Start_Failed                    // branch on error
  mov   x19, x0                                       // keep the descriptor
.Runtime_Test_Start_Write:
  mov   x0, x19                                       // file descriptor
  adrp  x1, test_data@PAGE                            // data page
  add   x1, x1, test_data@PAGEOFF                     // data address
  mov   x2, #TEST_DATA_LENGTH                         // byte count
  bl    _Runtime_Write                                // write the test data
  mvn   x9, xzr                                       // failure sentinel
  cmp   x0, x9                                        // check the result
  b.eq  .Runtime_Test_Start_Failed                    // branch on error
.Runtime_Test_Start_Seek:
  mov   x0, x19                                       // file descriptor
  mov   x1, #0                                        // offset
  mov   x2, #0                                        // whence: start of file
  bl    _Runtime_Lseek                                // rewind the file
  mvn   x9, xzr                                       // failure sentinel
  cmp   x0, x9                                        // check the result
  b.eq  .Runtime_Test_Start_Failed                    // branch on error
.Runtime_Test_Start_Read:
  mov   x0, x19                                       // file descriptor
  adrp  x1, read_buffer@PAGE                          // buffer page
  add   x1, x1, read_buffer@PAGEOFF                   // buffer address
  mov   x2, #TEST_DATA_LENGTH                         // byte count
  bl    _Runtime_Read                                 // read the test data
  cmp   x0, #TEST_DATA_LENGTH                         // check the byte count
  b.ne  .Runtime_Test_Start_Failed                    // branch on error
.Runtime_Test_Start_Compare:
  mov   x20, #0                                       // comparison index
.Runtime_Test_Start_Compare_Loop:
  cmp   x20, #TEST_DATA_LENGTH                        // check the length
  b.hs  .Runtime_Test_Start_Close                     // branch when done
  adrp  x9, test_data@PAGE                            // data page
  add   x9, x9, test_data@PAGEOFF                     // data address
  ldrb  w10, [x9, x20]                                // expected byte
  adrp  x9, read_buffer@PAGE                          // buffer page
  add   x9, x9, read_buffer@PAGEOFF                   // buffer address
  ldrb  w11, [x9, x20]                                // read byte
  cmp   w10, w11                                      // compare the bytes
  b.ne  .Runtime_Test_Start_Failed                    // branch on mismatch
  add   x20, x20, #1                                  // advance the index
  b     .Runtime_Test_Start_Compare_Loop              // compare the next byte
.Runtime_Test_Start_Close:
  mov   x0, x19                                       // file descriptor
  bl    _Runtime_Close                                // close the test file
  mvn   x9, xzr                                       // failure sentinel
  cmp   x0, x9                                        // check the result
  b.eq  .Runtime_Test_Start_Failed                    // branch on error
.Runtime_Test_Start_Mmap:
  mov   x0, #0                                        // any address
  mov   x1, #MAPPING_SIZE                             // mapping length
  mov   x2, #PROT_READ_WRITE                          // protection flags
  mov   x3, #MAP_PRIVATE_ANON                         // mapping flags
  mvn   x4, xzr                                       // no file descriptor
  mov   x5, #0                                        // no file offset
  bl    _Runtime_Mmap                                 // map the memory
  mvn   x9, xzr                                       // failure sentinel
  cmp   x0, x9                                        // check the address
  b.eq  .Runtime_Test_Start_Failed                    // branch on error
  mov   x19, x0                                       // keep the mapping
.Runtime_Test_Start_Mmap_Check:
  mov   w10, #0x0A5                                   // test byte
  strb  w10, [x19]                                    // store the byte
  ldrb  w11, [x19]                                    // load the byte
  cmp   w10, w11                                      // compare the bytes
  b.ne  .Runtime_Test_Start_Failed                    // branch on mismatch
.Runtime_Test_Start_Munmap:
  mov   x0, x19                                       // mapping address
  mov   x1, #MAPPING_SIZE                             // mapping length
  bl    _Runtime_Munmap                               // unmap the memory
  mvn   x9, xzr                                       // failure sentinel
  cmp   x0, x9                                        // check the result
  b.eq  .Runtime_Test_Start_Failed                    // branch on error
.Runtime_Test_Start_Success:
  mov   x0, #0                                        // success status
  b     .Runtime_Test_Start_Exit                      // exit the process
.Runtime_Test_Start_Failed:
  mov   x0, #1                                        // failure status
.Runtime_Test_Start_Exit:
  bl    _Runtime_Exit                                 // exit the process

/**
 * Test data and constants.
 * The read-only section is used for constants and static data.
 */
.section __TEXT,__cstring,cstring_literals            // read-only data section

test_path:
  .asciz "/tmp/fasmg_arm64_runtime_test.txt"          // temporary file path
test_data:
  .ascii "runtime interface"                          // test data

/**
 * Uninitialized global data.
 * The .bss section is used for uninitialized global or static variables.
 */
.section __DATA,__bss                                 // BSS section
.p2align 3                                            // align to 8-byte boundary

read_buffer:
  .zero 0x100                                         // read-back buffer

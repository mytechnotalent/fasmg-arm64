/**
 * FILE: memory_test.s
 *
 * DESCRIPTION:
 * AArch64 memory allocator test. Exercises allocation, filling, resizing
 * with content preservation, release, and free block reuse.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ SMALL_SIZE, 64                                   // small block size
.equ LARGE_SIZE, 128                                  // large block size
.equ GROWN_SIZE, 256                                  // grown block size
.equ REUSE_SIZE, 1000                                 // reuse block size
.equ PATTERN_ONE, 0x5A                                // first fill pattern
.equ PATTERN_TWO, 0xA5                                // second fill pattern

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
.global _Memory_Test_Start                            // export the entry point
_Memory_Test_Start:
.Memory_Test_Start_Allocate_First:
  mov   x0, #SMALL_SIZE                               // requested size
  bl    _Memory_Allocate                              // allocate the block
  cbz   x0, .Memory_Test_Start_Failed                 // branch on error
  mov   x19, x0                                       // keep the block
.Memory_Test_Start_Fill_First:
  mov   x22, #0                                       // fill index
.Memory_Test_Start_Fill_First_Loop:
  cmp   x22, #SMALL_SIZE                              // check the length
  b.hs  .Memory_Test_Start_Allocate_Second            // branch when done
  mov   w23, #PATTERN_ONE                             // fill pattern
  strb  w23, [x19, x22]                               // store the byte
  add   x22, x22, #1                                  // advance the index
  b     .Memory_Test_Start_Fill_First_Loop            // fill the next byte
.Memory_Test_Start_Allocate_Second:
  mov   x0, #LARGE_SIZE                               // requested size
  bl    _Memory_Allocate                              // allocate the block
  cbz   x0, .Memory_Test_Start_Failed                 // branch on error
  mov   x20, x0                                       // keep the block
  mov   x22, #0                                       // fill index
.Memory_Test_Start_Fill_Second_Loop:
  cmp   x22, #LARGE_SIZE                              // check the length
  b.hs  .Memory_Test_Start_Grow                       // branch when done
  mov   w23, #PATTERN_TWO                             // fill pattern
  strb  w23, [x20, x22]                               // store the byte
  add   x22, x22, #1                                  // advance the index
  b     .Memory_Test_Start_Fill_Second_Loop           // fill the next byte
.Memory_Test_Start_Grow:
  mov   x0, x19                                       // existing block
  mov   x1, #GROWN_SIZE                               // requested size
  bl    _Memory_Resize                                // grow the block
  cbz   x0, .Memory_Test_Start_Failed                 // branch on error
  mov   x19, x0                                       // keep the grown block
.Memory_Test_Start_Verify:
  mov   x22, #0                                       // verification index
.Memory_Test_Start_Verify_Loop:
  cmp   x22, #SMALL_SIZE                              // check the length
  b.hs  .Memory_Test_Start_Release                    // branch when done
  ldrb  w23, [x19, x22]                               // load the stored byte
  cmp   w23, #PATTERN_ONE                             // check the pattern
  b.ne  .Memory_Test_Start_Failed                     // branch on corruption
  add   x22, x22, #1                                  // advance the index
  b     .Memory_Test_Start_Verify_Loop                // verify the next byte
.Memory_Test_Start_Release:
  mov   x0, x20                                       // large block
  bl    _Memory_Release                               // release the block
  cbnz  x0, .Memory_Test_Start_Failed                 // branch on error
  mov   x0, x19                                       // grown block
  bl    _Memory_Release                               // release the block
  cbnz  x0, .Memory_Test_Start_Failed                 // branch on error
.Memory_Test_Start_Reuse_First:
  mov   x0, #REUSE_SIZE                               // requested size
  bl    _Memory_Allocate                              // allocate the block
  cbz   x0, .Memory_Test_Start_Failed                 // branch on error
  mov   x21, x0                                       // keep the block
  mov   x0, x21                                       // block address
  bl    _Memory_Release                               // release the block
  cbnz  x0, .Memory_Test_Start_Failed                 // branch on error
.Memory_Test_Start_Reuse_Second:
  mov   x0, #REUSE_SIZE                               // requested size
  bl    _Memory_Allocate                              // allocate the block
  cbz   x0, .Memory_Test_Start_Failed                 // branch on error
  cmp   x0, x21                                       // was the block reused?
  b.ne  .Memory_Test_Start_Failed                     // branch on mismatch
  bl    _Memory_Release                               // release the block
.Memory_Test_Start_Success:
  mov   x0, #0                                        // success status
  b     .Memory_Test_Start_Exit                       // exit the process
.Memory_Test_Start_Failed:
  mov   x0, #1                                        // failure status
.Memory_Test_Start_Exit:
  bl    _Runtime_Exit                                 // exit the process

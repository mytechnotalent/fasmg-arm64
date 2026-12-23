/**
 * FILE: memory.s
 *
 * DESCRIPTION:
 * AArch64 memory allocator for fasmg. Provides explicit block allocation,
 * release, and resizing on top of anonymous mappings.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ HEADER_SIZE, 16                                  // block header size
.equ HEADER_SIZE_FIELD, 0                             // block size field
.equ HEADER_PRECEDING, 8                              // preceding block size
.equ FREE_RIGHT, 16                                   // next free block
.equ FREE_LEFT, 24                                    // previous free block
.equ FREE_SIZE, 32                                    // minimum free block
.equ PAGE_SIZE, 0x1000                                // system page size
.equ OBTAIN_MINIMUM, 0x100000                         // minimum mapped region
.equ OBTAIN_PROT, 3                                   // read and write protection
.equ OBTAIN_FLAGS, 0x1002                             // private anonymous mapping

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Obtains a raw memory region from the kernel.
 *
 * @param   x0  requested minimum size
 * @retval  x0  region address, or zero on error
 * @retval  x1  region size, or zero on error
 */
.global _Memory_Obtain                                // export the routine
_Memory_Obtain:
.Memory_Obtain_Prologue:
  stp   x29, x30, [sp, #-32]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  mov   x19, x0                                       // keep the requested size
.Memory_Obtain_Round:
  add   x19, x19, #PAGE_SIZE-1                        // round up to a page
  mov   x9, #-PAGE_SIZE                               // page mask
  and   x19, x19, x9                                  // clear the low bits
  mov   x9, #OBTAIN_MINIMUM                           // minimum region size
  cmp   x19, x9                                       // check the size
  b.hs  .Memory_Obtain_Map                            // branch if large enough
  mov   x19, x9                                       // enforce the minimum
.Memory_Obtain_Map:
  mov   x0, #0                                        // any address
  mov   x1, x19                                       // region size
  mov   x2, #OBTAIN_PROT                              // protection flags
  mov   x3, #OBTAIN_FLAGS                             // mapping flags
  mvn   x4, xzr                                       // no file descriptor
  mov   x5, #0                                        // no file offset
  bl    _Runtime_Mmap                                 // map the region
  mvn   x9, xzr                                       // failure sentinel
  cmp   x0, x9                                        // check the address
  b.eq  .Memory_Obtain_Failed                         // branch on error
  mov   x1, x19                                       // return the region size
  b     .Memory_Obtain_Epilogue                       // return the region
.Memory_Obtain_Failed:
  mov   x0, #0                                        // report an error
  mov   x1, #0                                        // report an error
.Memory_Obtain_Epilogue:
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #32                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Allocates a memory block.
 *
 * @param   x0  requested size
 * @retval  x0  allocated block, or zero on error
 * @retval  x1  allocated size, or zero on error
 */
.global _Memory_Allocate                              // export the routine
_Memory_Allocate:
.Memory_Allocate_Prologue:
  stp   x29, x30, [sp, #-64]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
  mov   x19, x0                                       // keep the requested size
.Memory_Allocate_Round:
  add   x19, x19, #15                                 // round up to 16 bytes
  lsr   x19, x19, #4                                  // drop the low bits
  lsl   x19, x19, #4                                  // restore the alignment
  add   x19, x19, #HEADER_SIZE                        // include the header
  cmp   x19, #FREE_SIZE                               // check the minimum block
  b.hs  .Memory_Allocate_Size_Ok                      // branch if large enough
  mov   x19, #FREE_SIZE                               // enforce the minimum
.Memory_Allocate_Size_Ok:
  adrp  x9, memory_free_list@PAGE                     // free list page
  add   x9, x9, memory_free_list@PAGEOFF              // free list address
  ldr   x20, [x9]                                     // load the first free block
  cbz   x20, .Memory_Allocate_New_Region              // branch if the list is empty
  mov   x21, x20                                      // search cursor
.Memory_Allocate_Find_Fit:
  ldr   x22, [x21, #HEADER_SIZE_FIELD]                // load the block size
  cmp   x19, x22                                      // check whether it fits
  b.ls  .Memory_Allocate_Use_Block                    // branch if it fits
  ldr   x21, [x21, #FREE_LEFT]                        // next free block
  cmp   x21, x20                                      // full cycle?
  b.ne  .Memory_Allocate_Find_Fit                     // branch if not
.Memory_Allocate_New_Region:
  mov   x0, x19                                       // requested size
  bl    _Memory_Obtain                                // obtain a region
  cbz   x1, .Memory_Allocate_Failed                   // branch on error
  mov   x20, x0                                       // keep the region
  mov   x22, x1                                       // keep the region size
.Memory_Allocate_Limiter:
  sub   x21, x22, #HEADER_SIZE                        // usable region size
  add   x9, x20, x21                                  // limiter address
  str   x21, [x9, #HEADER_PRECEDING]                  // preceding size
  mov   x10, #HEADER_SIZE                             // limiter header size
  add   x10, x10, #1                                  // mark it in use
  str   x10, [x9, #HEADER_SIZE_FIELD]                 // limiter size
.Memory_Allocate_Init_Block:
  str   x21, [x20, #HEADER_SIZE_FIELD]                // free block size
  str   xzr, [x20, #HEADER_PRECEDING]                 // no preceding block
  adrp  x9, memory_free_list@PAGE                     // free list page
  add   x9, x9, memory_free_list@PAGEOFF              // free list address
  ldr   x10, [x9]                                     // load the first free block
  cbz   x10, .Memory_Allocate_First_Block             // branch if the list is empty
  ldr   x11, [x10, #FREE_LEFT]                        // load the last free block
  str   x10, [x20, #FREE_RIGHT]                       // link the next block
  str   x11, [x20, #FREE_LEFT]                        // link the previous block
  str   x20, [x11, #FREE_RIGHT]                       // link back from the last
  str   x20, [x10, #FREE_LEFT]                        // link back from the first
  b     .Memory_Allocate_Inserted                     // insert the block
.Memory_Allocate_First_Block:
  str   x20, [x20, #FREE_RIGHT]                       // single free block
  str   x20, [x20, #FREE_LEFT]                        // single free block
.Memory_Allocate_Inserted:
  str   x20, [x9]                                     // make it the first free block
  mov   x21, x20                                      // use the new block
.Memory_Allocate_Use_Block:
  ldr   x22, [x21, #HEADER_SIZE_FIELD]                // load the block size
  sub   x23, x22, x19                                 // size left after the request
  cmp   x23, #FREE_SIZE                               // room for a free block?
  b.lo  .Memory_Allocate_Use_Whole                    // branch if not
.Memory_Allocate_Split:
  str   x19, [x21, #HEADER_SIZE_FIELD]                // set the allocated size
  add   x24, x21, x19                                 // remainder block
  str   x19, [x24, #HEADER_PRECEDING]                 // link the remainder header
  str   x23, [x24, #HEADER_SIZE_FIELD]                // set the remainder size
  add   x9, x24, x23                                  // following block address
  str   x23, [x9, #HEADER_PRECEDING]                  // set the preceding size
  ldr   x9, [x21, #FREE_RIGHT]                        // load the next free block
  cmp   x9, x21                                       // is it the only free block?
  b.eq  .Memory_Allocate_Split_Singleton              // branch if it is
  ldr   x10, [x21, #FREE_LEFT]                        // load the previous free block
  str   x9, [x10, #FREE_RIGHT]                        // unlink the block
  str   x10, [x9, #FREE_LEFT]                         // unlink the block
  str   x9, [x24, #FREE_RIGHT]                        // link the remainder
  str   x10, [x24, #FREE_LEFT]                        // link the remainder
  str   x24, [x9, #FREE_LEFT]                         // link back from the next
  str   x24, [x10, #FREE_RIGHT]                       // link back from the previous
  b     .Memory_Allocate_Split_Head                   // update the list head
.Memory_Allocate_Split_Singleton:
  str   x24, [x24, #FREE_RIGHT]                       // single free block
  str   x24, [x24, #FREE_LEFT]                        // single free block
.Memory_Allocate_Split_Head:
  adrp  x9, memory_free_list@PAGE                     // free list page
  add   x9, x9, memory_free_list@PAGEOFF              // free list address
  ldr   x10, [x9]                                     // load the first free block
  cmp   x10, x21                                      // was the split block first?
  b.ne  .Memory_Allocate_Mark_Used                    // branch if not
  str   x24, [x9]                                     // update the first free block
  b     .Memory_Allocate_Mark_Used                    // mark the block used
.Memory_Allocate_Use_Whole:
  ldr   x9, [x21, #FREE_RIGHT]                        // load the next free block
  cmp   x9, x21                                       // is it the only free block?
  b.eq  .Memory_Allocate_Whole_Singleton              // branch if it is
  ldr   x10, [x21, #FREE_LEFT]                        // load the previous free block
  str   x9, [x10, #FREE_RIGHT]                        // unlink the block
  str   x10, [x9, #FREE_LEFT]                         // unlink the block
  adrp  x11, memory_free_list@PAGE                    // free list page
  add   x11, x11, memory_free_list@PAGEOFF            // free list address
  ldr   x12, [x11]                                    // load the first free block
  cmp   x12, x21                                      // was the block first?
  b.ne  .Memory_Allocate_Mark_Used                    // branch if not
  str   x9, [x11]                                     // update the first free block
  b     .Memory_Allocate_Mark_Used                    // mark the block used
.Memory_Allocate_Whole_Singleton:
  adrp  x11, memory_free_list@PAGE                    // free list page
  add   x11, x11, memory_free_list@PAGEOFF            // free list address
  str   xzr, [x11]                                    // clear the free list
.Memory_Allocate_Mark_Used:
  ldr   x9, [x21, #HEADER_SIZE_FIELD]                 // load the block size
  orr   x9, x9, #1                                    // mark it in use
  str   x9, [x21, #HEADER_SIZE_FIELD]                 // store the marked size
  add   x0, x21, #HEADER_SIZE                         // return the block data
  sub   x1, x9, #HEADER_SIZE                          // return the data size
  b     .Memory_Allocate_Epilogue                     // return the block
.Memory_Allocate_Failed:
  mov   x0, #0                                        // report an error
  mov   x1, #0                                        // report an error
.Memory_Allocate_Epilogue:
  ldp   x23, x24, [sp, #48]                           // restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #64                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Releases a memory block.
 *
 * @param   x0  memory block
 * @retval  x0  zero on success, one on error
 */
.global _Memory_Release                               // export the routine
_Memory_Release:
.Memory_Release_Prologue:
  stp   x29, x30, [sp, #-64]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
.Memory_Release_Validate:
  cbz   x0, .Memory_Release_Error                     // branch if the block is null
  mvn   x9, xzr                                       // invalid sentinel
  cmp   x0, x9                                        // check the sentinel
  b.eq  .Memory_Release_Error                         // branch if invalid
  sub   x19, x0, #HEADER_SIZE                         // block header
  ldr   x20, [x19, #HEADER_SIZE_FIELD]                // load the block size
  tst   x20, #1                                       // check the in-use bit
  b.eq  .Memory_Release_Error                         // branch if the block is free
  mov   x9, #1                                        // low-bit mask
  bic   x20, x20, x9                                  // clear the in-use bit
  cmp   x20, #FREE_SIZE                               // check the minimum size
  b.lo  .Memory_Release_Error                         // branch if too small
  add   x9, x19, x20                                  // following block address
  ldr   x10, [x9, #HEADER_PRECEDING]                  // load its preceding size
  cmp   x10, x20                                      // check the block size
  b.ne  .Memory_Release_Error                         // branch on a corrupt header
  str   x20, [x19, #HEADER_SIZE_FIELD]                // store the clean size
.Memory_Release_Preceding:
  mov   x23, #0                                       // not linked yet
  ldr   x21, [x19, #HEADER_PRECEDING]                 // load the preceding size
  cbz   x21, .Memory_Release_Following                // branch if there is none
  sub   x21, x19, x21                                 // preceding block header
  ldr   x22, [x21, #HEADER_SIZE_FIELD]                // load its size
  tst   x22, #1                                       // check the in-use bit
  b.ne  .Memory_Release_Following                     // branch if in use
  mov   x9, #1                                        // low-bit mask
  bic   x22, x22, x9                                  // clear the in-use bit
  add   x20, x20, x22                                 // combined size
  mov   x19, x21                                      // use the preceding header
  mov   x23, #1                                       // already linked
.Memory_Release_Following:
  add   x9, x19, x20                                  // following block address
  ldr   x10, [x9, #HEADER_SIZE_FIELD]                 // load its size
  tst   x10, #1                                       // check the in-use bit
  b.ne  .Memory_Release_Insert                        // branch if in use
  mov   x11, #1                                       // low-bit mask
  bic   x10, x10, x11                                 // clear the in-use bit
  add   x20, x20, x10                                 // combined size
  ldr   x11, [x9, #FREE_RIGHT]                        // load its next link
  ldr   x12, [x9, #FREE_LEFT]                         // load its previous link
  str   x11, [x12, #FREE_RIGHT]                       // unlink the block
  str   x12, [x11, #FREE_LEFT]                        // unlink the block
  adrp  x13, memory_free_list@PAGE                    // free list page
  add   x13, x13, memory_free_list@PAGEOFF            // free list address
  ldr   x14, [x13]                                    // load the first free block
  cmp   x14, x9                                       // was it first?
  b.ne  .Memory_Release_Insert                        // branch if not
  str   x11, [x13]                                    // update the first free block
.Memory_Release_Insert:
  str   x20, [x19, #HEADER_SIZE_FIELD]                // store the combined size
  add   x9, x19, x20                                  // following block address
  str   x20, [x9, #HEADER_PRECEDING]                  // store the preceding size
  cbnz  x23, .Memory_Release_Ok                       // branch if already linked
  adrp  x9, memory_free_list@PAGE                     // free list page
  add   x9, x9, memory_free_list@PAGEOFF              // free list address
  ldr   x10, [x9]                                     // load the first free block
  cbz   x10, .Memory_Release_First_Block              // branch if the list is empty
  ldr   x11, [x10, #FREE_LEFT]                        // load the last free block
  str   x10, [x19, #FREE_RIGHT]                       // link the next block
  str   x11, [x19, #FREE_LEFT]                        // link the previous block
  str   x19, [x11, #FREE_RIGHT]                       // link back from the last
  str   x19, [x10, #FREE_LEFT]                        // link back from the first
  str   x19, [x9]                                     // make it the first free block
  b     .Memory_Release_Ok                            // report success
.Memory_Release_First_Block:
  str   x19, [x19, #FREE_RIGHT]                       // single free block
  str   x19, [x19, #FREE_LEFT]                        // single free block
  str   x19, [x9]                                     // make it the first free block
.Memory_Release_Ok:
  mov   x0, #0                                        // report success
  b     .Memory_Release_Epilogue                      // return the status
.Memory_Release_Error:
  mov   x0, #1                                        // report an error
.Memory_Release_Epilogue:
  ldp   x23, x24, [sp, #48]                           // restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #64                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Resizes a memory block.
 *
 * @details Keeps the block when the new size fits, otherwise allocates a new
 *          block, copies the contents and releases the old one.
 *
 * @param   x0  existing block
 * @param   x1  requested minimum size
 * @retval  x0  resized block, or zero on error
 * @retval  x1  allocated size, or zero on error
 */
.global _Memory_Resize                                // export the routine
_Memory_Resize:
.Memory_Resize_Prologue:
  stp   x29, x30, [sp, #-64]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
  mov   x19, x0                                       // keep the block
  mov   x20, x1                                       // keep the requested size
.Memory_Resize_Round:
  add   x20, x20, #15                                 // round up to 16 bytes
  lsr   x20, x20, #4                                  // drop the low bits
  lsl   x20, x20, #4                                  // restore the alignment
  add   x20, x20, #HEADER_SIZE                        // include the header
  cmp   x20, #FREE_SIZE                               // check the minimum block
  b.hs  .Memory_Resize_Check                          // branch if large enough
  mov   x20, #FREE_SIZE                               // enforce the minimum
.Memory_Resize_Check:
  sub   x21, x19, #HEADER_SIZE                        // block header
  ldr   x22, [x21, #HEADER_SIZE_FIELD]                // load the block size
  mov   x9, #1                                        // low-bit mask
  bic   x23, x22, x9                                  // clear the in-use bit
  cmp   x20, x23                                      // check whether it fits
  b.hs  .Memory_Resize_Move                           // branch if it does not
  mov   x0, x19                                       // return the block
  sub   x1, x23, #HEADER_SIZE                         // return the size
  b     .Memory_Resize_Epilogue                       // return the block
.Memory_Resize_Move:
  sub   x0, x20, #HEADER_SIZE                         // requested data size
  bl    _Memory_Allocate                              // allocate a new block
  cbz   x0, .Memory_Resize_Failed                     // branch on error
  mov   x24, x0                                       // keep the new block
  mov   x20, x1                                       // keep the new size
  sub   x2, x23, #HEADER_SIZE                         // old data size
  cmp   x2, x20                                       // clamp to the new size
  b.ls  .Memory_Resize_Copy                           // branch if the old size fits
  mov   x2, x20                                       // clamp the copy length
.Memory_Resize_Copy:
  mov   x3, #0                                        // copy index
.Memory_Resize_Copy_Loop:
  cmp   x3, x2                                        // check the length
  b.hs  .Memory_Resize_Copied                         // branch when done
  ldrb  w4, [x19, x3]                                 // load an old byte
  strb  w4, [x24, x3]                                 // store the byte
  add   x3, x3, #1                                    // advance the index
  b     .Memory_Resize_Copy_Loop                      // copy the next byte
.Memory_Resize_Copied:
  mov   x0, x19                                       // old block
  bl    _Memory_Release                               // release the old block
  mov   x0, x24                                       // return the new block
  mov   x1, x20                                       // return the new size
  b     .Memory_Resize_Epilogue                       // return the result
.Memory_Resize_Failed:
  mov   x0, #0                                        // report an error
  mov   x1, #0                                        // report an error
.Memory_Resize_Epilogue:
  ldp   x23, x24, [sp, #48]                           // restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #64                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * Uninitialized global data.
 * The .bss section is used for uninitialized global or static variables.
 */
.section __DATA,__bss                                 // BSS section
.p2align 3                                            // align to 8-byte boundary

memory_free_list:
  .zero 8                                             // first free block

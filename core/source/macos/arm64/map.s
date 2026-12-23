/**
 * FILE: map.s
 *
 * DESCRIPTION:
 * AArch64 string map for fasmg. Implements a chained hash map with explicit
 * entries, used by the assembler symbol tables.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ MAP_BUCKETS, 0                                   // bucket array pointer
.equ MAP_MASK, 8                                      // bucket index mask
.equ MAP_COUNT, 16                                    // number of entries
.equ MAP_SIZE, 24                                     // map header size

.equ ENTRY_NEXT, 0                                    // next entry in the chain
.equ ENTRY_HASH, 8                                    // cached hash value
.equ ENTRY_LENGTH, 16                                 // key length
.equ ENTRY_VALUE, 24                                  // stored value
.equ ENTRY_NAME, 32                                   // persistent key string
.equ ENTRY_SIZE, 40                                   // entry size

.equ FNV_OFFSET, 0x811C9DC5                           // FNV offset basis
.equ FNV_PRIME, 0x01000193                            // FNV prime

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Computes the FNV hash of a string.
 *
 * @param   x0  string address
 * @param   x1  string length
 * @retval  x0  32-bit hash
 */
.global _Map_Hash                                     // export the routine
_Map_Hash:
.Map_Hash_Prologue:
  movz  w2, #(FNV_OFFSET & 0xFFFF)                    // hash accumulator
  movk  w2, #((FNV_OFFSET >> 16) & 0xFFFF), lsl 16    // hash accumulator
  movz  w3, #(FNV_PRIME & 0xFFFF)                     // FNV prime
  movk  w3, #((FNV_PRIME >> 16) & 0xFFFF), lsl 16     // FNV prime
  mov   x4, #0                                        // character index
.Map_Hash_Loop:
  cmp   x4, x1                                        // check the length
  b.hs  .Map_Hash_Done                                // branch when done
  ldrb  w5, [x0, x4]                                  // load a character
  eor   w2, w2, w5                                    // mix the character
  mul   w2, w2, w3                                    // multiply by the prime
  add   x4, x4, #1                                    // advance the index
  b     .Map_Hash_Loop                                // hash the next character
.Map_Hash_Done:
  mov   x0, x2                                        // return the hash
  ret                                                 // return to caller

/**
 * @brief   Creates a string map.
 *
 * @param   x0  number of hash bits
 * @retval  x0  new map, or zero on error
 */
.global _Map_Create                                   // export the routine
_Map_Create:
.Map_Create_Prologue:
  stp   x29, x30, [sp, #-48]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  mov   x19, x0                                       // keep the hash bits
.Map_Create_Header:
  mov   x0, #MAP_SIZE                                 // map header size
  bl    _Memory_Allocate                              // allocate the map
  cbz   x0, .Map_Create_Failed                        // branch on error
  mov   x20, x0                                       // keep the map
  mov   x21, #1                                       // one bucket
  lsl   x21, x21, x19                                 // number of buckets
.Map_Create_Buckets:
  lsl   x0, x21, #3                                   // bucket array size
  bl    _Memory_Allocate                              // allocate the bucket array
  cbz   x0, .Map_Create_Failed                        // branch on error
  str   x0, [x20, #MAP_BUCKETS]                       // store the bucket array
  sub   x9, x21, #1                                   // bucket mask
  str   x9, [x20, #MAP_MASK]                          // store the mask
  str   xzr, [x20, #MAP_COUNT]                        // no entries yet
.Map_Create_Clear:
  mov   x9, #0                                        // bucket index
  mov   x10, #0                                       // clear value
.Map_Create_Clear_Loop:
  cmp   x9, x21                                       // check the count
  b.hs  .Map_Create_Done                              // branch when done
  str   x10, [x0, x9, lsl #3]                         // clear the bucket
  add   x9, x9, #1                                    // advance the index
  b     .Map_Create_Clear_Loop                        // clear the next bucket
.Map_Create_Done:
  mov   x0, x20                                       // return the map
  b     .Map_Create_Epilogue                          // return the map
.Map_Create_Failed:
  mov   x0, #0                                        // report an error
.Map_Create_Epilogue:
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #48                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Looks up a string in a map.
 *
 * @param   x0  map
 * @param   x1  string address
 * @param   x2  string length
 * @retval  x0  stored value
 * @retval  x1  persistent key string
 * @retval  x2  zero when found, one when not found
 * @retval  x3  matching entry, or zero
 * @retval  x4  address of the bucket or chain slot
 */
.global _Map_Find                                     // export the routine
_Map_Find:
.Map_Find_Prologue:
  stp   x29, x30, [sp, #-64]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
  mov   x19, x0                                       // keep the map
  mov   x20, x1                                       // keep the string
  mov   x21, x2                                       // keep the length
.Map_Find_Hash:
  mov   x0, x20                                       // string address
  mov   x1, x21                                       // string length
  bl    _Map_Hash                                     // compute the hash
  ldr   x9, [x19, #MAP_MASK]                          // load the bucket mask
  and   x9, x0, x9                                    // bucket index
  ldr   x10, [x19, #MAP_BUCKETS]                      // bucket array
  add   x4, x10, x9, lsl #3                           // bucket slot address
  ldr   x22, [x4]                                     // first entry
.Map_Find_Walk:
  cbz   x22, .Map_Find_Not_Found                      // branch at the end of the chain
  ldr   x9, [x22, #ENTRY_LENGTH]                      // entry key length
  cmp   x9, x21                                       // compare the lengths
  b.ne  .Map_Find_Next                                // branch if they differ
  ldr   x23, [x22, #ENTRY_NAME]                       // persistent key string
  mov   x24, #0                                       // comparison index
.Map_Find_Compare:
  cmp   x24, x21                                      // check the length
  b.hs  .Map_Find_Found                               // branch when equal
  ldrb  w9, [x20, x24]                                // search byte
  ldrb  w10, [x23, x24]                               // stored byte
  cmp   w9, w10                                       // compare the bytes
  b.ne  .Map_Find_Next                                // branch on mismatch
  add   x24, x24, #1                                  // advance the index
  b     .Map_Find_Compare                             // compare the next byte
.Map_Find_Next:
  add   x4, x22, #ENTRY_NEXT                          // next link address
  ldr   x22, [x4]                                     // next entry
  b     .Map_Find_Walk                                // check the next entry
.Map_Find_Found:
  ldr   x0, [x22, #ENTRY_VALUE]                       // stored value
  mov   x1, x23                                       // persistent key
  mov   x2, #0                                        // report success
  mov   x3, x22                                       // matching entry
  b     .Map_Find_Epilogue                            // return the result
.Map_Find_Not_Found:
  mov   x0, #0                                        // no value
  mov   x1, #0                                        // no key
  mov   x2, #1                                        // report failure
  mov   x3, #0                                        // no entry
.Map_Find_Epilogue:
  ldp   x23, x24, [sp, #48]                           // restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #64                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Inserts or updates a string in a map.
 *
 * @param   x0  map
 * @param   x1  string address
 * @param   x2  string length
 * @param   x3  value to store
 * @retval  x1  persistent key string
 */
.global _Map_Insert                                   // export the routine
_Map_Insert:
.Map_Insert_Prologue:
  stp   x29, x30, [sp, #-64]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
  mov   x19, x0                                       // keep the map
  mov   x20, x1                                       // keep the string
  mov   x21, x2                                       // keep the length
  mov   x22, x3                                       // keep the value
.Map_Insert_Find:
  mov   x0, x19                                       // map
  mov   x1, x20                                       // string
  mov   x2, x21                                       // length
  bl    _Map_Find                                     // look the key up
  cbz   x2, .Map_Insert_Update                        // branch if it exists
.Map_Insert_Entry:
  mov   x0, #ENTRY_SIZE                               // entry size
  bl    _Memory_Allocate                              // allocate the entry
  cbz   x0, .Map_Insert_Failed                        // branch on error
  mov   x23, x0                                       // keep the entry
.Map_Insert_Name:
  mov   x0, x21                                       // key length
  bl    _Memory_Allocate                              // allocate the key copy
  cbz   x0, .Map_Insert_Failed                        // branch on error
  mov   x24, x0                                       // keep the key copy
  mov   x1, x20                                       // source string
  mov   x2, x21                                       // key length
  bl    _Memory_Copy                                  // copy the key
.Map_Insert_Link:
  mov   x0, x20                                       // string address
  mov   x1, x21                                       // string length
  bl    _Map_Hash                                     // compute the hash
  ldr   x9, [x19, #MAP_MASK]                          // load the bucket mask
  and   x9, x0, x9                                    // bucket index
  ldr   x10, [x19, #MAP_BUCKETS]                      // bucket array
  add   x10, x10, x9, lsl #3                          // bucket slot address
  ldr   x11, [x10]                                    // previous first entry
  str   x11, [x23, #ENTRY_NEXT]                       // link the chain
  str   x23, [x10]                                    // store the new first entry
  str   x0, [x23, #ENTRY_HASH]                        // store the hash
  str   x21, [x23, #ENTRY_LENGTH]                     // store the key length
  str   x24, [x23, #ENTRY_NAME]                       // store the key string
  str   x22, [x23, #ENTRY_VALUE]                      // store the value
  ldr   x9, [x19, #MAP_COUNT]                         // load the entry count
  add   x9, x9, #1                                    // count the entry
  str   x9, [x19, #MAP_COUNT]                         // store the entry count
  mov   x1, x24                                       // return the key string
  b     .Map_Insert_Epilogue                          // return the key
.Map_Insert_Update:
  str   x22, [x3, #ENTRY_VALUE]                       // update the value
  ldr   x1, [x3, #ENTRY_NAME]                         // return the key string
  b     .Map_Insert_Epilogue                          // return the key
.Map_Insert_Failed:
  mov   x1, #0                                        // report an error
.Map_Insert_Epilogue:
  ldp   x23, x24, [sp, #48]                           // restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #64                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Removes a string from a map.
 *
 * @param   x0  map
 * @param   x1  string address
 * @param   x2  string length
 * @retval  x0  zero when removed, one when absent
 */
.global _Map_Remove                                   // export the routine
_Map_Remove:
.Map_Remove_Prologue:
  stp   x29, x30, [sp, #-64]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
  mov   x19, x0                                       // keep the map
  mov   x20, x1                                       // keep the string
  mov   x21, x2                                       // keep the length
.Map_Remove_Hash:
  mov   x0, x20                                       // string address
  mov   x1, x21                                       // string length
  bl    _Map_Hash                                     // compute the hash
  ldr   x9, [x19, #MAP_MASK]                          // load the bucket mask
  and   x9, x0, x9                                    // bucket index
  ldr   x10, [x19, #MAP_BUCKETS]                      // bucket array
  add   x22, x10, x9, lsl #3                          // slot address
  ldr   x23, [x22]                                    // current entry
.Map_Remove_Walk:
  cbz   x23, .Map_Remove_Absent                       // branch at the end of the chain
  ldr   x9, [x23, #ENTRY_LENGTH]                      // entry key length
  cmp   x9, x21                                       // compare the lengths
  b.ne  .Map_Remove_Next                              // branch if they differ
  ldr   x24, [x23, #ENTRY_NAME]                       // persistent key string
  mov   x9, #0                                        // comparison index
.Map_Remove_Compare:
  cmp   x9, x21                                       // check the length
  b.hs  .Map_Remove_Found                             // branch when equal
  ldrb  w10, [x20, x9]                                // search byte
  ldrb  w11, [x24, x9]                                // stored byte
  cmp   w10, w11                                      // compare the bytes
  b.ne  .Map_Remove_Next                              // branch on mismatch
  add   x9, x9, #1                                    // advance the index
  b     .Map_Remove_Compare                           // compare the next byte
.Map_Remove_Next:
  add   x22, x23, #ENTRY_NEXT                         // next link address
  ldr   x23, [x22]                                    // next entry
  b     .Map_Remove_Walk                              // check the next entry
.Map_Remove_Found:
  ldr   x9, [x23, #ENTRY_NEXT]                        // following entry
  str   x9, [x22]                                     // unlink the entry
  ldr   x9, [x19, #MAP_COUNT]                         // load the entry count
  sub   x9, x9, #1                                    // uncount the entry
  str   x9, [x19, #MAP_COUNT]                         // store the entry count
  mov   x0, x24                                       // key string
  bl    _Memory_Release                               // release the key
  mov   x0, x23                                       // entry address
  bl    _Memory_Release                               // release the entry
  mov   x0, #0                                        // report success
  b     .Map_Remove_Epilogue                          // return the status
.Map_Remove_Absent:
  mov   x0, #1                                        // report absence
.Map_Remove_Epilogue:
  ldp   x23, x24, [sp, #48]                           // restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #64                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Calls a callback for every entry in a map.
 *
 * @param   x0  map
 * @param   x1  callback address
 * @retval  None
 */
.global _Map_Iterate                                  // export the routine
_Map_Iterate:
.Map_Iterate_Prologue:
  stp   x29, x30, [sp, #-64]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
  mov   x19, x0                                       // keep the map
  mov   x20, x1                                       // keep the callback
  ldr   x21, [x19, #MAP_MASK]                         // load the bucket mask
  add   x21, x21, #1                                  // number of buckets
  ldr   x22, [x19, #MAP_BUCKETS]                      // bucket array
.Map_Iterate_Bucket:
  cbz   x21, .Map_Iterate_Epilogue                    // branch when done
  ldr   x23, [x22]                                    // first entry
.Map_Iterate_Entry:
  cbz   x23, .Map_Iterate_Next_Bucket                 // branch at the end of the chain
  ldr   x0, [x23, #ENTRY_VALUE]                       // stored value
  ldr   x1, [x23, #ENTRY_NAME]                        // key string
  ldr   x2, [x23, #ENTRY_LENGTH]                      // key length
  mov   x3, x23                                       // entry address
  blr   x20                                           // call the callback
  ldr   x23, [x23, #ENTRY_NEXT]                       // next entry
  b     .Map_Iterate_Entry                            // visit the next entry
.Map_Iterate_Next_Bucket:
  add   x22, x22, #8                                  // advance the bucket
  sub   x21, x21, #1                                  // count the bucket
  b     .Map_Iterate_Bucket                           // visit the next bucket
.Map_Iterate_Epilogue:
  ldp   x23, x24, [sp, #48]                           // restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #64                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Destroys a string map.
 *
 * @param   x0  map
 * @retval  None
 */
.global _Map_Destroy                                  // export the routine
_Map_Destroy:
.Map_Destroy_Prologue:
  stp   x29, x30, [sp, #-48]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  mov   x19, x0                                       // keep the map
  ldr   x20, [x19, #MAP_BUCKETS]                      // bucket array
  ldr   x21, [x19, #MAP_MASK]                         // bucket mask
  add   x21, x21, #1                                  // number of buckets
.Map_Destroy_Bucket:
  cbz   x21, .Map_Destroy_Header                      // branch when done
  ldr   x22, [x20]                                    // first entry
.Map_Destroy_Entry:
  cbz   x22, .Map_Destroy_Next_Bucket                 // branch at the end of the chain
  ldr   x0, [x22, #ENTRY_NAME]                        // key string
  bl    _Memory_Release                               // release the key
  mov   x0, x22                                       // entry address
  ldr   x22, [x22, #ENTRY_NEXT]                       // next entry
  bl    _Memory_Release                               // release the entry
  b     .Map_Destroy_Entry                            // release the next entry
.Map_Destroy_Next_Bucket:
  add   x20, x20, #8                                  // advance the bucket
  sub   x21, x21, #1                                  // count the bucket
  b     .Map_Destroy_Bucket                           // release the next bucket
.Map_Destroy_Header:
  ldr   x0, [x19, #MAP_BUCKETS]                       // bucket array
  bl    _Memory_Release                               // release the bucket array
  mov   x0, x19                                       // map address
  bl    _Memory_Release                               // release the map
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #48                           // restore frame pointer and link register
  ret                                                 // return to caller

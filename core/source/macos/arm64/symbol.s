/**
 * FILE: symbol.s
 *
 * DESCRIPTION:
 * AArch64 symbol table for fasmg. Stores typed symbol records in a string
 * map with explicit entries.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ SYMBOL_TYPE, 0                                   // symbol type field
.equ SYMBOL_VALUE, 8                                  // symbol value field
.equ SYMBOL_SIZE, 16                                  // symbol record size

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Initializes the symbol table.
 *
 * @param   x0  number of hash bits
 * @retval  x0  zero on success
 */
.global _Symbol_Initialize                            // export the routine
_Symbol_Initialize:
.Symbol_Initialize_Prologue:
  stp   x29, x30, [sp, #-32]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  bl    _Map_Create                                   // create the symbol map
  adrp  x9, symbol_table@PAGE                         // table page
  add   x9, x9, symbol_table@PAGEOFF                  // table address
  str   x0, [x9]                                      // store the map
  mov   x0, #0                                        // report success
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #32                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Inserts or updates a symbol.
 *
 * @param   x0  name address
 * @param   x1  name length
 * @param   x2  symbol type
 * @param   x3  symbol value
 * @retval  x0  symbol record, or zero on error
 */
.global _Symbol_Insert                                // export the routine
_Symbol_Insert:
.Symbol_Insert_Prologue:
  stp   x29, x30, [sp, #-64]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
  mov   x19, x0                                       // keep the name
  mov   x20, x1                                       // keep the length
  mov   x21, x2                                       // keep the type
  mov   x22, x3                                       // keep the value
.Symbol_Insert_Find:
  adrp  x9, symbol_table@PAGE                         // table page
  add   x9, x9, symbol_table@PAGEOFF                  // table address
  ldr   x0, [x9]                                      // symbol map
  mov   x1, x19                                       // name address
  mov   x2, x20                                       // name length
  bl    _Map_Find                                     // look the symbol up
  cbz   x2, .Symbol_Insert_Update                     // branch if it exists
.Symbol_Insert_Entry:
  mov   x0, #SYMBOL_SIZE                              // record size
  bl    _Memory_Allocate                              // allocate the record
  cbz   x0, .Symbol_Insert_Failed                     // branch on error
  mov   x23, x0                                       // keep the record
  str   x21, [x23, #SYMBOL_TYPE]                      // store the type
  str   x22, [x23, #SYMBOL_VALUE]                     // store the value
.Symbol_Insert_Store:
  adrp  x9, symbol_table@PAGE                         // table page
  add   x9, x9, symbol_table@PAGEOFF                  // table address
  ldr   x0, [x9]                                      // symbol map
  mov   x1, x19                                       // name address
  mov   x2, x20                                       // name length
  mov   x3, x23                                       // symbol record
  bl    _Map_Insert                                   // insert the symbol
  mov   x0, x23                                       // return the record
  b     .Symbol_Insert_Epilogue
.Symbol_Insert_Update:
  str   x21, [x0, #SYMBOL_TYPE]                       // update the type
  str   x22, [x0, #SYMBOL_VALUE]                      // update the value
  b     .Symbol_Insert_Epilogue
.Symbol_Insert_Failed:
  mov   x0, #0                                        // report an error
.Symbol_Insert_Epilogue:
  ldp   x23, x24, [sp, #48]                           // restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #64                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Looks up a symbol.
 *
 * @param   x0  name address
 * @param   x1  name length
 * @retval  x0  symbol record, or zero when not found
 */
.global _Symbol_Find                                  // export the routine
_Symbol_Find:
.Symbol_Find_Prologue:
  stp   x29, x30, [sp, #-32]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  mov   x19, x0                                       // keep the name
  mov   x20, x1                                       // keep the length
  adrp  x9, symbol_table@PAGE                         // table page
  add   x9, x9, symbol_table@PAGEOFF                  // table address
  ldr   x0, [x9]                                      // symbol map
  mov   x1, x19                                       // name address
  mov   x2, x20                                       // name length
  bl    _Map_Find                                     // look the symbol up
  cbnz  x2, .Symbol_Find_Absent                       // branch if not found
  b     .Symbol_Find_Epilogue
.Symbol_Find_Absent:
  mov   x0, #0                                        // report absence
.Symbol_Find_Epilogue:
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #32                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Removes a symbol.
 *
 * @param   x0  name address
 * @param   x1  name length
 * @retval  x0  zero when removed, one when absent
 */
.global _Symbol_Remove                                // export the routine
_Symbol_Remove:
.Symbol_Remove_Prologue:
  stp   x29, x30, [sp, #-48]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  mov   x19, x0                                       // keep the name
  mov   x20, x1                                       // keep the length
.Symbol_Remove_Find:
  mov   x0, x19                                       // name address
  mov   x1, x20                                       // name length
  bl    _Symbol_Find                                  // look the symbol up
  cbz   x0, .Symbol_Remove_Absent                     // branch if not found
  mov   x21, x0                                       // keep the record
.Symbol_Remove_Map:
  adrp  x9, symbol_table@PAGE                         // table page
  add   x9, x9, symbol_table@PAGEOFF                  // table address
  ldr   x0, [x9]                                      // symbol map
  mov   x1, x19                                       // name address
  mov   x2, x20                                       // name length
  bl    _Map_Remove                                   // remove the symbol
  mov   x0, x21                                       // record address
  bl    _Memory_Release                               // release the record
  mov   x0, #0                                        // report success
  b     .Symbol_Remove_Epilogue
.Symbol_Remove_Absent:
  mov   x0, #1                                        // report absence
.Symbol_Remove_Epilogue:
  ldp   x21, x22, [sp, #32]                           // restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #48                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Releases a symbol record during map iteration.
 *
 * @param   x0  symbol record
 * @param   x1  name address
 * @param   x2  name length
 * @param   x3  map entry
 * @retval  None
 */
symbol_release_callback:
.Symbol_Release_Callback_Prologue:
  stp   x29, x30, [sp, #-32]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  bl    _Memory_Release                               // release the record
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #32                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * @brief   Destroys the symbol table.
 *
 * @param   None
 * @retval  None
 */
.global _Symbol_Destroy                               // export the routine
_Symbol_Destroy:
.Symbol_Destroy_Prologue:
  stp   x29, x30, [sp, #-32]!                         // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  adrp  x19, symbol_table@PAGE                        // table page
  add   x19, x19, symbol_table@PAGEOFF                // table address
  ldr   x0, [x19]                                     // symbol map
  adrp  x1, symbol_release_callback@PAGE              // callback page
  add   x1, x1, symbol_release_callback@PAGEOFF       // callback address
  bl    _Map_Iterate                                  // release every record
  ldr   x0, [x19]                                     // symbol map
  bl    _Map_Destroy                                  // destroy the map
  ldp   x19, x20, [sp, #16]                           // restore callee-saved registers
  ldp   x29, x30, [sp], #32                           // restore frame pointer and link register
  ret                                                 // return to caller

/**
 * Uninitialized global data.
 * The .bss section is used for uninitialized global or static variables.
 */
.section __DATA,__bss                                 // BSS section
.p2align 3                                            // align to 8-byte boundary

symbol_table:
  .zero 8                                             // symbol map

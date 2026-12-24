/**
 * FILE: fasmg.s
 *
 * DESCRIPTION:
 * Minimal entry point for the native AArch64 fasmg port. Reads an input
 * source file, assembles it with the native engine, and writes a Mach-O
 * relocatable object.
 *
 * USAGE:
 *   fasmg <input.s> <output.o>
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Program entry point.
 *
 * @param   x0  argc
 * @param   x1  argv
 * @retval  None
 */
.global _main                                         // export the entry point
_main:
  mov   x19, x0                                       // argc
  mov   x20, x1                                       // argv
  cmp   x19, #3                                       // need 3 args
  b.lt  .FasmG_Usage
  ldr   x21, [x20, #8]                               // input path (argv[1])
  ldr   x22, [x20, #16]                              // output path (argv[2])
  // read input file
  mov   x0, x21
  mov   x1, #0
  mov   x2, #0
  bl    _Runtime_Open
  mvn   x9, xzr
  cmp   x0, x9
  b.eq  .FasmG_Error
  mov   x23, x0                                       // fd
  mov   x0, x23
  mov   x1, #0
  mov   x2, #2
  bl    _Runtime_Lseek
  mvn   x9, xzr
  cmp   x0, x9
  b.eq  .FasmG_Error
  mov   x24, x0                                       // file size
  mov   x0, x23
  mov   x1, #0
  mov   x2, #0
  bl    _Runtime_Lseek
  mvn   x9, xzr
  cmp   x0, x9
  b.eq  .FasmG_Error
  add   x0, x24, #1
  bl    _Memory_Allocate
  cbz   x0, .FasmG_Error
  mov   x25, x0                                       // text buffer
  add   x9, x25, x24
  strb  wzr, [x9]
  mov   x0, x23
  mov   x1, x25
  mov   x2, x24
  bl    _Runtime_Read
  cmp   x0, x24
  b.ne  .FasmG_Error
  mov   x0, x23
  bl    _Runtime_Close
  // initialize engine
  mov   x0, #0x100000
  bl    _Engine_Initialize
  cbnz  x0, .FasmG_Error
  // assemble
  mov   x0, x25
  mov   x1, x24
  bl    _Engine_Assemble_Text
  cbnz  x0, .FasmG_Error
  // write mach-o
  mov   x0, x22
  adrp  x9, engine_output@PAGE
  add   x9, x9, engine_output@PAGEOFF
  ldr   x1, [x9]
  adrp  x9, engine_used@PAGE
  add   x9, x9, engine_used@PAGEOFF
  ldr   x2, [x9]
  mov   x3, #0
  bl    _MachO_Write
  cbnz  x0, .FasmG_Error
  mov   x0, #0
  bl    _Runtime_Exit
.FasmG_Usage:
  mov   x0, #1
  bl    _Runtime_Exit
.FasmG_Error:
  mov   x0, #2
  bl    _Runtime_Exit

/**
 * Test data and constants.
 * The data section is used for static data.
 */
.section __DATA,__data                                // data section
.p2align 3                                            // align to 8-byte boundary

/**
 * FILE: macho.s
 *
 * DESCRIPTION:
 * Minimal Mach-O 64 relocatable object (MH_OBJECT) writer. Writes a .o
 * file containing a single __text section plus a symbol table entry for
 * _main at offset zero, linkable with clang/ld.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ MACHO_MAGIC, 0xFEEDFACF                          // MH_MAGIC_64
.equ MACHO_CPU_TYPE, 0x0100000C                       // CPU_TYPE_ARM64
.equ MACHO_CPU_SUBTYPE, 0                             // CPU_SUBTYPE_ARM64_ALL
.equ MACHO_FILETYPE, 1                                // MH_OBJECT
.equ LC_SEGMENT_64, 0x19                              // load command type
.equ LC_SYMTAB, 0x2                                   // load command type
.equ PAGE_SIZE, 0x1000                                // page size
.equ TEXT_FILEOFF, 208                                // file offset of __text (32 + 176)

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Writes a minimal Mach-O relocatable object.
 *
 * @param   x0  output file path (ASCIIZ)
 * @param   x1  text buffer
 * @param   x2  text size
 * @param   x3  entry offset (unused)
 * @retval  x0  zero on success, one on error
 */
.global _MachO_Write                                  // export the routine
_MachO_Write:
.MachO_Write_Prologue:
  stp   x29, x30, [sp, #-128]!                        // save frame pointer and link register
  mov   x29, sp                                       // set frame pointer
  stp   x19, x20, [sp, #16]                           // save callee-saved registers
  stp   x21, x22, [sp, #32]                           // save callee-saved registers
  stp   x23, x24, [sp, #48]                           // save callee-saved registers
  stp   x25, x26, [sp, #64]                           // save callee-saved registers
  stp   x27, x28, [sp, #80]                           // save callee-saved registers
  mov   x19, x0                                       // keep path
  mov   x20, x1                                       // keep text buffer
  mov   x21, x2                                       // keep text size
  // compute symoff and stroff
  add   x22, x21, #TEXT_FILEOFF                       // symoff base
  add   x22, x22, #7
  and   x22, x22, #-8                                 // symoff (8-aligned)
  mov   x23, x22
  add   x23, x23, #16                                 // stroff = symoff + 16
  // open file
  mov   x0, x19
  mov   x1, #0x0201
  mov   x2, #0x1B6
  bl    _Runtime_Open
  mvn   x9, xzr
  cmp   x0, x9
  b.eq  .MachO_Write_Error
  mov   x24, x0                                       // fd
  // allocate scratch 256
  mov   x0, #256
  bl    _Memory_Allocate
  cbz   x0, .MachO_Write_Error
  mov   x25, x0                                       // scratch
  // --- header (32 bytes) ---
  mov   x9, x25
  mov   x10, #32
.MachO_Write_ZeroHdr:
  cbz   x10, .MachO_Write_HdrFields
  strb  wzr, [x9]
  add   x9, x9, #1
  sub   x10, x10, #1
  b     .MachO_Write_ZeroHdr
.MachO_Write_HdrFields:
  mov   w0, #0xFACF
  movk  w0, #0xFEED, lsl 16
  str   w0, [x25]
  mov   w0, #0x000C
  movk  w0, #0x0100, lsl 16
  str   w0, [x25, #4]
  str   wzr, [x25, #8]
  mov   w0, #MACHO_FILETYPE
  str   w0, [x25, #12]
  mov   w0, #2
  str   w0, [x25, #16]
  mov   w0, #176
  str   w0, [x25, #20]
  str   wzr, [x25, #24]
  str   wzr, [x25, #28]
  mov   x0, x24
  mov   x1, x25
  mov   x2, #32
  bl    _Runtime_Write
  // --- __TEXT segment (152 bytes) ---
  mov   x9, x25
  mov   x10, #152
.MachO_Write_ZeroSeg:
  cbz   x10, .MachO_Write_SegFields
  strb  wzr, [x9]
  add   x9, x9, #1
  sub   x10, x10, #1
  b     .MachO_Write_ZeroSeg
.MachO_Write_SegFields:
  mov   w0, #LC_SEGMENT_64
  str   w0, [x25]
  mov   w0, #152
  str   w0, [x25, #4]
  adrp  x9, .str_text@PAGE
  add   x9, x9, .str_text@PAGEOFF
  add   x10, x25, #8
  mov   x11, #6
.MachO_Write_SegName:
  cbz   x11, .MachO_Write_Vmaddr
  ldrb  w12, [x9]
  strb  w12, [x10]
  add   x9, x9, #1
  add   x10, x10, #1
  sub   x11, x11, #1
  b     .MachO_Write_SegName
.MachO_Write_Vmaddr:
  str   xzr, [x25, #24]
  str   xzr, [x25, #32]
  mov   x0, #TEXT_FILEOFF
  str   x0, [x25, #40]
  str   x21, [x25, #48]
  mov   w0, #7
  str   w0, [x25, #56]
  mov   w0, #5
  str   w0, [x25, #60]
  mov   w0, #1
  str   w0, [x25, #64]
  str   wzr, [x25, #68]
  // section at x25+72
  adrp  x9, .str_textsec@PAGE
  add   x9, x9, .str_textsec@PAGEOFF
  add   x10, x25, #72
  mov   x11, #6
.MachO_Write_SectName:
  cbz   x11, .MachO_Write_SegName2
  ldrb  w12, [x9]
  strb  w12, [x10]
  add   x9, x9, #1
  add   x10, x10, #1
  sub   x11, x11, #1
  b     .MachO_Write_SectName
.MachO_Write_SegName2:
  adrp  x9, .str_text@PAGE
  add   x9, x9, .str_text@PAGEOFF
  add   x10, x25, #88
  mov   x11, #6
.MachO_Write_SegName2L:
  cbz   x11, .MachO_Write_SectFields
  ldrb  w12, [x9]
  strb  w12, [x10]
  add   x9, x9, #1
  add   x10, x10, #1
  sub   x11, x11, #1
  b     .MachO_Write_SegName2L
.MachO_Write_SectFields:
  str   xzr, [x25, #104]
  str   x21, [x25, #112]
  mov   w0, #TEXT_FILEOFF
  str   w0, [x25, #120]
  mov   w0, #2
  str   w0, [x25, #124]
  str   wzr, [x25, #128]
  str   wzr, [x25, #132]
  mov   w0, #0x0400
  movk  w0, #0x8000, lsl 16
  str   w0, [x25, #136]
  str   wzr, [x25, #140]
  str   wzr, [x25, #144]
  str   wzr, [x25, #148]
  mov   x0, x24
  mov   x1, x25
  mov   x2, #152
  bl    _Runtime_Write
  // --- LC_SYMTAB (24 bytes) ---
  mov   x9, x25
  mov   x10, #24
.MachO_Write_ZeroSym:
  cbz   x10, .MachO_Write_SymFields
  strb  wzr, [x9]
  add   x9, x9, #1
  sub   x10, x10, #1
  b     .MachO_Write_ZeroSym
.MachO_Write_SymFields:
  mov   w0, #LC_SYMTAB
  str   w0, [x25]
  mov   w0, #24
  str   w0, [x25, #4]
  // symoff
  str   w22, [x25, #8]
  // nsyms = 1
  mov   w0, #1
  str   w0, [x25, #12]
  // stroff
  str   w23, [x25, #16]
  // strsize = 8
  mov   w0, #8
  str   w0, [x25, #20]
  mov   x0, x24
  mov   x1, x25
  mov   x2, #24
  bl    _Runtime_Write
  // seek to TEXT_FILEOFF (184)
  mov   x0, x24
  mov   x1, #TEXT_FILEOFF
  mov   x2, #0
  bl    _Runtime_Lseek
  // write text buffer
  mov   x0, x24
  mov   x1, x20
  mov   x2, x21
  bl    _Runtime_Write
  // seek to symoff
  mov   x0, x24
  mov   x1, x22
  mov   x2, #0
  bl    _Runtime_Lseek
  // write nlist_64 (16 bytes): strx=1, type=0x0F (N_SECT|N_EXT), section=1, desc=0, value=0
  mov   x9, x25
  mov   x10, #16
.MachO_Write_ZeroNlist:
  cbz   x10, .MachO_Write_NlistFields
  strb  wzr, [x9]
  add   x9, x9, #1
  sub   x10, x10, #1
  b     .MachO_Write_ZeroNlist
.MachO_Write_NlistFields:
  mov   w0, #1
  str   w0, [x25]                                    // strx = 1
  mov   w0, #0x0F
  strb  w0, [x25, #4]                                // type = N_SECT | N_EXT
  mov   w0, #1
  strb  w0, [x25, #5]                                // section = 1
  str   xzr, [x25, #8]                               // value = 0
  mov   x0, x24
  mov   x1, x25
  mov   x2, #16
  bl    _Runtime_Write
  // write string table: "\0_main\0" (8 bytes)
  mov   x9, x25
  mov   x10, #8
.MachO_Write_ZeroStr:
  cbz   x10, .MachO_Write_StrFields
  strb  wzr, [x9]
  add   x9, x9, #1
  sub   x10, x10, #1
  b     .MachO_Write_ZeroStr
.MachO_Write_StrFields:
  mov   w0, #'_'
  strb  w0, [x25, #1]
  mov   w0, #'m'
  strb  w0, [x25, #2]
  mov   w0, #'a'
  strb  w0, [x25, #3]
  mov   w0, #'i'
  strb  w0, [x25, #4]
  mov   w0, #'n'
  strb  w0, [x25, #5]
  mov   x0, x24
  mov   x1, x25
  mov   x2, #8
  bl    _Runtime_Write
  // close file
  mov   x0, x24
  bl    _Runtime_Close
  mov   x0, #0
  b     .MachO_Write_Epilogue
.MachO_Write_Error:
  mov   x0, #1
.MachO_Write_Epilogue:
  ldp   x27, x28, [sp, #80]
  ldp   x25, x26, [sp, #64]
  ldp   x23, x24, [sp, #48]
  ldp   x21, x22, [sp, #32]
  ldp   x19, x20, [sp, #16]
  ldp   x29, x30, [sp], #64
  ret

/**
 * Test data and constants.
 * The data section is used for static data.
 */
.section __DATA,__data                                // data section
.p2align 3                                            // align to 8-byte boundary

.str_text:
  .ascii "__TEXT\0"                                    // text segment name
.str_textsec:
  .ascii "__text\0"                                    // text section name

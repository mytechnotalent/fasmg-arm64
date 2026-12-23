/**
 * FILE: 00_hello.s
 *
 * DESCRIPTION:
 * AArch64 macOS Hello World. Writes a message to standard output through
 * the Darwin kernel interface and exits with status zero.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ SYS_WRITE, 4                                     // write syscall number
.equ SYS_EXIT, 1                                      // exit syscall number
.equ STD_OUTPUT, 1                                    // standard output descriptor
.equ EXIT_SUCCESS, 0                                  // success status

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions       // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Entry point.
 *
 * @details Loads the message, measures its length, writes it to standard
 *          output and exits with status zero.
 *
 * @param   None
 * @retval  None
 */
.global _Hello_Start                                  // export the entry point
_Hello_Start:
.Hello_Start_Load_Message:
  adrp  x1, message@PAGE                              // load the message page
  add   x1, x1, message@PAGEOFF                        // add the page offset
.Hello_Start_Measure_Message:
  mov   x2, #0                                        // clear the message length
.Hello_Start_Measure_Loop:
  ldrb  w3, [x1, x2]                                   // load a message character
  cbz   w3, .Hello_Start_Write_Message                 // stop at the terminator
  add   x2, x2, #1                                    // count the character
  b     .Hello_Start_Measure_Loop                      // measure the next character
.Hello_Start_Write_Message:
  mov   x0, #STD_OUTPUT                               // standard output
  mov   x16, #SYS_WRITE                               // write syscall
  svc   #0x80                                         // invoke the kernel
.Hello_Start_Exit:
  mov   x0, #EXIT_SUCCESS                             // success status
  mov   x16, #SYS_EXIT                                // exit syscall
  svc   #0x80                                         // invoke the kernel

/**
 * Test data and constants.
 * The read-only section is used for constants and static data.
 */
.section __TEXT,__cstring,cstring_literals             // read-only data section

message:
  .asciz "hello from native arm64 macos\n"             // message text

/**
 * Initialized global data.
 * The .data section is used for initialized global or static variables.
 */
.section __DATA,__data                                // data section

/**
 * Uninitialized global data.
 * The .bss section is used for uninitialized global or static variables.
 */
.section __DATA,__bss                                 // BSS section

/**
 * FILE: runtime.s
 *
 * DESCRIPTION:
 * AArch64 macOS runtime interface for fasmg. Provides explicit wrappers
 * around the Darwin kernel system calls used by the assembler.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ SYS_EXIT, 1                                      // exit syscall number
.equ SYS_READ, 3                                      // read syscall number
.equ SYS_WRITE, 4                                     // write syscall number
.equ SYS_OPEN, 5                                      // open syscall number
.equ SYS_CLOSE, 6                                     // close syscall number
.equ SYS_MUNMAP, 73                                   // munmap syscall number
.equ SYS_MMAP, 197                                    // mmap syscall number
.equ SYS_LSEEK, 199                                   // lseek syscall number

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions       // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Terminates the process.
 *
 * @param   x0  exit status
 * @retval  None
 */
.global _Runtime_Exit                                 // export the routine
_Runtime_Exit:
.Runtime_Exit_Invoke:
  mov   x16, #SYS_EXIT                                // exit syscall
  svc   #0x80                                         // invoke the kernel

/**
 * @brief   Reads bytes from a file descriptor.
 *
 * @param   x0  file descriptor
 * @param   x1  buffer address
 * @param   x2  byte count
 * @retval  x0  bytes read, or -1 on error
 */
.global _Runtime_Read                                 // export the routine
_Runtime_Read:
.Runtime_Read_Invoke:
  mov   x16, #SYS_READ                                // read syscall
  svc   #0x80                                         // invoke the kernel
.Runtime_Read_Check:
  b.cc  .Runtime_Read_Return                          // branch on success
  mvn   x0, xzr                                       // report an error
.Runtime_Read_Return:
  ret                                                 // return to caller

/**
 * @brief   Writes bytes to a file descriptor.
 *
 * @param   x0  file descriptor
 * @param   x1  buffer address
 * @param   x2  byte count
 * @retval  x0  bytes written, or -1 on error
 */
.global _Runtime_Write                                // export the routine
_Runtime_Write:
.Runtime_Write_Invoke:
  mov   x16, #SYS_WRITE                               // write syscall
  svc   #0x80                                         // invoke the kernel
.Runtime_Write_Check:
  b.cc  .Runtime_Write_Return                         // branch on success
  mvn   x0, xzr                                       // report an error
.Runtime_Write_Return:
  ret                                                 // return to caller

/**
 * @brief   Opens a file.
 *
 * @param   x0  path address
 * @param   x1  open flags
 * @param   x2  file mode
 * @retval  x0  file descriptor, or -1 on error
 */
.global _Runtime_Open                                 // export the routine
_Runtime_Open:
.Runtime_Open_Invoke:
  mov   x16, #SYS_OPEN                                // open syscall
  svc   #0x80                                         // invoke the kernel
.Runtime_Open_Check:
  b.cc  .Runtime_Open_Return                          // branch on success
  mvn   x0, xzr                                       // report an error
.Runtime_Open_Return:
  ret                                                 // return to caller

/**
 * @brief   Closes a file descriptor.
 *
 * @param   x0  file descriptor
 * @retval  x0  zero on success, -1 on error
 */
.global _Runtime_Close                                // export the routine
_Runtime_Close:
.Runtime_Close_Invoke:
  mov   x16, #SYS_CLOSE                               // close syscall
  svc   #0x80                                         // invoke the kernel
.Runtime_Close_Check:
  b.cc  .Runtime_Close_Return                         // branch on success
  mvn   x0, xzr                                       // report an error
.Runtime_Close_Return:
  ret                                                 // return to caller

/**
 * @brief   Moves the file position.
 *
 * @param   x0  file descriptor
 * @param   x1  offset
 * @param   x2  whence (0 start, 1 current, 2 end)
 * @retval  x0  new offset, or -1 on error
 */
.global _Runtime_Lseek                                // export the routine
_Runtime_Lseek:
.Runtime_Lseek_Invoke:
  mov   x16, #SYS_LSEEK                               // lseek syscall
  svc   #0x80                                         // invoke the kernel
.Runtime_Lseek_Check:
  b.cc  .Runtime_Lseek_Return                         // branch on success
  mvn   x0, xzr                                       // report an error
.Runtime_Lseek_Return:
  ret                                                 // return to caller

/**
 * @brief   Maps memory.
 *
 * @param   x0  requested address, zero for any
 * @param   x1  length
 * @param   x2  protection flags
 * @param   x3  mapping flags
 * @param   x4  file descriptor
 * @param   x5  file offset
 * @retval  x0  mapped address, or -1 on error
 */
.global _Runtime_Mmap                                 // export the routine
_Runtime_Mmap:
.Runtime_Mmap_Invoke:
  mov   x16, #SYS_MMAP                                // mmap syscall
  svc   #0x80                                         // invoke the kernel
.Runtime_Mmap_Check:
  b.cc  .Runtime_Mmap_Return                          // branch on success
  mvn   x0, xzr                                       // report an error
.Runtime_Mmap_Return:
  ret                                                 // return to caller

/**
 * @brief   Unmaps memory.
 *
 * @param   x0  mapped address
 * @param   x1  length
 * @retval  x0  zero on success, -1 on error
 */
.global _Runtime_Munmap                               // export the routine
_Runtime_Munmap:
.Runtime_Munmap_Invoke:
  mov   x16, #SYS_MUNMAP                              // munmap syscall
  svc   #0x80                                         // invoke the kernel
.Runtime_Munmap_Check:
  b.cc  .Runtime_Munmap_Return                        // branch on success
  mvn   x0, xzr                                       // report an error
.Runtime_Munmap_Return:
  ret                                                 // return to caller

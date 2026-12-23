; FILE: system_test.asm
;
; DESCRIPTION:
; AArch64 macOS system interface test. Exercises file I/O, memory
; allocation, console output, and environment access.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 23, 2026
; UPDATE DATE: December 23, 2026

include '../../source/macos/arm64/selfhost.inc'       ; arm64 self-host scaffolding

format MachO64 executable                             ; 64-bit Mach-O executable
include '../../examples/x86/include/format/macho.inc' ; Mach-O format macros

entry start                                           ; entry point symbol

interpreter '/usr/lib/dyld'                           ; dynamic loader path
uses '/usr/lib/libSystem.B.dylib'                     ; system library

import libc.fopen,'_fopen',\
       libc.fclose,'_fclose',\
       libc.fread,'_fread',\
       libc.fwrite,'_fwrite',\
       libc.fseek,'_fseek',\
       libc.ftell,'_ftell',\
       libc.time,'_time',\
       libc.write,'_write',\
       libc.mmap,'_mmap',\
       libc.getenv,'_getenv',\
       libc.malloc,'_malloc',\
       libc.realloc,'_realloc',\
       libc.exit,'_exit'

TEXT_FLAGS = S_ATTR_PURE_INSTRUCTIONS+S_ATTR_SOME_INSTRUCTIONS ; code attributes
LOCAL_HEAP_SIZE = 1000h                               ; local heap size

segment '__TEXT' readable executable notwritable      ; executable segment

section '__text' flags(TEXT_FLAGS) align 16           ; code section

include '../../source/macos/arm64/system.inc'         ; system interface under test
include '../../source/macos/arm64/malloc.inc'         ; memory allocator under test

; @brief   Entry point for the system interface test.
;
; @details Exercises allocation, file I/O, console output, and environment
;          access, then exits with status zero.
;
; @param   None
; @retval  None
start:
.start_Init:
  bl    system_init                                   ; initialize the system layer
.start_Test_Valloc:
  mov   x0, #4096                                     ; request one page
  bl    valloc                                        ; allocate zero-filled memory
  cbz   x0, .start_Failed                             ; branch if allocation failed
.start_Test_Create:
  adr   x0, test_path                                 ; test file path
  bl    create                                        ; create the test file
  mvn   x1, xzr                                       ; failure sentinel
  cmp   x0, x1                                        ; check the handle
  beq   .start_Failed                                 ; branch on error
  mov   x20, x0                                       ; keep the handle
.start_Test_Write:
  mov   x0, x20                                       ; file handle
  adr   x1, message                                   ; message address
  mov   x2, #message.length                           ; message length
  bl    write                                         ; write the message
  cbnz  x0, .start_Failed                             ; branch on error
.start_Test_Close:
  mov   x0, x20                                       ; file handle
  bl    close                                         ; close the test file
.start_Test_Open:
  adr   x0, test_path                                 ; test file path
  bl    open                                          ; open the test file
  mvn   x1, xzr                                       ; failure sentinel
  cmp   x0, x1                                        ; check the handle
  beq   .start_Failed                                 ; branch on error
  mov   x20, x0                                       ; keep the handle
.start_Test_Read:
  mov   x0, x20                                       ; file handle
  adr   x1, read_buffer                               ; destination buffer
  mov   x2, #message.length                           ; byte count
  bl    read                                          ; read the message back
  cbnz  x0, .start_Failed                             ; branch on error
.start_Test_Seek:
  mov   x0, x20                                       ; file handle
  mov   x1, #0                                        ; offset
  mov   x2, #0                                        ; whence: start of file
  bl    lseek                                         ; move to the start
  cbnz  x0, .start_Failed                             ; branch on error
.start_Test_Close_Read:
  mov   x0, x20                                       ; file handle
  bl    close                                         ; close the test file
.start_Test_Output:
  adr   x0, read_buffer                               ; read buffer address
  mov   x1, #message.length                           ; message length
  bl    display_string                                ; print the read-back message
.start_Test_Environment:
  adr   x0, environment_name                          ; variable name
  adr   x1, environment_buffer                        ; destination buffer
  mov   x2, #100h                                     ; buffer size
  bl    get_environment_variable                      ; read the variable
  cbz   x0, .start_Failed                             ; branch if no value
  adr   x0, environment_buffer                        ; value address
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_string                                ; print the value
  adr   x0, new_line                                  ; newline address
  mov   x1, #1                                        ; newline length
  bl    display_string                                ; terminate the line
.start_Test_Malloc:
  mov   x21, #10                                      ; failure stage
  mov   x0, #64                                       ; request a small block
  bl    malloc                                        ; allocate the block
  cbz   x0, .start_Malloc_Failed                      ; branch if allocation failed
  mov   x20, x0                                       ; keep the block
.start_Malloc_Fill:
  mov   x2, #0                                        ; pattern index
.start_Malloc_Fill_Loop:
  mov   w3, w2                                        ; pattern byte
  strb  w3, [x20, x2]                                 ; store the pattern
  add   x2, x2, #1                                    ; advance the index
  cmp   x2, #64                                       ; check the count
  blo   .start_Malloc_Fill_Loop                       ; loop until filled
.start_Malloc_Realloc:
  mov   x21, #11                                      ; failure stage
  mov   x0, x20                                       ; existing block
  mov   x1, #256                                      ; requested size
  bl    realloc                                       ; grow the block
  cbz   x0, .start_Malloc_Failed                      ; branch if resize failed
  mov   x20, x0                                       ; keep the new block
.start_Malloc_Verify:
  mov   x2, #0                                        ; pattern index
.start_Malloc_Verify_Loop:
  mov   x21, #12                                      ; failure stage
  ldrb  w3, [x20, x2]                                 ; load the stored byte
  mov   w4, w2                                        ; expected byte
  cmp   w3, w4                                        ; compare the pattern
  bne   .start_Malloc_Failed                          ; branch on corruption
  add   x2, x2, #1                                    ; advance the index
  cmp   x2, #64                                       ; check the count
  blo   .start_Malloc_Verify_Loop                     ; loop until verified
.start_Malloc_Free:
  mov   x21, #13                                      ; failure stage
  mov   x0, x20                                       ; block address
  bl    mfree                                         ; release the block
  cbnz  x0, .start_Malloc_Failed                      ; branch on error
  b     .start_Success                                ; report success
.start_Malloc_Failed:
  mov   x0, x21                                       ; report the failure stage
  b     .start_Exit                                   ; exit the process
.start_Success:
  mov   x0, #0                                        ; success status
  b     .start_Exit                                   ; branch to the exit
.start_Failed:
  mov   x0, #1                                        ; failure status
.start_Exit:
  call_import libc.exit                               ; exit the process

out_of_memory:
  mov   x0, #3                                        ; failure status
  call_import libc.exit                               ; exit the process

segment '__DATA' readable writable notexecutable      ; writable data segment

section '__data' align 8                              ; data section

open_mode db 'r',0                                    ; read mode
create_mode db 'w',0                                  ; write mode

test_path db '/tmp/fasmg_arm64_system_test.txt',0     ; test file path
environment_name db 'HOME',0                          ; environment variable name
message db 'hello arm64 system layer',10              ; test message
message.length = $ - message                          ; message length
new_line db 10                                        ; newline character

files dq ?                                            ; file table pointer
files_count dq ?                                      ; file table entry count
files_maximum_count dq ?                              ; file table capacity
malloc_freelist dq ?                                  ; allocator free list
timestamp dq ?                                        ; startup timestamp
local_heap_available db ?                             ; local heap availability flag
path_buffer rb 1000h                                  ; path conversion buffer
read_buffer rb 100h                                   ; read-back buffer
environment_buffer rb 100h                            ; environment value buffer
local_heap rb LOCAL_HEAP_SIZE                         ; local allocation heap

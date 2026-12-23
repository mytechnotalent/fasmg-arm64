; FILE: reader_test.asm
;
; DESCRIPTION:
; AArch64 source reader test. Exercises source tokenization, file metadata,
; and cached file reads.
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
       libc.exit,'_exit'

TEXT_FLAGS = S_ATTR_PURE_INSTRUCTIONS+S_ATTR_SOME_INSTRUCTIONS ; code attributes
LOCAL_HEAP_SIZE = 1000h                               ; local heap size
FNV_OFFSET = 811C9DC5h                                ; FNV offset basis
FNV_PRIME = 01000193h                                 ; FNV prime

segment '__TEXT' readable executable notwritable      ; executable segment

section '__text' flags(TEXT_FLAGS) align 16           ; code section

include '../../source/macos/arm64/system.inc'         ; system interface
include '../../source/macos/arm64/malloc.inc'         ; memory allocator
include '../../source/macos/arm64/map.inc'            ; string map
include '../../source/macos/arm64/reader.inc'         ; source reader under test

; @brief   Copies a key into persistent storage.
;
; @param   x0  string address
; @param   x1  string length
; @retval  x0  persistent copy
store_string:
.store_string_Prologue:
  sub   sp, sp, #48                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the string
  mov   x20, x1                                       ; keep the length
  mov   x0, x1                                        ; requested size
  bl    malloc_fixed                                  ; allocate the copy
  mov   x21, x0                                       ; keep the copy
  mov   x2, #0                                        ; copy index
.store_string_Copy:
  cmp   x2, x20                                       ; check the length
  bhs   .store_string_Epilogue                        ; branch when copied
  ldrb  w3, [x19, x2]                                 ; load a character
  strb  w3, [x21, x2]                                 ; store the character
  add   x2, x2, #1                                    ; advance the index
  b     .store_string_Copy                            ; copy the next character
.store_string_Epilogue:
  mov   x0, x21                                       ; return the copy
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #48                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Reports a fatal allocation error.
;
; @param   None
; @retval  None
out_of_memory:
  mov   x0, #3                                        ; failure status
  call_import libc.exit                               ; exit the process

; @brief   Reports an assembly error.
;
; @param   x0  source path
; @param   x1  error message
; @retval  None
register_error:
  mov   x0, #4                                        ; failure status
  call_import libc.exit                               ; exit the process

; @brief   Entry point for the source reader test.
;
; @param   None
; @retval  None
start:
.start_Init:
  bl    system_init                                   ; initialize the system layer
.start_Create_Maps:
  mov   x0, #8                                        ; eight hash bits
  bl    create_string_map                             ; create the source map
  adr   x1, file_source_cache                         ; source cache storage
  str   x0, [x1]                                      ; store the source map
  mov   x0, #8                                        ; eight hash bits
  bl    create_string_map                             ; create the memory map
  adr   x1, memory_source_cache                       ; memory cache storage
  str   x0, [x1]                                      ; store the memory map
  mov   x0, #8                                        ; eight hash bits
  bl    create_string_map                             ; create the data map
  adr   x1, file_data_cache                           ; data cache storage
  str   x0, [x1]                                      ; store the data map
.start_Init_Characters:
  adr   x0, characters                                ; character table
  mov   x1, #0                                        ; table index
.start_Init_Characters_Loop:
  mov   w2, w1                                        ; default class: name character
  cmp   x1, #20h                                      ; control range?
  bhi   .start_Init_Characters_Store                  ; branch if not
  mov   w2, #20h                                      ; control class
.start_Init_Characters_Store:
  strb  w2, [x0, x1]                                  ; store the class
  add   x1, x1, #1                                    ; advance the index
  cmp   x1, #100h                                     ; check the table size
  blo   .start_Init_Characters_Loop                   ; fill the next entry
.start_Create_File:
  adr   x0, test_path                                 ; test file path
  bl    create                                        ; create the test file
  mvn   x1, xzr                                       ; failure sentinel
  cmp   x0, x1                                        ; check the handle
  beq   .start_Failed                                 ; branch on error
  mov   x20, x0                                       ; keep the handle
  mov   x0, x20                                       ; file handle
  adr   x1, test_text                                 ; text address
  mov   x2, #test_text.length                         ; text length
  bl    write                                         ; write the text
  cbnz  x0, .start_Failed                             ; branch on error
  mov   x0, x20                                       ; file handle
  bl    close                                         ; close the file
.start_Read_Source:
  mov   x21, #11                                      ; failure stage
  adr   x0, test_path                                 ; source path
  bl    read_source                                   ; tokenize the source
  cbz   x0, .start_Failed                             ; branch on error
  mov   x22, x0                                       ; keep the token stream
  mov   x21, #12                                      ; failure stage
.start_Check_Token:
  ldrb  w2, [x22]                                     ; token type
  cmp   w2, #1Ah                                      ; name token?
  bne   .start_Failed                                 ; branch on mismatch
  ldr   w2, [x22, #1]                                 ; name length
  cmp   w2, #3                                        ; three characters?
  bne   .start_Failed                                 ; branch on mismatch
  ldrb  w2, [x22, #5]                                 ; first name character
  cmp   w2, #6Dh                                      ; 'm'?
  bne   .start_Failed                                 ; branch on mismatch
  ldrb  w2, [x22, #6]                                 ; second name character
  cmp   w2, #6Fh                                      ; 'o'?
  bne   .start_Failed                                 ; branch on mismatch
  ldrb  w2, [x22, #7]                                 ; third name character
  cmp   w2, #76h                                      ; 'v'?
  bne   .start_Failed                                 ; branch on mismatch
.start_Get_File_Data:
  mov   x21, #2                                       ; failure stage
  adr   x0, test_path                                 ; file path
  bl    get_file_data                                 ; obtain the metadata
  cbz   x0, .start_Failed                             ; branch on error
  mov   x23, x0                                       ; keep the metadata
.start_Read_File_Data:
  mov   x21, #3                                       ; failure stage
  adr   x9, file_offset                               ; offset storage
  str   xzr, [x9]                                     ; start of the file
  adr   x9, data_length                               ; length storage
  mov   x10, #test_text.length                        ; whole text
  str   x10, [x9]                                     ; store the length
  adr   x0, test_path                                 ; file path
  mov   x1, x23                                       ; metadata
  adr   x2, read_buffer                               ; destination buffer
  bl    read_file_data                                ; read the file
  cbnz  x0, .start_Failed                             ; branch on error
.start_Compare_File_Data:
  mov   x2, #0                                        ; comparison index
.start_Compare_File_Data_Loop:
  cmp   x2, #test_text.length                         ; check the length
  bhs   .start_Read_Second_Chunk                      ; branch when done
  adr   x9, test_text                                 ; expected text
  ldrb  w3, [x9, x2]                                  ; expected byte
  adr   x9, read_buffer                               ; read buffer
  ldrb  w4, [x9, x2]                                  ; read byte
  cmp   w3, w4                                        ; compare the bytes
  bne   .start_Failed                                 ; branch on mismatch
  add   x2, x2, #1                                    ; advance the index
  b     .start_Compare_File_Data_Loop                 ; compare the next byte
.start_Read_Second_Chunk:
  mov   x21, #4                                       ; failure stage
  adr   x9, file_offset                               ; offset storage
  mov   x10, #3                                       ; second chunk offset
  str   x10, [x9]                                     ; store the offset
  adr   x9, data_length                               ; length storage
  mov   x10, #3                                       ; second chunk length
  str   x10, [x9]                                     ; store the length
  adr   x0, test_path                                 ; file path
  mov   x1, x23                                       ; metadata
  adr   x2, read_buffer                               ; destination buffer
  bl    read_file_data                                ; read the second chunk
  cbnz  x0, .start_Failed                             ; branch on error
.start_Compare_Second_Chunk:
  mov   x2, #0                                        ; comparison index
.start_Compare_Second_Chunk_Loop:
  cmp   x2, #3                                        ; check the length
  bhs   .start_Use_Source                             ; branch when done
  adr   x9, test_text                                 ; expected text
  add   x9, x9, #3                                    ; second chunk start
  ldrb  w3, [x9, x2]                                  ; expected byte
  adr   x9, read_buffer                               ; read buffer
  ldrb  w4, [x9, x2]                                  ; read byte
  cmp   w3, w4                                        ; compare the bytes
  bne   .start_Failed                                 ; branch on mismatch
  add   x2, x2, #1                                    ; advance the index
  b     .start_Compare_Second_Chunk_Loop              ; compare the next byte
.start_Use_Source:
  mov   x21, #5                                       ; failure stage
  adr   x0, test_text                                 ; source text
  bl    use_source                                    ; tokenize the memory source
  cbz   x0, .start_Failed                             ; branch on error
.start_Success:
  adr   x0, pass_message                              ; success message
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_string                                ; print the message
  mov   x0, #0                                        ; success status
  b     .start_Exit
.start_Failed:
  adr   x0, fail_message                              ; failure message
  mov   x1, #0                                        ; ASCIIZ length
  bl    display_string                                ; print the message
  mov   x0, x21                                       ; failure stage
.start_Exit:
  call_import libc.exit                               ; exit the process

segment '__DATA' readable writable notexecutable      ; writable data segment

section '__data' align 8                              ; data section

open_mode db 'r',0                                    ; read mode
create_mode db 'w',0                                  ; write mode

test_path db '/tmp/fasmg_arm64_reader_test.txt',0     ; test file path
test_text db 'mov x0 1',10,0                          ; test source text
test_text.length = $ - test_text                      ; test source length
pass_message db 'reader PASS',10,0                    ; success message
fail_message db 'reader FAIL',10,0                    ; failure message
error_reading_file db 'error reading file',0          ; error message

file_source_cache dq ?                                ; source token cache
memory_source_cache dq ?                              ; memory source cache
file_data_cache dq ?                                  ; file metadata cache
source_text dq ?                                      ; current source text
source_text_length dq ?                               ; current source length
tokenization_buffer dq ?                              ; tokenized source
tokenization_buffer_length dq ?                       ; tokenized source length
buffer_end_offset dq ?                                ; token buffer end offset
file_offset dq ?                                      ; file read offset
data_length dq ?                                      ; file read length
file_data dq ?                                        ; current file metadata
file_cache_pointer dq ?                               ; current cache slot
last_token db ?                                       ; last token emitted
characters db 256 dup ?                               ; character classification
zero_value dq 0,0                                     ; zero engine value
files dq ?                                            ; file table pointer
files_count dq ?                                      ; file table entry count
files_maximum_count dq ?                              ; file table capacity
malloc_freelist dq ?                                  ; allocator free list
timestamp dq ?                                        ; startup timestamp
local_heap_available db ?                             ; local heap availability flag
path_buffer rb 1000h                                  ; path conversion buffer
read_buffer rb 100h                                   ; file read buffer
local_heap rb LOCAL_HEAP_SIZE                         ; local allocation heap

; FILE: map_test.asm
;
; DESCRIPTION:
; AArch64 string map test. Exercises creation, insertion, lookup,
; iteration, removal, and destruction.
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

segment '__TEXT' readable executable notwritable      ; executable segment

section '__text' flags(TEXT_FLAGS) align 16           ; code section

include '../../source/macos/arm64/system.inc'         ; system interface
include '../../source/macos/arm64/malloc.inc'         ; memory allocator
include '../../source/macos/arm64/map.inc'            ; string map under test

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

; @brief   Counts map entries during iteration.
;
; @param   x0    value
; @param   x1    key string
; @param   x2    key length
; @param   x3    map entry
; @retval  None
count_callback:
  adr   x9, entry_count                               ; counter address
  ldr   x10, [x9]                                     ; load the counter
  add   x10, x10, #1                                  ; count the entry
  str   x10, [x9]                                     ; store the counter
  ret                                                 ; return to caller

; @brief   Reports a fatal allocation error.
;
; @param   None
; @retval  None
out_of_memory:
  mov   x0, #3                                        ; failure status
  call_import libc.exit                               ; exit the process

; @brief   Entry point for the string map test.
;
; @param   None
; @retval  None
start:
.start_Init:
  bl    system_init                                   ; initialize the system layer
.start_Create:
  mov   x0, #4                                        ; four hash bits
  bl    create_string_map                             ; create the map
  mov   x19, x0                                       ; keep the map
.start_Put_Alpha:
  mov   x0, x19                                       ; map
  adr   x1, key_alpha                                 ; key
  mov   x2, #6                                        ; key length
  mov   x3, #1                                        ; value
  bl    put_into_map                                  ; insert the entry
.start_Put_Beta:
  mov   x0, x19                                       ; map
  adr   x1, key_beta                                  ; key
  mov   x2, #5                                        ; key length
  mov   x3, #2                                        ; value
  bl    put_into_map                                  ; insert the entry
.start_Get_Alpha:
  mov   x21, #1                                       ; failure stage
  mov   x0, x19                                       ; map
  adr   x1, key_alpha                                 ; key
  mov   x2, #6                                        ; key length
  bl    get_from_map                                  ; look up the entry
  cmp   x0, #1                                        ; check the value
  bne   .start_Failed                                 ; branch on mismatch
  cbnz  x2, .start_Failed                             ; branch if not found
.start_Get_Missing:
  mov   x21, #2                                       ; failure stage
  mov   x0, x19                                       ; map
  adr   x1, key_missing                               ; key
  mov   x2, #8                                        ; key length
  bl    get_from_map                                  ; look up the entry
  cbz   x2, .start_Failed                             ; branch if found
.start_Iterate_First:
  mov   x21, #3                                       ; failure stage
  adr   x9, entry_count                               ; counter address
  str   xzr, [x9]                                     ; clear the counter
  mov   x0, x19                                       ; map
  adr   x1, count_callback                            ; callback
  bl    iterate_through_map                           ; visit every entry
  adr   x9, entry_count                               ; counter address
  ldr   x10, [x9]                                     ; load the counter
  cmp   x10, #2                                       ; check the count
  bne   .start_Failed                                 ; branch on mismatch
.start_Put_Gamma:
  mov   x0, x19                                       ; map
  adr   x1, key_gamma                                 ; key
  mov   x2, #6                                        ; key length
  mov   x3, #3                                        ; value
  bl    put_into_map                                  ; insert the entry
.start_Iterate_Second:
  mov   x21, #5                                       ; failure stage
  adr   x9, entry_count                               ; counter address
  str   xzr, [x9]                                     ; clear the counter
  mov   x0, x19                                       ; map
  adr   x1, count_callback                            ; callback
  bl    iterate_through_map                           ; visit every entry
  adr   x9, entry_count                               ; counter address
  ldr   x10, [x9]                                     ; load the counter
  cmp   x10, #3                                       ; check the count
  bne   .start_Failed                                 ; branch on mismatch
.start_Remove_Beta:
  mov   x0, x19                                       ; map
  adr   x1, key_beta                                  ; key
  mov   x2, #5                                        ; key length
  bl    remove_from_map                               ; remove the entry
.start_Get_Removed:
  mov   x21, #4                                       ; failure stage
  mov   x0, x19                                       ; map
  adr   x1, key_beta                                  ; key
  mov   x2, #5                                        ; key length
  bl    get_from_map                                  ; look up the entry
  cbz   x2, .start_Failed                             ; branch if found
.start_Destroy:
  mov   x0, x19                                       ; map
  bl    destroy_string_map                            ; destroy the map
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

key_alpha db 'alpha',0                                ; alpha key
key_beta db 'beta',0                                  ; beta key
key_gamma db 'gamma',0                                ; gamma key
key_missing db 'missing',0                            ; missing key
pass_message db 'map PASS',10,0                       ; success message
fail_message db 'map FAIL',10,0                       ; failure message

files dq ?                                            ; file table pointer
files_count dq ?                                      ; file table entry count
files_maximum_count dq ?                              ; file table capacity
malloc_freelist dq ?                                  ; allocator free list
entry_count dq ?                                      ; iteration counter
timestamp dq ?                                        ; startup timestamp
local_heap_available db ?                             ; local heap availability flag
path_buffer rb 1000h                                  ; path conversion buffer
local_heap rb LOCAL_HEAP_SIZE                         ; local allocation heap

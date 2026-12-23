; FILE: display_test.asm
;
; DESCRIPTION:
; AArch64 display buffer test. Exercises decimal conversion, buffered
; output, direct byte output, and trace bypass.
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
TRACE_DISPLAY = 2                                     ; display trace flag

segment '__TEXT' readable executable notwritable      ; executable segment

section '__text' flags(TEXT_FLAGS) align 16           ; code section

include '../../source/macos/arm64/types.inc'          ; shared engine types
include '../../source/macos/arm64/system.inc'         ; system interface
include '../../source/macos/arm64/malloc.inc'         ; memory allocator
include '../../source/macos/arm64/display.inc'        ; display buffer under test

; @brief   Grows the display buffer.
;
; @param   x0  current buffer
; @param   x1  requested capacity
; @retval  x0  new buffer
; @retval  x1  new capacity
grow_stack:
.grow_stack_Prologue:
  sub   sp, sp, #32                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the old buffer
  mov   x20, x1                                       ; keep the requested capacity
  add   x20, x20, #15                                 ; round up to a 16-byte boundary
  lsr   x20, x20, #4                                  ; drop the low bits
  lsl   x20, x20, #4                                  ; restore the alignment
  cbnz  x19, .grow_stack_Realloc                      ; branch if there is a buffer
  mov   x0, x20                                       ; requested size
  bl    malloc                                        ; allocate the buffer
  b     .grow_stack_Epilogue
.grow_stack_Realloc:
  mov   x0, x19                                       ; existing buffer
  mov   x1, x20                                       ; requested size
  bl    realloc                                       ; resize the buffer
.grow_stack_Epilogue:
  mov   x1, x20                                       ; return the capacity
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #32                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Fits a numeric value to a byte.
;
; @param   x0  destination
; @param   x1  requested size
; @param   x2  length-prefixed numeric data
; @retval  x0  zero on success, one on range error
fit_value:
  ldr   w3, [x2]                                      ; load the data length
  cbz   w3, .fit_value_Failed                         ; branch if there is no data
  add   x2, x2, #4                                    ; data address
  cmp   x1, #1                                        ; only byte fits are supported
  bne   .fit_value_Failed                             ; branch if the size is unsupported
  ldrb  w3, [x2]                                      ; load the value
  strb  w3, [x0]                                      ; store the byte
  mov   x0, #0                                        ; report success
  ret                                                 ; return to caller
.fit_value_Failed:
  mov   x0, #1                                        ; report a range error
  ret                                                 ; return to caller

; @brief   Reports an assembly error.
;
; @param   x0  error message
; @param   x1  formatting data
; @retval  None
register_error:
  mov   x0, #9                                        ; failure status
  call_import libc.exit                               ; exit the process

; @brief   Reports a fatal allocation error.
;
; @param   None
; @retval  None
out_of_memory:
  mov   x0, #3                                        ; failure status
  call_import libc.exit                               ; exit the process

; @brief   Entry point for the display test.
;
; @param   None
; @retval  None
start:
.start_Init:
  bl    system_init                                   ; initialize the system layer
.start_Test_Itoa:
  mov   x21, #1                                       ; failure stage
  mov   x0, #12345                                    ; number to convert
  bl    itoa                                          ; convert to decimal
  cmp   x1, #5                                        ; check the length
  bne   .start_Failed                                 ; branch on mismatch
  adr   x2, expected_digits                           ; expected digits
  mov   x3, #0                                        ; comparison index
.start_Itoa_Compare:
  cmp   x3, #5                                        ; check the length
  bhs   .start_Test_Display                           ; branch when done
  ldrb  w4, [x0, x3]                                  ; converted digit
  ldrb  w5, [x2, x3]                                  ; expected digit
  cmp   w4, w5                                        ; compare the digits
  bne   .start_Failed                                 ; branch on mismatch
  add   x3, x3, #1                                    ; advance the index
  b     .start_Itoa_Compare                           ; compare the next digit
.start_Test_Display:
  mov   x21, #2                                       ; failure stage
  adr   x0, string_hello                              ; first string
  bl    display_string_data                           ; append the string
  adr   x0, string_world                              ; second string
  bl    display_string_data                           ; append the string
  adr   x9, display_data_length                       ; used length
  ldr   x10, [x9]                                     ; load the used length
  cmp   x10, #11                                      ; check the length
  bne   .start_Failed                                 ; branch on mismatch
  adr   x9, display_buffer                            ; buffer address
  ldr   x11, [x9]                                     ; load the buffer
  adr   x12, expected_display                         ; expected text
  mov   x13, #0                                       ; comparison index
.start_Display_Compare:
  cmp   x13, #11                                      ; check the length
  bhs   .start_Show_Display                           ; branch when done
  ldrb  w14, [x11, x13]                               ; buffered byte
  ldrb  w15, [x12, x13]                               ; expected byte
  cmp   w14, w15                                      ; compare the bytes
  bne   .start_Failed                                 ; branch on mismatch
  add   x13, x13, #1                                  ; advance the index
  b     .start_Display_Compare                        ; compare the next byte
.start_Show_Display:
  bl    show_display_data                             ; print the buffer
  adr   x9, display_data_length                       ; used length
  str   xzr, [x9]                                     ; reset the used length
.start_Test_Byte:
  mov   x21, #3                                       ; failure stage
  adr   x0, number_data                               ; numeric data
  bl    display_single_byte_data                      ; append the byte
  adr   x9, display_data_length                       ; used length
  ldr   x10, [x9]                                     ; load the used length
  cmp   x10, #1                                       ; check the length
  bne   .start_Failed                                 ; branch on mismatch
  bl    show_display_data                             ; print the byte
  adr   x9, display_data_length                       ; used length
  str   xzr, [x9]                                     ; reset the used length
.start_Test_Trace:
  mov   x21, #4                                       ; failure stage
  adr   x9, trace_mode                                ; trace mode
  mov   w10, #TRACE_DISPLAY                           ; enable display tracing
  strb  w10, [x9]                                     ; store the trace mode
  adr   x0, string_trace                              ; trace string
  bl    display_string_data                           ; write directly
  adr   x9, display_data_length                       ; used length
  ldr   x10, [x9]                                     ; load the used length
  cbnz  x10, .start_Failed                            ; branch if the buffer changed
  adr   x9, trace_mode                                ; trace mode
  strb  wzr, [x9]                                     ; disable display tracing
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

include '../../source/macos/arm64/messages.inc'       ; assembler messages

open_mode db 'r',0                                    ; read mode
create_mode db 'w',0                                  ; write mode

expected_digits db '12345'                            ; expected decimal digits
expected_display db 'hello world'                     ; expected display text
string_hello dd 6
             db 'hello '                              ; length-prefixed string
string_world dd 5
             db 'world'                               ; length-prefixed string
string_trace dd 5
             db 'trace'                               ; length-prefixed string
number_data dd 1                                      ; numeric data length
            db 42                                     ; numeric data value
pass_message db 'display PASS',10,0                   ; success message
fail_message db 'display FAIL',10,0                   ; failure message

trace_mode db ?                                       ; trace mode flags
next_pass_needed db ?                                 ; another pass flag
display_data_length dq ?                              ; used display length
display_buffer dq ?                                   ; display buffer
display_buffer_length dq ?                            ; display buffer capacity
displayed_byte db ?                                   ; direct byte storage
temporary_value dq 4 dup ?                            ; scratch buffer
files dq ?                                            ; file table pointer
files_count dq ?                                      ; file table entry count
files_maximum_count dq ?                              ; file table capacity
malloc_freelist dq ?                                  ; allocator free list
timestamp dq ?                                        ; startup timestamp
local_heap_available db ?                             ; local heap availability flag
path_buffer rb 1000h                                  ; path conversion buffer
local_heap rb LOCAL_HEAP_SIZE                         ; local allocation heap

; FILE: errors_test.asm
;
; DESCRIPTION:
; AArch64 error handling test. Exercises error registration, message
; storage, pass suppression, and error discarding.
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
SOURCE_CALM = 3                                       ; CALM source type

segment '__TEXT' readable executable notwritable      ; executable segment

section '__text' flags(TEXT_FLAGS) align 16           ; code section

include '../../source/macos/arm64/types.inc'          ; shared engine types
include '../../source/macos/arm64/system.inc'         ; system interface
include '../../source/macos/arm64/malloc.inc'         ; memory allocator
include '../../source/macos/arm64/errors.inc'         ; error handling under test

; @brief   Copies a source context into a buffer.
;
; @param   x0  destination buffer
; @param   x1  source context
; @retval  x0  pointer past the copied context
clone_source_context:
  ldr   x2, [x1, SourceContext.number_of_entries]     ; load the entry count
  mov   x3, #sizeof.SourceEntry                       ; entry size
  mul   x2, x2, x3                                    ; entries size
  add   x2, x2, #sizeof.SourceContext                 ; include the header
  mov   x4, #0                                        ; copy index
.clone_source_context_Loop:
  cmp   x4, x2                                        ; check the size
  bhs   .clone_source_context_Done                    ; branch when copied
  ldrb  w5, [x1, x4]                                  ; load a source byte
  strb  w5, [x0, x4]                                  ; store the byte
  add   x4, x4, #1                                    ; advance the index
  b     .clone_source_context_Loop                    ; copy the next byte
.clone_source_context_Done:
  add   x0, x0, x2                                    ; advance past the copy
  ret                                                 ; return to caller

; @brief   Releases a source context.
;
; @param   x0  source context
; @retval  None
release_source_context:
  ret                                                 ; nothing to release in the test

; @brief   Reports a fatal allocation error.
;
; @param   None
; @retval  None
out_of_memory:
  mov   x0, #3                                        ; failure status
  call_import libc.exit                               ; exit the process

; @brief   Entry point for the error handling test.
;
; @param   None
; @retval  None
start:
.start_Init:
  bl    system_init                                   ; initialize the system layer
  adr   x9, maximum_number_of_errors                  ; error limit address
  mov   x10, #10                                      ; error limit
  str   x10, [x9]                                     ; store the error limit
.start_Context:
  adr   x9, context_buffer                            ; context buffer
  str   xzr, [x9, SourceContext.number_of_entries]    ; no source entries
  adr   x10, source_context                           ; context storage
  str   x9, [x10]                                     ; store the context
  adr   x9, test_line                                 ; test line
  adr   x10, line_start                               ; line start storage
  str   x9, [x10]                                     ; store the line start
  add   x9, x9, #test_line.length                     ; line end
  adr   x10, line_end                                 ; line end storage
  str   x9, [x10]                                     ; store the line end
.start_Register:
  mov   x21, #1                                       ; failure stage
  adr   x0, test_message                              ; error message
  mov   x1, #0                                        ; no formatting data
  bl    register_error                                ; register the error
  cbz   x0, .start_Failed                             ; branch on error
  mov   x19, x0                                       ; keep the error record
  adr   x9, first_error                               ; error list
  ldr   x10, [x9]                                     ; first error
  cmp   x19, x10                                      ; check the linkage
  bne   .start_Failed                                 ; branch on mismatch
.start_Check_Message:
  mov   x21, #2                                       ; failure stage
  ldr   x10, [x19, Error.message]                     ; stored message
  adr   x11, test_message                             ; expected message
  cmp   x10, x11                                      ; compare the pointers
  bne   .start_Failed                                 ; branch on mismatch
.start_Check_Length:
  mov   x21, #3                                       ; failure stage
  ldr   x10, [x19, Error.preprocessed_length]         ; stored length
  cmp   x10, #test_line.length                        ; compare the length
  bne   .start_Failed                                 ; branch on mismatch
.start_Check_Data:
  mov   x21, #4                                       ; failure stage
  ldr   x12, [x19, Error.preprocessed_data]           ; stored text
  mov   x13, #0                                       ; comparison index
.start_Check_Data_Loop:
  cmp   x13, #test_line.length                        ; check the length
  bhs   .start_Discard                                ; branch when done
  adr   x14, test_line                                ; expected text
  ldrb  w15, [x14, x13]                               ; expected byte
  ldrb  w16, [x12, x13]                               ; stored byte
  cmp   w15, w16                                      ; compare the bytes
  bne   .start_Failed                                 ; branch on mismatch
  add   x13, x13, #1                                  ; advance the index
  b     .start_Check_Data_Loop                        ; compare the next byte
.start_Discard:
  mov   x21, #5                                       ; failure stage
  bl    discard_errors                                ; discard the errors
  adr   x9, first_error                               ; error list
  ldr   x10, [x9]                                     ; first error
  cbnz  x10, .start_Failed                            ; branch if not cleared
.start_Next_Pass:
  mov   x21, #6                                       ; failure stage
  adr   x9, next_pass_needed                          ; pass flag
  mov   w10, #1                                       ; request another pass
  strb  w10, [x9]                                     ; store the pass flag
  adr   x0, test_message                              ; error message
  mov   x1, #0                                        ; no formatting data
  bl    register_error                                ; register the error
  cbnz  x0, .start_Failed                             ; branch if it was registered
  adr   x9, next_pass_needed                          ; pass flag
  strb  wzr, [x9]                                     ; clear the pass flag
.start_Second_Error:
  mov   x21, #7                                       ; failure stage
  adr   x0, test_message                              ; error message
  mov   x1, #0                                        ; no formatting data
  bl    register_error                                ; register the error
  cbz   x0, .start_Failed                             ; branch on error
  bl    discard_errors                                ; discard the errors
  adr   x9, first_error                               ; error list
  ldr   x10, [x9]                                     ; first error
  cbnz  x10, .start_Failed                            ; branch if not cleared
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

test_message db 'test error',0                        ; test error message
test_line db 'mov x0, 1',10                           ; test source line
test_line.length = $ - test_line                      ; test line length
pass_message db 'errors PASS',10,0                    ; success message
fail_message db 'errors FAIL',10,0                    ; failure message

next_pass_needed db ?                                 ; another pass flag
message_volatile db ?                                 ; volatile message flag
error_line_start dq ?                                 ; error line start
error_line_end dq ?                                   ; error line end
line_start dq ?                                       ; current line start
line_end dq ?                                         ; current line end
number_of_line_embeddings dq ?                        ; line embedding count
line_embeddings dq ?                                  ; line embedding table
error_symbol dq ?                                     ; error symbol
first_error dq ?                                      ; first error record
maximum_number_of_errors dq ?                         ; error limit
source_context dq ?                                   ; current source context
calm_instruction_number dq ?                          ; CALM instruction number
calm_preprocessed_source dq ?                         ; CALM source text
preprocessing_workspace Workspace                     ; preprocessing workspace
calm_preprocessed_source_offset dq ?                  ; CALM source offset
context_buffer rb 100h                                ; source context buffer
files dq ?                                            ; file table pointer
files_count dq ?                                      ; file table entry count
files_maximum_count dq ?                              ; file table capacity
malloc_freelist dq ?                                  ; allocator free list
timestamp dq ?                                        ; startup timestamp
local_heap_available db ?                             ; local heap availability flag
path_buffer rb 1000h                                  ; path conversion buffer
local_heap rb LOCAL_HEAP_SIZE                         ; local allocation heap

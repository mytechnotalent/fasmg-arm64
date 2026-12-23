; FILE: 00_hello.asm
;
; DESCRIPTION:
; AArch64 macOS Hello World. Exercises the ARM64 Mach-O output path and
; the AAPCS64 calling convention on Apple Silicon.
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

import write,'_write',\
       exit,'_exit'                                   ; imported libc functions

TEXT_FLAGS = S_ATTR_PURE_INSTRUCTIONS+S_ATTR_SOME_INSTRUCTIONS ; code attributes

segment '__TEXT' readable executable notwritable      ; executable segment

section '__text' flags(TEXT_FLAGS) align 16           ; code section

; @brief   Entry point for the Hello World example.
;
; @details Writes a message to standard output and exits with status zero.
;
; @param   None
; @retval  None
start:
.start_Write_Message:
  ccall write,1,message,message.length                ; write message to stdout
.start_Exit:
  ccall exit,0                                        ; exit with status zero

segment '__DATA' readable writable notexecutable      ; writable data segment

section '__data' align 8                              ; data section

message db 'hello from native arm64 macos',10         ; message text and newline
message.length = $ - message                          ; message length in bytes

; FILE: console_test.asm
;
; DESCRIPTION:
; AArch64 console display test. Exercises error message formatting and
; symbol name composition.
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
ERR_CUSTOM = 1                                        ; custom error flag
NAME_CASESENSITIVE = 0                                ; case-sensitive name
NAME_NUMERIC = 2                                      ; numeric name
NAME_ABSTRACT = 3                                     ; abstract name
NAMESPACE_CALM = 10h                                  ; CALM namespace
NAMESPACE_LOCAL = 20h                                 ; local namespace
SOURCE_FILE = 0                                       ; file source type
SOURCE_MEMORY = 1                                     ; memory source type
SOURCE_MACRO = 2                                      ; macro source type
SOURCE_CALM = 3                                       ; CALM source type
TRACE_ERROR_STACK = 1                                 ; stack trace flag
TRACE_DISPLAY = 2                                     ; display trace flag
SRCF_PREPROCESSED = 1                                 ; preprocessed source flag

segment '__TEXT' readable executable notwritable      ; executable segment

section '__text' flags(TEXT_FLAGS) align 16           ; code section

include '../../source/macos/arm64/types.inc'          ; shared engine types
include '../../source/macos/arm64/system.inc'         ; system interface
include '../../source/macos/arm64/malloc.inc'         ; memory allocator
include '../../source/macos/arm64/display.inc'        ; display buffer
include '../../source/macos/arm64/console.inc'        ; console display under test

; @brief   Reserves workspace space.
;
; @param   x0  workspace
; @param   x1  requested size
; @retval  None
reserve_workspace:
  ret                                                 ; the test buffer is large enough

convert_number_back:
  ret                                                 ; not exercised by this test

; @brief   Grows the display buffer.
;
; @param   x0  current buffer
; @param   x1  requested capacity
; @retval  x0  new buffer
; @retval  x1  new capacity
grow_stack:
  ret                                                 ; not exercised by this test

; @brief   Fits a numeric value to a byte.
;
; @param   x0  destination
; @param   x1  requested size
; @param   x2  numeric data
; @retval  x0  range error
fit_value:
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

; @brief   Entry point for the console test.
;
; @param   None
; @retval  None
start:
.start_Init:
  bl    system_init                                   ; initialize the system layer
.start_Workspace:
  adr   x9, identifier_workspace                      ; workspace address
  adr   x10, workspace_buffer                         ; workspace buffer
  str   x10, [x9, Workspace.memory_start]             ; store the start
  add   x10, x10, #400h                               ; workspace end
  str   x10, [x9, Workspace.memory_end]               ; store the end
.start_Tree:
  adr   x19, root_parent                              ; parent root
  strb  wzr, [x19, SymbolTree_Root.flags]             ; clear the flags
  str   xzr, [x19, SymbolTree_Root.parent_branch]     ; no parent
  adr   x19, foliage_parent                           ; parent foliage
  mov   w10, #NAME_CASESENSITIVE                      ; case-sensitive name
  strb  w10, [x19, SymbolTree_Foliage.name_kind]      ; store the name kind
  mov   x10, #3                                       ; name length
  str   x10, [x19, SymbolTree_Foliage.name_length]    ; store the name length
  adr   x10, name_bar                                 ; name data
  str   x10, [x19, SymbolTree_Foliage.name_data]      ; store the name data
  adr   x10, root_parent                              ; parent root
  str   x10, [x19, SymbolTree_Foliage.root]           ; store the owning root
  adr   x19, root_child                               ; child root
  strb  wzr, [x19, SymbolTree_Root.flags]             ; clear the flags
  adr   x10, foliage_parent                           ; parent foliage
  str   x10, [x19, SymbolTree_Root.parent_branch]     ; store the parent
  adr   x19, foliage_child                            ; child foliage
  mov   w10, #NAME_CASESENSITIVE                      ; case-sensitive name
  strb  w10, [x19, SymbolTree_Foliage.name_kind]      ; store the name kind
  mov   x10, #3                                       ; name length
  str   x10, [x19, SymbolTree_Foliage.name_length]    ; store the name length
  adr   x10, name_foo                                 ; name data
  str   x10, [x19, SymbolTree_Foliage.name_data]      ; store the name data
  adr   x10, root_child                               ; child root
  str   x10, [x19, SymbolTree_Foliage.root]           ; store the owning root
  adr   x19, leaf                                     ; symbol leaf
  adr   x10, foliage_child                            ; child foliage
  str   x10, [x19, SymbolTree_Leaf.branch]            ; store the foliage
.start_Message_Symbol:
  adr   x19, message_error                            ; error record
  str   xzr, [x19, Error.flags]                       ; clear the flags
  adr   x10, message_symbol_format                    ; message text
  str   x10, [x19, Error.message]                     ; store the message
  adr   x10, leaf                                     ; symbol leaf
  str   x10, [x19, Error.symbol]                      ; store the symbol
  mov   x0, x19                                       ; error record
  bl    show_error_message                            ; display the message
.start_Message_String:
  adr   x19, message_error                            ; error record
  adr   x10, message_string_format                    ; message text
  str   x10, [x19, Error.message]                     ; store the message
  adr   x10, substitute_text                          ; substitution text
  str   x10, [x19, Error.symbol]                      ; store the text
  mov   x0, x19                                       ; error record
  bl    show_error_message                            ; display the message
.start_Line_Content:
  adr   x19, line_entry                               ; source entry
  mov   w10, #SOURCE_MEMORY                           ; memory source
  strb  w10, [x19, SourceEntry.type]                  ; store the type
  adr   x10, line_stream                              ; token stream
  str   x10, [x19, SourceEntry.text]                  ; store the text
  str   xzr, [x19, SourceEntry.line_offset]           ; no line offset
  str   xzr, [x19, SourceEntry.number_of_attached_lines] ; no attached lines
  mov   x0, x19                                       ; source entry
  bl    show_line_content                             ; display the line
.start_Show_Errors:
  adr   x19, message_error                            ; error record
  str   xzr, [x19, Error.flags]                       ; clear the flags
  adr   x10, error_oops                               ; message text
  str   x10, [x19, Error.message]                     ; store the message
  str   xzr, [x19, Error.preprocessed_length]         ; no preprocessed text
  str   xzr, [x19, Error.next]                        ; single error
  mov   x10, #1                                       ; one source entry
  str   x10, [x19, #sizeof.Error]                     ; store the entry count
  add   x20, x19, #sizeof.Error                       ; context address
  add   x20, x20, #sizeof.SourceContext               ; first entry address
  mov   w10, #SOURCE_MEMORY                           ; memory source
  strb  w10, [x20, SourceEntry.type]                  ; store the type
  adr   x10, substitute_text                          ; source name
  str   x10, [x20, SourceEntry.name]                  ; store the name
  str   xzr, [x20, SourceEntry.name_length]           ; ASCIIZ name
  mov   x10, #7                                       ; line number
  str   x10, [x20, SourceEntry.line_number]           ; store the line number
  adr   x10, line_stream_simple                       ; simple token stream
  str   x10, [x20, SourceEntry.text]                  ; store the text
  str   xzr, [x20, SourceEntry.line_offset]           ; no line offset
  str   xzr, [x20, SourceEntry.number_of_attached_lines] ; no attached lines
  adr   x9, first_error                               ; error list
  str   x19, [x9]                                     ; store the error
  bl    show_errors                                   ; display the error
  adr   x9, first_error                               ; error list
  str   xzr, [x9]                                     ; clear the error list
.start_Exit:
  mov   x0, #0                                        ; success status
  call_import libc.exit                               ; exit the process

segment '__DATA' readable writable notexecutable      ; writable data segment

section '__data' align 8                              ; data section

include '../../source/macos/arm64/messages.inc'       ; assembler messages

open_mode db 'r',0                                    ; read mode
create_mode db 'w',0                                  ; write mode

name_bar db 'bar'                                     ; parent symbol name
name_foo db 'foo'                                     ; child symbol name
message_symbol_format db 'bad %i here',0              ; symbol message format
message_string_format db 'value %s',0                 ; string message format
substitute_text db 'text',0                           ; substitution text
source_unit db 'unit',0                               ; source name
error_oops db 'oops',0                                ; error message
line_stream_simple db 'h','i',0                       ; simple token stream

root_parent SymbolTree_Root                           ; parent symbol tree root
foliage_parent SymbolTree_Foliage                     ; parent symbol foliage
root_child SymbolTree_Root                            ; child symbol tree root
foliage_child SymbolTree_Foliage                      ; child symbol foliage
leaf SymbolTree_Leaf                                  ; symbol leaf
message_error rb 200                                  ; error record buffer
line_stream db 'a','b',1Ah                            ; token stream: basic chars
            dd 2                                      ; name length
            db 'x','y'                                ; name text
            dd 0,0,0                                  ; name hashes
            db 22h                                    ; string token
            dd 3                                      ; string length
            db "q'z"                                  ; string content
            db 0Ah,0                                  ; end of line
line_entry SourceEntry                                ; source entry for the line
identifier_workspace Workspace                        ; identifier workspace
number_of_lines dq ?                                  ; attached line count
preprocessed_text_end dq ?                            ; preprocessed text end
last_source_entry dq ?                                ; last source entry
first_error dq ?                                      ; first error record
trace_mode db ?                                       ; trace mode flags
next_pass_needed db ?                                 ; another pass flag
display_data_length dq ?                              ; used display length
display_buffer dq ?                                   ; display buffer
display_buffer_length dq ?                            ; display buffer capacity
displayed_byte db ?                                   ; direct byte storage
temporary_value dq 4 dup ?                            ; scratch buffer
last_file_source_entry dq ?                           ; last file source entry
workspace_buffer rb 400h                              ; workspace buffer
files dq ?                                            ; file table pointer
files_count dq ?                                      ; file table entry count
files_maximum_count dq ?                              ; file table capacity
malloc_freelist dq ?                                  ; allocator free list
timestamp dq ?                                        ; startup timestamp
local_heap_available db ?                             ; local heap availability flag
path_buffer rb 1000h                                  ; path conversion buffer
local_heap rb LOCAL_HEAP_SIZE                         ; local allocation heap

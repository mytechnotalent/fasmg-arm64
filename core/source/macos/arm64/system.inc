; FILE: system.inc
;
; DESCRIPTION:
; AArch64 macOS system interface for fasmg. Provides file I/O, memory
; allocation, console output, and environment access through libSystem.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 23, 2026
; UPDATE DATE: December 23, 2026

; @brief   Calls an imported library function through its local stub.
;
; @param   target imported symbol
; @retval  None
macro call_import target
  adr   x9, target                                    ; load the stub address
  blr   x9                                            ; call the stub
end macro

LINE_FEED = 0Ah                                       ; newline character
VALLOC_MINIMUM_SIZE = 100000h                         ; minimum allocation size

; @brief   Initializes the system interface.
;
; @details Records the current time and marks the local heap as available.
;
; @param   None
; @retval  None
system_init:
.system_init_Prologue:
  sub   sp, sp, #16                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
.system_init_Get_Time:
  adr   x0, timestamp                                 ; time storage address
  call_import libc.time                               ; read the current time
.system_init_Enable_Local_Heap:
  adr   x0, local_heap_available                      ; local heap flag address
  mov   w1, #1                                        ; mark the heap available
  strb  w1, [x0]                                      ; store the heap flag
.system_init_Epilogue:
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #16                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Shuts down the system interface.
;
; @param   None
; @retval  None
system_shutdown:
  ret                                                 ; return to caller

; @brief   Converts a path to macOS form in the global path buffer.
;
; @details Copies the source path into path_buffer, replacing every
;          backslash with a forward slash.
;
; @param   x0  ASCIIZ source path
; @retval  x0  pointer to path_buffer, or zero when the path is too long
adapt_path:
.adapt_path_Copy:
  adr   x1, path_buffer                               ; destination buffer
  mov   w2, #0                                        ; destination index
.adapt_path_Copy_Loop:
  cmp   w2, #1000h                                    ; check the buffer limit
  bhs  .adapt_path_Too_Long                           ; branch if the buffer is full
  ldrb  w3, [x0, x2]                                  ; load the source character
  cmp   w3, #5Ch                                      ; is it a backslash?
  bne  .adapt_path_Store                              ; branch if not
  mov   w3, #2Fh                                      ; convert to a forward slash
.adapt_path_Store:
  strb  w3, [x1, x2]                                  ; store the destination character
  add   w2, w2, #1                                    ; advance the index
  cbnz  w3, .adapt_path_Copy_Loop                     ; loop until the terminator
  mov   x0, x1                                        ; return the buffer address
  ret                                                 ; return to caller
.adapt_path_Too_Long:
  mov   x0, #0                                        ; report an invalid path
  ret                                                 ; return to caller

; @brief   Opens a file for reading.
;
; @param   x0  ASCIIZ path
; @retval  x0  file handle, or -1 on error
open:
.open_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
.open_Adapt_Path:
  bl    adapt_path                                    ; convert the path for macOS
  cbz   x0, .open_Failed                              ; branch if the path is invalid
.open_Fopen:
  adr   x1, open_mode                                 ; load the open mode
  call_import libc.fopen                              ; open the file for reading
  cbz   x0, .open_Failed                              ; branch if fopen failed
  mov   x19, x0                                       ; keep the FILE pointer
.open_Load_Table:
  adr   x20, files                                    ; file table address
  ldr   x21, [x20]                                    ; load the file table pointer
  adr   x20, files_count                              ; file count address
  ldr   x23, [x20]                                    ; load the file count (handle)
  adr   x20, files_maximum_count                      ; maximum count address
  ldr   x22, [x20]                                    ; load the maximum count
  cmp   x23, x22                                      ; check the table capacity
  bhs  .open_Grow_Files_Buffer                        ; branch if the table is full
.open_Store_Entry:
  str   x19, [x21, x23, lsl #3]                       ; store the FILE pointer
  adr   x0, files_count                               ; file count address
  add   x1, x23, #1                                   ; next file count
  str   x1, [x0]                                      ; store the next file count
  mov   x0, x23                                       ; return the handle
  b     .open_Epilogue                                ; return the handle
.open_Grow_Files_Buffer:
  mov   x24, #16                                      ; default capacity
  cbz   x21, .open_Allocate_Table                     ; branch if no table yet
  lsl   x24, x22, #1                                  ; double the capacity
  cmp   x24, #16                                      ; enforce the minimum
  bhs  .open_Allocate_Table                           ; branch if large enough
  mov   x24, #16                                      ; enforce the minimum
.open_Allocate_Table:
  lsl   x1, x24, #3                                   ; bytes for the entries
  mov   x0, x21                                       ; existing table pointer
  cbnz  x0, .open_Realloc_Table                       ; branch if resizing
  mov   x0, x1                                        ; bytes to allocate
  bl    malloc                                        ; allocate the file table
  b     .open_Table_Ready                             ; store the new table
.open_Realloc_Table:
  bl    realloc                                       ; resize the file table
.open_Table_Ready:
  adr   x1, files                                     ; file table address
  str   x0, [x1]                                      ; store the new table pointer
  adr   x1, files_maximum_count                       ; maximum count address
  str   x24, [x1]                                     ; store the new capacity
  mov   x21, x0                                       ; keep the new table pointer
  b     .open_Store_Entry                             ; store the file entry
.open_Failed:
  mvn   x0, xzr                                       ; report an error
.open_Epilogue:
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #64                                   ; release the stack frame
  ret                                                 ; return to caller


; @brief   Creates a file for writing.
;
; @param   x0  ASCIIZ path
; @retval  x0  file handle, or -1 on error
create:
.create_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
.create_Adapt_Path:
  bl    adapt_path                                    ; convert the path for macOS
  cbz   x0, .create_Failed                            ; branch if the path is invalid
.create_Fopen:
  adr   x1, create_mode                               ; load the create mode
  call_import libc.fopen                              ; create the file for writing
  cbz   x0, .create_Failed                            ; branch if fopen failed
  mov   x19, x0                                       ; keep the FILE pointer
.create_Load_Table:
  adr   x20, files                                    ; file table address
  ldr   x21, [x20]                                    ; load the file table pointer
  adr   x20, files_count                              ; file count address
  ldr   x23, [x20]                                    ; load the file count (handle)
  adr   x20, files_maximum_count                      ; maximum count address
  ldr   x22, [x20]                                    ; load the maximum count
  cmp   x23, x22                                      ; check the table capacity
  bhs  .create_Grow_Files_Buffer                      ; branch if the table is full
.create_Store_Entry:
  str   x19, [x21, x23, lsl #3]                       ; store the FILE pointer
  adr   x0, files_count                               ; file count address
  add   x1, x23, #1                                   ; next file count
  str   x1, [x0]                                      ; store the next file count
  mov   x0, x23                                       ; return the handle
  b     .create_Epilogue                              ; return the handle
.create_Grow_Files_Buffer:
  mov   x24, #16                                      ; default capacity
  cbz   x21, .create_Allocate_Table                   ; branch if no table yet
  lsl   x24, x22, #1                                  ; double the capacity
  cmp   x24, #16                                      ; enforce the minimum
  bhs  .create_Allocate_Table                         ; branch if large enough
  mov   x24, #16                                      ; enforce the minimum
.create_Allocate_Table:
  lsl   x1, x24, #3                                   ; bytes for the entries
  mov   x0, x21                                       ; existing table pointer
  cbnz  x0, .create_Realloc_Table                     ; branch if resizing
  mov   x0, x1                                        ; bytes to allocate
  bl    malloc                                        ; allocate the file table
  b     .create_Table_Ready                           ; store the new table
.create_Realloc_Table:
  bl    realloc                                       ; resize the file table
.create_Table_Ready:
  adr   x1, files                                     ; file table address
  str   x0, [x1]                                      ; store the new table pointer
  adr   x1, files_maximum_count                       ; maximum count address
  str   x24, [x1]                                     ; store the new capacity
  mov   x21, x0                                       ; keep the new table pointer
  b     .create_Store_Entry                           ; store the file entry
.create_Failed:
  mvn   x0, xzr                                       ; report an error
.create_Epilogue:
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #64                                   ; release the stack frame
  ret                                                 ; return to caller


; @brief   Writes bytes to a file.
;
; @param   x0  file handle
; @param   x1  data address
; @param   x2  number of bytes
; @retval  x0  zero on success, -1 on error
write:
.write_Prologue:
  sub   sp, sp, #32                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  mov   x19, x1                                       ; keep the data address
  mov   x20, x2                                       ; keep the byte count
.write_Load_Stream:
  adr   x3, files                                     ; file table address
  ldr   x3, [x3]                                      ; load the file table pointer
  ldr   x3, [x3, x0, lsl #3]                          ; load the FILE pointer
.write_Fwrite:
  mov   x0, x19                                       ; data address
  mov   x1, #1                                        ; element size
  mov   x2, x20                                       ; element count
  call_import libc.fwrite                             ; write the bytes
  cmp   x0, x20                                       ; check the written count
  bne  .write_Failed                                  ; branch if the write was short
  mov   x0, #0                                        ; report success
  b     .write_Epilogue                               ; return the status
.write_Failed:
  mvn   x0, xzr                                       ; report an error
.write_Epilogue:
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #32                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Reads bytes from a file.
;
; @param   x0  file handle
; @param   x1  buffer address
; @param   x2  number of bytes
; @retval  x0  zero on success, -1 on error
read:
.read_Prologue:
  sub   sp, sp, #32                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  mov   x19, x1                                       ; keep the buffer address
  mov   x20, x2                                       ; keep the byte count
.read_Load_Stream:
  adr   x3, files                                     ; file table address
  ldr   x3, [x3]                                      ; load the file table pointer
  ldr   x3, [x3, x0, lsl #3]                          ; load the FILE pointer
.read_Fread:
  mov   x0, x19                                       ; buffer address
  mov   x1, #1                                        ; element size
  mov   x2, x20                                       ; element count
  call_import libc.fread                              ; read the bytes
  cmp   x0, x20                                       ; check the read count
  bne  .read_Failed                                   ; branch if the read was short
  mov   x0, #0                                        ; report success
  b     .read_Epilogue                                ; return the status
.read_Failed:
  mvn   x0, xzr                                       ; report an error
.read_Epilogue:
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #32                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Closes a file.
;
; @param   x0  file handle
; @retval  None
close:
.close_Prologue:
  sub   sp, sp, #16                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
.close_Load_Stream:
  adr   x1, files                                     ; file table address
  ldr   x1, [x1]                                      ; load the file table pointer
  ldr   x0, [x1, x0, lsl #3]                          ; load the FILE pointer
.close_Fclose:
  call_import libc.fclose                             ; close the file
.close_Epilogue:
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #16                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Moves the file position and returns the new offset.
;
; @param   x0  file handle
; @param   x1  offset
; @param   x2  whence (0 = start, 1 = current, 2 = end)
; @retval  x0  new offset, or -1 on error
lseek:
.lseek_Prologue:
  sub   sp, sp, #32                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  mov   x20, x1                                       ; keep the offset
.lseek_Load_Stream:
  adr   x1, files                                     ; file table address
  ldr   x1, [x1]                                      ; load the file table pointer
  ldr   x19, [x1, x0, lsl #3]                         ; load the FILE pointer
.lseek_Fseek:
  mov   x0, x19                                       ; FILE pointer
  mov   x1, x20                                       ; offset
  call_import libc.fseek                              ; move the file position
  cbnz  x0, .lseek_Failed                             ; branch if fseek failed
.lseek_Tell:
  mov   x0, x19                                       ; FILE pointer
  call_import libc.ftell                              ; read the file position
  mvn   x1, xzr                                       ; failure sentinel
  cmp   x0, x1                                        ; check for failure
  bne  .lseek_Epilogue                                ; branch if the position is valid
.lseek_Failed:
  mvn   x0, xzr                                       ; report an error
.lseek_Epilogue:
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #32                                   ; release the stack frame
  ret                                                 ; return to caller


; @brief   Returns the timestamp recorded at startup.
;
; @param   None
; @retval  x0  timestamp
get_timestamp:
  adr   x0, timestamp                                 ; timestamp address
  ldr   x0, [x0]                                      ; load the timestamp
  ret                                                 ; return to caller

; @brief   Writes a string to standard output.
;
; @param   x0  string address
; @param   x1  string length, zero for an ASCIIZ string
; @retval  None
display_string:
.display_string_Prologue:
  sub   sp, sp, #32                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the string address
  mov   x20, x1                                       ; keep the string length
  cbnz  x20, .display_string_Write                    ; branch if the length is known
.display_string_Measure:
  mov   x20, #0                                       ; reset the length
.display_string_Measure_Loop:
  ldrb  w0, [x19, x20]                                ; load a character
  add   x20, x20, #1                                  ; count the character
  cbnz  w0, .display_string_Measure_Loop              ; loop until the terminator
  sub   x20, x20, #1                                  ; drop the terminator
.display_string_Write:
  mov   x0, #1                                        ; standard output
  mov   x1, x19                                       ; string address
  mov   x2, x20                                       ; string length
  call_import libc.write                              ; write the string
.display_string_Epilogue:
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #32                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Writes a string to standard error.
;
; @param   x0  string address
; @param   x1  string length, zero for an ASCIIZ string
; @retval  None
display_error_string:
.display_error_string_Prologue:
  sub   sp, sp, #32                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the string address
  mov   x20, x1                                       ; keep the string length
  cbnz  x20, .display_error_string_Write              ; branch if the length is known
.display_error_string_Measure:
  mov   x20, #0                                       ; reset the length
.display_error_string_Measure_Loop:
  ldrb  w0, [x19, x20]                                ; load a character
  add   x20, x20, #1                                  ; count the character
  cbnz  w0, .display_error_string_Measure_Loop        ; loop until the terminator
  sub   x20, x20, #1                                  ; drop the terminator
.display_error_string_Write:
  mov   x0, #2                                        ; standard error
  mov   x1, x19                                       ; string address
  mov   x2, x20                                       ; string length
  call_import libc.write                              ; write the string
.display_error_string_Epilogue:
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #32                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Reads an environment variable into a buffer.
;
; @param   x0  ASCIIZ variable name
; @param   x1  destination buffer
; @param   x2  buffer size
; @retval  x0  value length including the terminator
get_environment_variable:
.get_environment_variable_Prologue:
  sub   sp, sp, #32                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  mov   x19, x1                                       ; keep the buffer address
  mov   x20, x2                                       ; keep the buffer size
  call_import libc.getenv                             ; look up the name
  cbz   x0, .get_environment_variable_Missing         ; branch if it is not defined
.get_environment_variable_Copy:
  mov   w3, #0                                        ; reset the index
.get_environment_variable_Copy_Loop:
  ldrb  w4, [x0, x3]                                  ; load a character
  cmp   x3, x20                                       ; check the buffer size
  bhs  .get_environment_variable_Next                 ; branch if the buffer is full
  strb  w4, [x19, x3]                                 ; store the character
.get_environment_variable_Next:
  add   w3, w3, #1                                    ; advance the index
  cbnz  w4, .get_environment_variable_Copy_Loop       ; loop until the terminator
  mov   x0, x3                                        ; return the length
  b     .get_environment_variable_Epilogue            ; return the length
.get_environment_variable_Missing:
  mov   x0, #1                                        ; report a missing variable
  cbz   x20, .get_environment_variable_Epilogue       ; branch if the buffer is empty
  mov   w1, #0                                        ; terminator
  strb  w1, [x19]                                     ; clear the buffer
.get_environment_variable_Epilogue:
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #32                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Allocates zero-filled memory.
;
; @details Uses the local heap for the first allocation when it is large
;          enough, otherwise maps anonymous memory through mmap.
;
; @param   x0  requested minimum size
; @retval  x0  allocated block, or zero on failure
; @retval  x1  allocated size, or zero on failure
valloc:
.valloc_Prologue:
  sub   sp, sp, #32                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the requested size
  mov   x1, #VALLOC_MINIMUM_SIZE                      ; minimum allocation size
  cmp   x19, x1                                       ; check the minimum size
  bhs  .valloc_Round                                  ; branch if it is large enough
  mov   x19, #VALLOC_MINIMUM_SIZE                     ; enforce the minimum size
.valloc_Round:
  add   x19, x19, #0FFF                               ; round up to a page
  mov   x1, #0FFF                                     ; page mask
  bic   x19, x19, x1                                  ; clear the low bits
.valloc_Check_Local_Heap:
  adr   x0, local_heap_available                      ; local heap flag address
  ldrb  w1, [x0]                                      ; load the heap flag
  cbz   w1, .valloc_Mmap                              ; branch if the heap is used
  mov   x2, #LOCAL_HEAP_SIZE                          ; local heap size
  cmp   x19, x2                                       ; check the request size
  bhi  .valloc_Mmap                                   ; branch if the heap is too small
  mov   w1, #0                                        ; clear the heap flag
  strb  w1, [x0]                                      ; store the heap flag
  adr   x0, local_heap                                ; local heap address
  mov   x1, #LOCAL_HEAP_SIZE                          ; local heap size
  b     .valloc_Epilogue                              ; return the allocation
.valloc_Mmap:
  mov   x0, #0                                        ; let the kernel choose
  mov   x1, x19                                       ; requested size
  mov   x2, #3                                        ; PROT_READ | PROT_WRITE
  mov   x3, #1000h                                    ; MAP_ANON
  add   x3, x3, #2                                    ; MAP_PRIVATE
  mvn   x4, xzr                                       ; no file descriptor
  mov   x5, #0                                        ; no file offset
  call_import libc.mmap                               ; map anonymous memory
  mvn   x1, xzr                                       ; failure sentinel
  cmp   x0, x1                                        ; check for failure
  beq  .valloc_Failed                                 ; branch on failure
  mov   x1, x19                                       ; return the size
  b     .valloc_Epilogue                              ; return the size
.valloc_Failed:
  mov   x0, #0                                        ; report failure
  mov   x1, #0                                        ; report failure
.valloc_Epilogue:
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #32                                   ; release the stack frame
  ret                                                 ; return to caller

; FILE: reader.inc
;
; DESCRIPTION:
; AArch64 source reader for fasmg. Implements the file and source caches
; and the tokenizer that converts source text into the token stream.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 23, 2026
; UPDATE DATE: December 23, 2026

; note:
;  all external input must stay unchanged in subsequent passes of the
;  assembly; for this reason all data read from files is permanently cached
;  (source texts are cached in tokenized form)

struct FileData
  length dq ?                                         ; file length
  cache dq ?                                          ; pointer to FileCache
ends

struct FileCache
  offset dq ?                                         ; file offset of cached data
  length dq ?                                         ; cached data length
  next dq ?                                           ; next cache entry
ends

; @brief   Reads and tokenizes a source file.
;
; @details Looks the path up in the source cache. On a miss the file is
;          opened, read, tokenized, and stored in the cache.
;
; @param   x0  source path
; @retval  x0  tokenized source, zero when the file was not found
; @retval  x1  source path in persistent storage
read_source:
.read_source_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the source path
.read_source_Check_Cache:
  adr   x0, file_source_cache                         ; source cache address
  ldr   x0, [x0]                                      ; source cache map
  mov   x1, x19                                       ; source path
  mov   x2, #0                                        ; ASCIIZ length
  bl    get_from_map                                  ; look the path up
  cbz   x2, .read_source_Cached                       ; branch if it was found
  b     .read_source_File                             ; otherwise read the file
.read_source_Cached:
  mvn   x1, xzr                                       ; failure sentinel
  cmp   x0, x1                                        ; check the cached value
  beq   .read_source_Erroneous                        ; branch if the file was bad
  b     .read_source_Epilogue                         ; return the cached source
.read_source_File:
  mov   x0, x19                                       ; source path
  bl    open                                          ; open the source file
  mvn   x1, xzr                                       ; failure sentinel
  cmp   x0, x1                                        ; check the handle
  beq   .read_source_Not_Found                        ; branch if the file is missing
  mov   x20, x0                                       ; keep the file handle
.read_source_Measure:
  mov   x0, x20                                       ; file handle
  mov   x1, #0                                        ; offset
  mov   x2, #2                                        ; whence: end of file
  bl    lseek                                         ; measure the file length
  mvn   x1, xzr                                       ; failure sentinel
  cmp   x0, x1                                        ; check the result
  beq   .read_source_Error                            ; branch on error
  mov   x21, x0                                       ; keep the file length
  mov   x0, x20                                       ; file handle
  mov   x1, #0                                        ; offset
  mov   x2, #0                                        ; whence: start of file
  bl    lseek                                         ; rewind the file
  mvn   x1, xzr                                       ; failure sentinel
  cmp   x0, x1                                        ; check the result
  beq   .read_source_Error                            ; branch on error
  add   x21, x21, #1                                  ; include the terminator
  bcs   .read_source_Out_Of_Memory                    ; branch on overflow
  adr   x1, source_text_length                        ; length storage
  str   x21, [x1]                                     ; store the length
  mov   x0, x21                                       ; requested size
  bl    malloc                                        ; allocate the text buffer
  mov   x22, x0                                       ; keep the text buffer
  adr   x1, source_text                               ; text storage
  str   x22, [x1]                                     ; store the text buffer
  sub   x1, x21, #1                                   ; last byte offset
  strb  wzr, [x22, x1]                                ; terminate the text
.read_source_Read:
  mov   x0, x20                                       ; file handle
  mov   x1, x22                                       ; text buffer
  sub   x2, x21, #1                                   ; byte count
  bl    read                                          ; read the source text
  cbnz  x0, .read_source_Error                        ; branch on error
  mov   x0, x20                                       ; file handle
  bl    close                                         ; close the source file
.read_source_Tokenize:
  mov   x0, x22                                       ; source text
  bl    tokenize_source                               ; tokenize the source
  mov   x0, x22                                       ; source text
  bl    mfree                                         ; release the text buffer
.read_source_Cache:
  adr x3, tokenization_buffer                         ; token buffer address
  ldr   x3, [x3]                                      ; tokenized source
  adr   x0, file_source_cache                         ; source cache address
  ldr   x0, [x0]                                      ; source cache map
  mov   x1, x19                                       ; source path
  mov   x2, #0                                        ; ASCIIZ length
  bl    put_into_map                                  ; cache the tokenized source
  adr   x0, tokenization_buffer                       ; token buffer address
  ldr   x0, [x0]                                      ; return the tokenized source
  mov   x1, x19                                       ; return the path
  b     .read_source_Epilogue                         ; return the result
.read_source_Not_Found:
  adr   x0, file_source_cache                         ; source cache address
  ldr   x0, [x0]                                      ; source cache map
  mov   x1, x19                                       ; source path
  mov   x2, #0                                        ; ASCIIZ length
  mov   x3, #0                                        ; cache the miss
  bl    put_into_map                                  ; remember the miss
  mov   x0, #0                                        ; report a missing file
  mov   x1, x19                                       ; return the path
  b     .read_source_Epilogue                         ; return the result
.read_source_Error:
  mvn   x3, xzr                                       ; error marker
  adr   x0, file_source_cache                         ; source cache address
  ldr   x0, [x0]                                      ; source cache map
  mov   x1, x19                                       ; source path
  mov   x2, #0                                        ; ASCIIZ length
  bl    put_into_map                                  ; remember the error
.read_source_Erroneous:
  mov   x0, x19                                       ; source path
  adr   x1, error_reading_file                        ; error message
  bl    register_error                                ; report the error
  adr   x0, zero_value                                ; return the zero value
  mov   x1, x19                                       ; return the path
  b     .read_source_Epilogue                         ; return the result
.read_source_Out_Of_Memory:
  bl    out_of_memory                                 ; report a fatal error
.read_source_Epilogue:
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #64                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Tokenizes an in-memory source string.
;
; @details Looks the text up in the memory source cache. On a miss the text
;          is tokenized and cached.
;
; @param   x0  ASCIIZ source string
; @retval  x0  tokenized source
; @retval  x1  source text in persistent storage
use_source:
.use_source_Prologue:
  sub   sp, sp, #48                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the source text
.use_source_Measure:
  mov   x20, #0                                       ; text length
.use_source_Measure_Loop:
  ldrb  w1, [x19, x20]                                ; load a character
  add   x20, x20, #1                                  ; count the character
  cbnz  w1, .use_source_Measure_Loop                  ; loop until the terminator
  adr   x0, source_text_length                        ; length storage
  str   x20, [x0]                                     ; store the length
.use_source_Check_Cache:
  adr   x0, memory_source_cache                       ; memory cache address
  ldr   x0, [x0]                                      ; memory cache map
  mov   x1, x19                                       ; source text
  mov   x2, x20                                       ; text length
  bl    get_from_map                                  ; look the text up
  cbz   x2, .use_source_Epilogue                      ; branch if it was found
.use_source_Adapt:
  adr   x0, source_text                               ; text storage
  str   x19, [x0]                                     ; store the source text
  mov   x0, x19                                       ; source text
  bl    tokenize_source                               ; tokenize the source
.use_source_Cache:
  adr   x3, tokenization_buffer                       ; token buffer address
  ldr   x3, [x3]                                      ; tokenized source
  adr   x0, memory_source_cache                       ; memory cache address
  ldr   x0, [x0]                                      ; memory cache map
  mov   x1, x19                                       ; source text
  mov   x2, x20                                       ; text length
  bl    put_into_map                                  ; cache the tokenized source
  adr   x0, tokenization_buffer                       ; token buffer address
  ldr   x0, [x0]                                      ; return the tokenized source
  mov   x1, x19                                       ; return the source text
.use_source_Epilogue:
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #48                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Tokenizes the text stored in source_text.
;
; @details Produces the internal token stream: character tokens, string
;          tokens, and name tokens with their hashes.
;
; @param   None
; @retval  None
tokenize_source:
.tokenize_source_Prologue:
  sub   sp, sp, #96                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  stp   x25, x26, [sp, #64]                           ; save callee-saved registers
  stp   x27, x28, [sp, #80]                           ; save callee-saved registers
  adr   x25, characters                               ; character table address
  adr   x19, source_text                              ; text storage address
  ldr   x19, [x19]                                    ; source text
  adr   x20, source_text_length                       ; length storage address
  ldr   x20, [x20]                                    ; source text length
.tokenize_source_Allocate:
  lsl   x0, x20, #1                                   ; worst-case expansion
  add   x0, x0, #18                                   ; reserve the token headers
  bl    malloc_growable                               ; allocate the token buffer
  mov   x21, x0                                       ; keep the buffer
  mov   x22, x1                                       ; keep the buffer size
  adr   x2, tokenization_buffer                       ; buffer storage
  str   x21, [x2]                                     ; store the buffer
  adr   x2, tokenization_buffer_length                ; size storage
  str   x22, [x2]                                     ; store the size
  add   x2, x21, x22                                  ; end of the buffer
  sub   x2, x2, x19                                   ; relative to the input
  sub   x2, x2, x20                                   ; reserve the remaining input
  adr   x3, buffer_end_offset                         ; offset storage
  str   x2, [x3]                                      ; store the end offset
  mov   x23, x19                                      ; input cursor
  mov   x24, x21                                      ; output cursor
  adr   x2, last_token                                ; last token storage
  mov   w3, #0Ah                                      ; start of line marker
  strb  w3, [x2]                                      ; initialize the last token
.tokenize_source_Loop:
  adr   x0, buffer_end_offset                         ; offset storage
  ldr   x0, [x0]                                      ; end offset
  add   x0, x0, x23                                   ; relative to the cursor
  sub   x0, x0, x24                                   ; remaining space
  cmp   x0, #18                                       ; check the reserve
  bhs   .tokenize_source_Reserve_Ok                   ; branch if enough space
.tokenize_source_Grow:
  sub   x1, x23, x19                                  ; consumed input
  adr   x2, source_text_length                        ; length storage
  ldr   x2, [x2]                                      ; source length
  adr   x3, tokenization_buffer_length                ; size storage
  ldr   x3, [x3]                                      ; buffer size
  mul   x2, x2, x3                                    ; proportional target
  udiv  x2, x2, x1                                    ; scale by the remaining input
  add   x2, x2, #18                                   ; reserve the headers
  adr   x9, tokenization_buffer                       ; buffer storage
  ldr   x0, [x9]                                      ; current buffer
  mov   x1, x2                                        ; requested size
  bl    realloc                                       ; resize the buffer
  adr   x9, tokenization_buffer                       ; buffer storage
  ldr   x10, [x9]                                     ; old buffer
  sub   x24, x24, x10                                 ; rebase the output cursor
  add   x24, x24, x0                                  ; apply the new buffer
  str   x0, [x9]                                      ; store the new buffer
  adr   x9, tokenization_buffer_length                ; size storage
  str   x1, [x9]                                      ; store the new size
  add   x10, x0, x1                                   ; end of the buffer
  sub   x10, x10, x19                                 ; relative to the input
  sub   x10, x10, x20                                 ; reserve the remaining input
  adr   x9, buffer_end_offset                         ; offset storage
  str   x10, [x9]                                     ; store the end offset
.tokenize_source_Reserve_Ok:
  ldrb  w26, [x23]                                    ; load the next character
  add   x23, x23, #1                                  ; advance the input
  ldrb  w27, [x25, x26]                               ; classify the character
  cmp   w27, #20h                                     ; is it a control character?
  beq   .tokenize_source_Control_Character            ; branch if it is
  cbnz  w27, .tokenize_source_Make_Name_Token         ; branch if it is a name character
.tokenize_source_Character_Token:
  strb  w26, [x24]                                    ; store the character token
  add   x24, x24, #1                                  ; advance the output
  adr   x9, last_token                                ; last token storage
  strb  w26, [x9]                                     ; remember the token
  b     .tokenize_source_Loop                         ; process the next character
.tokenize_source_Make_String_Token:
  mov   w10, w26                                      ; keep the quote character
  mov   w2, #22h                                      ; string token marker
  strb  w2, [x24]                                     ; store the marker
  adr   x9, last_token                                ; last token storage
  strb  w2, [x9]                                      ; remember the token
  add   x24, x24, #5                                  ; reserve the header
  mov   x28, #0                                       ; string length
.tokenize_source_Copy_String:
  ldrb  w26, [x23]                                    ; load a character
  cmp   w26, #0Dh                                     ; carriage return?
  beq   .tokenize_source_Broken_String                ; branch if it is
  cmp   w26, #0Ah                                     ; line feed?
  beq   .tokenize_source_Broken_String                ; branch if it is
  cmp   w26, #1Ah                                     ; token marker?
  beq   .tokenize_source_Broken_String                ; branch if it is
  cbz   w26, .tokenize_source_Broken_String           ; branch at the terminator
  add   x23, x23, #1                                  ; advance the input
  cmp   w26, w10                                      ; closing quote?
  bne   .tokenize_source_Copy_String_Character        ; branch if not
  ldrb  w2, [x23]                                     ; load the next character
  cmp   w2, w26                                       ; doubled quote?
  bne   .tokenize_source_Finish_String_Token          ; branch if not
  add   x23, x23, #1                                  ; skip the escaped quote
.tokenize_source_Copy_String_Character:
  strb  w26, [x24, x28]                               ; store the character
  add   x28, x28, #1                                  ; count the character
  b     .tokenize_source_Copy_String                  ; copy the next character
.tokenize_source_Broken_String:
  sub   x9, x24, #5                                   ; header address
  mov   w2, #27h                                      ; broken string marker
  strb  w2, [x9]                                      ; mark the string broken
.tokenize_source_Finish_String_Token:
  sub   x9, x24, #4                                   ; length field address
  str   w28, [x9]                                     ; store the string length
  add   x24, x24, x28                                 ; advance past the string
  b     .tokenize_source_Loop                         ; process the next character
.tokenize_source_Make_Name_Token:
  cmp   w26, #22h                                     ; double quote?
  beq   .tokenize_source_Make_String_Token            ; branch if it is
  cmp   w26, #27h                                     ; single quote?
  beq   .tokenize_source_Make_String_Token            ; branch if it is
  mov   w2, #1Ah                                      ; name token marker
  strb  w2, [x24]                                     ; store the marker
  adr   x9, last_token                                ; last token storage
  strb  w2, [x9]                                      ; remember the token
  add   x24, x24, #5                                  ; reserve the header
  mov   x28, #0                                       ; name length
  movz  w2, FNV_OFFSET and 0FFFFh                     ; FNV offset, low half
  movk  w2, (FNV_OFFSET shr 16) and 0FFFFh, lsl 16    ; FNV offset, high half
  movz  w5, FNV_PRIME and 0FFFFh                      ; FNV prime, low half
  movk  w5, (FNV_PRIME shr 16) and 0FFFFh, lsl 16     ; FNV prime, high half
  mov   w3, w2                                        ; second hash seed
.tokenize_source_Hash_Name:
  strb  w26, [x24, x28]                               ; store the name character
  add   x28, x28, #1                                  ; count the character
  eor   w2, w2, w26                                   ; mix the character
  eor   w3, w3, w27                                   ; mix the classification
  mul   w2, w2, w5                                    ; multiply by the prime
  mul   w3, w3, w5                                    ; multiply by the prime
  ldrb  w26, [x23]                                    ; load the next character
  add   x23, x23, #1                                  ; advance the input
  ldrb  w27, [x25, x26]                               ; classify the character
  cmp   w27, #20h                                     ; is it a control character?
  beq   .tokenize_source_Finish_Name_Token            ; branch if it is
  cbnz  w27, .tokenize_source_Hash_Name               ; hash the next name character
.tokenize_source_Finish_Name_Token:
  sub   x9, x24, #4                                   ; length field address
  str   w28, [x9]                                     ; store the name length
  add   x24, x24, x28                                 ; advance past the name
  str   w2, [x24]                                     ; store the first hash
  str   w3, [x24, #4]                                 ; store the second hash
  str   wzr, [x24, #8]                                ; clear the reserved word
  add   x24, x24, #12                                 ; advance past the hash block
  cmp   w27, #20h                                     ; is it a control character?
  bne   .tokenize_source_Character_Token              ; branch if it is punctuation
.tokenize_source_Control_Character:
  cmp   w26, #20h                                     ; space?
  beq   .tokenize_source_Whitespace                   ; branch if it is
  cmp   w26, #9                                       ; tab?
  beq   .tokenize_source_Whitespace                   ; branch if it is
  adr   x9, last_token                                ; last token storage
  ldrb  w2, [x9]                                      ; load the last token
  cmp   w2, #20h                                      ; was it a space?
  beq   .tokenize_source_Mark_End_Of_Line             ; branch if it was
  add   x24, x24, #1                                  ; reserve the line marker
.tokenize_source_Mark_End_Of_Line:
  sub   x9, x24, #1                                   ; marker address
  mov   w2, #0Ah                                      ; line marker
  strb  w2, [x9]                                      ; store the line marker
  adr   x9, last_token                                ; last token storage
  strb  w2, [x9]                                      ; remember the marker
  cmp   w26, #0Dh                                     ; carriage return?
  beq   .tokenize_source_Cr                           ; branch if it is
  cmp   w26, #0Ah                                     ; line feed?
  beq   .tokenize_source_Lf                           ; branch if it is
.tokenize_source_Finish:
  strb  wzr, [x24]                                    ; terminate the token stream
  add   x24, x24, #1                                  ; include the terminator
  adr   x9, tokenization_buffer                       ; buffer storage
  ldr   x0, [x9]                                      ; current buffer
  sub   x1, x24, x0                                   ; final length
  bl    realloc                                       ; shrink the buffer
  adr   x9, tokenization_buffer                       ; buffer storage
  str   x0, [x9]                                      ; store the buffer
  adr   x9, tokenization_buffer_length                ; size storage
  str   x1, [x9]                                      ; store the size
  b     .tokenize_source_Epilogue                     ; return to the caller
.tokenize_source_Cr:
  ldrb  w2, [x23]                                     ; load the next character
  cmp   w2, #0Ah                                      ; line feed follows?
  bne   .tokenize_source_Loop                         ; branch if not
  add   x23, x23, #1                                  ; skip the pair
  b     .tokenize_source_Loop                         ; process the next character
.tokenize_source_Lf:
  ldrb  w2, [x23]                                     ; load the next character
  cmp   w2, #0Dh                                      ; carriage return precedes?
  bne   .tokenize_source_Loop                         ; branch if not
  add   x23, x23, #1                                  ; skip the pair
  b     .tokenize_source_Loop                         ; process the next character
.tokenize_source_Whitespace:
  adr   x9, last_token                                ; last token storage
  ldrb  w2, [x9]                                      ; load the last token
  cmp   w2, #0Ah                                      ; at the start of a line?
  beq   .tokenize_source_Loop                         ; branch if it is
  cmp   w2, #20h                                      ; after a space?
  beq   .tokenize_source_Loop                         ; branch if it is
  mov   w2, #20h                                      ; space token
  strb  w2, [x24]                                     ; store the space
  add   x24, x24, #1                                  ; advance the output
  strb  w2, [x9]                                      ; remember the token
  b     .tokenize_source_Loop                         ; process the next character
.tokenize_source_Epilogue:
  ldp   x27, x28, [sp, #80]                           ; restore callee-saved registers
  ldp   x25, x26, [sp, #64]                           ; restore callee-saved registers
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #96                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Obtains the metadata of a file.
;
; @details Looks the path up in the file data cache, opening the file once
;          to measure its length when it is not cached.
;
; @param   x0  file path
; @retval  x0  FileData, zero when the file was not found
; @retval  x1  file path in persistent storage
get_file_data:
.get_file_data_Prologue:
  sub   sp, sp, #48                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the file path
.get_file_data_Check_Cache:
  adr   x0, file_data_cache                           ; data cache address
  ldr   x0, [x0]                                      ; data cache map
  mov   x1, x19                                       ; file path
  mov   x2, #0                                        ; ASCIIZ length
  bl    get_from_map                                  ; look the path up
  cbz   x2, .get_file_data_Epilogue                   ; branch if it was found
.get_file_data_Open:
  mov   x0, x19                                       ; file path
  bl    open                                          ; open the file
  mvn   x1, xzr                                       ; failure sentinel
  cmp   x0, x1                                        ; check the handle
  beq   .get_file_data_Not_Found                      ; branch if the file is missing
  mov   x20, x0                                       ; keep the file handle
.get_file_data_Allocate:
  mov   x0, #sizeof.FileData                          ; metadata size
  bl    malloc_fixed                                  ; allocate the metadata
  mov   x21, x0                                       ; keep the metadata
.get_file_data_Measure:
  mov   x0, x20                                       ; file handle
  mov   x1, #0                                        ; offset
  mov   x2, #2                                        ; whence: end of file
  bl    lseek                                         ; measure the file length
  mvn   x1, xzr                                       ; failure sentinel
  cmp   x0, x1                                        ; check the result
  beq   .get_file_data_Not_Seekable                   ; branch on error
  str   x0, [x21, FileData.length]                    ; store the file length
  mov   x0, x20                                       ; file handle
  bl    close                                         ; close the file
  str   xzr, [x21, FileData.cache]                    ; no cached data yet
.get_file_data_Cache:
  adr   x0, file_data_cache                           ; data cache address
  ldr   x0, [x0]                                      ; data cache map
  mov   x1, x19                                       ; file path
  mov   x2, #0                                        ; ASCIIZ length
  mov   x3, x21                                       ; metadata
  bl    put_into_map                                  ; cache the metadata
  mov   x0, x21                                       ; return the metadata
  mov   x1, x19                                       ; return the path
  b     .get_file_data_Epilogue                       ; return the result
.get_file_data_Not_Seekable:
  mov   x0, x20                                       ; file handle
  bl    close                                         ; close the file
.get_file_data_Not_Found:
  adr   x0, file_data_cache                           ; data cache address
  ldr   x0, [x0]                                      ; data cache map
  mov   x1, x19                                       ; file path
  mov   x2, #0                                        ; ASCIIZ length
  mov   x3, #0                                        ; cache the miss
  bl    put_into_map                                  ; remember the miss
  mov   x0, #0                                        ; report a missing file
  mov   x1, x19                                       ; return the path
.get_file_data_Epilogue:
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #48                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Reads data from a file through its cache.
;
; @param   x0  file path
; @param   x1  FileData
; @param   x2  destination buffer
; @retval  x0  zero on success, one on error
read_file_data:
.read_file_data_Prologue:
  sub   sp, sp, #80                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  stp   x25, x26, [sp, #64]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the file path
  mov   x20, x1                                       ; keep the metadata
  mov   x21, x2                                       ; keep the buffer
  adr   x9, file_data                                 ; metadata storage
  str   x20, [x9]                                     ; store the metadata
  add   x9, x20, #FileData.cache                      ; cache field address
  adr   x10, file_cache_pointer                       ; cache pointer storage
  str   x9, [x10]                                     ; store the cache field address
  ldr   x22, [x9]                                     ; load the first cache entry
.read_file_data_Loop:
  adr   x9, data_length                               ; length storage
  ldr   x23, [x9]                                     ; load the remaining length
  cbz   x23, .read_file_data_Success                  ; branch when done
  cbnz  x22, .read_file_data_From_Cache               ; branch if a cache entry exists
  b     .read_file_data_New_Trailing                  ; otherwise extend the cache
.read_file_data_From_Cache:
  adr   x9, file_offset                               ; offset storage
  ldr   x24, [x9]                                     ; load the file offset
  ldr   x25, [x22, FileCache.offset]                  ; load the cache offset
  cmp   x24, x25                                      ; check the cache start
  blo   .read_file_data_New_Entry                     ; branch if the cache starts later
  sub   x26, x24, x25                                 ; offset within the cache
  ldr   x25, [x22, FileCache.length]                  ; load the cache length
  sub   x25, x25, x26                                 ; bytes available
  cmp   x25, #0                                       ; check the available bytes
  bls   .read_file_data_Next_Entry                    ; branch if none
  cmp   x23, x25                                      ; clamp to the remaining length
  bhs   .read_file_data_Length_Ok                     ; branch if enough
  mov   x25, x23                                      ; clamp the copy length
.read_file_data_Length_Ok:
  adr   x9, data_length                               ; length storage
  ldr   x10, [x9]                                     ; load the remaining length
  sub   x10, x10, x25                                 ; count the copied bytes
  str   x10, [x9]                                     ; store the remaining length
  adr   x9, file_offset                               ; offset storage
  ldr   x10, [x9]                                     ; load the file offset
  add   x10, x10, x25                                 ; advance the offset
  str   x10, [x9]                                     ; store the file offset
  add   x9, x22, #sizeof.FileCache                    ; cache data address
  add   x9, x9, x26                                   ; apply the offset within the cache
  mov   x10, #0                                       ; copy index
.read_file_data_Copy:
  cmp   x10, x25                                      ; check the copy length
  bhs   .read_file_data_Copy_Done                     ; branch when done
  ldrb  w11, [x9, x10]                                ; load a byte
  strb  w11, [x21, x10]                               ; store the byte
  add   x10, x10, #1                                  ; count the byte
  b     .read_file_data_Copy                          ; copy the next byte
.read_file_data_Copy_Done:
  add   x21, x21, x25                                 ; advance the destination
.read_file_data_Next_Entry:
  add   x9, x22, #FileCache.next                      ; next field address
  adr   x10, file_cache_pointer                       ; cache pointer storage
  str   x9, [x10]                                     ; store the next field address
  ldr   x22, [x9]                                     ; load the next cache entry
  b     .read_file_data_Loop                          ; continue with the next entry
.read_file_data_New_Trailing:
  ldr   x25, [x20, FileData.length]                   ; load the file length
  adr   x9, file_offset                               ; offset storage
  ldr   x10, [x9]                                     ; load the file offset
  cmp   x25, x10                                      ; check for the end of the file
  bne   .read_file_data_Measure_Gap                   ; branch if not at the end
  mov   x0, #1                                        ; report a read error
  b     .read_file_data_Epilogue                      ; return the status
.read_file_data_New_Entry:
  ldr   x25, [x22, FileCache.offset]                  ; load the cache offset
.read_file_data_Measure_Gap:
  adr   x9, file_offset                               ; offset storage
  ldr   x10, [x9]                                     ; load the file offset
  lsr   x11, x10, #12                                 ; page of the file offset
  lsl   x11, x11, #12                                 ; page-aligned offset
  sub   x25, x25, x11                                 ; gap between the cache and the offset
  adr   x9, data_length                               ; length storage
  ldr   x23, [x9]                                     ; load the remaining length
  cmp   x25, x23                                      ; check the gap size
  bls   .read_file_data_Read_Into_Cache               ; branch if the gap is enough
.read_file_data_Compute_Aligned_Length:
  lsl   x10, x10, #52                                 ; keep the low twelve bits
  lsr   x10, x10, #52                                 ; keep the low twelve bits
  add   x10, x10, x23                                 ; include the remaining length
  sub   x10, x10, #1                                  ; round up to a page
  lsr   x10, x10, #12                                 ; count the pages
  add   x10, x10, #1                                  ; include the partial page
  lsl   x10, x10, #12                                 ; bytes to read
  cmp   x10, x25                                      ; compare with the gap
  bhs   .read_file_data_Read_Into_Cache               ; branch if the gap is smaller
  mov   x25, x10                                      ; use the aligned length
.read_file_data_Read_Into_Cache:
  add   x0, x25, #sizeof.FileCache                    ; cache entry size
  bl    malloc_fixed                                  ; allocate the cache entry
  mov   x24, x0                                       ; keep the cache entry
  adr   x9, file_cache_pointer                        ; cache pointer storage
  ldr   x10, [x9]                                     ; load the pointer slot
  ldr   x11, [x10]                                    ; load the previous entry
  str   x24, [x10]                                    ; link the new entry
  str   x11, [x24, FileCache.next]                    ; link the previous entry
  str   x25, [x24, FileCache.length]                  ; store the data length
  adr   x9, file_offset                               ; offset storage
  ldr   x10, [x9]                                     ; load the file offset
  lsr   x10, x10, #12                                 ; page of the offset
  lsl   x10, x10, #12                                 ; page-aligned offset
  str   x10, [x24, FileCache.offset]                  ; store the cache offset
  mov   x0, x19                                       ; file path
  bl    open                                          ; open the file
  mvn   x1, xzr                                       ; failure sentinel
  cmp   x0, x1                                        ; check the handle
  beq   .read_file_data_Access_Error                  ; branch on error
  mov   x26, x0                                       ; keep the file handle
  mov   x1, x10                                       ; reuse the aligned offset
  adr   x9, file_offset                               ; offset storage
  ldr   x1, [x9]                                      ; load the file offset
  lsr   x1, x1, #12                                   ; page of the offset
  lsl   x1, x1, #12                                   ; page-aligned offset
  mov   x2, #0                                        ; whence: start of file
  bl    lseek                                         ; move to the cache start
  mvn   x1, xzr                                       ; failure sentinel
  cmp   x0, x1                                        ; check the result
  beq   .read_file_data_Close_Error                   ; branch on error
  mov   x0, x26                                       ; file handle
  add   x1, x24, #sizeof.FileCache                    ; cache data address
  ldr   x2, [x24, FileCache.length]                   ; data length
  bl    read                                          ; read the cache data
  cbnz  x0, .read_file_data_Close_Error               ; branch on error
  mov   x0, x26                                       ; file handle
  bl    close                                         ; close the file
  mov   x22, x24                                      ; use the new cache entry
  b     .read_file_data_Loop                          ; continue with the cache
.read_file_data_Close_Error:
  mov   x0, x26                                       ; file handle
  bl    close                                         ; close the file
.read_file_data_Access_Error:
  mov   x0, #1                                        ; report a read error
  b     .read_file_data_Epilogue                      ; return the status
.read_file_data_Success:
  mov   x0, #0                                        ; report success
.read_file_data_Epilogue:
  ldp   x25, x26, [sp, #64]                           ; restore callee-saved registers
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #80                                   ; release the stack frame
  ret                                                 ; return to caller

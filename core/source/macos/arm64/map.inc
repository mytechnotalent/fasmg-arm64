; FILE: map.inc
;
; DESCRIPTION:
; AArch64 string map for fasmg. Implements a chained hash map used
; primarily by the source cache.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 23, 2026
; UPDATE DATE: December 23, 2026

MAP_BLOCK_SIZE = 1000h                                ; size of a map entry block
MAP_BLOCK_DATA = 10h                                  ; usable offset inside a block

struct Map
  hash_mask dq ?                                      ; mask for the hash bits
  linked_blocks dq ?                                  ; first entry block
  free_space dq ?                                     ; next free entry
  free_space_length dq ?                              ; bytes left in the block
ends

struct MapEntry
  name dq ?                                           ; persistent key string
  name_length dq ?                                    ; key length
  value dq ?                                          ; stored value
  next_entry dq ?                                     ; next entry in the bucket
ends

; @brief   Creates a string map.
;
; @param   x0  number of hash bits
; @retval  x0  new map
create_string_map:
.create_string_map_Prologue:
  sub   sp, sp, #48                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  mov   x20, x0                                       ; keep the hash bits
  mov   x19, #1                                       ; one bucket
  lsl   x19, x19, x20                                 ; number of buckets
.create_string_map_Allocate:
  lsl   x0, x19, #3                                   ; bytes for the bucket array
  add   x0, x0, #sizeof.Map                           ; include the map header
  bl    malloc_fixed                                  ; allocate the map
  mov   x21, x0                                       ; keep the map
  sub   x1, x19, #1                                   ; hash mask
  str   x1, [x21, Map.hash_mask]                      ; store the hash mask
.create_string_map_Clear_Buckets:
  add   x0, x21, #sizeof.Map                          ; bucket array address
  mov   x1, x19                                       ; bucket count
.create_string_map_Clear_Loop:
  cbz   x1, .create_string_map_Allocate_Block         ; branch when cleared
  str   xzr, [x0]                                     ; clear the bucket
  add   x0, x0, #8                                    ; advance the bucket
  sub   x1, x1, #1                                    ; count the bucket
  b     .create_string_map_Clear_Loop                 ; clear the next bucket
.create_string_map_Allocate_Block:
  mov   x0, #MAP_BLOCK_SIZE                           ; block size
  bl    malloc_fixed                                  ; allocate the first block
  str   x0, [x21, Map.linked_blocks]                  ; link the block
  str   xzr, [x0]                                     ; terminate the block chain
  add   x0, x0, #MAP_BLOCK_DATA                       ; usable block data
  str   x0, [x21, Map.free_space]                     ; store the free space
  mov   x1, #MAP_BLOCK_SIZE-MAP_BLOCK_DATA            ; free space length
  str   x1, [x21, Map.free_space_length]              ; store the free length
.create_string_map_Epilogue:
  mov   x0, x21                                       ; return the map
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #48                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Destroys a string map.
;
; @param   x0  map to destroy
; @retval  None
destroy_string_map:
.destroy_string_map_Prologue:
  sub   sp, sp, #32                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the map
  ldr   x20, [x19, Map.linked_blocks]                 ; load the first block
  mov   x0, x19                                       ; map address
  bl    mfree                                         ; release the map
.destroy_string_map_Loop:
  cbz   x20, .destroy_string_map_Epilogue             ; branch when done
  mov   x19, x20                                      ; keep the block
  ldr   x20, [x19]                                    ; load the next block
  mov   x0, x19                                       ; block address
  bl    mfree                                         ; release the block
  b     .destroy_string_map_Loop                      ; release the next block
.destroy_string_map_Epilogue:
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #32                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Computes the FNV hash of a string.
;
; @param   x0  string address
; @param   x1  string length, zero for an ASCIIZ string
; @retval  x0  string length, including the terminator for ASCIIZ
; @retval  x1  32-bit hash
hash_string:
  movz  w2, 9DC5h                                     ; FNV offset basis, low half
  movk  w2, 811Ch, lsl 16                             ; FNV offset basis, high half
  movz  w3, 0193h                                     ; FNV prime, low half
  movk  w3, 0100h, lsl 16                             ; FNV prime, high half
  cbz   x1, .hash_string_Asciiz                       ; branch for an ASCIIZ string
  mov   x4, x1                                        ; keep the length
.hash_string_Known_Loop:
  ldrb  w5, [x0]                                      ; load a character
  add   x0, x0, #1                                    ; advance the string
  eor   w2, w2, w5                                    ; mix the character
  mul   w2, w2, w3                                    ; multiply by the prime
  subs  x4, x4, #1                                    ; count the character
  bne   .hash_string_Known_Loop                       ; hash the next character
  mov   x0, x1                                        ; return the length
  mov   x1, x2                                        ; return the hash
  ret                                                 ; return to caller
.hash_string_Asciiz:
  mov   x4, #0                                        ; reset the length
.hash_string_Asciiz_Loop:
  ldrb  w5, [x0, x4]                                  ; load a character
  eor   w2, w2, w5                                    ; mix the character
  mul   w2, w2, w3                                    ; multiply by the prime
  add   x4, x4, #1                                    ; count the character
  cbnz  w5, .hash_string_Asciiz_Loop                  ; hash the next character
  mov   x0, x4                                        ; return the length
  mov   x1, x2                                        ; return the hash
  ret                                                 ; return to caller

; @brief   Looks up a string in a map.
;
; @param   x0  map
; @param   x1  string address
; @param   x2  string length, zero for an ASCIIZ string
; @retval  x0  stored value
; @retval  x1  persistent key string
; @retval  x2  zero when found, one when not found
get_from_map:
.get_from_map_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the map
  mov   x20, x1                                       ; keep the string
  mov   x21, x2                                       ; keep the length
  mov   x0, x20                                       ; string address
  mov   x1, x21                                       ; string length
  bl    hash_string                                   ; compute the hash
  ldr   x2, [x19, Map.hash_mask]                      ; load the hash mask
  and   x1, x1, x2                                    ; select the bucket
  add   x2, x19, #sizeof.Map                          ; bucket array address
  ldr   x23, [x2, x1, lsl #3]                         ; load the bucket entry
  cbz   x23, .get_from_map_Not_Found                  ; branch if the bucket is empty
.get_from_map_Find:
  ldr   x3, [x23, MapEntry.name]                      ; load the key pointer
  cbz   x3, .get_from_map_Next                        ; branch if the entry is free
  ldr   x4, [x23, MapEntry.name_length]               ; load the key length
  cmp   x4, x21                                       ; compare the lengths
  bne   .get_from_map_Next                            ; branch if they differ
  mov   x5, #0                                        ; comparison index
.get_from_map_Compare:
  cmp   x5, x21                                       ; check the compared length
  bhs   .get_from_map_Found                           ; branch when equal
  ldrb  w6, [x20, x5]                                 ; load the search character
  ldrb  w7, [x3, x5]                                  ; load the stored character
  cmp   w6, w7                                        ; compare the characters
  bne   .get_from_map_Next                            ; branch if they differ
  add   x5, x5, #1                                    ; advance the index
  b     .get_from_map_Compare                         ; compare the next character
.get_from_map_Found:
  mov   x1, x3                                        ; return the key string
  ldr   x0, [x23, MapEntry.value]                     ; return the value
  mov   x2, #0                                        ; report success
  b     .get_from_map_Epilogue                        ; return the result
.get_from_map_Next:
  ldr   x23, [x23, MapEntry.next_entry]               ; load the next entry
  cbnz  x23, .get_from_map_Find                       ; branch if there is one
.get_from_map_Not_Found:
  mov   x0, #0                                        ; no value
  mov   x1, #0                                        ; no key
  mov   x2, #1                                        ; report failure
.get_from_map_Epilogue:
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #64                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Inserts or updates a string in a map.
;
; @param   x0  map
; @param   x1  string address
; @param   x2  string length, zero for an ASCIIZ string
; @param   x3  value to store
; @retval  None
put_into_map:
.put_into_map_Prologue:
  sub   sp, sp, #80                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  stp   x25, x26, [sp, #64]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the map
  mov   x20, x1                                       ; keep the string
  mov   x21, x2                                       ; keep the length
  mov   x22, x3                                       ; keep the value
  mov   x0, x20                                       ; string address
  mov   x1, x21                                       ; string length
  bl    hash_string                                   ; compute the hash
  ldr   x2, [x19, Map.hash_mask]                      ; load the hash mask
  and   x1, x1, x2                                    ; select the bucket
  add   x2, x19, #sizeof.Map                          ; bucket array address
  add   x25, x2, x1, lsl #3                           ; bucket address
  ldr   x23, [x25]                                    ; load the bucket entry
  cbz   x23, .put_into_map_New_Bucket                 ; branch if the bucket is empty
.put_into_map_Walk:
  ldr   x3, [x23, MapEntry.name]                      ; load the key pointer
  cbz   x3, .put_into_map_Fill_Entry                  ; branch if the entry is free
  ldr   x4, [x23, MapEntry.name_length]               ; load the key length
  cmp   x4, x21                                       ; compare the lengths
  bne   .put_into_map_Next                            ; branch if they differ
  mov   x5, #0                                        ; comparison index
.put_into_map_Compare:
  cmp   x5, x21                                       ; check the compared length
  bhs   .put_into_map_Update                          ; branch when equal
  ldrb  w6, [x20, x5]                                 ; load the search character
  ldrb  w7, [x3, x5]                                  ; load the stored character
  cmp   w6, w7                                        ; compare the characters
  bne   .put_into_map_Next                            ; branch if they differ
  add   x5, x5, #1                                    ; advance the index
  b     .put_into_map_Compare                         ; compare the next character
.put_into_map_Update:
  str   x22, [x23, MapEntry.value]                    ; update the stored value
  b     .put_into_map_Epilogue                        ; done
.put_into_map_Next:
  mov   x24, x23                                      ; remember the last entry
  ldr   x23, [x23, MapEntry.next_entry]               ; load the next entry
  cbnz  x23, .put_into_map_Walk                       ; branch if there is one
  mov   x0, x19                                       ; map address
  bl    allocate_map_entry                            ; allocate an entry
  mov   x23, x0                                       ; keep the new entry
  str   xzr, [x23, MapEntry.next_entry]               ; terminate the chain
  str   x23, [x24, MapEntry.next_entry]               ; link the new entry
  b     .put_into_map_Fill_Entry                      ; fill the entry
.put_into_map_New_Bucket:
  mov   x0, x19                                       ; map address
  bl    allocate_map_entry                            ; allocate an entry
  mov   x23, x0                                       ; keep the new entry
  str   xzr, [x23, MapEntry.next_entry]               ; terminate the chain
  str   x23, [x25]                                    ; store it in the bucket
.put_into_map_Fill_Entry:
  str   x21, [x23, MapEntry.name_length]              ; store the key length
  mov   x0, x20                                       ; string address
  mov   x1, x21                                       ; string length
  bl    store_string                                  ; persist the key string
  str   x0, [x23, MapEntry.name]                      ; store the key pointer
  str   x22, [x23, MapEntry.value]                    ; store the value
.put_into_map_Epilogue:
  ldp   x25, x26, [sp, #64]                           ; restore callee-saved registers
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #80                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Removes a string from a map.
;
; @param   x0  map
; @param   x1  string address
; @param   x2  string length, zero for an ASCIIZ string
; @retval  None
remove_from_map:
.remove_from_map_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the map
  mov   x20, x1                                       ; keep the string
  mov   x21, x2                                       ; keep the length
  mov   x0, x20                                       ; string address
  mov   x1, x21                                       ; string length
  bl    hash_string                                   ; compute the hash
  ldr   x2, [x19, Map.hash_mask]                      ; load the hash mask
  and   x1, x1, x2                                    ; select the bucket
  add   x2, x19, #sizeof.Map                          ; bucket array address
  ldr   x23, [x2, x1, lsl #3]                         ; load the bucket entry
  cbz   x23, .remove_from_map_Epilogue                ; branch if the bucket is empty
.remove_from_map_Find:
  ldr   x3, [x23, MapEntry.name]                      ; load the key pointer
  cbz   x3, .remove_from_map_Next                     ; branch if the entry is free
  ldr   x4, [x23, MapEntry.name_length]               ; load the key length
  cmp   x4, x21                                       ; compare the lengths
  bne   .remove_from_map_Next                         ; branch if they differ
  mov   x5, #0                                        ; comparison index
.remove_from_map_Compare:
  cmp   x5, x21                                       ; check the compared length
  bhs   .remove_from_map_Found                        ; branch when equal
  ldrb  w6, [x20, x5]                                 ; load the search character
  ldrb  w7, [x3, x5]                                  ; load the stored character
  cmp   w6, w7                                        ; compare the characters
  bne   .remove_from_map_Next                         ; branch if they differ
  add   x5, x5, #1                                    ; advance the index
  b     .remove_from_map_Compare                      ; compare the next character
.remove_from_map_Found:
  str   xzr, [x23, MapEntry.name]                     ; mark the entry as free
  b     .remove_from_map_Epilogue                     ; done
.remove_from_map_Next:
  ldr   x23, [x23, MapEntry.next_entry]               ; load the next entry
  cbnz  x23, .remove_from_map_Find                    ; branch if there is one
.remove_from_map_Epilogue:
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #64                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Calls a callback for every entry in a map.
;
; @param   x0  map
; @param   x1  callback address
; @retval  None
iterate_through_map:
.iterate_through_map_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the map
  mov   x20, x1                                       ; keep the callback
  ldr   x21, [x19, Map.hash_mask]                     ; load the hash mask
  add   x21, x21, #1                                  ; number of buckets
  add   x22, x19, #sizeof.Map                         ; bucket array address
.iterate_through_map_Bucket_Loop:
  cbz   x21, .iterate_through_map_Epilogue            ; branch when done
  ldr   x23, [x22]                                    ; load the bucket entry
.iterate_through_map_Entry_Loop:
  cbz   x23, .iterate_through_map_Next_Bucket         ; branch at the end of the chain
  ldr   x0, [x23, MapEntry.value]                     ; load the value
  ldr   x1, [x23, MapEntry.name]                      ; load the key string
  ldr   x2, [x23, MapEntry.name_length]               ; load the key length
  mov   x3, x23                                       ; pass the entry
  blr   x20                                           ; call the callback
  ldr   x23, [x23, MapEntry.next_entry]               ; load the next entry
  b     .iterate_through_map_Entry_Loop               ; visit the next entry
.iterate_through_map_Next_Bucket:
  add   x22, x22, #8                                  ; advance the bucket
  sub   x21, x21, #1                                  ; count the bucket
  b     .iterate_through_map_Bucket_Loop              ; visit the next bucket
.iterate_through_map_Epilogue:
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #64                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Allocates a map entry.
;
; @param   x0  map
; @retval  x0  new entry
allocate_map_entry:
.allocate_map_entry_Prologue:
  sub   sp, sp, #48                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the map
.allocate_map_entry_Retry:
  ldr   x20, [x19, Map.free_space]                    ; load the free entry
  add   x1, x20, #sizeof.MapEntry                     ; advance the free space
  str   x1, [x19, Map.free_space]                     ; store the free space
  ldr   x1, [x19, Map.free_space_length]              ; load the free length
  subs  x2, x1, #sizeof.MapEntry                      ; consume one entry
  str   x2, [x19, Map.free_space_length]              ; store the free length
  blo   .allocate_map_entry_New_Block                 ; branch if the block is full
  mov   x0, x20                                       ; return the entry
  b     .allocate_map_entry_Epilogue                  ; return the entry
.allocate_map_entry_New_Block:
  mov   x0, #MAP_BLOCK_SIZE                           ; block size
  bl    malloc_fixed                                  ; allocate a new block
  ldr   x1, [x19, Map.linked_blocks]                  ; load the first block
  str   x1, [x0]                                      ; chain the old block
  str   x0, [x19, Map.linked_blocks]                  ; link the new block
  add   x0, x0, #MAP_BLOCK_DATA                       ; usable block data
  str   x0, [x19, Map.free_space]                     ; store the free space
  mov   x1, #MAP_BLOCK_SIZE-MAP_BLOCK_DATA            ; free space length
  str   x1, [x19, Map.free_space_length]              ; store the free length
  b     .allocate_map_entry_Retry                     ; retry the allocation
.allocate_map_entry_Epilogue:
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #48                                   ; release the stack frame
  ret                                                 ; return to caller

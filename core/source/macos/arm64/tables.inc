; FILE: tables.inc
;
; DESCRIPTION:
; AArch64 native symbol tables for fasmg. Defines the operator and
; instruction tables used by the assembler, with 64-bit value fields.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 23, 2026
; UPDATE DATE: December 23, 2026

OPERATOR_PRECEDENCE_MASK = 3Fh                        ; operator precedence mask
OPERATOR_UNARY = 40h                                  ; unary operator flag
OPERATOR_RIGHT_ASSOCIATIVE = 80h                      ; right-associative flag

SIZE_BYTE = 1                                         ; byte size
SIZE_WORD = 2                                         ; word size
SIZE_DWORD = 4                                        ; dword size
SIZE_PWORD = 6                                        ; pword size
SIZE_QWORD = 8                                        ; qword size
SIZE_TWORD = 10                                       ; tword size
SIZE_DQWORD = 16                                      ; dqword size
SIZE_QQWORD = 32                                      ; qqword size
SIZE_DQQWORD = 64                                     ; dqqword size

PREPOSITION_AT = 0                                    ; at preposition
PREPOSITION_FROM = 1                                  ; from preposition
PREPOSITION_AS = 2                                    ; as preposition
PREPOSITION_DUP = 3                                   ; dup preposition

control_characters db 0,9,0Ah,0Dh,1Ah,20h             ; control character classes
.count = $-control_characters                         ; number of entries

syntactical_characters db '+-/*=<>()[]{}:?!,.|&~#`\   ;' ; syntactical characters
.count = $-syntactical_characters                     ; number of entries

include_variable db 'INCLUDE',0                       ; include variable name

; Separating operators.
separating_operators:


  db '+',VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,1 + OPERATOR_UNARY ; '+' unary operator
  dq calculate_to_number                              ; calculate_to_number

  db '-',VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,1 + OPERATOR_UNARY ; '-' unary operator
  dq calculate_neg                                    ; calculate_neg

  db '+',VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,1        ; '+' operator
  dq calculate_add                                    ; calculate_add

  db '-',VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,1        ; '-' operator
  dq calculate_sub                                    ; calculate_sub

  db '*',VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,2        ; '*' operator
  dq calculate_mul                                    ; calculate_mul

  db '/',VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,2        ; '/' operator
  dq calculate_div                                    ; calculate_div

  db 0                                                ; end of table

symbols:

  db 3,'not',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,6 + OPERATOR_UNARY ; 'not' entry
  dq calculate_not                                    ; calculate_not

  db 3,'mod',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,3 ; 'mod' entry
  dq calculate_mod                                    ; calculate_mod

  db 3,'xor',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,4 ; 'xor' entry
  dq calculate_xor                                    ; calculate_xor

  db 3,'and',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,4 ; 'and' entry
  dq calculate_and                                    ; calculate_and

  db 2,'or',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,4 ; 'or' entry
  dq calculate_or                                     ; calculate_or

  db 3,'shl',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,5 ; 'shl' entry
  dq calculate_shl                                    ; calculate_shl

  db 3,'shr',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,5 ; 'shr' entry
  dq calculate_shr                                    ; calculate_shr

  db 3,'bsf',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,6 + OPERATOR_UNARY ; 'bsf' entry
  dq calculate_bsf                                    ; calculate_bsf

  db 3,'bsr',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,6 + OPERATOR_UNARY ; 'bsr' entry
  dq calculate_bsr                                    ; calculate_bsr

  db 5,'bswap',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,5 ; 'bswap' entry
  dq calculate_bswap                                  ; calculate_bswap

  db 7,'bappend',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,4 ; 'bappend' entry
  dq calculate_bappend                                ; calculate_bappend

  db 6,'string',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 + OPERATOR_UNARY ; 'string' entry
  dq calculate_to_string                              ; calculate_to_string

  db 5,'float',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,10 + OPERATOR_UNARY ; 'float' entry
  dq calculate_to_float                               ; calculate_to_float

  db 5,'trunc',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,10 + OPERATOR_UNARY ; 'trunc' entry
  dq extract_integer_part                             ; extract_integer_part

  db 6,'sizeof',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,10 + OPERATOR_UNARY ; 'sizeof' entry
  dq extract_size                                     ; extract_size

  db 8,'lengthof',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,10 + OPERATOR_UNARY ; 'lengthof' entry
  dq count_bytes                                      ; count_bytes

  db 10,'elementsof',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,10 + OPERATOR_UNARY ; 'elementsof' entry
  dq count_elements                                   ; count_elements

  db 7,'element',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,7 ; 'element' entry
  dq extract_element                                  ; extract_element

  db 5,'scale',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,7 ; 'scale' entry
  dq extract_scale                                    ; extract_scale

  db 8,'metadata',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,7 ; 'metadata' entry
  dq extract_metadata                                 ; extract_metadata

  db 9,'elementof',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,8 + OPERATOR_RIGHT_ASSOCIATIVE ; 'elementof' entry
  dq extract_element_reverse                          ; extract_element_reverse

  db 7,'scaleof',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,8 + OPERATOR_RIGHT_ASSOCIATIVE ; 'scaleof' entry
  dq extract_scale_reverse                            ; extract_scale_reverse

  db 10,'metadataof',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,8 + OPERATOR_RIGHT_ASSOCIATIVE ; 'metadataof' entry
  dq extract_metadata_reverse                         ; extract_metadata_reverse

  db 7,'element',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'element' entry
  dq define_element                                   ; define_element

  db 3,'equ',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'equ' entry
  dq define_symbolic_variable                         ; define_symbolic_variable

  db 5,'reequ',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'reequ' entry
  dq redefine_symbolic_variable                       ; redefine_symbolic_variable

  db 6,'define',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'define' entry
  dq define_raw_symbolic_variable                     ; define_raw_symbolic_variable

  db 8,'redefine',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'redefine' entry
  dq redefine_raw_symbolic_variable                   ; redefine_raw_symbolic_variable

  db 7,'restore',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SYMCLASS_EXPRESSION ; 'restore' entry
  dq restore_variables                                ; restore_variables

  db 9,'namespace',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'namespace' entry
  dq set_namespace                                    ; set_namespace

  db 7,'display',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'display' entry
  dq display_data                                     ; display_data

  db 3,'err',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'err' entry
  dq custom_error                                     ; custom_error

  db 7,'include',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'include' entry
  dq include_source                                   ; include_source

  db 4,'eval',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'eval' entry
  dq evaluate_string                                  ; evaluate_string

  db 6,'assert',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'assert' entry
  dq assert_condition                                 ; assert_condition

  db 7,'defined',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMPARATOR,VAL_INTERNAL,0 ; 'defined' entry
  dq check_if_defined                                 ; check_if_defined

  db 4,'used',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMPARATOR,VAL_INTERNAL,0 ; 'used' entry
  dq check_if_used                                    ; check_if_used

  db 8,'definite',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMPARATOR,VAL_INTERNAL,0 ; 'definite' entry
  dq check_if_defined_earlier                         ; check_if_defined_earlier

  db 6,'eqtype',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMPARATOR,VAL_INTERNAL,0 ; 'eqtype' entry
  dq check_if_type_equal                              ; check_if_type_equal

  db 2,'eq',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMPARATOR,VAL_INTERNAL,0 ; 'eq' entry
  dq check_if_value_equal                             ; check_if_value_equal

  db 10,'relativeto',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_COMPARATOR,VAL_INTERNAL,0 ; 'relativeto' entry
  dq check_if_relative                                ; check_if_relative

  db 2,'if',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'if' entry
  dq conditional_block                                ; conditional_block

  db 5,'match',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'match' entry
  dq match_block                                      ; match_block

  db 6,'rmatch',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'rmatch' entry
  dq raw_match_block                                  ; raw_match_block

  db 8,'rawmatch',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'rawmatch' entry
  dq raw_match_block                                  ; raw_match_block

  db 5,'while',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'while' entry
  dq conditionally_repeated_block                     ; conditionally_repeated_block

  db 6,'repeat',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'repeat' entry
  dq repeated_block                                   ; repeated_block

  db 7,'iterate',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'iterate' entry
  dq iterator_block                                   ; iterator_block

  db 4,'rept',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'rept' entry
  dq repeated_block                                   ; repeated_block

  db 3,'irp',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'irp' entry
  dq iterator_block                                   ; iterator_block

  db 4,'irpv',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'irpv' entry
  dq variable_iterator_block                          ; variable_iterator_block

  db 4,'indx',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'indx' entry
  dq set_iterator_index                               ; set_iterator_index

  db 5,'break',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'break' entry
  dq break_directive                                  ; break_directive

  db 4,'else',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'else' entry
  dq else_directive                                   ; else_directive

  db 3,'end',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'end' entry
  dq end_directive                                    ; end_directive

  db 8,'postpone',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'postpone' entry
  dq postponed_block                                  ; postponed_block

  db 5,'macro',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'macro' entry
  dq define_macro                                     ; define_macro

  db 5,'struc',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'struc' entry
  dq define_struc                                     ; define_struc

  db 3,'esc',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'esc' entry
  dq escape_directive                                 ; escape_directive

  db 5,'local',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'local' entry
  dq local_directive                                  ; local_directive

  db 8,'outscope',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'outscope' entry
  dq outscope_directive                               ; outscope_directive

  db 5,'purge',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SYMCLASS_INSTRUCTION ; 'purge' entry
  dq restore_variables                                ; restore_variables

  db 7,'restruc',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SYMCLASS_STRUCTURE ; 'restruc' entry
  dq restore_variables                                ; restore_variables

  db 7,'mvmacro',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SYMCLASS_INSTRUCTION ; 'mvmacro' entry
  dq move_variable_values                             ; move_variable_values

  db 7,'mvstruc',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SYMCLASS_STRUCTURE ; 'mvstruc' entry
  dq move_variable_values                             ; move_variable_values

  db 15,'calminstruction',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'calminstruction' entry
  dq define_calm_instruction                          ; define_calm_instruction

  db 14,'removecomments',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'removecomments' entry
  dq choose_to_remove_comments                        ; choose_to_remove_comments

  db 14,'retaincomments',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'retaincomments' entry
  dq choose_to_retain_comments                        ; choose_to_retain_comments

  db 12,'combinelines',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'combinelines' entry
  dq choose_to_combine_lines                          ; choose_to_combine_lines

  db 12,'isolatelines',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'isolatelines' entry
  dq choose_to_isolate_lines                          ; choose_to_isolate_lines

  db 3,'org',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'org' entry
  dq set_base_address                                 ; set_base_address

  db 7,'section',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'section' entry
  dq begin_new_section                                ; begin_new_section

  db 10,'restartout',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'restartout' entry
  dq restart_output                                   ; restart_output

  db 6,'format',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'format' entry
  dq format_directive                                 ; format_directive

  db 4,'emit',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'emit' entry
  dq define_data                                      ; define_data

  db 4,'emit',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'emit' entry
  dq define_labeled_data                              ; define_labeled_data

  db 3,'dbx',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'dbx' entry
  dq define_data                                      ; define_data

  db 3,'dbx',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'dbx' entry
  dq define_labeled_data                              ; define_labeled_data

  db 2,'db',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_BYTE ; 'db' entry
  dq define_data                                      ; define_data

  db 2,'db',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_BYTE ; 'db' entry
  dq define_labeled_data                              ; define_labeled_data

  db 2,'dw',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_WORD ; 'dw' entry
  dq define_data                                      ; define_data

  db 2,'dw',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_WORD ; 'dw' entry
  dq define_labeled_data                              ; define_labeled_data

  db 2,'dd',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_DWORD ; 'dd' entry
  dq define_data                                      ; define_data

  db 2,'dd',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_DWORD ; 'dd' entry
  dq define_labeled_data                              ; define_labeled_data

  db 2,'dp',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_PWORD ; 'dp' entry
  dq define_data                                      ; define_data

  db 2,'dp',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_PWORD ; 'dp' entry
  dq define_labeled_data                              ; define_labeled_data

  db 2,'dq',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_QWORD ; 'dq' entry
  dq define_data                                      ; define_data

  db 2,'dq',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_QWORD ; 'dq' entry
  dq define_labeled_data                              ; define_labeled_data

  db 2,'dt',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_TWORD ; 'dt' entry
  dq define_data                                      ; define_data

  db 2,'dt',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_TWORD ; 'dt' entry
  dq define_labeled_data                              ; define_labeled_data

  db 3,'ddq',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_DQWORD ; 'ddq' entry
  dq define_data                                      ; define_data

  db 3,'ddq',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_DQWORD ; 'ddq' entry
  dq define_labeled_data                              ; define_labeled_data

  db 3,'dqq',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_QQWORD ; 'dqq' entry
  dq define_data                                      ; define_data

  db 3,'dqq',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_QQWORD ; 'dqq' entry
  dq define_labeled_data                              ; define_labeled_data

  db 4,'ddqq',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_DQQWORD ; 'ddqq' entry
  dq define_data                                      ; define_data

  db 4,'ddqq',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_DQQWORD ; 'ddqq' entry
  dq define_labeled_data                              ; define_labeled_data

  db 2,'rb',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_BYTE ; 'rb' entry
  dq reserve_data                                     ; reserve_data

  db 2,'rb',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_BYTE ; 'rb' entry
  dq reserve_labeled_data                             ; reserve_labeled_data

  db 2,'rw',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_WORD ; 'rw' entry
  dq reserve_data                                     ; reserve_data

  db 2,'rw',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_WORD ; 'rw' entry
  dq reserve_labeled_data                             ; reserve_labeled_data

  db 2,'rd',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_DWORD ; 'rd' entry
  dq reserve_data                                     ; reserve_data

  db 2,'rd',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_DWORD ; 'rd' entry
  dq reserve_labeled_data                             ; reserve_labeled_data

  db 2,'rp',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_PWORD ; 'rp' entry
  dq reserve_data                                     ; reserve_data

  db 2,'rp',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_PWORD ; 'rp' entry
  dq reserve_labeled_data                             ; reserve_labeled_data

  db 2,'rq',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_QWORD ; 'rq' entry
  dq reserve_data                                     ; reserve_data

  db 2,'rq',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_QWORD ; 'rq' entry
  dq reserve_labeled_data                             ; reserve_labeled_data

  db 2,'rt',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_TWORD ; 'rt' entry
  dq reserve_data                                     ; reserve_data

  db 2,'rt',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_TWORD ; 'rt' entry
  dq reserve_labeled_data                             ; reserve_labeled_data

  db 3,'rdq',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_DQWORD ; 'rdq' entry
  dq reserve_data                                     ; reserve_data

  db 3,'rdq',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_DQWORD ; 'rdq' entry
  dq reserve_labeled_data                             ; reserve_labeled_data

  db 3,'rqq',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_QQWORD ; 'rqq' entry
  dq reserve_data                                     ; reserve_data

  db 3,'rqq',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_QQWORD ; 'rqq' entry
  dq reserve_labeled_data                             ; reserve_labeled_data

  db 4,'rdqq',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_DQQWORD ; 'rdqq' entry
  dq reserve_data                                     ; reserve_data

  db 4,'rdqq',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,SIZE_DQQWORD ; 'rdqq' entry
  dq reserve_labeled_data                             ; reserve_labeled_data

  db 4,'file',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'file' entry
  dq include_data                                     ; include_data

  db 4,'file',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'file' entry
  dq include_labeled_data                             ; include_labeled_data

  db 1,'$',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_FUNCTION,VAL_INTERNAL,0 ; '$' entry
  dq current_address_value                            ; current_address_value

  db 2,'$$',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_FUNCTION,VAL_INTERNAL,0 ; '$$' entry
  dq base_address_value                               ; base_address_value

  db 2,'$@',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_FUNCTION,VAL_INTERNAL,0 ; '$@' entry
  dq truncated_address_value                          ; truncated_address_value

  db 2,'$%',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_FUNCTION,VAL_INTERNAL,0 ; '$%' entry
  dq current_position_value                           ; current_position_value

  db 3,'$%%',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_FUNCTION,VAL_INTERNAL,0 ; '$%%' entry
  dq truncated_position_value                         ; truncated_position_value

  db 2,'%t',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_FUNCTION,VAL_INTERNAL,0 ; '%t' entry
  dq current_time_value                               ; current_time_value

  db 8,'__time__',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_FUNCTION,VAL_INTERNAL,0 ; '__time__' entry
  dq current_time_value                               ; current_time_value

  db 10,'__source__',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_FUNCTION,VAL_INTERNAL,0 ; '__source__' entry
  dq main_file_name_value                             ; main_file_name_value

  db 8,'__file__',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_FUNCTION,VAL_INTERNAL,0 ; '__file__' entry
  dq current_file_name_value                          ; current_file_name_value

  db 8,'__line__',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_FUNCTION,VAL_INTERNAL,0 ; '__line__' entry
  dq current_line_number_value                        ; current_line_number_value

  db 4,'byte',SYMCLASS_EXPRESSION,VALTYPE_PLAIN,VAL_INTERNAL,0 ; 'byte' entry
  dq SIZE_BYTE                                        ; SIZE_BYTE

  db 4,'word',SYMCLASS_EXPRESSION,VALTYPE_PLAIN,VAL_INTERNAL,0 ; 'word' entry
  dq SIZE_WORD                                        ; SIZE_WORD

  db 5,'dword',SYMCLASS_EXPRESSION,VALTYPE_PLAIN,VAL_INTERNAL,0 ; 'dword' entry
  dq SIZE_DWORD                                       ; SIZE_DWORD

  db 5,'pword',SYMCLASS_EXPRESSION,VALTYPE_PLAIN,VAL_INTERNAL,0 ; 'pword' entry
  dq SIZE_PWORD                                       ; SIZE_PWORD

  db 5,'fword',SYMCLASS_EXPRESSION,VALTYPE_PLAIN,VAL_INTERNAL,0 ; 'fword' entry
  dq SIZE_PWORD                                       ; SIZE_PWORD

  db 5,'qword',SYMCLASS_EXPRESSION,VALTYPE_PLAIN,VAL_INTERNAL,0 ; 'qword' entry
  dq SIZE_QWORD                                       ; SIZE_QWORD

  db 5,'tword',SYMCLASS_EXPRESSION,VALTYPE_PLAIN,VAL_INTERNAL,0 ; 'tword' entry
  dq SIZE_TWORD                                       ; SIZE_TWORD

  db 5,'tbyte',SYMCLASS_EXPRESSION,VALTYPE_PLAIN,VAL_INTERNAL,0 ; 'tbyte' entry
  dq SIZE_TWORD                                       ; SIZE_TWORD

  db 6,'dqword',SYMCLASS_EXPRESSION,VALTYPE_PLAIN,VAL_INTERNAL,0 ; 'dqword' entry
  dq SIZE_DQWORD                                      ; SIZE_DQWORD

  db 5,'xword',SYMCLASS_EXPRESSION,VALTYPE_PLAIN,VAL_INTERNAL,0 ; 'xword' entry
  dq SIZE_DQWORD                                      ; SIZE_DQWORD

  db 6,'qqword',SYMCLASS_EXPRESSION,VALTYPE_PLAIN,VAL_INTERNAL,0 ; 'qqword' entry
  dq SIZE_QQWORD                                      ; SIZE_QQWORD

  db 5,'yword',SYMCLASS_EXPRESSION,VALTYPE_PLAIN,VAL_INTERNAL,0 ; 'yword' entry
  dq SIZE_QQWORD                                      ; SIZE_QQWORD

  db 7,'dqqword',SYMCLASS_EXPRESSION,VALTYPE_PLAIN,VAL_INTERNAL,0 ; 'dqqword' entry
  dq SIZE_DQQWORD                                     ; SIZE_DQQWORD

  db 5,'zword',SYMCLASS_EXPRESSION,VALTYPE_PLAIN,VAL_INTERNAL,0 ; 'zword' entry
  dq SIZE_DQQWORD                                     ; SIZE_DQQWORD

  db 5,'label',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'label' entry
  dq label_directive                                  ; label_directive

  db 7,'virtual',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'virtual' entry
  dq virtual_block                                    ; virtual_block

  db 4,'load',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'load' entry
  dq load_value                                       ; load_value

  db 5,'store',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'store' entry
  dq store_value                                      ; store_value

  db 2,'at',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_PREPOSITION,VAL_INTERNAL,0 ; 'at' entry
  dq PREPOSITION_AT                                   ; PREPOSITION_AT

  db 4,'from',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_PREPOSITION,VAL_INTERNAL,0 ; 'from' entry
  dq PREPOSITION_FROM                                 ; PREPOSITION_FROM

  db 2,'as',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_PREPOSITION,VAL_INTERNAL,0 ; 'as' entry
  dq PREPOSITION_AS                                   ; PREPOSITION_AS

  db 3,'dup',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_PREPOSITION,VAL_INTERNAL,0 ; 'dup' entry
  dq PREPOSITION_DUP                                  ; PREPOSITION_DUP

  db 0                                                ; end of table

  db 3,'end'                                          ; 'end' subtable

  db 9,'namespace',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'namespace' entry
  dq end_namespace                                    ; end_namespace

  db 2,'if',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'if' entry
  dq end_conditional_block                            ; end_conditional_block

  db 5,'match',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'match' entry
  dq end_match_block                                  ; end_match_block

  db 6,'rmatch',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'rmatch' entry
  dq end_raw_match_block                              ; end_raw_match_block

  db 8,'rawmatch',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'rawmatch' entry
  dq end_raw_match_block                              ; end_raw_match_block

  db 5,'while',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'while' entry
  dq end_conditionally_repeated_block                 ; end_conditionally_repeated_block

  db 6,'repeat',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'repeat' entry
  dq end_repeated_block                               ; end_repeated_block

  db 7,'iterate',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'iterate' entry
  dq end_iterator_block                               ; end_iterator_block

  db 4,'rept',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'rept' entry
  dq end_repeated_block                               ; end_repeated_block

  db 3,'irp',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'irp' entry
  dq end_iterator_block                               ; end_iterator_block

  db 4,'irpv',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'irpv' entry
  dq end_variable_iterator_block                      ; end_variable_iterator_block

  db 8,'postpone',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'postpone' entry
  dq end_postponed_block                              ; end_postponed_block

  db 5,'macro',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'macro' entry
  dq end_macro                                        ; end_macro

  db 5,'struc',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'struc' entry
  dq end_struc                                        ; end_struc

  db 7,'virtual',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'virtual' entry
  dq end_virtual_block                                ; end_virtual_block

  db 0                                                ; end of table

  db 4,'else'                                         ; 'else' subtable

  db 2,'if',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'if' entry
  dq else_conditional_block                           ; else_conditional_block

  db 5,'match',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'match' entry
  dq else_match_block                                 ; else_match_block

  db 6,'rmatch',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'rmatch' entry
  dq else_raw_match_block                             ; else_raw_match_block

  db 8,'rawmatch',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'rawmatch' entry
  dq else_raw_match_block                             ; else_raw_match_block

  db 0                                                ; end of table

  db 6,'format'                                       ; 'format' subtable

  db 6,'binary',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'binary' entry
  dq format_binary                                    ; format_binary

  db 10,'executable',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'executable' entry
  dq format_executable                                ; format_executable

  db 0                                                ; end of table

  db 15,'calminstruction'                             ; 'calminstruction' subtable

  db 5,'local',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'local' entry
  dq alm_local                                        ; alm_local

  db 7,'arrange',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'arrange' entry
  dq alm_arrange                                      ; alm_arrange

  db 5,'match',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'match' entry
  dq alm_match                                        ; alm_match

  db 8,'assemble',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'assemble' entry
  dq alm_assemble                                     ; alm_assemble

  db 9,'transform',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'transform' entry
  dq alm_transform                                    ; alm_transform

  db 9,'stringify',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'stringify' entry
  dq alm_stringify                                    ; alm_stringify

  db 7,'publish',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'publish' entry
  dq alm_publish                                      ; alm_publish

  db 4,'take',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'take' entry
  dq alm_take_any                                     ; alm_take_any

  db 8,'taketext',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'taketext' entry
  dq alm_take_symbolic                                ; alm_take_symbolic

  db 7,'compute',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'compute' entry
  dq alm_compute                                      ; alm_compute

  db 5,'check',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'check' entry
  dq alm_check                                        ; alm_check

  db 4,'emit',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'emit' entry
  dq alm_emit                                         ; alm_emit

  db 4,'load',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'load' entry
  dq alm_load                                         ; alm_load

  db 5,'store',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'store' entry
  dq alm_store                                        ; alm_store

  db 7,'display',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'display' entry
  dq alm_display                                      ; alm_display

  db 3,'err',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'err' entry
  dq alm_err                                          ; alm_err

  db 4,'jyes',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'jyes' entry
  dq alm_jyes                                         ; alm_jyes

  db 3,'jno',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'jno' entry
  dq alm_jno                                          ; alm_jno

  db 4,'jump',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'jump' entry
  dq alm_jump                                         ; alm_jump

  db 4,'call',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'call' entry
  dq alm_call                                         ; alm_call

  db 4,'exit',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'exit' entry
  dq alm_exit                                         ; alm_exit

  db 3,'end',SYMCLASS_INSTRUCTION,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL + VAL_UNCONDITIONAL,0 ; 'end' entry
  dq alm_end                                          ; alm_end

  db 15,'calminstruction',SYMCLASS_STRUCTURE,VALTYPE_NATIVE_COMMAND,VAL_INTERNAL,0 ; 'calminstruction' entry
  dq alm_end                                          ; alm_end

  db 6,'quoted',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_MATCHER,VAL_INTERNAL,0 ; 'quoted' entry
  dq match_quoted_string                              ; match_quoted_string

  db 4,'name',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_MATCHER,VAL_INTERNAL,0 ; 'name' entry
  dq match_valid_identifier                           ; match_valid_identifier

  db 3,'equ',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_MATCHER,VAL_INTERNAL,0 ; 'equ' entry
  dq match_symbolic_variable                          ; match_symbolic_variable

  db 4,'area',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_MATCHER,VAL_INTERNAL,0 ; 'area' entry
  dq match_area_label                                 ; match_area_label

  db 5,'macro',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_MATCHER,VAL_INTERNAL,0 ; 'macro' entry
  dq match_instruction                                ; match_instruction

  db 5,'struc',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_MATCHER,VAL_INTERNAL,0 ; 'struc' entry
  dq match_labeled_instruction                        ; match_labeled_instruction

  db 8,'priorequ',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_MATCHER,VAL_INTERNAL,0 ; 'priorequ' entry
  dq match_prior_symbolic_variable                    ; match_prior_symbolic_variable

  db 10,'priormacro',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_MATCHER,VAL_INTERNAL,0 ; 'priormacro' entry
  dq match_prior_instruction                          ; match_prior_instruction

  db 10,'priorstruc',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_MATCHER,VAL_INTERNAL,0 ; 'priorstruc' entry
  dq match_prior_labeled_instruction                  ; match_prior_labeled_instruction

  db 6,'number',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_MATCHER,VAL_INTERNAL,0 ; 'number' entry
  dq match_number                                     ; match_number

  db 10,'expression',SYMCLASS_EXPRESSION,VALTYPE_NATIVE_MATCHER,VAL_INTERNAL,0 ; 'expression' entry
  dq match_expression                                 ; match_expression

  db 0                                                ; end of table

zero_value dq 0,0                                     ; zero value

singular_value dq 1,1                                 ; singular value

subtraction_operator dq EXPR_OPERATOR,calculate_sub   ; subtraction operator
  dq 0                                                ; zero data


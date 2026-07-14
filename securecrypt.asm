;=====================================================================
; SECURECRYPT VAULT X - Clean & Optimized Edition
; Subject: Computer Organization and Assembly Language (COAL)
; Platform: EMU8086 (8086 Assembly Language)
; Purpose: Reversible Crypto System via Shift & XOR Operations
;=====================================================================

.MODEL SMALL
.STACK 512

;=====================================================================
; DATA SEGMENT
;=====================================================================
.DATA

;----- Input/Output Buffers -----
input_buf    DB 80 DUP(0)       ; User text input buffer
input_len    DW 0               ; Length of input text
output_buf   DB 80 DUP(0)       ; Processed output buffer
temp_buf     DB 80 DUP(0)       ; Temporary buffer for string reversals
custom_shift DB 0               ; User-specified custom shift factor

;----- Statistics Tracking -----
total_chars  DW 0               ; Total characters processed
total_enc    DW 0               ; Total encryptions performed
total_dec    DW 0               ; Total decryptions performed

;----- Control Constants -----
newline      DB 13, 10, '$'

;=====================================================================
; USER INTERFACE STRINGS (CLI Mode)
;=====================================================================
banner1      DB 13,10,'=====================================================',13,10,'$'
banner2      DB       '            SECURECRYPT VAULT X - CRYPTO CLI         ',13,10,'$'
banner3      DB       '=====================================================',13,10,'$'

main_menu1   DB '  1. Encrypt Text',13,10,'$'
main_menu2   DB '  2. Decrypt Text',13,10,'$'
main_menu3   DB '  3. View System Statistics',13,10,'$'
main_menu4   DB '  4. Exit System',13,10,'$'
main_prompt  DB 13,10,'>> Select Main Option [1-4]: $'

enc_menu1    DB 13,10,'--- ENCRYPTION OPTIONS ---',13,10,'$'
enc_menu2    DB '  1. Caesar Cipher (Shift +3)',13,10,'$'
enc_menu3    DB '  2. XOR Cipher (Static Key = 5)',13,10,'$'
enc_menu4    DB '  3. Double Crypto (Shift +3 -> XOR 5)',13,10,'$'
enc_menu5    DB '  4. Reverse String + XOR 5',13,10,'$'
enc_menu6    DB '  5. Custom Variable Shift Cipher',13,10,'$'
enc_prompt   DB '>> Select Encryption Type [1-5]: $'

dec_menu1    DB 13,10,'--- DECRYPTION OPTIONS ---',13,10,'$'
dec_menu2    DB '  1. Caesar Decipher (Shift -3)',13,10,'$'
dec_menu3    DB '  2. XOR Decipher (Static Key = 5)',13,10,'$'
dec_menu4    DB '  3. Double Decipher (XOR 5 -> Shift -3)',13,10,'$'
dec_menu5    DB '  4. XOR 5 + Reverse String Restoration',13,10,'$'
dec_menu6    DB '  5. Custom Variable Decipher',13,10,'$'
dec_prompt   DB '>> Select Decryption Type [1-5]: $'

;----- Context Prompts & Labels -----
txt_prompt   DB 13,10,'>> Enter Target Text String: $'
shf_prompt   DB '>> Enter Desired Shift Value (1-9): $'
inv_choice   DB 13,10,'[ERROR] Invalid Entry! Try again.',13,10,'$'
press_key    DB 13,10,'Press any key to return to menu...$'

lbl_sep      DB '-----------------------------------------------------',13,10,'$'
lbl_orig     DB 'Original Input : $'
lbl_res      DB 'Resulting Text : $'
lbl_asc_b    DB 'ASCII Values   : $'
lbl_bin_b    DB 'Binary Array   : $'

;----- Stats Display Strings -----
st_title     DB 13,10,'================ SYSTEM STATISTICS ===============??',13,10,'$'
st_chars     DB '  Total Characters Encoded/Decoded : $'
st_encs      DB '  Total Encryptions Conducted      : $'
st_decs      DB '  Total Decryptions Conducted      : $'

;=====================================================================
; CODE SEGMENT
;=====================================================================
.CODE

MAIN PROC
    MOV AX, @DATA
    MOV DS, AX                  ; Initialize data segment basic pointer
    MOV ES, AX                  ; Initialize extra segment string baseline

MAIN_LOOP:
    CALL CLEAR_SCREEN
    
    ; Display Header Interface
    LEA DX, banner1
    CALL PRINT_STR
    LEA DX, banner2
    CALL PRINT_STR
    LEA DX, banner3
    CALL PRINT_STR
    
    ; Display Menu Options
    LEA DX, main_menu1
    CALL PRINT_STR
    LEA DX, main_menu2
    CALL PRINT_STR
    LEA DX, main_menu3
    CALL PRINT_STR
    LEA DX, main_menu4
    CALL PRINT_STR
    
    LEA DX, main_prompt
    CALL PRINT_STR
    
    CALL READ_KEY
    
    CMP AL, '1'
    JE EXEC_ENCRYPT
    CMP AL, '2'
    JE EXEC_DECRYPT
    CMP AL, '3'
    JE EXEC_STATS
    CMP AL, '4'
    JE EXIT_PROGRAM
    
    ; Handle Invalid Entries
    LEA DX, inv_choice
    CALL PRINT_STR
    CALL PAUSE
    JMP MAIN_LOOP

EXEC_ENCRYPT:
    CALL CONTEXT_ENCRYPT
    JMP MAIN_LOOP

EXEC_DECRYPT:
    CALL CONTEXT_DECRYPT
    JMP MAIN_LOOP

EXEC_STATS:
    CALL DISPLAY_STATS
    JMP MAIN_LOOP

EXIT_PROGRAM:
    MOV AH, 4Ch                 ; Standard control exit code back to DOS OS
    INT 21h
MAIN ENDP

;=====================================================================
; CORE CONTEXT HANDLERS
;=====================================================================

CONTEXT_ENCRYPT PROC
    LEA DX, txt_prompt
    CALL PRINT_STR
    CALL FETCH_STRING
    CMP WORD PTR [input_len], 0
    JE CE_EXIT

    ; Print operational choice sub-menu
    LEA DX, enc_menu1
    CALL PRINT_STR
    LEA DX, enc_menu2
    CALL PRINT_STR
    LEA DX, enc_menu3
    CALL PRINT_STR
    LEA DX, enc_menu4
    CALL PRINT_STR
    LEA DX, enc_menu5
    CALL PRINT_STR
    LEA DX, enc_menu6
    CALL PRINT_STR
    LEA DX, enc_prompt
    CALL PRINT_STR

CE_CHOICE:
    CALL READ_KEY
    CMP AL, '1'
    JB CE_INVALID
    CMP AL, '5'
    JA CE_INVALID
    
    SUB AL, '0'
    MOV BL, AL                  ; Stash target algorithm code type into BL
    
    CMP BL, 5                   ; Custom Shift logic assessment
    JNE CE_RUN
    
    LEA DX, newline
    CALL PRINT_STR
    LEA DX, shf_prompt
    CALL PRINT_STR
    CALL READ_KEY
    SUB AL, '0'
    MOV [custom_shift], AL

CE_RUN:
    CALL RUN_ENCRYPTION
    CALL PREPARE_OUTPUT_VISUAL
    INC WORD PTR [total_enc]
    MOV AX, [input_len]
    ADD [total_chars], AX
    JMP CE_EXIT

CE_INVALID:
    LEA DX, inv_choice
    CALL PRINT_STR
    JMP CE_CHOICE

CE_EXIT:
    CALL PAUSE
    RET
CONTEXT_ENCRYPT ENDP

CONTEXT_DECRYPT PROC
    LEA DX, txt_prompt
    CALL PRINT_STR
    CALL FETCH_STRING
    CMP WORD PTR [input_len], 0
    JE CD_EXIT

    LEA DX, dec_menu1
    CALL PRINT_STR
    LEA DX, dec_menu2
    CALL PRINT_STR
    LEA DX, dec_menu3
    CALL PRINT_STR
    LEA DX, dec_menu4
    CALL PRINT_STR
    LEA DX, dec_menu5
    CALL PRINT_STR
    LEA DX, dec_menu6
    CALL PRINT_STR
    LEA DX, dec_prompt
    CALL PRINT_STR

CD_CHOICE:
    CALL READ_KEY
    CMP AL, '1'
    JB CD_INVALID
    CMP AL, '5'
    JA CD_INVALID
    
    SUB AL, '0'
    MOV BL, AL                  ; Save variant decryption identifier to BL
    
    CMP BL, 5                   ; Evaluate variable configuration criteria 
    JNE CD_RUN
    
    LEA DX, newline
    CALL PRINT_STR
    LEA DX, shf_prompt
    CALL PRINT_STR
    CALL READ_KEY
    SUB AL, '0'
    MOV [custom_shift], AL

CD_RUN:
    CALL RUN_DECRYPTION
    CALL PREPARE_OUTPUT_VISUAL
    INC WORD PTR [total_dec]
    MOV AX, [input_len]
    ADD [total_chars], AX
    JMP CD_EXIT

CD_INVALID:
    LEA DX, inv_choice
    CALL PRINT_STR
    JMP CD_CHOICE

CD_EXIT:
    CALL PAUSE
    RET
CONTEXT_DECRYPT ENDP

;=====================================================================
; CRYPTOGRAPHIC ALGORITHM ENGINES
;=====================================================================

RUN_ENCRYPTION PROC
    LEA SI, input_buf
    LEA DI, output_buf
    MOV CX, [input_len]

E_LOOP_START:
    MOV AL, [SI]
    
    CMP BL, 1
    JE E_CAESAR
    CMP BL, 2
    JE E_XOR
    CMP BL, 3
    JE E_DOUBLE
    CMP BL, 4
    JE E_REVXOR
    CMP BL, 5
    JE E_CUSTOM
    JMP E_NEXT_ITER

E_CAESAR:
    ADD AL, 3
    JMP E_NEXT_ITER

E_XOR:
    XOR AL, 5
    JMP E_NEXT_ITER

E_DOUBLE:
    ADD AL, 3
    XOR AL, 5
    JMP E_NEXT_ITER

E_REVXOR:
    ; Handled independently out of element sequencing loop context below
    JMP E_LOOP_END

E_CUSTOM:
    ADD AL, [custom_shift]
    JMP E_NEXT_ITER

E_NEXT_ITER:
    MOV [DI], AL
    INC SI
    INC DI
    LOOP E_LOOP_START
    JMP E_LOOP_END

E_LOOP_END:
    CMP BL, 4
    JNE E_FINALIZE
    
    ; Execute Reverse String logic loop, then apply state element transforms
    MOV CX, [input_len]
    LEA SI, input_buf
    ADD SI, CX
    DEC SI                      ; Anchor back to last index byte point character
    LEA DI, temp_buf

E_REV_LOOP:
    MOV AL, [SI]
    MOV [DI], AL
    DEC SI
    INC DI
    LOOP E_REV_LOOP
    
    ; Re-run localized bitwise modifications against temporary matrix layout 
    MOV CX, [input_len]
    LEA SI, temp_buf
    LEA DI, output_buf
E_REV_XOR_LOOP:
    MOV AL, [SI]
    XOR AL, 5
    MOV [DI], AL
    INC SI
    INC DI
    LOOP E_REV_XOR_LOOP

E_FINALIZE:
    MOV BYTE PTR [DI], 0       ; Write safety trailing termination element delimiter
    RET
RUN_ENCRYPTION ENDP

RUN_DECRYPTION PROC
    LEA SI, input_buf
    LEA DI, output_buf
    MOV CX, [input_len]

D_LOOP_START:
    MOV AL, [SI]
    
    CMP BL, 1
    JE D_CAESAR
    CMP BL, 2
    JE D_XOR
    CMP BL, 3
    JE D_DOUBLE
    CMP BL, 4
    JE D_REVXOR
    CMP BL, 5
    JE D_CUSTOM
    JMP D_NEXT_ITER

D_CAESAR:
    SUB AL, 3
    JMP D_NEXT_ITER

D_XOR:
    XOR AL, 5
    JMP D_NEXT_ITER

D_DOUBLE:
    XOR AL, 5                   ; Perform step tracking calculations inversely
    SUB AL, 3
    JMP D_NEXT_ITER

D_REVXOR:
    JMP D_LOOP_END

D_CUSTOM:
    SUB AL, [custom_shift]
    JMP D_NEXT_ITER

D_NEXT_ITER:
    MOV [DI], AL
    INC SI
    INC DI
    LOOP D_LOOP_START
    JMP D_LOOP_END

D_LOOP_END:
    CMP BL, 4
    JNE D_FINALIZE
    
    ; Decrypt Reverse Strategy: Run inverse XOR shift, then flip string order mappings 
    MOV CX, [input_len]
    LEA SI, input_buf
    LEA DI, temp_buf
D_REVX_LP:
    MOV AL, [SI]
    XOR AL, 5
    MOV [DI], AL
    INC SI
    INC DI
    LOOP D_REVX_LP
    
    MOV CX, [input_len]
    LEA SI, temp_buf
    ADD SI, CX
    DEC SI
    LEA DI, output_buf
D_REVR_LP:
    MOV AL, [SI]
    MOV [DI], AL
    DEC SI
    INC DI
    LOOP D_REVR_LP

D_FINALIZE:
    MOV BYTE PTR [DI], 0
    RET
RUN_DECRYPTION ENDP

;=====================================================================
; GRAPHICAL AND PRINT UTILITIES
;=====================================================================

PREPARE_OUTPUT_VISUAL PROC
    LEA DX, newline
    CALL PRINT_STR
    LEA DX, lbl_sep
    CALL PRINT_STR
    
    LEA DX, lbl_orig
    CALL PRINT_STR
    LEA DX, input_buf
    CALL PRINT_STR
    LEA DX, newline
    CALL PRINT_STR
    
    LEA DX, lbl_res
    CALL PRINT_STR
    LEA DX, output_buf
    CALL PRINT_STR
    LEA DX, newline
    CALL PRINT_STR
    
    ; Text array analysis - Print Raw Input ASCII base code sets
    LEA DX, lbl_asc_b
    CALL PRINT_STR
    LEA SI, input_buf
    MOV CX, [input_len]
    CALL RENDER_ASCII_MAP
    LEA DX, newline
    CALL PRINT_STR
    
    ; Transformed Array Output Analysis Data Visualization block mapping
    LEA DX, lbl_bin_b
    CALL PRINT_STR
    LEA SI, output_buf
    MOV CX, [input_len]
    CALL RENDER_BINARY_MAP
    LEA DX, newline
    CALL PRINT_STR
    
    LEA DX, lbl_sep
    CALL PRINT_STR
    RET
PREPARE_OUTPUT_VISUAL ENDP

DISPLAY_STATS PROC
    CALL CLEAR_SCREEN
    LEA DX, st_title
    CALL PRINT_STR
    LEA DX, lbl_sep
    CALL PRINT_STR
    
    LEA DX, st_chars
    CALL PRINT_STR
    MOV AX, [total_chars]
    CALL OUT_DECIMAL
    LEA DX, newline
    CALL PRINT_STR
    
    LEA DX, st_encs
    CALL PRINT_STR
    MOV AX, [total_enc]
    CALL OUT_DECIMAL
    LEA DX, newline
    CALL PRINT_STR
    
    LEA DX, st_decs
    CALL PRINT_STR
    MOV AX, [total_dec]
    CALL OUT_DECIMAL
    LEA DX, newline
    CALL PRINT_STR
    
    LEA DX, lbl_sep
    CALL PRINT_STR
    CALL PAUSE
    RET
DISPLAY_STATS ENDP

;=====================================================================
; LOW LEVEL SUBSYSTEM DRIVERS
;=====================================================================

FETCH_STRING PROC
    PUSH AX
    PUSH BX
    PUSH DI
    LEA DI, input_buf
    XOR BX, BX
FS_LOOP:
    MOV AH, 01h                 ; Capture single keyboard terminal keystroke character
    INT 21h
    CMP AL, 13                  ; Evaluate for Enter validation break return code trigger
    JE FS_DONE
    CMP AL, 8                   ; Backspace management
    JE FS_BACKSPACE
    CMP BX, 78
    JAE FS_LOOP                 ; Capacity buffer limits ceiling constraint filter
    MOV [DI], AL
    INC DI
    INC BX
    JMP FS_LOOP
FS_BACKSPACE:
    CMP BX, 0
    JE FS_LOOP
    DEC DI
    DEC BX
    JMP FS_LOOP
FS_DONE:
    MOV BYTE PTR [DI], '$'      ; Tag structural data bounds with string termination code standard marker
    MOV [input_len], BX
    POP DI
    POP BX
    POP AX
    RET
FETCH_STRING ENDP

RENDER_ASCII_MAP PROC
    JCXZ RAM_DONE
RAM_LOOP:
    XOR AH, AH
    MOV AL, [SI]
    CALL OUT_DECIMAL
    MOV AH, 02h
    MOV DL, ' '
    INT 21h
    INC SI
    LOOP RAM_LOOP
RAM_DONE:
    RET
RENDER_ASCII_MAP ENDP

RENDER_BINARY_MAP PROC
    JCXZ RBM_DONE
RBM_LOOP:
    MOV AL, [SI]
    PUSH CX
    MOV CX, 8
    MOV BL, AL
RBM_BIT_LOOP:
    SHL BL, 1
    JC RBM_ONE
    MOV DL, '0'
    JMP RBM_PRINT_BIT
RBM_ONE:
    MOV DL, '1'
RBM_PRINT_BIT:
    MOV AH, 02h
    INT 21h
    LOOP RBM_BIT_LOOP
    
    MOV DL, ' '
    MOV AH, 02h
    INT 21h
    
    POP CX
    INC SI
    LOOP RBM_LOOP
RBM_DONE:
    RET
RENDER_BINARY_MAP ENDP

OUT_DECIMAL PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    CMP AX, 0
    JNE OD_CONVERT
    MOV AH, 02h
    MOV DL, '0'
    INT 21h
    JMP OD_EXIT
OD_CONVERT:
    XOR CX, CX
    MOV BX, 10
OD_DIV_LOOP:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE OD_DIV_LOOP
OD_PRINT_LOOP:
    POP DX
    ADD DL, '0'
    MOV AH, 02h
    INT 21h
    LOOP OD_PRINT_LOOP
OD_EXIT:
    POP DX
    POP CX
    POP BX
    POP AX
    RET
OUT_DECIMAL ENDP

CLEAR_SCREEN PROC
    MOV AX, 0600h               ; Int 10h execution window config parameter code attributes definitions
    MOV BH, 07h                 ; Standard dynamic window styling text template background default
    XOR CX, CX
    MOV DX, 184Fh
    INT 10h                     ; Issue targeted BIOS video execution routines interrupt request line call 
    MOV AH, 02h
    XOR BX, BX
    XOR DX, DX
    INT 10h                     ; Reset current absolute processing cursor focus state baseline positioning matrices
    RET
CLEAR_SCREEN ENDP

PRINT_STR PROC
    MOV AH, 09h                 ; Routine interrupt processing sub-call reference selector indexing
    INT 21h
    RET
PRINT_STR ENDP

READ_KEY PROC
    MOV AH, 07h                 ; Direct validation console line processing intercept strategy framework method
    INT 21h
    RET
READ_KEY ENDP

PAUSE PROC
    LEA DX, press_key
    CALL PRINT_STR
    MOV AH, 07h
    INT 21h
    RET
PAUSE ENDP

END MAIN
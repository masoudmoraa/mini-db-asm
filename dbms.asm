sys_read     equ     0
sys_write    equ     1
sys_open     equ     2
sys_close    equ     3
sys_lseek    equ     8
sys_getdents equ     78
sys_create   equ     85
sys_unlink   equ     87  
sys_mkdir       equ 83
sys_makenewdir  equ 0q777
sys_mmap     equ     9
sys_mumap    equ     11
sys_brk      equ     12
sys_exit     equ     60


stdin        equ     0
stdout       equ     1
stderr       equ     3

PROT_NONE	  equ   0x0
PROT_READ     equ   0x1
PROT_WRITE    equ   0x2
MAP_PRIVATE   equ   0x2
MAP_ANONYMOUS equ   0x20

;access mode
O_DIRECTORY equ     0q0200000
O_RDONLY    equ     0q000000
O_WRONLY    equ     0q000001
O_RDWR      equ     0q000002
O_CREAT     equ     0q000100
O_APPEND    equ     0q002000

BEG_FILE_POS    equ     0
CURR_POS        equ     1
END_FILE_POS    equ     2
    
; create permission mode
sys_IRUSR     equ     0q400      ; user read permission
sys_IWUSR     equ     0q200      ; user write permission
sys_IRGRP    equ     0q040
sys_IROTH    equ     0q004

NL            equ   0xA
Space         equ   0x20

; define len of each command
len_create_cmd equ 12
len_exit_cmd equ 4
len_insert_cmd equ 11
len_select_cmd equ 6
len_delete_cmd equ 11
len_update_cmd equ 6
len_describe_cmd equ 8
len_drop_cmd equ 10
len_show_cmd equ 11

bufferlen equ 2048

section .data
    type_str     db "str", 0
    type_int     db "int", 0
    prompt_msg   dq ">> ", 0
    exit_cmd     dq "EXIT", 0
    create_cmd   dq "CREATE TABLE", 0
    insert_cmd   dq "INSERT INTO", 0
    select_cmd   dq "SELECT", 0
    delete_cmd   dq "DELETE FROM", 0
    update_cmd   dq "UPDATE", 0
    describe_cmd dq "DESCRIBE", 0
    drop_cmd     dq "DROP TABLE", 0
    show_cmd     dq "SHOW TABLES", 0
    unknown_msg  dq "Unknown command type!", 0

    temp_msg     dq "I will implement this later!"
    VALUES       dq "VALUES"
    leftP        dq "("
    rightP       dq ")"
    dot          db ".",0
    tbl_ext      db ".tbl",0
    colon        db ":"
    ; nl           db 10



    FDsrc       dq 0    ; file descriptor for source file
    FDdst       dq 0    ; file descriptor for destination file
    FDappend    dq 0    ; file descriptor for append file
    error_create          db "error in creating file             ", NL, 0
    error_close           db "error in closing file              ", NL, 0
    error_write           db "error in writing file              ", NL, 0
    error_open            db "error in opening file              ", NL, 0
    error_open_dir        db "error in opening dir               ", NL, 0
    error_append          db "error in appending file            ", NL, 0
    error_delete          db "error in deleting file             ", NL, 0
    error_read            db "error in reading file              ", NL, 0
    error_print           db "error in printing file             ", NL, 0
    error_seek            db "error in seeking file              ", NL, 0
    error_create_exist    db "error : a table with this name already exists", NL, 0
    error_table_doesnt_exist        db "error : table doesn't exist", NL, 0
    error_invalid_number_of_values  db "error : invalid number of values", NL, 0
    error_wrong_params    db "error : Wrong parameters", NL, 0
    error_type_mismatch   db "error : Type mismatch", NL, 0

section .bss
    input_buffer     resb bufferlen
    param_buffer     resb bufferlen
    buffer_space1    resb bufferlen
    buffer_space2    resb bufferlen
    buffer_space3    resb bufferlen   
    table_name       resb bufferlen
    dirbuf           resb bufferlen

section .text
	global _start
;----------------------------------------------------
newLine:
   push   rax
   mov    rax, NL
   call   putc
   pop    rax
   ret
OneDash:
   push   rax
   mov    rax, 45
   call   putc
   pop    rax
   ret
onSpace:
   push   rax
   mov    rax, Space
   call   putc
   pop    rax
   ret
;---------------------------------------------------------
putc:	
   push   rcx
   push   rdx
   push   rsi
   push   rdi 
   push   r11 

   push   ax
   mov    rsi, rsp    ; points to our char
   mov    rdx, 1      ; how many characters to print
   mov    rax, sys_write
   mov    rdi, stdout 
   syscall
   pop    ax

   pop    r11
   pop    rdi
   pop    rsi
   pop    rdx
   pop    rcx
   ret
;---------------------------------------------------------
writeNum:
   push   rax
   push   rbx
   push   rcx
   push   rdx

   sub    rdx, rdx
   mov    rbx, 10 
   sub    rcx, rcx
   cmp    rax, 0
   jge    wAgain
   push   rax 
   mov    al, '-'
   call   putc
   pop    rax
   neg    rax  

wAgain:
   cmp    rax, 9	
   jle    cEnd
   div    rbx
   push   rdx
   inc    rcx
   sub    rdx, rdx
   jmp    wAgain

cEnd:
   add    al, 0x30
   call   putc
   dec    rcx
   jl     wEnd
   pop    rax
   jmp    cEnd
wEnd:
   pop    rdx
   pop    rcx
   pop    rbx
   pop    rax
   ret

;---------------------------------------------------------
getc:
   push   rcx
   push   rdx
   push   rsi
   push   rdi 
   push   r11 

 
   sub    rsp, 1
   mov    rsi, rsp
   mov    rdx, 1
   mov    rax, sys_read
   mov    rdi, stdin
   syscall
   mov    al, [rsi]
   add    rsp, 1

   pop    r11
   pop    rdi
   pop    rsi
   pop    rdx
   pop    rcx

   ret
;---------------------------------------------------------
readNum:
   push   rcx
   push   rbx
   push   rdx

   mov    bl,0
   mov    rdx, 0
rAgain:
   xor    rax, rax
   call   getc
   cmp    al, '-'
   jne    sAgain
   mov    bl,1  
   jmp    rAgain
sAgain:
   cmp    al, NL
   je     rEnd
   cmp    al, ' ' ;Space
   je     rEnd
   sub    rax, 0x30
   imul   rdx, 10
   add    rdx,  rax
   xor    rax, rax
   call   getc
   jmp    sAgain
rEnd:
   mov    rax, rdx 
   cmp    bl, 0
   je     sEnd
   neg    rax 
sEnd:  
   pop    rdx
   pop    rbx
   pop    rcx
   ret

;-------------------------------------------
printString:
   push    rax
   push    rcx
   push    rsi
   push    rdx
   push    rdi

   mov     rdi, rsi
   call    GetStrlen
   mov     rax, sys_write  
   mov     rdi, stdout
   syscall 
   
   pop     rdi
   pop     rdx
   pop     rsi
   pop     rcx
   pop     rax
   ret
;-------------------------------------------
printSpace:
    mov dl, ' '
    mov ah, 2
   ;  int 21h
    ret
;-------------------------------------------
; rdi : zero terminated string  
GetStrlen:
   push    rbx
   push    rcx
   push    rax  
   push rdi

   xor     rcx, rcx
   not     rcx
   xor     rax, rax
   cld
         repne   scasb
   not     rcx
   lea     rdx, [rcx -1]  ; length in rdx

   pop rdi
   pop     rax
   pop     rcx
   pop     rbx
   ret
;-------------------------------------------
createFile:
    mov     rax, sys_create
    mov     rsi, sys_IRUSR | sys_IWUSR | sys_IRGRP | sys_IROTH ; 0644
    syscall
    cmp     rax, -1
    jle     createerror
    ret
createerror:
    ret
openFile:
    mov     rax, sys_open
    mov     rsi, O_RDWR
    syscall
    cmp     rax, -1
    jle     openerror
    ret
openerror:
    ret
appendFile:
    mov     rax, sys_open
    mov     rsi, O_RDWR | O_APPEND
    syscall
    cmp     rax, -1
    jle     appenderror
    ret
appenderror:
    ret
writeFile:
    mov     rax, sys_write
    syscall
    cmp     rax, -1
    jle     writeerror
    ret
writeerror:
    ret
readFile:
    mov     rax, sys_read
    syscall
    cmp     rax, -1
    jle     readerror
    mov     byte [rsi+rax], 0
    ret
readerror:
    ret
closeFile:
    mov     rax, sys_close
    syscall
    cmp     rax, -1
    jle     closeerror
    ret
closeerror:
    ret
deleteFile:
    mov     rax, sys_unlink
    syscall
    cmp     rax, -1
    jle     deleterror
    ret
deleterror:
    ret
seekFile:
    mov     rax, sys_lseek
    syscall
    cmp     rax, -1
    jle     seekerror
    ret
seekerror:
    ret

;----------------------------------------------
%macro printR 1
    push rax
    mov rax, %1
    call writeNum
    pop rax
%endmacro

%macro inputR 1
    push rax
    call readNum
    mov %1,rax
    pop rax
%endmacro

clearBuffers:
    ; rdi = starting address
    ; rsi = number of bytes

    lea     rdi, [rel input_buffer]
    mov     rcx, 2048
    call    clearMem

    lea     rdi, [rel param_buffer]
    mov     rcx, 2048
    call    clearMem

    lea     rdi, [rel buffer_space1]
    mov     rcx, 2048
    call    clearMem

    lea     rdi, [rel buffer_space2]
    mov     rcx, 2048
    call    clearMem

    lea     rdi, [rel buffer_space3]
    mov     rcx, 2048
    call    clearMem

    lea     rdi, [rel table_name]
    mov     rcx, 2048
    call    clearMem

    lea     rdi, [rel dirbuf]
    mov     rcx, 2048
    call    clearMem

    ret

; Helper: clearMem
; rdi = address, rcx = length
clearMem:
    xor     rax, rax
.clear_loop:
    mov     byte [rdi], al
    inc     rdi
    loop    .clear_loop
    ret

;-----------------------------------------------
; RDI : contans address of table name
;-----------------------------------------------
addDotTBL:
    push rax
    push rdx
    push rsi
    push rdi

    call GetStrlen
    mov al, '.'
    mov [rdi + rdx], al
    inc rdx
    mov al, 't'
    mov [rdi + rdx], al
    inc rdx
    mov al, 'b'
    mov [rdi + rdx], al
    inc rdx
    mov al, 'l'
    mov [rdi + rdx], al
    inc rdx
    mov al, 0
    mov [rdi + rdx], al

    pop rdi
    pop rsi
    pop rdx
    pop rax
    ret

;-----------------------------------------------
; prints error message
;-----------------------------------------------
printWrongParams:
    push rsi
    mov rsi, error_wrong_params
    call printString
    pop rsi
    ret
;-----------------------------------------------
; Removes  spaces from the string at RDI
;-----------------------------------------------
removeRSpaces:
    push rax
    push rcx
    push rdx
    push rdi

    call GetStrlen
    dec rdx   

.loopp:
    xor ah, ah
    mov al, [rdi + rdx]
    cmp al, Space
    jne .done
    mov byte [rdi + rdx], 0
    dec rdx
    jmp .loopp

.done:
    pop rdi
    pop rdx
    pop rcx
    pop rax
    ret

;-----------------------------------------------
; Removes leading spaces from the string at RDI
;-----------------------------------------------
removeLSpaces:
    push rax
    push rcx
    push rdx
    push rsi
    push rdi

    mov rsi, rdi    

.find_nonspace:
    mov al, [rsi]
    cmp al, Space  
    jne .shift
    inc rsi
    jmp .find_nonspace

.shift:
    mov rcx, 0
.shift_loop:
    mov al, [rsi + rcx]
    mov [rdi + rcx], al
    cmp al, 0
    je .done
    inc rcx
    jmp .shift_loop

.done:
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rax
    ret

;-----------------------------------------------
;-----------------------------------------------
trimString:
    call removeLSpaces
    call removeRSpaces
    ret

;-----------------------------------------------
; RDI = address of string, remove spaces in the string
;-----------------------------------------------
removeSpaces:
    push rsi
    push rdx
    push rax

    mov rsi, rdi  
    mov rdx, rdi  

.next_char:
    mov al, [rsi] 
    cmp al, 0
    je .done   
    cmp al, ' '
    je .skip      

    mov [rdx], al
    inc rdx    

.skip:
    inc rsi       
    jmp .next_char

.done:
    mov byte [rdx], 0 
    pop rax
    pop rdx
    pop rsi
    ret

;--------------------------------------------
;RDI = address of source string
;RSI = address of pattern string
;RDX = offset in source if found, else -1
;--------------------------------------------
findPattern:
    push rax
    push rbx
    push rcx
    push r8
    push rsi
    push rdi

    xor rdx, rdx   
    xor rax, rax   
    xor rbx, rbx   

.outer_loop:
    mov al, [rdi + rdx] 
    cmp al, 0
    je .not_found    

    mov rcx, 0        
.inner_loop:
    mov bl, [rsi + rcx] 
    cmp bl, 0
    je .found  

    ; Compute address source[rdx + rcx]
    mov r8, rdx
    add r8, rcx
    mov al, [rdi + r8]
    cmp al, bl
    jne .no_match

    inc rcx
    jmp .inner_loop

.no_match:
    inc rdx
    jmp .outer_loop

.found:
    jmp .done

.not_found:
    mov rdx, -1

.done:
    pop rdi
    pop rsi
    pop r8
    pop rcx
    pop rbx
    pop rax
    ret

;---------------------------------------------------------
;RDI = address of buffer
;RSI = index1 (start)
;RDX = index2 (end)
;---------------------------------------------------------
copyRangeInPlace:
    push rax
    push rcx
    push rsi
    push rdi
    push rbx

    mov rcx, rsi 
    sub rdx, rsi
    inc rdx     
    mov rbx, 0  

.copy_loop:
    cmp rbx, rdx
    jae .done

    mov al, [rdi + rcx] 
    mov [rdi + rbx], al 
    inc rcx
    inc rbx
    jmp .copy_loop

.done:
    mov byte [rdi + rbx], 0 
    pop rbx
    pop rdi
    pop rsi
    pop rcx
    pop rax
    ret

;---------------------------------------------------------
;RSI = address of source buffer
;RDI = address of destination buffer
;R8  = index1 (start)
;R9  = index2 (end)
;---------------------------------------------------------
copyRange:
    push rax
    push rcx
    push rbx
    push rsi
    push rdi
    push r8
    push r9

    mov rcx, r8 
    sub r9, r8  
    inc r9      
    mov rbx, 0  

.copy_loop:
    cmp rbx, r9
    jae .done

    mov al, [rsi + rcx] 
    mov [rdi + rbx], al 
    inc rcx
    inc rbx
    jmp .copy_loop

.done:
    mov byte [rdi + rbx], 0 
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rbx
    pop rcx
    pop rax
    ret

;---------------------------------------------------------
; Reads a line from stdin into input_buffer
;---------------------------------------------------------
readLine:
    push rsi
    push rcx
    push rax

    mov     rsi, input_buffer 
    xor     rcx, rcx  

.read_loop:
    call    getc
    cmp     al, NL  
    je      .done
    mov     [rsi + rcx], al
    inc     rcx
    cmp     rcx, 1023   
    jae     .done
    jmp     .read_loop

.done:
    mov     byte [rsi + rcx], 0 

    pop     rax
    pop     rcx
    pop     rsi
    ret

;---------------------------------------------------------
; rsi & rdi = strings
; returns rax = 0 if equal
;---------------------------------------------------------
strCompare:
    push    rcx
    push    rsi
    push    rdi

.compare_loop:
    mov     al, [rsi]
    mov     dl, [rdi]
    cmp     al, dl
    jne     .not_equal
    cmp     al, 0
    je      .equal
    inc     rsi
    inc     rdi
    jmp     .compare_loop

.not_equal:
    mov     rax, 1
    jmp     .done

.equal:
    xor     rax, rax

.done:
    pop     rdi
    pop     rsi
    pop     rcx
    ret

;---------------------------------------------------------
; rsi = full input string (input_buffer)
; rdi = command string
; returns rax = 0 if match
;---------------------------------------------------------
strComparePrefix:
    push rsi
    push rdi
    push rcx
    xor rcx, rcx

.compare_loop:
    mov al, [rdi + rcx]
    cmp al, 0          ; end of command string?
    je .match
    mov dl, [rsi + rcx]
    cmp al, dl
    jne .not_equal
    inc rcx
    jmp .compare_loop

.match:
    xor rax, rax
    jmp .done

.not_equal:
    mov rax, 1

.done:
    pop rcx
    pop rdi
    pop rsi
    ret

;---------------------------------------------------------
; rcx = offset
; copies input_buffer[rcx..] to param_buffer
;---------------------------------------------------------
copyParamsAfter:
    push rsi
    push rdi
    push rbx
    push rax

    lea rsi, [input_buffer + rcx]

    mov rdi, rsi 
    call removeLSpaces

    mov rdi, param_buffer
    xor rbx, rbx

.copy_loop:
    mov al, [rsi]
    cmp al, 0
    je .done
    mov [rdi + rbx], al
    inc rsi
    inc rbx
    jmp .copy_loop

.done:
    mov byte [rdi + rbx], 0
    pop rax
    pop rbx
    pop rdi
    pop rsi
    ret

;-----------------------
; RDI : address of table name
;-----------------------
append_tbl_ext:
    push rdi
    push rcx

    xor rcx, rcx
.find_end:
    mov al, [rdi + rcx]
    cmp al, 0
    je .at_end
    inc rcx
    jmp .find_end

.at_end:
    mov byte [rdi + rcx + 0], '.'
    mov byte [rdi + rcx + 1], 't'
    mov byte [rdi + rcx + 2], 'b'
    mov byte [rdi + rcx + 3], 'l'
    mov byte [rdi + rcx + 4], 0

    pop rcx
    pop rdi
    ret


;---------------------------------------------------------
;   rax = command ID (0-8), or -1 if unknown
;   param_buffer contains the rest of the input
;---------------------------------------------------------
decodeCommand:
    push rsi
    push rdi
    push rcx

    mov rsi, input_buffer

    ; Check "EXIT"
    mov rdi, exit_cmd
    call strComparePrefix
    cmp rax, 0
    jne .check_create
    mov rax, 0
    mov rcx, len_exit_cmd
    call copyParamsAfter
    jmp .decodeCommand_done
    

    ; Check "CREATE TABLE"
.check_create:
    mov rdi, create_cmd
    call strComparePrefix
    cmp rax, 0
    jne .check_insert
    mov rax, 1
    mov rcx, len_create_cmd
    call copyParamsAfter
    jmp .decodeCommand_done

    ; Check "INSERT INTO"
.check_insert:
    mov rdi, insert_cmd
    call strComparePrefix
    cmp rax, 0
    jne .check_select
    mov rax, 2
    mov rcx, len_insert_cmd
    call copyParamsAfter
    jmp .decodeCommand_done

    ; Check "SELECT"
.check_select:
    mov rdi, select_cmd
    call strComparePrefix
    cmp rax, 0
    jne .check_delete
    mov rax, 3
    mov rcx, len_select_cmd
    call copyParamsAfter
    jmp .decodeCommand_done


    ; Check "DELETE FROM"
.check_delete:
    mov rdi, delete_cmd
    call strComparePrefix
    cmp rax, 0
    jne .check_update
    mov rax, 4
    mov rcx, len_delete_cmd
    call copyParamsAfter
    jmp .decodeCommand_done
    
    ; Check "UPDATE"
.check_update:
    mov rdi, update_cmd
    call strComparePrefix
    cmp rax, 0
    jne .check_describe
    mov rax, 5
    mov rcx, len_update_cmd
    call copyParamsAfter
    jmp .decodeCommand_done

    ; Check "DESCRIBE"
.check_describe:
    mov rdi, describe_cmd
    call strComparePrefix
    cmp rax, 0
    jne .check_drop
    mov rax, 6
    mov rcx, len_describe_cmd
    call copyParamsAfter
    jmp .decodeCommand_done
    
    ; Check "DROP TABLE"
.check_drop:
    mov rdi, drop_cmd
    call strComparePrefix
    cmp rax, 0
    jne .check_show
    mov rax, 7
    mov rcx, len_drop_cmd
    call copyParamsAfter
    jmp .decodeCommand_done

    ; Check "SHOW TABLES"
.check_show:
    mov rdi, show_cmd
    call strComparePrefix
    cmp rax, 0
    jne .unknown_cmd
    mov rax, 8
    mov rcx, len_show_cmd
    call copyParamsAfter
    jmp .decodeCommand_done

    ; Unknown command
.unknown_cmd:
    mov rax, -1
    jmp .decodeCommand_done


.decodeCommand_done:
    pop rcx
    pop rdi
    pop rsi
    ret

;---------------------------------------------------------
; rsi = pointer to start of table name in param_buffer
; rdi = pointer to table_name buffer
;---------------------------------------------------------
saveTableNameCreate:
    push rsi
    push rdi
    push rcx
    push rbx
    push rdx

    xor rcx, rcx 

.copy_name:
    mov al, [rsi + rcx]
    cmp al, '('         
    je  .append_ext
    cmp al, 0           
    je  .append_ext
    mov [rdi + rcx], al
    inc rcx
    jmp .copy_name

.append_ext:
    mov byte [rdi + rcx], 0 
    call removeRSpaces
    call GetStrlen

    mov byte [rdi + rdx], '.' 
    mov byte [rdi + rdx + 1], 't'
    mov byte [rdi + rdx + 2], 'b'
    mov byte [rdi + rdx + 3], 'l'
    mov byte [rdi + rdx + 4], 0 

    pop rdx
    pop rbx
    pop rcx
    pop rdi
    pop rsi
    ret

;---------------------------------------------------------
; checks the columns when creating the table : rdi = param_buffer
;---------------------------------------------------------
createValidateTableColumns:
    push rdi
    push r8
    push r9
    push r10
    push r15
    push rdx
    push rcx
    push rbx
    
    xor rcx, rcx
    xor rbx, rbx
    xor r10, r10
    mov r8, buffer_space1
    mov r9, buffer_space2
.param_to_1:
    mov al, [rdi + rcx]
    inc rcx
    cmp al, 0
    je .done
    cmp al, ','
    je .buffer1_to_2
    mov [r8 + r10], al
    inc r10
    jmp .param_to_1

    
.buffer1_to_2:
    mov al, 0
    mov [r8 + r10], al
    
    call GetStrlen
    mov r15, rdx
    ; extract name to buffer_space_1
    push rdi
    mov rdi, buffer_space1
    mov rsi, colon
    call findPattern
    pop rdi
    cmp rdx, 0
    jl .error_exit
    mov al, 0
    mov [r8 + rdx], al
    push rdi
    mov rdi, buffer_space1
    call trimString
    pop rdi
    ; copy name to buffer_space_2
    xor r10, r10
.copy_name:
    mov al, [r8, r10]
    cmp al, 0
    je .type_check
    mov [r9 + rbx], al
    inc r10
    inc rbx
    jmp .copy_name
.type_check:
    ; extract type to buffer_space_1
    inc rdx
    push rdi
    mov rdi, buffer_space1
    mov rsi, rdx
    mov rdx, r15
    call copyRangeInPlace
    call trimString
    ; type check
    mov rsi, type_int
    call strCompare
    cmp rax, 0
    je .type_ok
    mov rsi, type_str
    call strCompare
    cmp rax, 0
    je .type_ok
    pop rdi
    jmp .error_exit


.type_ok:
    pop rdi
    mov al, ':'
    mov [r9 + rbx], al
    inc rbx
    xor r10, r10
.copy_type:
    mov al, [r8 + r10]
    cmp al, 0
    je .addcomma
    mov [r9 + rbx], al
    inc r10
    inc rbx
    jmp .copy_type

.addcomma:
    mov al, ','
    mov [r9 + rbx], al
    inc rbx
    mov r8, buffer_space1
    mov r9, buffer_space2
    xor r10, r10
    ; mov rsi, buffer_space2
    ; call printString
    ; call newLine
    jmp .param_to_1

.error_exit:
    mov rax, -1
    jmp .done_error
.done:
    mov rax, 1
.done_error:
    pop rbx
    pop rcx
    pop rdx
    pop r15
    pop r10
    pop r9
    pop r8
    pop rdi
    ret

;----------------------------------------
; parameters are in param_buffer (rdi)
; buffer_space1 -> types
; buffer_space2 -> cleaned values
;----------------------------------------
insertExtractTypes:
    push rax
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9

    xor rbx, rbx                 ; index in param_buffer
    xor r8, r8                   ; write index in buffer_space1
    xor r9, r9                   ; write index in buffer_space2

.next_item:
    mov al, [param_buffer + rbx]
    cmp al, 0
    je .done

    ; copy until comma or null into input_buffer
    xor rcx, rcx
.copy_loop:
    mov al, [param_buffer + rbx]
    cmp al, 0
    je .after_copy
    cmp al, ','
    je .after_copy
    mov [input_buffer + rcx], al
    inc rcx
    inc rbx
    jmp .copy_loop

.after_copy:
    mov byte [input_buffer + rcx], 0

    ; skip comma
    cmp byte [param_buffer + rbx], ','
    jne .no_skip
    inc rbx
.no_skip:
    mov rdi, input_buffer
    call trimString

    ; check type
    mov rsi, input_buffer
    call isValidInteger
    cmp rax, 0
    je .is_integer

    mov rsi, input_buffer
    call isValidString
    cmp rax, 0
    je .is_string

    jmp .done_error ; invalid 

.is_integer:
    mov rdi, buffer_space1
    add rdi, r8
    mov rsi, type_int
.copy_ti:
    mov al, [rsi]
    mov [rdi], al
    cmp al, 0
    je .done_ti
    inc rdi
    inc rsi
    inc r8
    jmp .copy_ti
.done_ti:
    mov al, ','
    mov [rdi], al
    inc r8

    ; append item + comma to buffer_space2
    mov rdi, buffer_space2
    add rdi, r9
    mov rsi, input_buffer
.copy_val_int:
    mov al, [rsi]
    mov [rdi], al
    cmp al, 0
    je .done_val_int
    inc rdi
    inc rsi
    inc r9
    jmp .copy_val_int
.done_val_int:
    mov byte [buffer_space2 + r9], ','
    inc r9
    jmp .next_item

.is_string:
    mov rdi, buffer_space1
    add rdi, r8
    mov rsi, type_str
.copy_ts:
    mov al, [rsi]
    mov [rdi], al
    cmp al, 0
    je .done_ts
    inc rdi
    inc rsi
    inc r8
    jmp .copy_ts
.done_ts:
    mov al, ','
    mov [rdi], al
    inc r8
    ; append item + comma to buffer_space2
    mov rdi, buffer_space2
    add rdi, r9
    mov rsi, input_buffer
.copy_val_str:
    mov al, [rsi]
    mov [rdi], al
    cmp al, 0
    je .done_val_str
    inc rdi
    inc rsi
    inc r9
    jmp .copy_val_str
.done_val_str:
    mov byte [buffer_space2 + r9], ','
    inc r9
    jmp .next_item

.done:
    dec r8
    dec r9
    mov byte [buffer_space1 + r8], 0
    mov byte [buffer_space2 + r9], 0

    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret
.done_error:
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax
    jmp wrongParameters
    ret

;---------------------------------
; len in rbx
; address : bufferspace1 : rdi
;---------------------------------
printDescribe:
    push rax
    push rcx
    push rbx
    push rsi
    push rdi

    xor rcx, rcx
    xor rdx, rdx
    mov al, ','
    mov [rdi + rbx], al

.firstLoop:
    cmp rbx, rdx
    jl .done
    mov al, [rdi + rdx]
    cmp al, ','
    je .secondLoop
    cmp al, 0
    je .final
    cmp al, NL
    je .final
    inc rdx
    jmp .firstLoop

.secondLoop:
    mov al, 0
    mov [rdi + rdx], al
    mov rsi, rdi
    add rsi, rcx
    call printString
    call newLine
    inc rdx
    mov rcx, rdx
    jmp .firstLoop

.final:
    mov al, 0
    mov [rdi + rdx], al
    mov rsi, rdi
    add rsi, rcx
    call printString
    call newLine
.done:
    pop rdi
    pop rsi
    pop rbx
    pop rcx
    pop rax
    ret

;---------------------------------------------------------
;RSI = address of source buffer (buffer_space1)
;RDI = address of destination buffer (buffer_space2)
;---------------------------------------------------------
tableExtractTypeOfColumns:
    push    rax
    push    rcx
    push    rbx
    push    rsi
    push    rdi

    xor     rcx, rcx
    xor     rbx, rbx

.scan_loop:
    mov     al, [rsi + rcx]
    cmp     al, 0
    je      .done
    cmp     al, NL
    je      .done
    cmp     al, 13  
    je      .done

    cmp     al, ':'
    jne     .next_char
    inc     rcx    

.copy_type:
    mov     al, [rsi + rcx]
    cmp     al, 0
    je      .done
    cmp     al, NL
    je      .done
    cmp     al, 13
    je      .done
    cmp     al, ','
    je      .copy_comma

    mov     [rdi + rbx], al
    inc     rcx
    inc     rbx
    jmp     .copy_type

.copy_comma:
    mov     [rdi + rbx], al
    inc     rcx
    inc     rbx
    jmp     .scan_loop

.next_char:
    inc     rcx
    jmp     .scan_loop

.done:
    mov     byte [rdi + rbx], 0
    pop     rdi
    pop     rsi
    pop     rbx
    pop     rcx
    pop     rax
    ret


;---------------------------------------------------------
;RSI = address of null-terminated string
;RAX = 0 if valid integer, 1 otherwise
;---------------------------------------------------------
isValidInteger:
    push rbx
    push rcx

    mov rax, 1   
    mov rcx, rsi            
    ; check optional sign
    mov bl, [rsi]
    cmp bl, '+'             
    je .skip_sign
    cmp bl, '-'             
    je .skip_sign
    jmp .check_digit

.skip_sign:
    inc rsi

.check_digit:
    mov bl, [rsi]
    cmp bl, 0
    je .done 

.digit_loop:
    mov bl, [rsi]
    cmp bl, 0
    je .valid    
    cmp bl, '0'
    jb .done     
    cmp bl, '9'
    ja .done  

    inc rsi
    jmp .digit_loop

.valid:
    xor rax, rax

.done:
    pop rcx
    pop rbx
    ret

;---------------------------------------------------------
;RSI = address of null-terminated string
;RAX = 0 if valid string (starts and ends with "), 1 otherwise
;---------------------------------------------------------
isValidString:
    push rbx
    push rcx
    push rdx

    mov rax, 1 
    ; check first character == '"'
    mov bl, [rsi]
    cmp bl, '"'
    jne .done

    ; last character before null terminator
    mov rcx, rsi
.find_end:
    mov bl, [rcx]
    cmp bl, 0
    je .check_last
    inc rcx
    jmp .find_end

.check_last:
    dec rcx 
    mov bl, [rcx]
    cmp bl, '"'
    jne .done

    xor rax, rax 

.done:
    pop rdx
    pop rcx
    pop rbx
    ret

;---------------------------------
;---------------------------------
show_files:
    push rax
    push rbx
    push rcx
    push rdi
    push rsi
    push r12
    push r13
    push r14
    push r9
    push r8

    mov rax, sys_open
    lea rdi, [rel dot]
    xor rsi, rsi            ; flags = O_RDONLY
    xor rdx, rdx            ; mode = 0
    syscall
    cmp rax, 0
    js .show_error
    mov r12, rax            ; save directory fd

.read_dir:
    mov rax, sys_getdents
    mov rdi, r12
    lea rsi, [rel dirbuf]
    mov rdx, bufferlen
    syscall
    cmp rax, 0
    je .done         
    js .show_error  
    mov r13, rax            ; bytes read
    mov rbx, dirbuf         ; buffer pointer

.next_entry:
    cmp r13, 0
    je .read_dir

    mov dx, [rbx + 16]      ; d_reclen (record length)
    movzx r14, dx

    lea rsi, [rbx + 18]

    add rbx, r14
    sub r13, r14

    mov rdi, rsi
    call GetStrlen
    cmp rdx, 5
    jl .next_entry

    mov rdi, buffer_space1
    mov r8, rdx
    sub r8, 4
    mov r9, rdx
    call copyRange
    mov r9, rsi
    mov rsi, buffer_space1
    mov rdi, tbl_ext
    call strCompare
    cmp rax, 0
    jne .next_entry

    mov rsi, r9
    call printString
    call newLine

    jmp .next_entry

.done:
    mov rax, sys_close
    mov rdi, r12
    syscall

    jmp .cleanup

.show_error:
    mov rsi, error_open_dir
    call printString
    jmp .cleanup


.cleanup:
    pop r8
    pop r9
    pop r14
    pop r13
    pop r12
    pop rsi
    pop rdi
    pop rcx
    pop rbx
    pop rax
    ret


wrongParameters:
    call printWrongParams
    jmp main_loop

tableDoesntExist:
    mov rsi, error_table_doesnt_exist
    call printString
    jmp main_loop



;---------------------------------

;---------------------------------

;---------------------------------

;---------------------------------

;---------------------------------

;---------------------------------

handleExit:
    mov     rax, sys_exit
    xor     rdi, rdi
    syscall


handleCreate:
    push r8
    
    mov rsi, param_buffer  
    mov rdi, table_name
    call saveTableNameCreate

    ;check file existance
    mov rdi, table_name
    call openFile
    mov [FDdst], rax
    cmp rax, 0
    jge .file_exist_error ; if file opened successfully -> error

    ;check name
    mov rdi, table_name
    mov rsi, leftP
    call findPattern
    cmp rdx, 0
    jge wrongParameters
    mov rdi, table_name
    mov rsi, rightP
    call findPattern
    cmp rdx, 0
    jge wrongParameters

    ; extract columns
    mov rdi, param_buffer
    mov rsi, leftP
    call findPattern
    cmp rdx, 0
    jl wrongParameters
    mov r8, rdx
    mov rdi, param_buffer
    mov rsi, rightP
    call findPattern
    cmp rdx, 0
    jl wrongParameters

    ; save content between () in bufer_space_2
    mov rsi, r8
    inc rsi
    dec rdx
    mov rdi, param_buffer
    call copyRangeInPlace

    mov rdi, param_buffer
    call GetStrlen
    mov al, ','
    mov [param_buffer + rdx], al
    inc rdx
    mov al, 0
    mov [param_buffer + rdx], al

    mov rdi, param_buffer
    call createValidateTableColumns
    cmp rax, 0
    jl wrongParameters

    ; write in file
    mov rdi, buffer_space2
    call GetStrlen
    dec rdx
    mov     rdi, table_name            
    call    createFile                 
    mov     [FDdst], rax             


    mov rdi, buffer_space2
    call GetStrlen
    dec rdx
    mov al, NL
    mov [rdi + rdx], al
    inc rdx

    mov     rdi, [FDdst]              
    mov     rsi, buffer_space2         
    ; mov     rdx, [write_data_len]              ; Load length of data to write
    call    writeFile                   
    mov     rdi, [FDdst]                  
    call    closeFile 
    jmp main_loop

.file_exist_error:
    mov rsi, error_create_exist
    call printString
    call newLine
    jmp main_loop


handleInsert:
    ; save name in table_name,
    mov rsi, VALUES
    mov rdi, param_buffer
    call findPattern
    cmp rdx, 0
    jl wrongParameters
    dec rdx
    mov rsi, param_buffer
    mov rdi, table_name
    mov r8, 0
    mov r9, rdx
    call copyRange 
    mov rdi, table_name
    call trimString
    mov rdi, table_name
    call addDotTBL
    ; check file existance
    call openFile
    mov [FDdst], rax
    cmp rax, 0
    jl tableDoesntExist

    ; save values in param_buffer
    mov rdi, param_buffer
    add r9, 7
    mov rsi, r9
    call GetStrlen
    call copyRangeInPlace
    call trimString

    ; extract values (remove parentheses)
    mov rdi, param_buffer
    mov rsi, leftP
    call findPattern
    cmp rdx, 0
    jl wrongParameters
    mov r8, rdx
    mov rdi, param_buffer
    mov rsi, rightP
    call findPattern
    cmp rdx, 0
    jl wrongParameters

    mov rsi, r8
    inc rsi
    dec rdx
    mov rdi, param_buffer
    call copyRangeInPlace

    ; extract column type of table to buffer_space3
    mov     rdi, [FDdst]               
    mov     rsi, buffer_space1 
    mov     rdx, bufferlen  
    call    readFile
    mov rsi, buffer_space1
    mov rdi, buffer_space3
    call tableExtractTypeOfColumns
    mov     rdi, [FDdst]
    call    closeFile

    ; extract column type of input 
    call insertExtractTypes
    
    ; check input values and table columns
    mov rdi, buffer_space1
    call GetStrlen
    mov r8, rdx
    mov rdi, buffer_space3
    call GetStrlen
    mov r9, rdx
    xor r8, r9
    cmp r8, 0
    jne .invlid_number_of_values

    mov rdi, buffer_space1
    mov rsi, buffer_space3
    call strCompare
    cmp rax, 0
    jne .type_mismatch

    ; add newLine at the end of data
    mov rdi, buffer_space2
    call GetStrlen
    mov al, NL
    mov [rdi + rdx], al
    inc rdx
    mov r10, rdx

    ; append data to table
    mov     rdi, table_name  
    call    appendFile         
    mov     [FDappend], rax                    
    mov     rdi, [FDappend]                    
    ; mov     rsi, nl 
    ; mov     rdx, 1
    ; call    writeFile 
    mov     rsi, buffer_space2 
    mov     rdx, r10    
    call    writeFile 
    mov     rdi, [FDappend]
    call    closeFile  

    jmp main_loop


.invlid_number_of_values:
    mov rsi, error_invalid_number_of_values
    call printString
    jmp main_loop

.type_mismatch:
    mov rsi, error_type_mismatch
    call printString
    jmp main_loop

handleSelect:
    mov rsi, temp_msg
    call printString
    call newLine
    
    jmp main_loop

handleDelete:
    mov rsi, temp_msg
    call printString
    call newLine
    
    jmp main_loop

handleUpdate:
    mov rsi, temp_msg
    call printString
    call newLine
    
    jmp main_loop

handleDescribe:
    mov rdi, param_buffer
    call addDotTBL
    
    ; open file
    mov rdi, param_buffer
    call openFile
    mov [FDdst], rax
    cmp rax, 0
    jl tableDoesntExist

    ; read content
    mov     rdi, [FDdst]               
    mov     rsi, buffer_space1 
    mov     rdx, bufferlen  
    call    readFile
    mov rbx, rax       
    mov     rdi, [FDdst]      
    call    closeFile         
    
    ; print describe!
    mov rdi, rsi
    call printDescribe

    jmp main_loop

handleDrop:
    mov rdi, param_buffer
    call append_tbl_ext
    
    call deleteFile
    cmp rax, 0
    jge .done
    jmp tableDoesntExist

.done:
    jmp main_loop

handleShow:
    call show_files
    
    jmp main_loop

handleUnknown:
    mov rsi, unknown_msg
    call printString
    call newLine

    jmp main_loop

_start:

    main_loop:
        call clearBuffers
        mov rsi, prompt_msg
        call printString

        call readLine
        mov rdi, input_buffer
        call trimString

        call decodeCommand
        
        cmp rax, -1
        je handleUnknown

        cmp rax, 0
        je handleExit

        cmp rax, 1
        je handleCreate

        cmp rax, 2
        je handleInsert

        cmp rax, 3
        je handleSelect

        cmp rax, 4
        je handleDelete

        cmp rax, 5
        je handleUpdate

        cmp rax, 6
        je handleDescribe

        cmp rax, 7
        je handleDrop

        cmp rax, 8
        je handleShow

        jmp main_loop
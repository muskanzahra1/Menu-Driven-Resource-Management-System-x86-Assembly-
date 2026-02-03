.model small
.stack 100h

.data
    ; --- Menu & UI ---
    menuMsg     db 13,10,'--- RESOURCE MANAGEMENT ---',13,10
                db '1. Add Record',13,10
                db '2. View All & Totals',13,10
                db '3. Delete Record',13,10  ; NEW OPTION
                db '4. Exit',13,10,'Choice: $'
    
    srPrompt    db 13,10,'Enter Sr# (1-99): $'
    delPrompt   db 13,10,'Enter Sr# to DELETE: $' ; NEW
    notFndMsg   db 13,10,'Error: Record not found!$' ; NEW
    delSuccess  db 13,10,'Record deleted successfully!$' ; NEW
    dupSrMsg    db 13,10,'Error: Serial number already exists! Press any key...$'
    namePrompt  db 13,10,'Enter Name: $'
    famPrompt   db 13,10,'Family Members: $'
    watPrompt   db 13,10,'Water (Liters): $'
    flrPrompt   db 13,10,'Floor (kg): $'
    plsPrompt   db 13,10,'Pulses (kg): $'
    
    hdr         db 13,10,13,10,'Sr#  Name        Mem  Wat  Flr  Pls',13,10
                db '-------------------------------------$'
    totHdr      db 13,10,'-------------------------------------',13,10
                db 'TOTALS:      $'
    newline     db 13, 10, '$'
    space       db ' $'
    doubleSpace db '  $'
    tripleSpace db '   $'
    
    ; --- Data Storage ---
    srArray     db 10 dup(0)
    memArray    db 10 dup(0)
    watArray    db 10 dup(0)
    flrArray    db 10 dup(0)
    plsArray    db 10 dup(0)
    namesArray  db 100 dup(' ')   ; 10 records x 10 chars
    
    recCount    dw 0
    t_mem       dw 0
    t_wat       dw 0
    t_flr       dw 0
    t_pls       dw 0
    
    errMsg      db 13,10,'Invalid input! Must be 1-99. Try again.$'
    fullMsg     db 13,10,'Database full! Max 10 records.$'

.code
main:
    mov ax, @data
    mov ds, ax

displayMenu:
    mov ah, 9
    mov dx, offset menuMsg
    int 21h

    mov ah, 1
    int 21h
    cmp al, '1'
    je addOption
    cmp al, '2'
    je viewOption
    cmp al, '3'
    je deleteOption  ; JUMP TO DELETE
    cmp al, '4'
    je terminate
    jmp displayMenu

; ========= ADD RECORD =========
addOption:
    cmp recCount, 10
    jl notFull
    mov ah, 9
    mov dx, offset fullMsg
    int 21h
    jmp displayMenu
    
notFull:
getSerial:
    mov ah, 9
    mov dx, offset srPrompt
    int 21h
    call getNumber
    cmp ax, 0
    je getSerial
    
    mov bx, ax  
    mov cx, recCount
    mov si, 0
    jcxz serialOK
checkLoop:
    mov al, srArray[si]
    mov ah, 0
    cmp ax, bx
    je duplicateError
    inc si
    loop checkLoop
    
serialOK:
    mov si, recCount
    mov srArray[si], bl
    
    mov ah, 9
    mov dx, offset namePrompt
    int 21h
    
    mov ax, recCount
    mov dl, 10
    mul dl
    mov si, ax
    mov cx, 0
    
readNameLoop:
    mov ah, 1
    int 21h
    cmp al, 13
    je nameDone
    mov namesArray[si], al
    inc si
    inc cx
    cmp cx, 9
    jb readNameLoop
    
nameDone:
fillSpaces:
    cmp cx, 10
    jae getFamilyMembers
    mov namesArray[si], ' '
    inc si
    inc cx
    jmp fillSpaces
    
getFamilyMembers:
    mov dx, offset famPrompt
    mov ah, 9
    int 21h
    call getNumber
    mov si, recCount
    mov memArray[si], al
    add t_mem, ax
    
getWater:
    mov ah, 9
    mov dx, offset watPrompt
    int 21h
    call getNumber
    mov si, recCount
    mov watArray[si], al
    add t_wat, ax
    
getFloor:
    mov ah, 9
    mov dx, offset flrPrompt
    int 21h
    call getNumber
    mov si, recCount
    mov flrArray[si], al
    add t_flr, ax
    
getPulses:
    mov ah, 9
    mov dx, offset plsPrompt
    int 21h
    call getNumber
    mov si, recCount
    mov plsArray[si], al
    add t_pls, ax
    
    inc recCount
    jmp displayMenu
    
duplicateError:
    mov ah, 9
    mov dx, offset dupSrMsg
    int 21h
    mov ah, 1
    int 21h
    jmp getSerial

; ========= DELETE RECORD =========
deleteOption:
    mov ah, 9
    mov dx, offset delPrompt
    int 21h
    call getNumber
    
    mov bx, ax          ; Search for this value
    mov cx, recCount
    jcxz noRecords      ; Nothing to delete
    mov si, 0

findLoop:
    mov al, srArray[si]
    mov ah, 0
    cmp ax, bx
    je foundIt
    inc si
    loop findLoop
    
    ; If not found
    mov ah, 9
    mov dx, offset notFndMsg
    int 21h
    jmp displayMenu

foundIt:
    ; Substract this record's data from totals before deleting
    mov al, memArray[si]
    mov ah, 0
    sub t_mem, ax
    mov al, watArray[si]
    mov ah, 0
    sub t_wat, ax
    mov al, flrArray[si]
    mov ah, 0
    sub t_flr, ax
    mov al, plsArray[si]
    mov ah, 0
    sub t_pls, ax

shiftLoop:
    mov di, si
    inc di              ; DI = SI + 1 (Next record)
    cmp di, recCount
    jae finishDelete

    ; Shift simple arrays
    mov al, srArray[di]
    mov srArray[si], al
    mov al, memArray[di]
    mov memArray[si], al
    mov al, watArray[di]
    mov watArray[si], al
    mov al, flrArray[di]
    mov flrArray[si], al
    mov al, plsArray[di]
    mov plsArray[si], al

    ; Shift Name (10 characters)
    push cx
    push si
    push di
    
    mov ax, si
    mov dl, 10
    mul dl
    mov si, ax          ; SI = SI * 10
    
    mov ax, di
    mov dl, 10
    mul dl
    mov di, ax          ; DI = DI * 10
    
    mov cx, 10
nameShift:
    mov al, namesArray[di]
    mov namesArray[si], al
    inc si
    inc di
    loop nameShift
    
    pop di
    pop si
    pop cx

    inc si
    jmp shiftLoop

finishDelete:
    dec recCount
    mov ah, 9
    mov dx, offset delSuccess
    int 21h
    jmp displayMenu

; ========= VIEW ALL & TOTALS =========
viewOption:
    mov ah, 9
    mov dx, offset hdr
    int 21h
    
    mov cx, recCount
    jcxz noRecords
    mov bx, 0

printRecords:
    push cx
    mov ah, 9
    mov dx, offset newline
    int 21h
    
    mov al, srArray[bx]
    mov ah, 0
    call printNumber
    
    mov ah, 9
    mov dx, offset tripleSpace
    int 21h
    
    push bx
    mov ax, bx
    mov dl, 10
    mul dl
    mov si, ax
    pop bx
    mov cx, 10
printName:
    mov dl, namesArray[si]
    mov ah, 2
    int 21h
    inc si
    loop printName
    
    mov ah, 9
    mov dx, offset doubleSpace
    int 21h
    
    mov al, memArray[bx]
    mov ah, 0
    call printNumber
    mov ah, 9
    mov dx, offset tripleSpace
    int 21h
    
    mov al, watArray[bx]
    mov ah, 0
    call printNumber
    mov ah, 9
    mov dx, offset tripleSpace
    int 21h
    
    mov al, flrArray[bx]
    mov ah, 0
    call printNumber
    mov ah, 9
    mov dx, offset tripleSpace
    int 21h
    
    mov al, plsArray[bx]
    mov ah, 0
    call printNumber
    
    inc bx
    pop cx
    loop printRecords
    
    mov ah, 9
    mov dx, offset totHdr
    int 21h
    
    mov ax, t_mem
    call printNumber
    mov ah, 9
    mov dx, offset tripleSpace
    int 21h
    
    mov ax, t_wat
    call printNumber
    mov ah, 9
    mov dx, offset tripleSpace
    int 21h
    
    mov ax, t_flr
    call printNumber
    mov ah, 9
    mov dx, offset tripleSpace
    int 21h
    
    mov ax, t_pls
    call printNumber

noRecords:
    mov ah, 9
    mov dx, offset newline
    int 21h
    jmp displayMenu

; ========= HELPERS =========
getNumber proc
    mov cx, 0
    mov bx, 0
getDigitLoop:
    mov ah, 1
    int 21h
    cmp al, 13
    je checkValid
    sub al, '0'
    mov ah, 0
    push ax
    inc cx
    cmp cx, 2
    jne getDigitLoop
    pop bx
    pop ax
    mov dl, 10
    mul dl
    add ax, bx
    ret
checkValid:
    cmp cx, 1
    je gotOne
    mov ax, 0
    ret
gotOne:
    pop ax
    ret
getNumber endp

printNumber proc
    push bx
    push cx
    push dx
    cmp ax, 10
    jb single
    mov bl, 10
    div bl
    mov cl, ah
    mov dl, al
    add dl, '0'
    mov ah, 2
    int 21h
    mov dl, cl
    add dl, '0'
    int 21h
    jmp pDone
single:
    add al, '0'
    mov dl, al
    mov ah, 2
    int 21h
    mov dl, ' '
    int 21h
pDone:
    pop dx
    pop cx
    pop bx
    ret
printNumber endp

terminate:
    mov ah, 4ch
    int 21h
end main
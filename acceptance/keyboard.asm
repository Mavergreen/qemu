; SeaBIOS boot sector for the Cocoa acceptance check on the pc machine.
; Echo the expected key to COM1 and request ACPI S5 on the PIIX4.
bits 16
org 0x7c00
    xor ax, ax
    mov ds, ax
    cld
    mov si, prompt
put:
    lodsb
    test al, al
    jz key
    mov ah, 14
    mov bx, 7
    int 0x10
    jmp put
key:
    xor ah, ah
    int 0x16
    cmp al, 'k'
    jne key
    mov dx, 0x3f8
    out dx, al
    mov dx, 0x604
    mov ax, 0x2000
    out dx, ax
    jmp $
prompt db 'Mavergreen keyboard test. Press k', 0
times 510-($-$$) db 0
dw 0xaa55
times 1048576-($-$$) db 0

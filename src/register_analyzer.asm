%include "io64.inc"

section .data
    value_a     dq 100
    value_b     dq 250
    value_c     dq 500
    byte_data   db 0x3A
    word_data   dw 0x1234

    numbers     dq 10, 20, 30, 40, 50

    bit_a       db 0x3C
    bit_b       db 0x0F

    s_t1        db "Task 1  RAX RBX RCX AL DX: ", 0
    s_hdr       db "        [64 | 32 | 16 | H8 | L8]", 0
    s_rax       db "RAX     ", 0
    s_rbx       db "RBX     ", 0
    s_rcx       db "RCX     ", 0
    s_rdx       db "RDX     ", 0
    s_spec      db "RSP before/after push, RIP step (bytes): ", 0
    s_seg       db "CS DS SS ES: ", 0
    s_imm       db "Reg/imm RAX RCX RDX: ", 0
    s_mem       db "Memory  direct indirect based [1] [2] [4]: ", 0
    s_flg_hdr   db "Flags           result  ZF CF SF OF", 0
    s_flg_zf    db "25 - 25 (64)    ", 0
    s_flg_cf    db "3 - 5   (16)    ", 0
    s_flg_of    db "127 + 1 (8)     ", 0
    s_and       db "AND 0x3C,0x0F = ", 0
    s_or        db "OR  0x3C,0x0F = ", 0
    s_xor       db "XOR 0x3C,0x0F = ", 0
    s_not       db "NOT 0x3C      = ", 0
    s_not_flg   db "NOT changed RFLAGS (1 = yes): ", 0
    s_eq        db " = ", 0

section .bss
    snap_q      resq 1
    snap_d      resd 1
    snap_w      resw 1
    snap_h      resb 1
    snap_l      resb 1

    rsp_before  resq 1
    rsp_after   resq 1
    rip_first   resq 1
    rip_second  resq 1
    seg_cs      resw 1
    seg_ds      resw 1
    seg_ss      resw 1
    seg_es      resw 1

    res_direct   resq 1
    res_indirect resq 1
    res_based    resq 1
    res_elem1    resq 1
    res_elem2    resq 1
    res_elem4    resq 1

    res_zf      resq 1
    res_cf      resw 1
    res_of      resb 1
    flags_zf    resq 1
    flags_cf    resq 1
    flags_of    resq 1

    and_result  resb 1
    or_result   resb 1
    xor_result  resb 1
    not_result  resb 1
    flags_before_not resq 1
    flags_after_not  resq 1

section .text
global main

main:
    mov rbp, rsp
    push rbx

    ; Part 1: Register Operations and Organization 
    mov rax, [value_a]
    mov rbx, [value_b]
    mov rcx, [value_c]
    mov al, [byte_data]
    mov dx, [word_data]
    PRINT_STRING s_t1
    PRINT_HEX 8, rax
    PRINT_CHAR ' '
    PRINT_DEC 8, rbx
    PRINT_CHAR ' '
    PRINT_DEC 8, rcx
    PRINT_CHAR ' '
    PRINT_HEX 1, al
    PRINT_CHAR ' '
    PRINT_HEX 2, dx
    NEWLINE

    PRINT_STRING s_hdr
    NEWLINE
    mov rax, 0x123456789ABCDEF0
    call show_rax
    mov al, 0x55
    call show_rax
    mov ax, 0x1122
    call show_rax
    mov eax, 0xAABBCCDD
    call show_rax

    mov rbx, 0x1111222233334444
    mov bl, 0xFF
    call show_rbx
    mov rcx, 0x5555666677778888
    mov ch, 0xEE
    call show_rcx
    mov rdx, 0x99990000AAAABBBB
    mov edx, 0x12345678
    call show_rdx

    mov [rsp_before], rsp
    push rax
    mov [rsp_after], rsp
    pop rax
    lea rax, [rel $]
    mov [rip_first], rax
    lea rax, [rel $]
    mov [rip_second], rax
    mov [seg_cs], cs
    mov [seg_ds], ds
    mov [seg_ss], ss
    mov [seg_es], es

    PRINT_STRING s_spec
    PRINT_HEX 8, [rsp_before]
    PRINT_CHAR ' '
    PRINT_HEX 8, [rsp_after]
    PRINT_CHAR ' '
    mov rax, [rip_second]
    sub rax, [rip_first]
    PRINT_DEC 8, rax
    NEWLINE
    PRINT_STRING s_seg
    PRINT_HEX 2, [seg_cs]
    PRINT_CHAR ' '
    PRINT_HEX 2, [seg_ds]
    PRINT_CHAR ' '
    PRINT_HEX 2, [seg_ss]
    PRINT_CHAR ' '
    PRINT_HEX 2, [seg_es]
    NEWLINE

    ; Part 2: Addressing Modes 
    mov rbx, [value_b]
    mov rax, rbx
    mov rcx, 100
    mov rdx, 0x1234
    PRINT_STRING s_imm
    PRINT_DEC 8, rax
    PRINT_CHAR ' '
    PRINT_DEC 8, rcx
    PRINT_CHAR ' '
    PRINT_HEX 8, rdx
    NEWLINE

    mov rax, [numbers]
    mov [res_direct], rax

    lea rbx, [numbers]
    mov rax, [rbx]
    mov [res_indirect], rax

    mov rcx, 2
    mov rax, [rbx + rcx*8]
    mov [res_based], rax

    mov rax, [rbx + 8]
    mov [res_elem1], rax
    mov rcx, 1
    mov rax, [rbx + rcx*8 + 8]
    mov [res_elem2], rax
    mov rcx, 2
    mov rax, [rbx + rcx*8 + 16]
    mov [res_elem4], rax

    PRINT_STRING s_mem
    PRINT_DEC 8, [res_direct]
    PRINT_CHAR ' '
    PRINT_DEC 8, [res_indirect]
    PRINT_CHAR ' '
    PRINT_DEC 8, [res_based]
    PRINT_CHAR ' '
    PRINT_DEC 8, [res_elem1]
    PRINT_CHAR ' '
    PRINT_DEC 8, [res_elem2]
    PRINT_CHAR ' '
    PRINT_DEC 8, [res_elem4]
    NEWLINE

    ; Part 3: Processor Flags 
    mov rax, 25
    sub rax, 25
    pushfq
    pop qword [flags_zf]
    mov [res_zf], rax

    mov ax, 3
    sub ax, 5
    pushfq
    pop qword [flags_cf]
    mov [res_cf], ax

    mov al, 127
    add al, 1
    pushfq
    pop qword [flags_of]
    mov [res_of], al

    PRINT_STRING s_flg_hdr
    NEWLINE
    PRINT_STRING s_flg_zf
    PRINT_HEX 8, [res_zf]
    PRINT_CHAR 9
    mov rcx, [flags_zf]
    call print_flags
    PRINT_STRING s_flg_cf
    PRINT_HEX 2, [res_cf]
    PRINT_CHAR 9
    mov rcx, [flags_cf]
    call print_flags
    PRINT_STRING s_flg_of
    PRINT_HEX 1, [res_of]
    PRINT_CHAR 9
    mov rcx, [flags_of]
    call print_flags

    ; Part 4: Bitwise Operations 
    mov al, [bit_a]
    and al, [bit_b]
    mov [and_result], al

    mov al, [bit_a]
    or al, [bit_b]
    mov [or_result], al

    mov al, [bit_a]
    xor al, [bit_b]
    mov [xor_result], al

    mov al, [bit_a]
    pushfq
    pop qword [flags_before_not]
    not al
    pushfq
    pop qword [flags_after_not]
    mov [not_result], al

    PRINT_STRING s_and
    PRINT_HEX 1, [and_result]
    PRINT_STRING s_eq
    mov al, [and_result]
    call print_bin8
    NEWLINE
    PRINT_STRING s_or
    PRINT_HEX 1, [or_result]
    PRINT_STRING s_eq
    mov al, [or_result]
    call print_bin8
    NEWLINE
    PRINT_STRING s_xor
    PRINT_HEX 1, [xor_result]
    PRINT_STRING s_eq
    mov al, [xor_result]
    call print_bin8
    NEWLINE
    PRINT_STRING s_not
    PRINT_HEX 1, [not_result]
    PRINT_STRING s_eq
    mov al, [not_result]
    call print_bin8
    NEWLINE

    mov rax, [flags_before_not]
    cmp rax, [flags_after_not]
    setne al
    PRINT_STRING s_not_flg
    PRINT_DEC 1, al
    NEWLINE

    pop rbx
    xor rax, rax
    ret

print_snap:
    PRINT_HEX 8, [snap_q]
    PRINT_CHAR ' '
    PRINT_HEX 4, [snap_d]
    PRINT_CHAR ' '
    PRINT_HEX 2, [snap_w]
    PRINT_CHAR ' '
    PRINT_HEX 1, [snap_h]
    PRINT_CHAR ' '
    PRINT_HEX 1, [snap_l]
    NEWLINE
    ret

print_flags:
    bt rcx, 6
    setc dl
    PRINT_DEC 1, dl
    PRINT_CHAR ' '
    bt rcx, 0
    setc dl
    PRINT_DEC 1, dl
    PRINT_CHAR ' '
    bt rcx, 7
    setc dl
    PRINT_DEC 1, dl
    PRINT_CHAR ' '
    bt rcx, 11
    setc dl
    PRINT_DEC 1, dl
    NEWLINE
    ret

print_bin8:
    mov cl, al
    mov r8, 8
.next_bit:
    shl cl, 1
    setc dl
    add dl, '0'
    PRINT_CHAR dl
    dec r8
    jnz .next_bit
    ret

show_rax:
    mov [snap_q], rax
    mov [snap_d], eax
    mov [snap_w], ax
    mov [snap_h], ah
    mov [snap_l], al
    PRINT_STRING s_rax
    call print_snap
    ret

show_rbx:
    mov [snap_q], rbx
    mov [snap_d], ebx
    mov [snap_w], bx
    mov [snap_h], bh
    mov [snap_l], bl
    PRINT_STRING s_rbx
    call print_snap
    ret

show_rcx:
    mov [snap_q], rcx
    mov [snap_d], ecx
    mov [snap_w], cx
    mov [snap_h], ch
    mov [snap_l], cl
    PRINT_STRING s_rcx
    call print_snap
    ret

show_rdx:
    mov [snap_q], rdx
    mov [snap_d], edx
    mov [snap_w], dx
    mov [snap_h], dh
    mov [snap_l], dl
    PRINT_STRING s_rdx
    call print_snap
    ret

%include "io64.inc"

section .text
global main

main:
    mov rbp, rsp
    push rbx

    pop rbx
    xor rax, rax
    ret

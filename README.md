# Assignment 2: Register and memory operations analyzer

## A. Project overview

This assignment is about how an x86-64 processor keeps and moves data: registers, memory addressing, flags and bit operations. I wrote one NASM program, `src/register_analyzer.asm`, that runs a set of small experiments and prints the results. That way I can check every value twice, in the SASM output window and in the debugger.

What the program does:

- loads the given variables into registers and shows how RAX, EAX, AX, AH and AL are connected (and the same for RBX, RCX and RDX)
- reads RSP, RIP and the segment registers
- reads elements of the `numbers` array with different addressing modes and saves every result in its own variable
- runs three arithmetic operations and saves RFLAGS after each one, so ZF, CF, SF and OF can be checked
- does AND, OR, XOR and NOT on two bytes and prints the results in hex and in binary

## B. Register organization

### General-purpose registers

x86-64 has 16 general-purpose registers: RAX, RBX, RCX, RDX, RSI, RDI, RBP, RSP and R8 to R15. Each of them is 64 bits, and its smaller parts have their own names. For RAX, EAX is the low 32 bits, AX is the low 16 bits, AL is the low 8 bits and AH is bits 8 to 15. All of these names point to the same register, so when one part changes, the bigger parts change too.

| 64-bit | 32-bit | 16-bit | High 8 bits | Low 8 bits |
| --- | --- | --- | --- | --- |
| RAX | EAX | AX | AH | AL |
| RBX | EBX | BX | BH | BL |
| RCX | ECX | CX | CH | CL |
| RDX | EDX | DX | DH | DL |

### Task 1: loading the variables

The program loads `value_a`, `value_b` and `value_c` into RAX, RBX and RCX, then `byte_data` into AL and `word_data` into DX. The output is `3A 250 500 3A 1234`.

RAX shows 3A instead of 100. The reason is that AL is the lowest byte of RAX. RAX held 100 (0x64), and loading `byte_data` into AL replaced that byte with 0x3A. This was the first example of the register relationship, even before the real experiment.

### Task 2: the RAX experiment

| Step | Instruction | RAX | EAX | AX | AH | AL |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `mov rax, 0x123456789ABCDEF0` | 123456789ABCDEF0 | 9ABCDEF0 | DEF0 | DE | F0 |
| 3 | `mov al, 0x55` | 123456789ABCDE55 | 9ABCDE55 | DE55 | DE | 55 |
| 5 | `mov ax, 0x1122` | 123456789ABC1122 | 9ABC1122 | 1122 | 11 | 22 |
| 7 | `mov eax, 0xAABBCCDD` | 00000000AABBCCDD | AABBCCDD | CCDD | CC | DD |

Writing to AL changed only the last byte of RAX, and writing to AX changed only the last two bytes. Everything above them stayed the same. Writing to EAX worked differently: the upper 32 bits of RAX became zero.

This is a rule of x86-64. When an instruction writes a 32-bit register, the processor fills the upper half of the 64-bit register with zeros. AMD designed it this way so the processor does not have to keep and merge the old upper bits, which makes 32-bit code faster. It also means a number in EAX is automatically the same number in RAX. Writes to 8-bit and 16-bit registers still keep the old bits, because that is how they worked on older x86 processors.

The other three registers show the same thing:

| Register | Value loaded | Change | Result |
| --- | --- | --- | --- |
| RBX | 1111222233334444 | `mov bl, 0xFF` | 11112222333344FF |
| RCX | 5555666677778888 | `mov ch, 0xEE` | 555566667777EE88 |
| RDX | 99990000AAAABBBB | `mov edx, 0x12345678` | 0000000012345678 |

The RCX line shows that CH is bits 8 to 15: only the second byte from the right changed.

![RAX at step 1](docs/screenshots/01_rax_initial.png)
![RAX after AL = 0x55](docs/screenshots/02_after_al.png)
![RAX after AX = 0x1122](docs/screenshots/03_after_ax.png)
![RAX after EAX = 0xAABBCCDD](docs/screenshots/04_after_eax.png)

### Special-purpose registers

| Register | What it does | What I saw in SASM |
| --- | --- | --- |
| RIP | Holds the address of the next instruction to run | 0x401C3C (`main+1884`) at the line after `push rax` |
| RFLAGS | Holds the flag bits (ZF, CF, SF, OF and others) | 0x202 (only IF set) before the flag tests, then changed after `sub` and `add` |
| RSP | Points to the top of the stack | 0x61FE60 before `push rax`, 0x61FE58 after it |
| RBP | Base of the stack frame, used to reach local variables | Equal to RSP at the start of `main` |
| CS | Code segment | 0x33 |
| DS | Data segment | 0x0 |
| SS | Stack segment | 0x2B |
| ES | Extra segment | 0x0 |

RAX, RBX, RCX, RDX, RSI, RDI and R8 to R15 are used for normal calculations. RSP and RBP are also general-purpose registers, but they have a fixed job with the stack, so I did not use them for math. RIP, RFLAGS and the segment registers are special: normal instructions like `add` cannot use them. In 64-bit mode memory is flat, so DS, ES and SS have no real effect on addresses. That is why DS and ES were simply 0 in my run and the program still read and wrote memory normally. My program only reads the segment registers (`mov [seg_cs], cs`) and never changes them.

RIP changes on every step. When I pressed F10 in the debugger, RIP grew by the size of the instruction that had just run. x86 instructions can be from 1 to 15 bytes long, so the step is not always the same. Jumps, `call` and `ret` load a completely new address into RIP. In the program I also read RIP twice with `lea rax, [rel $]` and printed the difference. The second address was bigger by exactly the size of the instructions between the two reads: the first `lea` and the `mov` that saves its result.

RSP went down by 8 after `push rax` and came back after `pop rax`, because the stack grows toward lower addresses and one push stores 8 bytes.

![RSP after push rax](docs/screenshots/05_rsp.png)
![RIP and RFLAGS](docs/screenshots/05_rip_rflags.png)
![Segment registers](docs/screenshots/05_segments.png)

## C. Addressing modes

### Register and immediate addressing

```nasm
mov rax, rbx        ; register addressing
mov rcx, 100        ; immediate addressing
mov rdx, 0x1234     ; immediate addressing
```

In every instruction the first operand is the destination and the second one is the source. In `mov rax, rbx` both operands are registers, so the value is taken from RBX while the program runs. RBX held 250, so RAX became 250. In `mov rcx, 100` the source is an immediate, a constant written inside the instruction itself. It is always the same value, and it can only be a source: you cannot write into a constant.

### Memory addressing

For memory operands the processor calculates an effective address:

effective address = base + index × scale + displacement

- The base is a register that holds a starting address. Here it is RBX, loaded with `lea rbx, [numbers]`.
- The index is a register with the element number. Here it is RCX.
- The scale is the size of one element and can be 1, 2, 4 or 8. Here it is 8, because `dq` numbers take 8 bytes.
- The displacement is a constant number of bytes added at the end.

| Mode | Instruction | Effective address | Value | Saved in |
| --- | --- | --- | --- | --- |
| Direct | `mov rax, [numbers]` | numbers | 10 | `res_direct` |
| Register indirect | `mov rax, [rbx]` | RBX | 10 | `res_indirect` |
| Based-indexed | `mov rax, [rbx + rcx*8]`, RCX = 2 | RBX + 16 | 30 | `res_based` |
| Base + displacement | `mov rax, [rbx + 8]` | RBX + 8 | 20 | `res_elem1` |
| Base + index + displacement | `mov rax, [rbx + rcx*8 + 8]`, RCX = 1 | RBX + 16 | 30 | `res_elem2` |
| Base + index + displacement | `mov rax, [rbx + rcx*8 + 16]`, RCX = 2 | RBX + 32 | 50 | `res_elem4` |

The task example used `mov rbx, numbers_address`. I used `lea rbx, [numbers]` instead. LEA only calculates the address and puts it in RBX without reading memory, and it works in SASM. Because each element is 8 bytes, numbers[1] is 8 bytes after the start, numbers[2] is 16 bytes after it and numbers[4] is 32 bytes after it.

![Memory results](docs/screenshots/06_memory_results.png)

## D. Processor flags

- ZF (zero flag) is 1 when the result is zero.
- CF (carry flag) is 1 when an unsigned result does not fit, for example when a subtraction needs a borrow.
- SF (sign flag) is a copy of the highest bit of the result. For signed numbers that bit means "negative".
- OF (overflow flag) is 1 when a signed result does not fit in the register size.

| Operation | Result | ZF | CF | SF | OF |
| --- | --- | --- | --- | --- | --- |
| 25 − 25 (64-bit) | 0 | 1 | 0 | 0 | 0 |
| 3 − 5 (16-bit) | 0xFFFE | 0 | 1 | 1 | 0 |
| 127 + 1 (8-bit) | 0x80 | 0 | 0 | 1 | 1 |

25 − 25 gives 0, so ZF is 1. Nothing else happens: there is no borrow, the top bit is 0 and the result fits.

3 − 5 in 16 bits gives 0xFFFE. As an unsigned number 3 is smaller than 5, so the subtraction has to borrow from outside the 16 bits, and CF becomes 1. The top bit of 0xFFFE is 1, so SF is 1 too. As a signed number 0xFFFE is −2, and −2 fits in 16 bits, so OF stays 0.

127 + 1 in 8 bits gives 0x80. 127 is the biggest positive signed byte, and 0x80 means −128 as a signed byte. Adding two positive numbers gave a negative one, so OF is 1 and SF is 1. As unsigned numbers 127 + 1 = 128, which still fits in a byte (0 to 255), so CF is 0.

The difference between carry and overflow is which kind of number you look at. CF is about unsigned numbers and OF is about signed numbers. The processor always sets both, and the program decides which one matters. 127 + 1 in a byte sets OF but not CF, and 255 + 1 sets CF but not OF.

To read the flags, the program runs `pushfq` right after each `sub` or `add` and saves RFLAGS into a variable, before any other instruction can change it. Then it prints bit 6 (ZF), bit 0 (CF), bit 7 (SF) and bit 11 (OF). I also checked the flags in the debugger with a breakpoint on the line right after each operation.

![ZF after 25 - 25](docs/screenshots/07_flags_zf.png)
![CF and SF after 3 - 5](docs/screenshots/08_flags_cf_sf.png)
![OF after 127 + 1](docs/screenshots/09_flags_of.png)

## E. Bitwise operations

`bit_a` = 0x3C = 00111100 and `bit_b` = 0x0F = 00001111.

| Operation | Operand A | Operand B | Result (hex) | Result (binary) |
| --- | --- | --- | --- | --- |
| AND | 00111100 | 00001111 | 0x0C | 00001100 |
| OR | 00111100 | 00001111 | 0x3F | 00111111 |
| XOR | 00111100 | 00001111 | 0x33 | 00110011 |
| NOT | 00111100 | (none) | 0xC3 | 11000011 |

AND compares the bits one by one and gives 1 only where both bits are 1. Here that is bits 2 and 3, so the result is 0x0C. It is useful for clearing bits with a mask.

OR gives 1 where at least one bit is 1. Bits 0 to 5 are set in one of the operands, so the result is 0x3F. It is useful for turning bits on.

XOR gives 1 where the bits are different. A and B differ in bits 0, 1, 4 and 5, so the result is 0x33. It is useful for flipping bits, and `xor rax, rax` is a common way to set a register to zero.

NOT flips every bit of one operand: 00111100 becomes 11000011, which is 0xC3.

NOT does not change any flags. Intel defines it as a plain bit flip with no flag effects, while AND, OR and XOR update ZF and SF and clear CF and OF. The program checks this: it saves RFLAGS right before and right after `not al` and compares them. The output is `NOT changed RFLAGS (1 = yes): 0`, so the flags stayed the same.

![RAX after NOT, AL = 0xC3](docs/screenshots/10_bitwise.png)
![AND, OR, XOR and NOT results in memory](docs/screenshots/11_bitwise_memory.png)

## F. Instructions to compile and run

1. Install SASM. NASM comes with it.
2. In SASM open Settings → Build, set the mode to x64 and the assembler to NASM.
3. Open `src/register_analyzer.asm` with File → Open.
4. Press F9 (Build and run). The results appear in the output window.
5. To check values in the debugger, click on a line number to put a breakpoint, press F5 to start debugging and F10 to go step by step. Open the registers and memory windows from the Debug menu.

Useful breakpoint lines (SASM stops before the line, so these are right after the instruction being checked):

| What to check | Line |
| --- | --- |
| Registers after Task 1 | 86 |
| RAX after steps 1, 3, 5 and 7 | 101, 103, 105, 107 |
| RSP after `push rax` | 121 |
| Addressing results in memory | 184 |
| Flags after 25 − 25, 3 − 5 and 127 + 1 | 201, 207, 213 |
| AL after NOT | 252 |
| All results in memory | 288 |

Source file: `src/register_analyzer.asm`.

## G. Reflection

The biggest thing I learned about registers is that EAX, AX and AL are just different parts of RAX, and that writing them does not work the same way. I expected `mov eax, ...` to behave like `mov ax, ...`, so it was surprising that it cleared the whole upper half of RAX. Task 1 also caught me: RAX showed 3A instead of 100 because I had loaded AL after RAX. Addressing modes showed me that a memory operand is really a small calculation of base, index, scale and displacement, and that the scale must match the element size. If I used 4 instead of 8 for this `dq` array, I would read the middle of an element.

Flags matter because conditional jumps use them to make every decision in a program, and the same bits can mean different things for signed and unsigned numbers. The hardest part was reading the flags at the right moment, since almost any arithmetic instruction overwrites them, so I saved RFLAGS with `pushfq` right after each operation. Another problem was printing AH, BH, CH and DH: they cannot be passed to the SASM print macros directly, so I copied every part of the register into memory first. Bitwise operations look simple, but they are used a lot in practice, for example to work with masks and hardware settings, to change the case of letters or to set a register to zero quickly.

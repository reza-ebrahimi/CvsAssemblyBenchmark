
    .intel_syntax noprefix
    .text
    .global main

    .section .rodata
msg_usage:  .string "Usage: %s <matA> <matB> <output>"
msg_time:   .string "[ASM] %d multiplications of %dx%d * %dx%d: %ld.%09ld s"
msg_err:    .string "File error"
msg_incomp: .string "Incompatible matrices"
mode_rb:    .string "rb"
mode_wb:    .string "wb"

    .text

matrix_load:
    push    rbp
    mov     rbp, rsp
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15

    mov     r15, rdi

    mov     rdi, 16
    call    malloc
    mov     r12, rax

    mov     rdi, r15
    lea     rsi, mode_rb[rip]
    call    fopen
    test    rax, rax
    jz      .fail
    mov     rbx, rax

    lea     rdi, [r12]
    mov     esi, 4
    mov     edx, 1
    mov     rcx, rbx
    call    fread

    lea     rdi, [r12 + 4]
    mov     esi, 4
    mov     edx, 1
    mov     rcx, rbx
    call    fread

    mov     eax, [r12]
    imul    eax, [r12 + 4]
    mov     r13d, eax
    shl     rax, 3
    mov     rdi, rax
    call    malloc
    mov     [r12 + 8], rax

    mov     rdi, rax
    mov     rsi, r13
    mov     edx, 8
    mov     rcx, rbx
    call    fread

    mov     rdi, rbx
    call    fclose

    mov     rax, r12
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    pop     rbp
    ret
.fail:
    lea     rdi, msg_err[rip]
    call    printf
    mov     edi, 1
    call    exit

matrix_save:
    push    rbp
    mov     rbp, rsp
    push    rbx
    push    r12
    push    r13

    mov     r12, rsi
    mov     r13, rdi

    mov     rdi, r13
    lea     rsi, mode_wb[rip]
    call    fopen
    mov     rbx, rax

    mov     rdi, r12
    mov     esi, 4
    mov     edx, 1
    mov     rcx, rbx
    call    fwrite

    lea     rdi, [r12 + 4]
    mov     esi, 4
    mov     edx, 1
    mov     rcx, rbx
    call    fwrite

    mov     rdi, [r12 + 8]
    mov     eax, [r12]
    imul    eax, [r12 + 4]
    mov     rsi, rax
    mov     edx, 8
    mov     rcx, rbx
    call    fwrite

    mov     rdi, rbx
    call    fclose

    pop     r13
    pop     r12
    pop     rbx
    pop     rbp
    ret

matrix_create:
    push    rbp
    mov     rbp, rsp
    push    rbx
    push    r12
    push    r13

    mov     r12d, edi
    mov     r13d, esi

    mov     rdi, 16
    call    malloc
    mov     rbx, rax
    mov     [rbx], r12d
    mov     [rbx + 4], r13d

    mov     eax, r12d
    imul    eax, r13d
    shl     rax, 3
    mov     rdi, rax
    call    malloc
    mov     [rbx + 8], rax

    mov     rdi, rax
    xor     esi, esi
    mov     eax, r12d
    imul    eax, r13d
    shl     rax, 3
    mov     rdx, rax
    call    memset

    mov     rax, rbx
    pop     r13
    pop     r12
    pop     rbx
    pop     rbp
    ret

matrix_free:
    push    rbp
    mov     rbp, rsp
    push    rbx
    mov     rbx, rdi
    mov     rdi, [rbx + 8]
    call    free
    mov     rdi, rbx
    call    free
    pop     rbx
    pop     rbp
    ret

matrix_mul:
    push    rbp
    mov     rbp, rsp
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15

    mov     r12, rdi
    mov     r13, rsi
    mov     r14, rdx

    mov     r15d, [r12]
    mov     ebx, [r12 + 4]
    mov     r11d, [r13 + 4]

    mov     rdi, [r14 + 8]
    xor     esi, esi
    mov     eax, r15d
    imul    eax, r11d
    shl     rax, 3
    mov     rdx, rax
    call    memset

    xor     r8d, r8d
.loop_i:
    cmp     r8d, r15d
    jge     .done

    xor     r9d, r9d
.loop_k:
    cmp     r9d, ebx
    jge     .next_i

    mov     eax, r8d
    imul    eax, ebx
    add     eax, r9d
    mov     r10, [r12 + 8]
    vbroadcastsd ymm0, [r10 + rax*8]

    mov     eax, r8d
    imul    eax, r11d
    mov     r10, [r14 + 8]
    lea     r10, [r10 + rax*8]

    mov     eax, r9d
    imul    eax, r11d
    mov     rcx, [r13 + 8]
    lea     rcx, [rcx + rax*8]

    mov     eax, r11d
    and     eax, -8
    test    eax, eax
    jz      .scalar_only

    xor     edx, edx
.loop_j_vec:
    cmp     edx, eax
    jge     .scalar_tail

    vmovupd ymm1, [r10 + rdx*8]
    vmovupd ymm3, [r10 + rdx*8 + 32]
    vmovupd ymm2, [rcx + rdx*8]
    vmovupd ymm4, [rcx + rdx*8 + 32]

    vfmadd231pd ymm1, ymm2, ymm0
    vfmadd231pd ymm3, ymm4, ymm0

    vmovupd [r10 + rdx*8], ymm1
    vmovupd [r10 + rdx*8 + 32], ymm3

    add     edx, 8
    jmp     .loop_j_vec

.scalar_tail:
.scalar_only:
    cmp     edx, r11d
    jge     .next_k

.loop_j_scalar:
    movsd   xmm1, [r10 + rdx*8]
    movsd   xmm2, [rcx + rdx*8]
    mulsd   xmm2, xmm0
    addsd   xmm1, xmm2
    movsd   [r10 + rdx*8], xmm1

    inc     edx
    cmp     edx, r11d
    jl      .loop_j_scalar

.next_k:
    inc     r9d
    jmp     .loop_k

.next_i:
    inc     r8d
    jmp     .loop_i

.done:
    vzeroupper
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    pop     rbp
    ret

main:
    push    rbp
    mov     rbp, rsp
    sub     rsp, 96

    cmp     edi, 4
    jne     .usage
    mov     r12, rsi

    mov     rdi, [r12 + 8]
    call    matrix_load
    mov     r13, rax

    mov     rdi, [r12 + 16]
    call    matrix_load
    mov     r14, rax

    mov     eax, [r13 + 4]
    cmp     eax, [r14]
    jne     .incompatible

    mov     edi, [r13]
    mov     esi, [r14 + 4]
    call    matrix_create
    mov     r15, rax

    # clock_gettime(CLOCK_MONOTONIC, &start)
    xor     edi, edi
    lea     rsi, [rbp - 16]
    call    clock_gettime

    # loop counter at [rbp-80]
    mov     dword ptr [rbp - 80], 1000
.bench_loop:
    mov     rdi, r13
    mov     rsi, r14
    mov     rdx, r15
    call    matrix_mul
    dec     dword ptr [rbp - 80]
    jnz     .bench_loop

    # vzeroupper before C library calls
    vzeroupper

    # clock_gettime(CLOCK_MONOTONIC, &end)
    xor     edi, edi
    lea     rsi, [rbp - 32]
    call    clock_gettime

    # elapsed_sec = end_sec - start_sec  -> [rbp-48]
    mov     rax, [rbp - 32]
    sub     rax, [rbp - 16]
    mov     [rbp - 48], rax

    # elapsed_nsec = end_nsec - start_nsec -> [rbp-56]
    mov     rcx, [rbp - 24]
    sub     rcx, [rbp - 8]
    jns     .no_borrow
    dec     qword ptr [rbp - 48]
    add     rcx, 1000000000
.no_borrow:
    mov     [rbp - 56], rcx

    # printf(msg_time, 1000, A_rows, A_cols, B_rows, B_cols, sec, nsec)
    # x86-64 varargs: stack args read low-to-high. Push nsec FIRST, then sec.
    # So [rsp]=sec, [rsp+8]=nsec. printf sees 7th=sec, 8th=nsec.
    lea     rdi, msg_time[rip]
    mov     esi, 1000
    mov     edx, [r13]
    mov     ecx, [r13 + 4]
    mov     r8d, [r14]
    mov     r9d, [r14 + 4]
    mov     rax, [rbp - 56]     # nsec
    push    rax
    mov     rax, [rbp - 48]     # sec
    push    rax
    xor     eax, eax
    call    printf
    add     rsp, 16

    mov     rdi, [r12 + 24]
    mov     rsi, r15
    call    matrix_save

    mov     rdi, r13
    call    matrix_free
    mov     rdi, r14
    call    matrix_free
    mov     rdi, r15
    call    matrix_free

    xor     eax, eax
    leave
    ret

.usage:
    lea     rdi, msg_usage[rip]
    mov     rsi, [r12]
    call    printf
    mov     edi, 1
    call    exit

.incompatible:
    lea     rdi, msg_incomp[rip]
    call    printf
    mov     edi, 1
    call    exit

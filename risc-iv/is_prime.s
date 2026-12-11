.data
input_addr:     .word 0x80      ; 0
output_addr:    .word 0x84      ; 4

one_const:      .word 1         ; 8
two_const:      .word 2         ; 12
error_code:     .word -1        ; 16
overflow_code:  .word 0xCCCCCCCC; 20 not used
stack_top:      .word 0x1000    ; 24 - initial sp


.text
.org 0x88
_start:
    lw sp, 24(zero)             ; stack top
    
    lw s1, 8(zero)              ; s1 = 1
    lw s2, 12(zero)             ; s2 = 2
    lw s3, 16(zero)             ; s3 = -1
    
    lui t0, %hi(input_addr)
    addi t0, t0, %lo(input_addr)
    lw t0, 0(t0)                ; t0 = 0x80
    lw a0, 0(t0)                ; a0 = n
    
    jal ra, is_prime            ; a0 = is_prime(n)
    
    lui t0, %hi(output_addr)
    addi t0, t0, %lo(output_addr)
    
    lw t0, 0(t0)
    sw a0, 0(t0)
    
    halt
    
is_prime:
    addi sp, sp, -12            ; allocate stack frame for 3 words
    sw ra, 0(sp)
    sw s4, 4(sp)
    sw s5, 8(sp)
    
    mv s4, a0                   ; s4 = n
    
    bge zero, s4, is_prime_err
    beq s4, s1, is_prime_no
    mv s5, s2                   ; i = 2
    
is_prime_loop:
    mul t0, s5, s5              ; t0 = i ** 2
    bltu s4, t0, is_prime_yes
    mv a0, s4
    mv a1, s5
    jal ra, divides             ; a0 = divides(n, i)
    bnez a0, is_prime_no
    addi s5, s5, 1
    j is_prime_loop

is_prime_err:
    mv a0, s3                   ; a0 = -1
    j is_prime_ret
    
is_prime_no:
    mv a0, zero                 ; a0 = 0
    j is_prime_ret
    
is_prime_yes:
    mv a0, s1                   ; a0 = 1
    
is_prime_ret:
    lw s5, 8(sp)
    lw s4, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 12
    jalr zero, ra, 0
    
    
divides:
    rem a0, a0, a1              ; a0 = n % i
    beqz a0, divides_yes
    mv a0, zero                 ; a0 = 0
    jalr zero, ra, 0
    
divides_yes:
    mv a0, s1
    jalr zero, ra, 0
    

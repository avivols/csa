.data
.org 0x40
input_addr:     .word 0x80          ; 0
output_addr:    .word 0x84          ; 4

buf_addr:       .word 0x00          ; 8
op_stack_top:   .word 0x400         ; 12
sys_stack_top:  .word 0x800         ; 16
buf_size:       .word 64            ; 20
fill_words:     .word 16            ; 24
fill_pattern:   .word 0x5f5f5f5f    ; 28
err_code:       .word -1            ; 32
overflow_code:  .word 0xCCCCCCCC    ; 36

char_newline:   .byte 10            ; 40
char_space:     .byte 32            ; 41
char_zero:      .byte 48            ; 42
char_nine:      .byte 57            ; 43
char_lbr:       .byte 40            ; 44 left bracket
char_rbr:       .byte 41            ; 45 right bracket
char_plus:      .byte 43            ; 46
char_minus:     .byte 45            ; 47
char_multiply:  .byte 42            ; 48
char_divide:    .byte 47            ; 49

.text
.org 0x88
_start:
    movea.l input_addr, A4      ; a4 - start of the constants
    movea.l (A4), A0            ; a0 - input port
    movea.l 4(A4), A1           ; a1 - output port
    movea.l 8(A4), A2           ; a2 - start of res buf
    movea.l 12(A4), A3          ; a3 - op stack
    movea.l 16(A4), A7          ; a7 - sys stack
    
    clr.l D1                    ; no digit written yet
    clr.l D3                    ; operator stack is empty
    clr.l D6                    ; nothing read yet
    move.l 24(A4), D2           ; d2 - how many words to fill
    move.l 28(A4), D4           ; d4 - four underscores
    
fill:
    move.l D4, (A2)+            ; underscore to buff
    sub.l 1, D2
    cmp.l 0, D2
    bgt fill
    movea.l 8(A4), A2           ; back to the start of the buf
    clr.l D2                    ; D2 is now the output length
    

main_loop:
    jsr read_char               ; D0 - next symbol
    cmp.l 36(A4), D0
    beq overflow

    cmp.b 42(A4), D0
    blt not_digit               ; < '0' -> not a digit
    cmp.b 43(A4), D0
    bgt not_digit               ; > '9' -> not a digit
                            

    move.b D0, D4
    jsr write_char              ; copy it to output
    move.l 1, D1                ; changed the flag
    jmp main_loop


not_digit:
    cmp.l 1, D1
    bne no_space                ; number ended?
    move.b 41(A4), D4
    jsr write_char              ; yes -> space after the number
    move.l 0, D1
    
no_space:
    cmp.b 40(A4), D0
    beq pop_all                 ; '\n' -> end of the line
    cmp.b 41(A4), D0
    beq main_loop               ; ' ' -> skip

operator:
    cmp.b 44(A4), D0
    beq op_push                 ; '(' -> to the stack
    cmp.b 45(A4), D0
    beq close_br                ; ')' -> pop until '('
    
    cmp.b 46(A4), D0            ; '+'
    beq op_valid
    cmp.b 47(A4), D0            ; '-'
    beq op_valid
    cmp.b 48(A4), D0            ; '*'
    beq op_valid
    cmp.b 49(A4), D0            ; '/'
    beq op_valid
    jmp error_skip              ; anything else is not allowed
op_valid:
    move.b D0, D5
    jsr get_priority
    move.l D5, D7               ; d7 - priority of the curr op

op_pop:
    cmp.l 0, D3
    beq op_push                 ; stack empty -> push
    move.b (A3), D5             ; look at the top without removing it
    jsr get_priority            ; d5 - priority of top
    cmp.l D7, D5
    blt op_push                 ; top < curr -> stop
    move.b (A3)+, D4            ; top => curr -> pop it to the output
    jsr write_op
    sub.l 1, D3
    jmp op_pop
    
op_push:
    move.b D0, -(A3)            ; push the curr operator
    add.l 1, D3
    jmp main_loop
    
close_br:                       ; pop everything until '('
    cmp.l 0, D3
    beq error_skip              ; stack empty and no '(' -> error
    move.b (A3)+, D4
    sub.l 1, D3
    cmp.b 44(A4), D4            ; '(' -> drop it, continue reading
    beq main_loop
    jsr write_op
    jmp close_br


pop_all:
    cmp.l 0, D3
    beq done
    move.b (A3)+, D4
    cmp.b 44(A4), D4            ; '(' left on stack ->
    beq error                   ; -> unbalanced brackets
    jsr write_op
    sub.l 1, D3
    jmp pop_all

done:
    cmp.l 20(A4), D2
    bgt overflow
    cmp.l 0, D2
    beq done_empty              ; nothing written -> empty string
    move.b 0, -1(A2)            ; replace the trailig space with \0
    jmp done_print
done_empty:
    move.b 0, (A2)              ; \0 at the very start
done_print:
    movea.l 8(A4), A2           ; back to the start of the buffer

print:
    clr.l D0
    move.b (A2)+, D0
    cmp.l 0, D0
    beq end                     ; \0 -> string is over
    move.l D0, (A1)
    jmp print


error_skip:                     ; error in the middle of the line
    jsr read_char               ; read the rest
    cmp.l 36(A4), D0
    beq overflow
    cmp.b 40(A4), D0
    bne error_skip
error:                          ; '\n' is already read
    move.l 32(A4), D0           ; -1
    move.l D0, (A1)
    jmp end
    
overflow:                       ; res doesnt fit
    move.l 36(A4), D0           ; 0xcccccc
    move.l D0, (A1)
    
end:
    halt

; PROCEDURES

get_priority:
    cmp.b 48(A4), D5            ; '*'
    beq gp_high
    cmp.b 49(A4), D5            ; '/'
    beq gp_high
    cmp.b 44(A4), D5            ; '('
    beq gp_bracket
    move.l 1, D5                ; '+' or '-'
    rts
gp_high:
    move.l 2, D5
    rts
gp_bracket:
    clr.l D5
    rts
    
; d4 -> buf, d2 +1
write_char:
    cmp.l 20(A4), D2
    bge write_char_skip
    move.b D4, (A2)+
write_char_skip:
    add.l 1, D2
    rts
    
; op from d4 and space after it
write_op:
    jsr write_char
    move.b 41(A4), D4
    jsr write_char
    rts
    
; d0 = next symbol, d6 += 1
read_char:
    move.l (A0), D0
    add.l 1, D6
    cmp.l 20(A4), D6
    blt read_char_ok        ; fewer that 64 read -> ok
    cmp.b 40(A4), D0
    beq read_char_ok        ; 64th symbol is '\n' -> ok
    move.l 36(A4), D0       ; else chnging value to overflow
read_char_ok:
    rts

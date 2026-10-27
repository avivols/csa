.data
.org 0x88
input_addr: .word 0x80
output_addr: .word 0x84

.text

_start:
    movea.l input_addr, A0
    movea.l (A0), A0            ; A0 = 0x80
    movea.l output_addr, A1
    movea.l (A1), A1            ; A1 = 0x84
    movea.l 0x00, A2            ; A2 = start of the res buf
    movea.l 0x400, A3           ; A3 = bottom of the operator stack
    movea.l 0x800, A7           ; A7 = bottom of the sys stack
    clr.l D1                    ; no digit written yet
    clr.l D3                    ; operator stack is empty
    clr.l D6                    ; nothing read yet
    move.l 16, D2               ; 16 words * 4 bytes = 64 bytes
    
fill:
    move.l 0x5F5F5F5F, (A2)+    ; underscore to buff
    sub.l 1, D2
    cmp.l 0, D2
    bgt fill
    movea.l 0x00, A2            ; back to the start of the buf
    clr.l D2                    ; D2 is now the output length
    

main_loop:
    jsr read_char               ; D0 = next symbol

    cmp.b 48, D0
    blt not_digit               ; < '0' -> not a digit
    cmp.b 57, D0
    bgt not_digit               ; > '9' -> not a digit
                            

    move.b D0, D4
    jsr write_char          ; copy it to output
    move.l 1, D1            ; changed the flag
    jmp main_loop


not_digit:
    cmp.l 1, D1
    bne no_space            ; number ended?
    move.b 32, D4
    jsr write_char          ; yes -> space after the number
    move.l 0, D1
    
no_space:
    cmp.b 10, D0
    beq pop_all             ; '\n' -> end of the line
    cmp.b 32, D0
    beq main_loop           ; ' ' -> skip

operator:
    cmp.b 40, D0
    beq op_push             ; '(' -> to the stack
    cmp.b 41, D0
    beq close_br            ; ')' -> pop until '('
    
    cmp.b 43, D0            ; '+'
    beq op_valid
    cmp.b 45, D0            ; '-'
    beq op_valid
    cmp.b 42, D0            ; '*'
    beq op_valid
    cmp.b 47, D0            ; '/'
    beq op_valid
    jmp error_skip          ; anything else is not allowed
op_valid:
    move.b D0, D5
    jsr get_priority
    move.l D5, D7           ; D7 = priority of the curr operator

op_pop:
    cmp.l 0, D3
    beq op_push             ; stack empty -> push
    move.b (A3), D5         ; look at the top without removing it
    jsr get_priority        ; D5 = priority of top
    cmp.l D7, D5
    blt op_push             ; top < curr -> stop
    move.b (A3)+, D4        ; top => curr -> pop it to the output
    jsr write_op
    sub.l 1, D3
    jmp op_pop
    
op_push:
    move.b D0, -(A3)        ; push the curr operator
    add.l 1, D3
    jmp main_loop
    
close_br:                   ; pop everything until '('
    cmp.l 0, D3
    beq error_skip          ; stack empty and no '(' -> error
    move.b (A3)+, D4
    sub.l 1, D3
    cmp.b 40, D4            ; '(' -> drop it, continue reading
    beq main_loop
    jsr write_op
    jmp close_br


pop_all:
    cmp.l 0, D3
    beq done
    move.b (A3)+, D4
    cmp.b 40, D4            ; '(' left on stack ->
    beq error               ; -> unbalanced brackets
    jsr write_op
    sub.l 1, D3
    jmp pop_all

done:
    cmp.l 64, D2
    bgt overflow
    cmp.l 0, D2
    beq done_empty          ; nothing written -> empty string
    move.b 0, -1(A2)        ; replace the trailig space with \0
    jmp done_print
done_empty:
    move.b 0, (A2)          ; \0 at the very start
done_print:
    movea.l 0x00, A2        ; back to the start of the buffer

print:
    clr.l D0
    move.b (A2)+, D0
    cmp.l 0, D0
    beq end                 ; \0 -> string is over
    move.l D0, (A1)
    jmp print
    
end:
    halt
    
    
; ERRORS

error_skip:                 ; error in the middle of the line
    jsr read_char           ; read the rest
    cmp.b 10, D0
    bne error_skip
error:                      ; '\n' is already read
    move.l -1, (A1)
    halt
    
overflow:
    move.l 0xCCCCCCCC, (A1)
    halt

; PROCEDURES

get_priority:
    cmp.b 42, D5            ; '*'
    beq gp_high
    cmp.b 47, D5            ; '/'
    beq gp_high
    cmp.b 40, D5            ; '('
    beq gp_bracket
    move.l 1, D5            ; '+' or '-'
    rts
gp_high:
    move.l 2, D5
    rts
gp_bracket:
    clr.l D5
    rts
    
; D4 -> buf, D2 +1
write_char:
    cmp.l 64, D2
    bge write_char_skip
    move.b D4, (A2)+
write_char_skip:
    add.l 1, D2
    rts
    
; op from D4 and space after it
write_op:
    jsr write_char
    move.b 32, D4
    jsr write_char
    rts
    
; D0 = next symbol, D6 += 1
read_char:
    move.l (A0), D0
    add.l 1, D6
    cmp.l 64, D6
    blt read_char_ok        ; fewer that 64 read -> ok
    cmp.b 10, D0
    beq read_char_ok        ; 64th symbol is '\n' -> ok
    jmp overflow
read_char_ok:
    rts

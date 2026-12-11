    .data
.org             0x24
input_addr:      .word  0x80
output_addr:     .word  0x84
const_err:       .word  0xCCCCCCCC
const_newline:   .word  0xA
const_a:         .word  0x61
const_z:         .word  0x7A
const_diff:      .word  0x20
counter:         .word  0x0
curr_char:       .word  0x0
const_inc:       .word  0x1
const_max_len:   .word  0x1F
const_und:       .word  0x5F
const_size:      .word  0x20
cursor:          .word  0x0
const_end:       .word  0x5F5F5F00
print_cursor:    .word  0x0
const_zero:      .word  0x0
mask:            .word  0x000000FF


    .text
    .org         0x88
_start:
init_mem:
    load_addr    cursor
    sub          const_size
    beqz         reset_cursor

    load_addr    const_und
    store_ind    cursor

    load_addr    cursor
    add          const_inc
    store_addr   cursor
    jmp          init_mem

reset_cursor:
    load_imm     0x0
    store_addr   cursor


loop:


    load_addr    input_addr
    load_acc
    store_addr   curr_char

    load_addr    curr_char
    sub          const_newline
    beqz         end_string                  ; i.e. newline then go to end_string

    load_addr    counter
    sub          const_max_len
    bgez         overflow                    ; if counter >=const_max_len then go to overflow

    load_addr    curr_char
    sub          const_a
    bltz         write_char                  ; i.e. not a letter then go to write_char

    load_addr    curr_char
    sub          const_z
    bgtz         write_char                  ; i.e. not a letter then go to write_char

    load_addr    curr_char
    sub          const_diff
    store_addr   curr_char

write_char:
    load_addr    curr_char
    store_ind    cursor
    load_addr    cursor
    add          const_inc
    store_addr   cursor
    load_addr    counter
    add          const_inc
    store_addr   counter
    jmp          loop

overflow:
    load_addr    const_err
    store_ind    output_addr
    jmp          stop


end_string:
    load_addr    const_end
    store_ind    cursor

print_res:
    load_addr    print_cursor
    load_acc
    and          mask
    beqz         stop
    store_ind    output_addr
    load_addr    print_cursor
    add          const_inc
    store_addr   print_cursor
    jmp          print_res


stop:
    halt

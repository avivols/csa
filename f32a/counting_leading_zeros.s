.data
input_addr:     .word 0x80
output_addr:    .word 0x84

.text
_start:

	@p input_addr
	b!
	@b              \ n on top of data stack

	clz             \ after result is on top of data stack

	@p output_addr
	b!
	!b

	halt

clz:
	dup 
	if n_is_zero

	0 >r 		    \ counter on top of return stack

clz_loop:
	dup
	-if clz_count	\ if n>=0 keep counting
	drop
	r>
	;

clz_count:
	2*
	r>
    1 +          \ increment counter
	>r
	clz_loop ;

n_is_zero:
	drop
    32
     ;


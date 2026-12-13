; acmelib core/c64/screen/hex - print_hex: A as two hex digits at column X, row Y

; print_hex: A as two hex digits at column X, row Y
print_hex
        pha
        jsr set_pos
        pla
        pha
        lsr
        lsr
        lsr
        lsr
        tax
        lda hex_digits,x
        ldy #0
        sta (ptr1),y
        lda text_col
        sta (ptr2),y
        pla
        and #15
        tax
        lda hex_digits,x
        ldy #1
        sta (ptr1),y
        lda text_col
        sta (ptr2),y
        rts
hex_digits !scr "0123456789abcdef"

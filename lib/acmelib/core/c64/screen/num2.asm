; acmelib core/c64/screen/num2 - print_num2 (uses tmp3..tmp5 and put_char of text.asm)

; print_num2: A (0-99) as two digits at column X, row Y, in text_col
print_num2
        stx tmp3
        sty tmp4
        ldx #CH_ZERO-1
        sec
-       inx
        sbc #10
        bcs -
        adc #10+CH_ZERO
        sta tmp5
        txa
        ldx tmp3
        ldy tmp4
        jsr put_char
        lda tmp5
        ldx tmp3
        inx
        ldy tmp4
        jmp put_char

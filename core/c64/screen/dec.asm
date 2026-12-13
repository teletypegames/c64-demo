; acmelib core/c64/screen/dec - num_to_dec (a 16-bit number to five digits at numbuf) and print_num
;
; print_num uses tmp1, tmp2, tmp5, ptr3 and print of text.asm.

; num_to_dec: the 16-bit number in A (low), X (high) to five screen-code digits at numbuf
num_to_dec
        sta nd_lo
        stx nd_hi
        ldy #0
-       ldx #CH_ZERO
--      lda nd_lo
        sec
        sbc dec_lo,y
        sta nd_t
        lda nd_hi
        sbc dec_hi,y
        bcc +
        sta nd_hi
        lda nd_t
        sta nd_lo
        inx
        bne --
+       txa
        sta numbuf,y
        iny
        cpy #5
        bne -
        lda #0
        sta numbuf+5
        rts
nd_lo  !byte 0
nd_hi  !byte 0
nd_t   !byte 0
dec_lo !byte <10000, <1000, <100, <10, <1
dec_hi !byte >10000, >1000, >100, >10, >1
numbuf !fill 6, 0

; print_num: the 16-bit number in A/X as N digits (tmp5: 1..5, the last ones) at column tmp1, row tmp2
print_num
        jsr num_to_dec
        lda #5
        sec
        sbc tmp5
        clc
        adc #<numbuf
        sta ptr3
        lda #>numbuf
        adc #0
        sta ptr3+1
        ldx tmp1
        ldy tmp2
        jmp print

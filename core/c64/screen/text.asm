; acmelib core/c64/screen/text - set_pos, put_char, print
;
; The game gives (before this file): ptr1, ptr2 (zero page pointers to screen and colour RAM),
; ptr3 (zero page, the text), sp_col, text_col, tmp1..tmp6 as the routine says, SCREEN,
; COLRAM, COLOFF ((>COLRAM) - (>SCREEN)), CH_SPACE, CH_ZERO (screen codes), and row_lo /
; row_hi (rows.asm).

; set_pos: ptr1 = screen, ptr2 = colour RAM at column X, row Y
set_pos
        stx sp_col
        lda row_lo,y
        clc
        adc sp_col
        sta ptr1
        sta ptr2
        lda row_hi,y
        adc #0
        sta ptr1+1
        clc
        adc #COLOFF
        sta ptr2+1
        rts

; put_char: character A in colour text_col at column X, row Y
put_char
        pha
        jsr set_pos
        pla
        ldy #0
        sta (ptr1),y
        lda text_col
        sta (ptr2),y
        rts

; print: the zero-terminated screen-code text at ptr3, at column X, row Y, in text_col
print
        jsr set_pos
        ldy #0
-       lda (ptr3),y
        beq +
        sta (ptr1),y
        lda text_col
        sta (ptr2),y
        iny
        bne -
+       rts

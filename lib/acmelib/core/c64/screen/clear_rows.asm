; acmelib core/c64/screen/clear_rows - clear_rows: spaces on rows X..Y-1 (uses tmp3, tmp4 and set_pos)

; clear_rows: spaces on rows X..Y-1
clear_rows
        stx tmp3
        sty tmp4
-       ldx #0
        ldy tmp3
        jsr set_pos
        ldy #39
        lda #CH_SPACE
--      sta (ptr1),y
        dey
        bpl --
        inc tmp3
        lda tmp3
        cmp tmp4
        bne -
        rts

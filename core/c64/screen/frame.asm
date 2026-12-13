; acmelib core/c64/screen/frame - draw_frame, frame_put
;
; The game gives frame_w, frame_h, tmp3..tmp5 and the frame characters CH_FTL, CH_FT,
; CH_FTR, CH_FL, CH_FR, CH_FBL, CH_FB, CH_FBR; uses set_pos of text.asm.

; draw_frame: a frame at column X, row Y, frame_w x frame_h inside, in text_col
draw_frame
        stx tmp3
        sty tmp4
        jsr set_pos
        ldy #0
        lda #CH_FTL
        jsr frame_put
        lda #CH_FT
-       iny
        jsr frame_put
        cpy frame_w
        bne -
        iny
        lda #CH_FTR
        jsr frame_put
        lda frame_h
        sta tmp5
-       inc tmp4
        ldx tmp3
        ldy tmp4
        jsr set_pos
        ldy #0
        lda #CH_FL
        jsr frame_put
        ldy frame_w
        iny
        lda #CH_FR
        jsr frame_put
        dec tmp5
        bne -
        inc tmp4
        ldx tmp3
        ldy tmp4
        jsr set_pos
        ldy #0
        lda #CH_FBL
        jsr frame_put
        lda #CH_FB
-       iny
        jsr frame_put
        cpy frame_w
        bne -
        iny
        lda #CH_FBR
frame_put
        sta (ptr1),y
        pha
        lda text_col
        sta (ptr2),y
        pla
        rts

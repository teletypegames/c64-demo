; acmelib core/common/wash - wash_title: a colour ramp running down the $a0 blocks of ten rows
; (only the letter blocks are recoloured, so it is safe over any backdrop); call it each frame.
;
; The game gives (before this file): scrlo/scrhi, collo/colhi (zero page), washphase, g8row,
; rtmp (bytes), row_ptr (row_ptr.asm), wtrows (the 10 rows) and washtbl (16 colours, cyclic).

wash_title:
    inc washphase
    lda #0
    sta g8row
wt_row:
    ldx g8row
    lda wtrows,x
    tax
    jsr row_ptr
    lda washphase
    lsr                  ; half speed keeps the shimmer gentle
    clc
    adc g8row
    and #15
    tax
    lda washtbl,x
    sta rtmp
    ldy #39
wt_col:
    lda (scrlo),y
    cmp #$a0             ; only touch the letter blocks
    bne wt_skip
    lda rtmp
    sta (collo),y
wt_skip:
    dey
    bpl wt_col
    inc g8row
    lda g8row
    cmp #10
    bne wt_row
    rts

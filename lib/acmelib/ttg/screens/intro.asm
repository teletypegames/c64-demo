; acmelib ttg/screens/intro - the Teletype Games boot screen: giant T T G letters of 8x8 blocks
; with a colour wash running down them, TELETYPE GAMES / PRESENTS below; it moves on after
; INTRO_TIME frames or on fire. intro_init, intro_update, draw_glyph8.
;
; The game gives (before this file): INTRO_LROW (the letters' top row), INTRO_TIME,
; TTG_INTRO_INK (the letters' colour), TTG_INTRO_PRESENTS (the colour of PRESENTS),
; TTG_INTRO_WASH (16 colours, cyclic), the macros prtext, setupd and ttg_intro_next (where to
; go: a fade or a jmp), clear_screen, row_ptr, start_edge (core/common), txtlo/txthi,
; scrlo/scrhi, collo/colhi (zero page), washphase, rtmp, curbits, bitcnt, introt, g8row, g8col
; (bytes), txt_ttgname (14 screen codes), txt_presents (8), glyph_t, glyph_g (8 bytes each, the
; letters' bitmaps, Paint exports of the game).
; Hooks TTG_INTRO_PRE (before the screen is cleared), TTG_INTRO_POST_CLEAR (after it).

intro_init:
!ifdef TTG_INTRO_PRE {
    +ttg_intro_pre
}
    jsr clear_screen
!ifdef TTG_INTRO_POST_CLEAR {
    +ttg_intro_post_clear
}

    ; T T G at columns 6 / 16 / 26
    lda #<glyph_t
    sta txtlo
    lda #>glyph_t
    sta txthi
    lda #6
    sta g8col
    jsr draw_glyph8
    lda #16
    sta g8col
    jsr draw_glyph8
    lda #<glyph_g
    sta txtlo
    lda #>glyph_g
    sta txthi
    lda #26
    sta g8col
    jsr draw_glyph8

    +prtext 13, 13, WHITE, txt_ttgname, 14
    +prtext 15, 16, TTG_INTRO_PRESENTS, txt_presents, 8

    lda #INTRO_TIME
    sta introt
    lda #0
    sta washphase
    +setupd intro_update
    rts

intro_update:
    ; the wash: recolor the letter rows from the cyclic ramp
    inc washphase
    lda #0
    sta g8row
iw_row:
    lda #INTRO_LROW
    clc
    adc g8row
    tax
    jsr row_ptr
    lda washphase
    lsr                  ; half speed keeps the shimmer gentle
    clc
    adc g8row
    and #15
    tax
    lda TTG_INTRO_WASH,x
    sta rtmp
    ldy #33              ; the letters span columns 6-33
iw_col:
    lda (scrlo),y
    cmp #$a0             ; only touch the letter blocks
    bne iw_skip
    lda rtmp
    sta (collo),y
iw_skip:
    dey
    cpy #5
    bne iw_col
    inc g8row
    lda g8row
    cmp #8
    bne iw_row

    ; fire skips, otherwise wait out the timer
    jsr start_edge
    beq iw_tick
    +ttg_intro_next
iw_tick:
    dec introt
    bne iw_done
    +ttg_intro_next
iw_done:
    rts

; ---- draw an 8x8-cell giant letter: txtlo/hi = 8-byte
; bitmap, g8col = left cell column ----
draw_glyph8:
    lda #0
    sta g8row
g8_row:
    lda #INTRO_LROW
    clc
    adc g8row
    tax
    jsr row_ptr
    ldy g8row
    lda (txtlo),y
    sta curbits
    ldy g8col
    lda #8
    sta bitcnt
g8_bit:
    asl curbits          ; leftmost pixel first
    bcc g8_next
    lda #$a0             ; inverse space = solid block
    sta (scrlo),y
    lda #TTG_INTRO_INK
    sta (collo),y
g8_next:
    iny
    dec bitcnt
    bne g8_bit
    inc g8row
    lda g8row
    cmp #8
    bne g8_row
    rts

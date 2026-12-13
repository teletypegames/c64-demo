; acmelib ttg/screens/credits - the Teletype Games credits: rainbow bars crawling along the top
; and bottom edges, a rainbow sweep over the big CREDITS, TELETYPE GAMES, four crew lines each
; in its own colour, the AI note pulsing grey and white, a blinking return prompt.
; credits_init, credits_update.
;
; The game gives (before this file): TTG_CREDITS_INK0 .. TTG_CREDITS_INK3 (the crew lines'
; colours), TTG_CREDITS_PROMPT, the macros prbig, prtext, setupd and ttg_credits_next (where
; fire goes), clear_screen, row_ptr, start_edge (core/common), SCREEN, COLRAM, WHITE, LGREY,
; scrlo/scrhi, collo/colhi (zero page), framectr, rtmp, rtmp2, barphase (bytes), raintbl and
; pulsetbl (8 colours each), and the texts txt_credits (7), txt_ttgname (14), txt_return,
; txt_blank (13), txt_crew0 .. txt_crew3, txt_ai1, txt_ai2 with their end labels (..e).
; Hook TTG_CREDITS_POST_CLEAR: after the screen is cleared.

credits_init:
    jsr clear_screen
!ifdef TTG_CREDITS_POST_CLEAR {
    +ttg_credits_post_clear
}

    ; rainbow bars: solid blocks across rows 0 and 24
    ldx #39
ci_bars:
    lda #$a0
    sta SCREEN,x
    sta SCREEN+24*40,x
    dex
    bpl ci_bars

    +prbig 2, 6, WHITE, txt_credits, 7

    +prtext  9, 13, WHITE,  txt_ttgname, 14

    +prtext 12,  8, TTG_CREDITS_INK0, txt_crew0, txt_crew0e-txt_crew0
    +prtext 13, 10, TTG_CREDITS_INK1, txt_crew1, txt_crew1e-txt_crew1
    +prtext 14,  9, TTG_CREDITS_INK2, txt_crew2, txt_crew2e-txt_crew2
    +prtext 15, 10, TTG_CREDITS_INK3, txt_crew3, txt_crew3e-txt_crew3

    +prtext 17,  9, LGREY,  txt_ai1, txt_ai1e-txt_ai1
    +prtext 18, 12, LGREY,  txt_ai2, txt_ai2e-txt_ai2

    lda #0
    sta barphase
    +setupd credits_update
    rts

credits_update:
    ; the edge bars crawl in opposite directions
    lda framectr
    and #3
    bne cu_barsdone
    inc barphase
cu_barsdone:
    ldx #39
cu_bars:
    txa
    clc
    adc barphase
    and #7
    tay
    lda raintbl,y
    sta COLRAM,x         ; top bar: colors drift left
    lda barphase
    stx rtmp
    sec
    sbc rtmp
    and #7
    tay
    lda raintbl,y
    sta COLRAM+24*40,x   ; bottom bar: colors drift right
    dex
    bpl cu_bars

    ; rainbow sweep across the big CREDITS (rows 2-6)
    lda #0
    sta rtmp2
cu_sweep:
    lda #2
    clc
    adc rtmp2
    tax
    jsr row_ptr
    lda framectr
    lsr
    lsr
    clc
    adc rtmp2
    and #7
    tax
    lda raintbl,x
    sta rtmp
    ldy #32              ; the letters span columns 6-32
cu_scol:
    lda (scrlo),y
    cmp #$a0             ; only touch the letter blocks
    bne cu_sskip
    lda rtmp
    sta (collo),y
cu_sskip:
    dey
    cpy #5
    bne cu_scol
    inc rtmp2
    lda rtmp2
    cmp #5
    bne cu_sweep

    ; the ai warning pulses grey-white
    lda framectr
    lsr
    lsr
    lsr
    and #7
    tax
    lda pulsetbl,x
    sta rtmp
    ldx #17
    jsr row_ptr
    ldy #30
cu_p1:
    lda rtmp
    sta (collo),y
    dey
    cpy #8
    bne cu_p1
    ldx #18
    jsr row_ptr
    ldy #27
cu_p2:
    lda rtmp
    sta (collo),y
    dey
    cpy #11
    bne cu_p2

    ; blink the return prompt
    lda framectr
    and #32
    bne cu_hide
    +prtext 21, 13, TTG_CREDITS_PROMPT, txt_return, 13
    jmp cu_input
cu_hide:
    +prtext 21, 13, TTG_CREDITS_PROMPT, txt_blank, 13
cu_input:
    jsr start_edge
    beq cu_stay
    +ttg_credits_next
cu_stay:
    rts

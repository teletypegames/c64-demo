; acmelib core/common/print - print_text: plen screen codes from txtlo/hi at prow, pcol in pcolor
;
; The game gives (before this file): txtlo/txthi, scrlo/scrhi, collo/colhi (zero page),
; prow, pcol, pcolor, plen, SCREEN, COLOFF ((>COLRAM) - (>SCREEN)), mul40lo / mul40hi
; (mul40.asm).

print_text:
    ldx prow
    lda mul40lo,x
    clc
    adc pcol
    sta scrlo
    sta collo
    lda mul40hi,x
    adc #>SCREEN         ; carry still valid from the low-byte add
    sta scrhi
    clc
    adc #COLOFF          ; the same cell in colour RAM
    sta colhi
    ldy #0
pt_loop:
    lda (txtlo),y
    sta (scrlo),y
    lda pcolor
    sta (collo),y
    iny
    cpy plen
    bne pt_loop
    rts

; acmelib core/common/row_ptr - row_ptr: scrlo/hi and collo/hi to the start of character row X
;
; The game gives (before this file): scrlo/scrhi, collo/colhi (zero page), SCREEN, COLOFF,
; mul40lo / mul40hi (mul40.asm).

row_ptr:
    lda mul40lo,x
    sta scrlo
    sta collo
    lda mul40hi,x
    clc
    adc #>SCREEN
    sta scrhi
    clc
    adc #COLOFF          ; the same cell in colour RAM
    sta colhi
    rts

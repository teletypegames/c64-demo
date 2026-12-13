; acmelib core/common/big - draw_big: a text line in big 3x5 block letters
; txtlo/hi = the text (screen codes), bigrow / bigcol = the top left cell, bigcolor, biglen =
; the number of characters; a letter is 3 cells wide and a gap, 5 cells tall, of $a0 blocks.
;
; The game gives (before this file): txtlo/txthi, scrlo/scrhi, collo/colhi (zero page),
; bigrow, bigcol, bigcolor, biglen, bigi, glyphbase, charx, rowidx, bitcnt, curbits (bytes),
; SCREEN, COLOFF, mul40lo / mul40hi (mul40.asm), and its font: bigmap (screen code -> glyph
; index) and bigglyphs (5 bytes a glyph, the low 3 bits, the high side on the left).
; Switch ACMELIB_BIG_ROWPTR: the row pointers through row_ptr (row_ptr.asm), shorter.

draw_big:
    lda #0
    sta bigi
db_char:
    ldy bigi
    lda (txtlo),y
    cmp #$20             ; space: leave the cell empty
    beq db_next
    tax
    lda bigmap,x         ; screen code -> glyph index
    sta glyphbase
    asl                  ; glyph base = index * 5
    asl
    clc
    adc glyphbase
    sta glyphbase
    lda bigi             ; cell x = bigcol + charindex * 4
    asl
    asl
    clc
    adc bigcol
    sta charx
    lda #0
    sta rowidx
db_row:
    lda bigrow           ; row pointers from the row*40 tables
    clc
    adc rowidx
    tax
!ifdef ACMELIB_BIG_ROWPTR {
    jsr row_ptr
} else {
    lda mul40lo,x
    sta scrlo
    sta collo
    lda mul40hi,x
    clc
    adc #>SCREEN
    sta scrhi
    clc
    adc #COLOFF
    sta colhi
}
    lda glyphbase
    clc
    adc rowidx
    tax
    lda bigglyphs,x
    asl                  ; 3-bit pattern up to bits 7-5
    asl
    asl
    asl
    asl
    sta curbits
    ldy charx
    lda #3
    sta bitcnt
db_bit:
    asl curbits          ; leftmost pixel first
    bcc db_nobit
    lda #$a0             ; inverse space = solid block
    sta (scrlo),y
    lda bigcolor
    sta (collo),y
db_nobit:
    iny
    dec bitcnt
    bne db_bit
    inc rowidx
    lda rowidx
    cmp #5
    bne db_row
db_next:
    inc bigi
    lda bigi
    cmp biglen
    beq db_done
    jmp db_char          ; too far for a relative branch
db_done:
    rts

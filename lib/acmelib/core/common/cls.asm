; acmelib core/common/cls - clear_screen: spaces on the 40x25 screen, CLS_COLOR in colour RAM
;
; The game gives (before this file): SCREEN, COLRAM, CLS_COLOR.
; Hook ACMELIB_CLS_POST: runs after the loop (X = 0), before the rts.

clear_screen:
    ldx #0
cls_loop:
    lda #$20             ; space
    sta SCREEN,x
    sta SCREEN+$100,x
    sta SCREEN+$200,x
    sta SCREEN+$2e8,x
    lda #CLS_COLOR
    sta COLRAM,x
    sta COLRAM+$100,x
    sta COLRAM+$200,x
    sta COLRAM+$2e8,x
    inx
    bne cls_loop
!ifdef ACMELIB_CLS_POST {
    +acmelib_cls_post
}
    rts

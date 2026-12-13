; acmelib core/c64/screen/clear - clear_screen: spaces (CH_SPACE) in ACMELIB_CLEAR_COL (default LGREY)
;
; The game gives SCREEN, COLRAM, CH_SPACE.

!ifndef ACMELIB_CLEAR_COL { ACMELIB_CLEAR_COL = LGREY }

; clear_screen: spaces in ACMELIB_CLEAR_COL
clear_screen
        ldx #0
-       lda #CH_SPACE
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2e8,x
        lda #ACMELIB_CLEAR_COL
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2e8,x
        inx
        bne -
        rts

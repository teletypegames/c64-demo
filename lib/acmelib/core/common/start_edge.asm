; acmelib core/common/start_edge - start_edge: A = 1 only on the frame fire goes down, else 0
;
; The game gives (before this file): fheld (a byte), start_pressed (A != 0 while fire is held)
; unless the hook replaces the read.
; Hook ACMELIB_START_READ: the read instead of jsr start_pressed; it leaves the Z flag clear
; while fire is held.

start_edge:
!ifdef ACMELIB_START_READ {
    +acmelib_start_read
} else {
    jsr start_pressed
}
    beq se_up
    lda fheld
    bne se_no
    lda #1
    sta fheld
    rts                  ; A = 1: fresh press
se_up:
    lda #0
    sta fheld
se_no:
    lda #0
    rts

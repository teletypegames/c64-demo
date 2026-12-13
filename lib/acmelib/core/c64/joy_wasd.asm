; acmelib core/c64/joy_wasd - read_joy: joystick port 2 merged with W A S D and space, the
; active-high JOY_* bits in A and joyb. Joystick 1 shares the CIA port B lines of the keyboard
; rows, so the rows it grounds (jmask) are taken as released: a held joystick 1 direction
; never reads as a key.
;
; The game gives (before this file): joyb, jmask (bytes), JOY_UP, JOY_DOWN, JOY_LEFT,
; JOY_RIGHT, JOY_FIRE (its bit values), the CIA names (hw.asm).
; Switch ACMELIB_JOY_SCRIPT: read_joy returns scr_j1 (the game gives it) instead, for
; scripted test builds.

read_joy:
!ifdef ACMELIB_JOY_SCRIPT {
    lda scr_j1
    sta joyb
    rts
}
    lda #$ff             ; deselect every keyboard column first
    sta CIA1_PA
    lda CIA1_PB
    eor #$ff
    and #$1f
    sta jmask            ; rows grounded by joystick 1 right now
    lda CIA1_PA
    eor #$ff
    and #$1f
    sta joyb             ; joystick 2 bits
    lda #$fd             ; keyboard column 1: w / a / s
    sta CIA1_PA
    lda CIA1_PB
    ora jmask
    and #$02             ; 'w' = up: row bit 1
    bne rj_now
    lda joyb
    ora #JOY_UP
    sta joyb
rj_now:
    lda CIA1_PB
    ora jmask
    and #$04             ; 'a' = left: row bit 2
    bne rj_noa
    lda joyb
    ora #JOY_LEFT
    sta joyb
rj_noa:
    lda CIA1_PB
    ora jmask
    and #$20             ; 's' = down: row bit 5
    bne rj_nos
    lda joyb
    ora #JOY_DOWN
    sta joyb
rj_nos:
    lda #$fb             ; 'd' = right: keyboard column 2, row bit 2
    sta CIA1_PA
    lda CIA1_PB
    ora jmask
    and #$04
    bne rj_nod
    lda joyb
    ora #JOY_RIGHT
    sta joyb
rj_nod:
    lda #$7f             ; space = fire: keyboard column 7, row bit 4
    sta CIA1_PA
    lda CIA1_PB
    ora jmask
    and #$10
    bne rj_nosp
    lda joyb
    ora #JOY_FIRE
    sta joyb
rj_nosp:
    lda #$ff
    sta CIA1_PA
    lda joyb
    rts

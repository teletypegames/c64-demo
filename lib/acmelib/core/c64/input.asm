; acmelib core/c64/input - joysticks and keyboard
;
; read_input sets joy (port 2: bit 0 up, 1 down, 2 left, 3 right, 4 fire), joy_new
; (pressed this frame) and key (the PETSCII key typed, 0 for none); with ACMELIB_JOY1 also
; joy1 / joy1_new for port 1. wait_release waits until nothing is held, any_press says
; (C set) whether fire, space or return was pressed this frame.
;
; The game gives (before this file):
;   joy, joy_new, key, tmp1, frame_count (for TESTKEYS), wait_frame (irq.asm),
;   joy1, joy1_new (with ACMELIB_JOY1), CIA1_PRA, CIA1_PRB, SCNKEY, GETIN (hw.asm)
; Switches:
;   ACMELIB_JOY1   read the joystick in port 1 too
;   TESTKEYS       a test build: every 64th frame a key from test_keys, the file
;                  testkeys.asm (!text "...", 0) in a folder given to ACME with -I;
;                  a space stands for the fire button

JOY_UP      = $01
JOY_DOWN    = $02
JOY_LEFT    = $04
JOY_RIGHT   = $08
JOY_FIRE    = $10

KEY_RETURN  = $0d
KEY_SPACE   = $20
KEY_STOP    = $03
KEY_DEL     = $14
KEY_UP      = $91
KEY_DOWN    = $11
KEY_LEFT    = $9d
KEY_RIGHT   = $1d

read_input
        lda #$ff
        sta CIA1_PRA
!ifdef ACMELIB_JOY1 {
        lda CIA1_PRB                    ; port 1 shares the keyboard's lines
        eor #$ff
        and #$1f
        tax
        lda joy1
        eor #$ff
        sta tmp1
        txa
        and tmp1
        sta joy1_new
        stx joy1
}
        lda CIA1_PRA
        eor #$ff
        and #$1f
        tax
        lda joy
        eor #$ff
        sta tmp1
        txa
        and tmp1
        sta joy_new
        stx joy
        jsr SCNKEY
        jsr GETIN
        sta key
!ifdef TESTKEYS {
        lda frame_count
        and #$3f
        bne +
        ldx test_pos
        lda test_keys,x
        beq +
        inc test_pos
        sta key
        cmp #KEY_SPACE
        bne +
        lda #JOY_FIRE                   ; space stands for the fire button
        sta joy_new
+
}
        rts
!ifdef TESTKEYS {
test_pos !byte 0
test_keys !source "testkeys.asm"
}

; wait_release: waits until no key and no joystick input is held
wait_release
-       jsr wait_frame
        jsr read_input
        lda joy
!ifdef ACMELIB_JOY1 {
        ora joy1
}
        ora key
        bne -
        rts

; any_press: C set when fire, space or return was pressed this frame
any_press
        lda joy_new
!ifdef ACMELIB_JOY1 {
        ora joy1_new
}
        and #JOY_FIRE
        bne +
        lda key
        cmp #KEY_SPACE
        beq +
        cmp #KEY_RETURN
        beq +
        clc
        rts
+       sec
        rts

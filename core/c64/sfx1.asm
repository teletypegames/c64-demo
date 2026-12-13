; acmelib core/c64/sfx1 - a one-voice effect driver on SID voice 1: an effect is a waveform,
; a start pitch, a pitch slide each frame and a length (sustain 0, the decay shapes it).
; sfx_init, sfx_play (effect A), sfx_update (once a frame).
;
; The game gives (before this file): the SID names (hw.asm); after it its effect tables
; sfxfreq, sfxslide, sfxctrl, sfxad, sfxdur (one byte an effect), then sfx1_vars.asm.
; Switch ACMELIB_SFX1_NOSHADOW: no sfx_ctrl shadow (sfx1_vars.asm leaves it out too).

sfx_init:
    lda #$0f             ; full volume, no filter
    sta SID_VOL
    lda #0
    sta SID_V1CR
    sta SID_V1FH
    sta SID_V1FL
    sta sfx_timer
    rts

; ---- start effect A ----
sfx_play:
    tax
    lda #0
    sta SID_V1CR         ; retrigger the envelope cleanly
    lda sfxad,x
    sta SID_V1AD
    lda #0
    sta SID_V1SR
    sta SID_V1FL
    lda sfxfreq,x
    sta SID_V1FH
    sta sfx_fh
    lda #$08             ; 50% pulse width, if a pulse wave is used
    sta SID_V1PH
    lda #0
    sta SID_V1PL
    lda sfxctrl,x
    sta SID_V1CR
!ifndef ACMELIB_SFX1_NOSHADOW {
    sta sfx_ctrl
}
    lda sfxslide,x
    sta sfx_slide
    lda sfxdur,x
    sta sfx_timer
    rts

; ---- called once per frame by the main loop ----
sfx_update:
    lda sfx_timer
    beq su_idle
    dec sfx_timer
    bne su_slide
    lda #0               ; time is up: hard-silence the voice -
    sta SID_V1CR         ; waveform and frequency go too, so a
    sta SID_V1FH         ; hung envelope (the 6581 ADSR bug on
    sta SID_V1FL         ; fast retriggers) cannot whistle on
    rts
su_slide:
    lda sfx_fh           ; bend the pitch by the slide value
    clc
    adc sfx_slide
    sta sfx_fh
    sta SID_V1FH
su_idle:
    rts

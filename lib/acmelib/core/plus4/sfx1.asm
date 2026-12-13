; acmelib core/plus4/sfx1 - a one-voice effect driver on TED voice 2 (the one that can do noise):
; an effect is a waveform, a start pitch, a pitch slide each frame, a length and a volume decay
; (the TED has no envelope: a volume step every few frames). sfx_init, sfx_play (effect A),
; sfx_update (once a frame); the same calls as core/c64/sfx1.
;
; The game gives (before this file): TED_SND, TED_S2FL, TED_S2FH; after it its effect tables
; sfxn_lo, sfxn_hi (the 10-bit pitch: 1024 - 111840 / Hz), sfxslide, sfxwave ($20 square,
; $60 noise), sfxdec (frames a volume step), sfxdur, then sfx1_vars.asm.

sfx_init:
    lda #0
    sta TED_SND          ; silence
    sta sfx_timer
    rts

; ---- start effect A ----
sfx_play:
    tax
    lda sfxn_lo,x        ; 10-bit TED pitch: 1024 - 111840 / hz
    sta sfx_nlo
    lda sfxn_hi,x
    sta sfx_nhi
    lda sfxslide,x
    sta sfx_slide
    lda sfxdur,x
    sta sfx_timer
    lda sfxdec,x
    sta sfx_dec
    sta sfx_dcnt
    lda sfxwave,x
    sta sfx_wave
    lda #8               ; full volume, then the decay shapes it
    sta sfx_vol
    jmp sfx_out

; ---- called once per frame by the main loop ----
sfx_update:
    lda sfx_timer
    beq su_idle
    dec sfx_timer
    bne su_slide
    lda #0               ; time is up: hard-silence the voice
    sta TED_SND
    rts
su_slide:
    lda sfx_nlo          ; bend the pitch by the signed slide
    clc
    adc sfx_slide
    sta sfx_nlo
    lda sfx_slide
    bmi su_neg
    lda sfx_nhi
    adc #0
    sta sfx_nhi
    jmp su_decay
su_neg:
    lda sfx_nhi
    adc #$ff
    sta sfx_nhi
su_decay:
    dec sfx_dcnt         ; one volume step every sfx_dec frames
    bne sfx_out
    lda sfx_dec
    sta sfx_dcnt
    lda sfx_vol
    cmp #2
    bcc sfx_out
    dec sfx_vol
sfx_out:
    lda sfx_nlo
    sta TED_S2FL
    lda sfx_nhi
    and #3
    sta TED_S2FH
    lda sfx_wave
    ora sfx_vol
    sta TED_SND
su_idle:
    rts

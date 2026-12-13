; acmelib core/c64/sfx - SID: sound effects on voice 3, a two-voice tune on voices 1 and 2
;
; sound_init clears the SID and sets the tune's voices, sfx starts effect A, sound_tick
; (from the bottom interrupt) slides the effect's pitch and ends it, and steps the tune
; every TUNE_STEP frames while music_on is set. music_toggle turns the tune on and off;
; with ACMELIB_MUSIC_PREF music_start (only when music_pref is set) and music_stop instead.
;
; The game gives (before this file):
;   TUNE_STEP, TUNE_LENGTH, GATE_OFF_AT (defaults 10, 32, 6)
;   the effects: sfx_wave, sfx_ad, sfx_sr, sfx_freq, sfx_step, sfx_len (a byte each)
;   the tune: tune_lead, tune_bass (TUNE_LENGTH notes, 1-48 into sfx_freq.asm's table, 0 rest)
;   the state: sfx_left, sfx_hi, sfx_slide, sfx_gate, music_on, tune_tick, tune_pos
;   (music_pref with ACMELIB_MUSIC_PREF), and SID names (hw.asm)
; and pulls sfx_freq.asm in somewhere (freq_lo, freq_hi).
; Switches:
;   ACMELIB_SFX_RESET   sound_init also zeroes music_on, tune_pos, tune_tick, sfx_left
;   ACMELIB_SFX_PULSE3  sfx sets voice 3's pulse width ($0800)
;   ACMELIB_MUSIC_PREF  music_start / music_stop instead of music_toggle

!ifndef TUNE_STEP { TUNE_STEP = 10 }
!ifndef TUNE_LENGTH { TUNE_LENGTH = 32 }
!ifndef GATE_OFF_AT { GATE_OFF_AT = 6 }

sound_init
        ldx #24
        lda #0
-       sta SID,x
        dex
        bpl -
!ifdef ACMELIB_SFX_RESET {
        sta music_on
        sta tune_pos
        sta tune_tick
        sta sfx_left
}
        lda #$0f
        sta SID_VOL
        lda #$08
        sta SID_V1+3
        sta SID_V2+3
        lda #$09
        sta SID_V1+5
        lda #$00
        sta SID_V1+6
        lda #$0a
        sta SID_V2+5
        lda #$40
        sta SID_V2+6
        rts

; sfx: starts effect A on voice 3
sfx
        tax
        lda #0
        sta SID_V3+4
        lda sfx_ad,x
        sta SID_V3+5
        lda sfx_sr,x
        sta SID_V3+6
        lda sfx_freq,x
        sta sfx_hi
        sta SID_V3+1
        lda #0
        sta SID_V3
!ifdef ACMELIB_SFX_PULSE3 {
        lda #$08
        sta SID_V3+3
}
        lda sfx_step,x
        sta sfx_slide
        lda sfx_len,x
        sta sfx_left
        lda sfx_wave,x
        sta sfx_gate
        sta SID_V3+4
        rts

sound_tick
        lda sfx_left
        beq sound_tune
        dec sfx_left
        bne +
        lda sfx_gate
        and #$fe
        sta SID_V3+4
        jmp sound_tune
+       lda sfx_hi
        clc
        adc sfx_slide
        sta sfx_hi
        sta SID_V3+1
sound_tune
        lda music_on
        bne +
        rts
+       inc tune_tick
        lda tune_tick
        cmp #GATE_OFF_AT
        bne +
        lda #$40
        sta SID_V1+4
        lda #$10
        sta SID_V2+4
+       lda tune_tick
        cmp #TUNE_STEP
        bcs +
        rts
+       lda #0
        sta tune_tick
        ldy tune_pos
        ldx tune_bass,y
        beq +
        lda freq_lo-1,x
        sta SID_V1
        lda freq_hi-1,x
        sta SID_V1+1
        lda #$41
        sta SID_V1+4
+       ldx tune_lead,y
        beq +
        lda freq_lo-1,x
        sta SID_V2
        lda freq_hi-1,x
        sta SID_V2+1
        lda #$11
        sta SID_V2+4
+       iny
        cpy #TUNE_LENGTH
        bcc +
        ldy #0
+       sty tune_pos
        rts

!ifdef ACMELIB_MUSIC_PREF {
; music_start, music_stop: the tune on (when music_pref is set) or off
music_start
        lda music_pref
        beq +
        lda music_on
        bne +
        lda #0
        sta tune_pos
        sta tune_tick
        lda #1
        sta music_on
+       rts
music_stop
        lda #0
        sta music_on
        sta SID_V1+4
        sta SID_V2+4
        rts
} else {
; music_toggle: turns the tune on or off
music_toggle
        lda music_on
        eor #1
        sta music_on
        bne +
        lda #0
        sta SID_V1+4
        sta SID_V2+4
+       rts
}

; acmelib core/c64/tracker - the Blessing tracker: a two-voice music player on SID voices 2 (the
; bass) and 3 (the melody), with instruments, vibrato, a noise drum, patterns and order lists.
; music_init, music_play (tune A; the same tune keeps running), music_start, music_stop,
; music_update (once a frame).
;
; The format (the contract with every player of it):
;   a pattern is pairs of bytes: an event and its length in ticks, ended by MEND ($ff);
;   an event is octave + note (O1..O6 + NC..NB), MREST (gate off) or MDRUM (the noise slap);
;   an order list is the !word addresses of patterns, 0 = repeat from its start;
;   a tune is one entry in each of tune_speed (frames a tick), tune_ordalo / tune_ordahi
;   (the bass order list), tune_ordblo / tune_ordbhi (the melody's), tune_insa / tune_insb
;   (the instruments of the two voices);
;   an instrument is one entry in each of ins_ctrl (waveform), ins_ad, ins_sr, ins_pw (pulse
;   width high byte), ins_vdep (vibrato depth as a shift, 0 = none), ins_vdel (frames before
;   the vibrato).
;
; The game gives (before this file): SID (hw.asm), musptr (2 bytes of zero page), opt_music
; (0 = muted: the tune is noted, not played), DRUM_FH, DRUM_AD (the drum's noise pitch and
; decay); after it its instruments and tunes in the tables above, then tracker_vars.asm.

; ---- note names for the pattern data ----
O1 = $10                 ; octave 1: c-1 (32.7 hz) ...
O2 = $20
O3 = $30
O4 = $40
O5 = $50
O6 = $60                 ; ... octave 6: b-6 (1975.5 hz)
NC  = 0
NCS = 1
ND  = 2
NDS = 3
NE  = 4
NF  = 5
NFS = 6
NG  = 7
NGS = 8
NA  = 9
NAS = 10
NB  = 11

MREST = 0                ; rest: gate off, the release fades it
MDRUM = 2                ; the hand drum: a noise slap
MEND  = $ff              ; end of pattern

; ============================================================
; driver
; ============================================================

; ---- silence both music voices, forget the tune ----
music_init:
    lda #$ff
    sta mus_tune
    ; fall through

; ---- stop the music, but remember which tune it was ----
music_stop:
    lda #0
    sta mus_on
    sta SID+$0b          ; voice 2: waveform, gate and pitch
    sta SID+$07
    sta SID+$08
    sta SID+$12          ; voice 3: the same
    sta SID+$0e
    sta SID+$0f
    rts

; ---- A = tune id: start it, unless it is already running ----
music_play:
    cmp mus_tune
    bne music_start
    ldy mus_on
    bne mx_pdone         ; the same tune is on: let it run on
music_start:
    sta mus_tune
    lda opt_music
    beq music_stop       ; muted: the tune is remembered, not played
    ldy mus_tune
    lda tune_speed,y
    sta mus_speed
    lda #1
    sta mus_tick         ; the first tick lands on the next frame
    lda tune_ordalo,y    ; voice 2 follows the bass order list
    sta ordlo
    lda tune_ordahi,y
    sta ordhi
    lda tune_ordblo,y    ; voice 3 the melody's
    sta ordlo+1
    lda tune_ordbhi,y
    sta ordhi+1
    ldx #0
    lda tune_insa,y
    tay
    jsr mx_setins
    ldy mus_tune
    ldx #1
    lda tune_insb,y
    tay
    jsr mx_setins
    ldx #1
mx_stch:
    lda #0
    sta ordpos,x
    sta chvib,x
    sta chvibt,x
    sta chvibp,x
    lda #1
    sta chdur,x          ; expires on the first tick
    jsr mx_nextpat
    dex
    bpl mx_stch
    lda #1
    sta mus_on
mx_pdone:
    rts

; ---- copy instrument Y into channel X's shadow registers ----
mx_setins:
    lda ins_ctrl,y
    sta chctrl,x
    lda ins_ad,y
    sta chad,x
    lda ins_sr,y
    sta chsr,x
    lda ins_pw,y
    sta chpw,x
    lda ins_vdep,y
    sta chvdep,x
    lda ins_vdel,y
    sta chvdel,x
    rts

; ============================================================
; called once per frame by the main loop: the tick drives the
; notes, every frame bends the vibrato
; ============================================================
music_update:
    lda mus_on
    beq mx_done
    dec mus_tick
    bne mx_vibs
    lda mus_speed
    sta mus_tick
    ldx #1
mx_ticks:
    jsr mx_chtick
    dex
    bpl mx_ticks
mx_vibs:
    ldx #1
mx_vibch:
    jsr mx_chvib
    dex
    bpl mx_vibch
mx_done:
    rts

; ---- one tick of channel X: count the note out, then take
; the next event from the pattern ----
mx_chtick:
    dec chdur,x
    beq mx_fetch
    rts
mx_fetch:
    lda patlo,x
    sta musptr
    lda pathi,x
    sta musptr+1
    ldy #0
    lda (musptr),y
    cmp #MEND
    bne mx_event
    jsr mx_nextpat       ; the pattern ran out: on to the next
    jmp mx_fetch
mx_event:
    sta chnote,x
    iny
    lda (musptr),y
    sta chdur,x
    lda patlo,x          ; step over the pair
    clc
    adc #2
    sta patlo,x
    bcc mx_nowrap
    inc pathi,x
mx_nowrap:
    lda chnote,x
    ; fall through: play it

; ---- A = note code, X = channel: set the voice up ----
mx_note:
    ldy chofs,x          ; y = this voice's register offset
    cmp #MREST
    beq mx_rest
    cmp #MDRUM
    beq mx_drum
    pha
    and #$0f             ; the semitone picks the top octave's pitch
    tay
    lda notefl,y
    sta chflo,x
    lda notefh,y
    sta chfhi,x
    pla
    lsr
    lsr
    lsr
    lsr                  ; the octave halves it down from octave 6
    sta mtmp
    lda #6
    sec
    sbc mtmp
    beq mx_gate
    tay
mx_oct:
    lsr chfhi,x
    ror chflo,x
    dey
    bne mx_oct
mx_gate:
    ldy chofs,x
    lda chad,x
    sta SID+5,y
    lda chsr,x
    sta SID+6,y
    lda #0
    sta SID+2,y          ; pulse width low
    lda chpw,x
    sta SID+3,y
    lda #0
    sta SID+4,y          ; gate down first: a clean retrigger
    lda chflo,x
    sta SID+0,y
    lda chfhi,x
    sta SID+1,y
    lda chctrl,x
    sta SID+4,y          ; waveform + gate: the note sounds
    lda #0
    sta chvibt,x         ; the vibrato swells in after the attack
    sta chvibp,x
    lda chvdep,x
    sta chvib,x
    rts
mx_rest:
    lda #0
    sta chvib,x
    lda chctrl,x
    and #$fe             ; gate down, the release carries it out
    sta SID+4,y
    rts
mx_drum:
    lda #0
    sta chvib,x
    sta SID+4,y
    sta SID+0,y
    sta SID+6,y          ; no sustain: the decay is the whole slap
    lda #DRUM_AD
    sta SID+5,y
    lda #DRUM_FH
    sta SID+1,y
    lda #$81             ; noise + gate
    sta SID+4,y
    rts

; ---- channel X: take the next pattern off the order list ----
mx_nextpat:
    ldy ordpos,x
    lda ordlo,x
    sta musptr
    lda ordhi,x
    sta musptr+1
    lda (musptr),y
    sta patlo,x
    iny
    lda (musptr),y
    bne mx_npok          ; a zero page closes the list: wrap
    lda #0               ; back to the head of the list
    tay
    sta ordpos,x
    lda (musptr),y
    sta patlo,x
    iny
    lda (musptr),y
mx_npok:
    sta pathi,x
    iny
    tya
    sta ordpos,x
    rts

; ---- channel X: bend the pitch once the note has settled ----
mx_chvib:
    lda chvib,x
    beq mx_vdone         ; this voice or this note does not waver
    lda chvibt,x
    cmp chvdel,x
    bcs mx_vrun
    inc chvibt,x         ; still inside the delay
mx_vdone:
    rts
mx_vrun:
    ldy chvibp,x         ; 12 frames around the circle: ~4 hz
    iny
    cpy #12
    bcc mx_vph
    ldy #0
mx_vph:
    tya
    sta chvibp,x
    lda vibtbl,y
    sta mtmp
    lda #0
    bit mtmp             ; sign-extend the step into mtmp2:mtmp
    bpl mx_vpos
    lda #$ff
mx_vpos:
    sta mtmp2
    ldy chvib,x          ; the depth is a shift count
mx_vsh:
    asl mtmp
    rol mtmp2
    dey
    bne mx_vsh
    ldy chofs,x
    clc
    lda chflo,x
    adc mtmp
    sta SID+0,y
    lda chfhi,x
    adc mtmp2
    sta SID+1,y
    rts

; ============================================================
; tables
; ============================================================

; ---- octave 6, c-6 to b-6; the lower octaves are these
; halved, which the note code shifts out ----
notefl: !byte $9c, $c0, $23, $c8, $b4, $eb, $72, $4c, $80, $12, $08, $68
notefh: !byte $45, $49, $4e, $52, $57, $5c, $62, $68, $6e, $75, $7c, $83

; ---- the vibrato circle (signed, scaled by the depth) ----
vibtbl: !byte 0, 2, 3, 4, 3, 2, 0, $fe, $fd, $fc, $fd, $fe

; ---- the voices' register offsets from $d400 ----
chofs:  !byte $07, $0e   ; voice 2 = bass, voice 3 = melody

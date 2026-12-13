; acmelib test program 2: the Blessing-frame modules (core/common, core/c64/joy_wasd, sfx1,
; tracker, the ttg screens), whose labels clash with core/c64/screen and sfx; run by
; frame_test.go. Assembled from the lib's root:
;   acme -f cbm -o frame.prg test/frame.asm               the defaults
;   acme -f cbm -DSWITCHES=1 -o frame.prg test/frame.asm  every switch and hook on

!source "core/c64/hw.asm"

SCREEN    = $0400
COLRAM    = $d800
COLOFF    = $d4
CLS_COLOR = BLACK
RAND_STIR = $dc04
SID       = $d400
SID_VOL   = $d418
SID_V1FL  = $d400
SID_V1FH  = $d401
SID_V1PL  = $d402
SID_V1PH  = $d403
SID_V1CR  = $d404
SID_V1AD  = $d405
SID_V1SR  = $d406
CIA1_PA   = $dc00
CIA1_PB   = $dc01
JOY_UP    = $01
JOY_DOWN  = $02
JOY_LEFT  = $04
JOY_RIGHT = $08
JOY_FIRE  = $10
DRUM_FH   = $28
DRUM_AD   = $05
INTRO_LROW = 3
INTRO_TIME = 250
TTG_INTRO_INK      = YELLOW
TTG_INTRO_PRESENTS = LGREY
TTG_INTRO_WASH     = washtbl
TTG_CREDITS_INK0   = YELLOW
TTG_CREDITS_INK1   = LGREEN
TTG_CREDITS_INK2   = CYAN
TTG_CREDITS_INK3   = LRED
TTG_CREDITS_PROMPT = YELLOW

txtlo = $f5
txthi = $f6
scrlo = $fb
scrhi = $fc
collo = $fd
colhi = $fe
musptr = $f7

!macro setptr .t {
    lda #<.t
    sta txtlo
    lda #>.t
    sta txthi
}
!macro prtext .r, .c, .col, .t, .n {
    lda #.r
    sta prow
    lda #.c
    sta pcol
    lda #.col
    sta pcolor
    lda #.n
    sta plen
    +setptr .t
    jsr print_text
}
!macro prbig .r, .c, .col, .t, .n {
    lda #.r
    sta bigrow
    lda #.c
    sta bigcol
    lda #.col
    sta bigcolor
    lda #.n
    sta biglen
    +setptr .t
    jsr draw_big
}
!macro setupd .a {
    lda #<.a
    sta upd
    lda #>.a
    sta upd+1
}
!macro ttg_intro_next {
    inc next_count
}
!macro ttg_credits_next {
    inc next_count
}

!ifdef SWITCHES {
ACMELIB_CLS_POST = 1
!macro acmelib_cls_post {
    inc hook_cls
}
ACMELIB_START_READ = 1
!macro acmelib_start_read {
    lda fire_in
    and #JOY_FIRE
}
ACMELIB_BIG_ROWPTR  = 1
ACMELIB_JOY_SCRIPT  = 1
ACMELIB_SFX1_NOSHADOW = 1
TTG_INTRO_PRE = 1
!macro ttg_intro_pre {
    inc hook_pre
}
TTG_INTRO_POST_CLEAR = 1
!macro ttg_intro_post_clear {
    inc hook_post
}
TTG_CREDITS_POST_CLEAR = 1
!macro ttg_credits_post_clear {
    inc hook_post
}
}

* = $0801
!word basic_end, 10
!byte $9e
!text "2061", 0
basic_end
!word 0
start
    rts

start_pressed:
    lda fire_in
    and #JOY_FIRE
    rts

!source "core/common/cls.asm"
!source "core/common/print.asm"
!source "core/common/row_ptr.asm"
!source "core/c64/joy_wasd.asm"
!source "core/common/start_edge.asm"
!source "core/common/rand8.asm"
!source "core/common/big.asm"
!source "core/common/mul40.asm"
!source "core/common/wash.asm"
!source "core/c64/sfx1.asm"
sfxfreq:  !byte $50, $20
sfxslide: !byte $00, $04
sfxctrl:  !byte $11, $21
sfxad:    !byte $06, $08
sfxdur:   !byte $04, $0a
!source "core/c64/sfx1_vars.asm"
!source "core/c64/tracker.asm"
ins_ctrl: !byte $11, $41
ins_ad:   !byte $69, $09
ins_sr:   !byte $c9, $00
ins_pw:   !byte $08, $02
ins_vdep: !byte 0, 4
ins_vdel: !byte 0, 2
tune_speed:  !byte 2
tune_ordalo: !byte <ord_b
tune_ordahi: !byte >ord_b
tune_ordblo: !byte <ord_m
tune_ordbhi: !byte >ord_m
tune_insa:   !byte 0
tune_insb:   !byte 1
ord_b: !word pat_b, 0
ord_m: !word pat_m, 0
pat_b: !byte O2+ND, 4, MDRUM, 2, MREST, 2, MEND
pat_m: !byte O4+NA, 3, O5+NC, 3, MREST, 2, MEND
!source "core/c64/tracker_vars.asm"
!source "ttg/screens/intro.asm"
!source "ttg/screens/credits.asm"

bigglyphs:
    !byte 0, 0, 0, 0, 0          ;  0 space
    !byte 2, 5, 7, 5, 5          ;  1 A
    !byte 7, 2, 2, 2, 2          ;  2 T
bigmap:
    !byte 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2
wtrows:   !byte 1, 2, 3, 4, 5, 7, 8, 9, 10, 11
washtbl:  !byte 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 1
raintbl:  !byte 2, 8, 7, 13, 3, 14, 4, 10
pulsetbl: !byte 11, 12, 15, 1, 1, 15, 12, 11
glyph_t:  !byte $ff, $18, $18, $18, $18, $18, $18, $18
glyph_g:  !byte $3c, $66, $c0, $ce, $c6, $66, $3c, $00
txt_at:      !scr "at a"
txt_ttgname: !scr "teletype games"
txt_presents:!scr "presents"
txt_credits: !scr "credits"
txt_return:  !scr "fire = return"
txt_blank:   !fill 13, $20
txt_crew0: !scr "zero"
txt_crew0e:
txt_crew1: !scr "one"
txt_crew1e:
txt_crew2: !scr "two"
txt_crew2e:
txt_crew3: !scr "three"
txt_crew3e:
txt_ai1:   !scr "ai"
txt_ai1e:
txt_ai2:   !scr "note"
txt_ai2e:

opt_music:  !byte 1
fire_in:    !byte 0
scr_j1:     !byte $0a
framectr:   !byte 0
washphase:  !byte 0
seed:       !byte $a7
fheld:      !byte 0
joyb:       !byte 0
jmask:      !byte 0
prow:       !byte 0
pcol:       !byte 0
pcolor:     !byte 0
plen:       !byte 0
bigrow:     !byte 0
bigcol:     !byte 0
bigcolor:   !byte 0
biglen:     !byte 0
bigi:       !byte 0
glyphbase:  !byte 0
charx:      !byte 0
rowidx:     !byte 0
bitcnt:     !byte 0
curbits:    !byte 0
rtmp:       !byte 0
rtmp2:      !byte 0
introt:     !byte 0
g8row:      !byte 0
g8col:      !byte 0
barphase:   !byte 0
upd:        !word 0
next_count: !byte 0
hook_cls:   !byte 0
hook_pre:   !byte 0
hook_post:  !byte 0

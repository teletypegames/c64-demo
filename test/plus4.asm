; acmelib test program 3: the Plus/4 modules (core/plus4), run by frame_test.go
;   acme -f cbm -o plus4.prg test/plus4.asm

TED_S2FL = $ff0f
TED_S2FH = $ff10
TED_SND  = $ff11

* = $1001
!word basic_end, 10
!byte $9e
!text "4109", 0
basic_end
!word 0
start
    rts

!source "core/plus4/sfx1.asm"
sfxn_lo:  !byte $a5, $1c
sfxn_hi:  !byte $03, $03
sfxslide: !byte $00, $0c
sfxwave:  !byte $20, $60
sfxdec:   !byte $01, $02
sfxdur:   !byte $04, $0a
!source "core/plus4/sfx1_vars.asm"

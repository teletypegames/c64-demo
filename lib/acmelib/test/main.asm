; acmelib test program: every module of core/ in one program, run by selftest_test.go on
; a 6502 emulator (go test in this folder; ACME on the PATH). Assembled from the lib's root:
;   acme -f cbm -o test.prg test/main.asm            the defaults
;   acme -f cbm -DSWITCHES=1 -o test.prg test/main.asm   every switch and hook on

!source "core/c64/hw.asm"

SCREEN      = $0400
COLRAM      = $d800
COLOFF      = $d4
NETBUF      = $c000
NET_PORT    = 2339
RASTER_BOT  = 250
IRQ_EXIT    = IRQ_EXIT_SHORT
CH_SPACE    = 32
CH_ZERO     = 48
CH_FTL      = 80
CH_FT       = 81
CH_FTR      = 82
CH_FL       = 83
CH_FR       = 84
CH_FBL      = 85
CH_FB       = 86
CH_FBR      = 87

ptr1        = $fb
ptr2        = $fd
ptr3        = $22
ptr4        = $24
tmp1        = $26
tmp2        = $27
tmp3        = $28
tmp4        = $29
tmp5        = $2a
tmp6        = $2b

!ifdef SWITCHES {
ACMELIB_JOY1           = 1
ACMELIB_FRAME8         = 1
ACMELIB_SFX_RESET      = 1
ACMELIB_SFX_PULSE3     = 1
ACMELIB_MUSIC_PREF     = 1
ACMELIB_WAIT_TMP       = tmp5
ACMELIB_CLEAR_COL      = WHITE
ACMELIB_IRQ_FIRST      = irq_top
ACMELIB_IRQ_FIRST_LINE = 50
ACMELIB_IRQ_HANDLERS = 1
!macro acmelib_irq_handlers {
irq_top
        inc hook_top
        jmp IRQ_EXIT
}
ACMELIB_IRQ_BOTTOM_PRE = 1
!macro acmelib_irq_bottom_pre {
        inc hook_pre
}
ACMELIB_IRQ_BOTTOM_POST = 1
!macro acmelib_irq_bottom_post {
        inc hook_post
}
}

* = $0801
        !word basic_end, 10
        !byte $9e
        !text "2064"
        !byte 0
basic_end
        !word 0

* = $0810
start
        rts

!source "core/c64/irq.asm"
!source "core/c64/input.asm"
!source "core/c64/sfx.asm"
!source "core/c64/screen/clear.asm"
!source "core/c64/screen/clear_rows.asm"
!source "core/c64/screen/text.asm"
!source "core/c64/screen/print_at.asm"
!source "core/c64/screen/centre.asm"
!source "core/c64/screen/num2.asm"
!source "core/c64/screen/frame.asm"
!source "core/c64/screen/set_text.asm"
!source "core/c64/screen/dec.asm"
!source "core/c64/screen/hex.asm"
!source "core/c64/screen/rows.asm"
!source "core/c64/uci.asm"

;               0     1     2
sfx_wave  !byte $11,  $21,  $41
sfx_ad    !byte $05,  $09,  $04
sfx_sr    !byte $00,  $00,  $00
sfx_freq  !byte $28,  $10,  $38
sfx_step  !byte $00,  $06,  $fc
sfx_len   !byte 3,    8,    5
!source "core/c64/sfx_freq.asm"
tune_lead !fill TUNE_LENGTH, 0
tune_bass !fill TUNE_LENGTH, 0

net_host    !text "example.org", 0
net_env     !text "HI"
net_env_end
w_ready     !text "READY", 0
!source "core/c64/uci_hex.asm"
!source "core/c64/uci_vars.asm"

frame_count !byte 0, 0
frame_flag  !byte 0
joy         !byte 0
joy_new     !byte 0
joy1        !byte 0
joy1_new    !byte 0
key         !byte 0
sp_col      !byte 0
text_col    !byte 0
frame_w     !byte 0
frame_h     !byte 0
sfx_left    !byte 0
sfx_hi      !byte 0
sfx_slide   !byte 0
sfx_gate    !byte 0
music_on    !byte 0
music_pref  !byte 0
tune_tick   !byte 0
tune_pos    !byte 0
hook_top    !byte 0
hook_pre    !byte 0
hook_post   !byte 0
text_hello  !scr "hello", 0

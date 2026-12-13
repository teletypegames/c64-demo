; acmelib core/c64/sfx1_vars - the variables of sfx1.asm (the same switch)

sfx_timer: !byte 0       ; frames left of the current effect
sfx_fh:    !byte 0       ; frequency high byte shadow
sfx_slide: !byte 0       ; signed per-frame pitch step
!ifndef ACMELIB_SFX1_NOSHADOW {
sfx_ctrl:  !byte 0       ; control register shadow
}

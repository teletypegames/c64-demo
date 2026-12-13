; acmelib core/plus4/sfx1_vars - the variables of sfx1.asm

sfx_timer: !byte 0       ; frames left of the current effect
sfx_nlo:   !byte 0       ; pitch register shadow (10 bits)
sfx_nhi:   !byte 0
sfx_slide: !byte 0       ; signed per-frame pitch step
sfx_wave:  !byte 0       ; TED_SND voice bits: $20 square, $60 noise
sfx_vol:   !byte 0       ; current volume 1-8
sfx_dec:   !byte 0       ; frames per volume step
sfx_dcnt:  !byte 0       ; frames left until the next step

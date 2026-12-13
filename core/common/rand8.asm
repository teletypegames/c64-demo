; acmelib core/common/rand8 - rand8: an 8-bit LFSR stirred with a free-running timer
; (the timer counts every cycle, so the call timing is entropy)
;
; The game gives (before this file): seed (a byte, not 0), RAND_STIR (the timer's low byte:
; CIA1_TA on the C64, TED_T1LO on the Plus/4).

rand8:
    lda seed
    asl
    bcc r8_tap
    eor #$1d
r8_tap:
    eor RAND_STIR
    sta seed
    rts

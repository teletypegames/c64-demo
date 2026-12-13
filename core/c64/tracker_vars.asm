; acmelib core/c64/tracker_vars - the variables of tracker.asm (index 0 = voice 2 / bass, 1 = voice 3)

mus_on:    !byte 0       ; 0 = the voices are quiet
mus_tune:  !byte $ff     ; the tune last asked for
mus_speed: !byte 8       ; frames per tick
mus_tick:  !byte 1       ; frames left of this tick
mtmp:      !byte 0       ; scratch
mtmp2:     !byte 0

ordlo:  !byte 0, 0       ; the channel's order list
ordhi:  !byte 0, 0
ordpos: !byte 0, 0       ; byte offset in it
patlo:  !byte 0, 0       ; the next event inside the pattern
pathi:  !byte 0, 0
chdur:  !byte 0, 0       ; ticks left of the sounding note
chnote: !byte 0, 0
chflo:  !byte 0, 0       ; the note's pitch, before the vibrato
chfhi:  !byte 0, 0
chvib:  !byte 0, 0       ; vibrato depth of this note (0 = none)
chvibt: !byte 0, 0       ; frames since the note started
chvibp: !byte 0, 0       ; where it is around the circle
chctrl: !byte 0, 0       ; the instrument, unpacked per channel
chad:   !byte 0, 0
chsr:   !byte 0, 0
chpw:   !byte 0, 0
chvdep: !byte 0, 0
chvdel: !byte 0, 0

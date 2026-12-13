; acmelib core/c64/screen/rows - row_lo, row_hi: the screen address of each of the 25 rows of SCREEN

row_lo
!for r, 0, 24 { !byte <(SCREEN + r * 40) }
row_hi
!for r, 0, 24 { !byte >(SCREEN + r * 40) }

; acmelib core/c64/hw - the names of the C64's chips, KERNAL entries and colours
;
; Only constants: no bytes. A game may define the same names itself with the same values
; (ACME accepts a repeated definition of an equal value).

; VIC-II
VIC_SPRX    = $d000
VIC_SPRY    = $d001
VIC_SPRXHI  = $d010
VIC_CR1     = $d011
VIC_RASTER  = $d012
VIC_SPREN   = $d015
VIC_CR2     = $d016
VIC_SPRDH   = $d017
VIC_MEM     = $d018
VIC_IRQ     = $d019
VIC_IRQEN   = $d01a
VIC_SPRPRI  = $d01b
VIC_SPRMC   = $d01c
VIC_SPRDW   = $d01d
VIC_BORDER  = $d020
VIC_BG      = $d021
VIC_SPRMC0  = $d025
VIC_SPRMC1  = $d026
VIC_SPRCOL  = $d027
CR1_ON      = $1b
CR1_OFF     = $0b
CR2_HIRES   = $08

; CIA
CIA1_PRA    = $dc00
CIA1_PRB    = $dc01
CIA1_ICR    = $dc0d
CIA2_ICR    = $dd0d

; SID
SID         = $d400
SID_V1      = SID
SID_V2      = SID + 7
SID_V3      = SID + 14
SID_VOL     = SID + 24

; KERNAL
IRQVEC      = $0314
READST      = $ffb7
SETLFS      = $ffba
SETNAM      = $ffbd
OPEN        = $ffc0
CLOSE       = $ffc3
CHKIN       = $ffc6
CHKOUT      = $ffc9
CLRCHN      = $ffcc
CHRIN       = $ffcf
CHROUT      = $ffd2
LOAD        = $ffd5
SAVE        = $ffd8
SCNKEY      = $ff9f
GETIN       = $ffe4
IRQ_EXIT_FULL  = $ea31                  ; the KERNAL's interrupt: keyboard, clock, then the registers
IRQ_EXIT_SHORT = $ea81                  ; only the registers back

; colours
BLACK       = 0
WHITE       = 1
RED         = 2
CYAN        = 3
PURPLE      = 4
GREEN       = 5
BLUE        = 6
YELLOW      = 7
ORANGE      = 8
BROWN       = 9
LRED        = 10
DGREY       = 11
GREY        = 12
LGREEN      = 13
LBLUE       = 14
LGREY       = 15

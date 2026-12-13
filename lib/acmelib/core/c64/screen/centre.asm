; acmelib core/c64/screen/centre - print_centre (uses tmp1, tmp2 and print of text.asm)

; print_centre: like print, centred on row Y
print_centre
        sty tmp2
        ldy #0
-       lda (ptr3),y
        beq +
        iny
        bne -
+       tya
        lsr
        sta tmp1
        lda #20
        sec
        sbc tmp1
        tax
        ldy tmp2
        jmp print

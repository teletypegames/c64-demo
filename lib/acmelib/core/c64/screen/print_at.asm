; acmelib core/c64/screen/print_at - print_at: print with the text in A/X and the position in tmp1, tmp2

; print_at: like print, the text address in A (low) and X (high), the position in tmp1 (column), tmp2 (row)
print_at
        sta ptr3
        stx ptr3+1
        ldx tmp1
        ldy tmp2
        jmp print

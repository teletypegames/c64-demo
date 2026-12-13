; acmelib core/c64/screen/set_text - set_text: ptr3 = A (low), X (high)

; set_text: ptr3 = A (low), X (high)
set_text
        sta ptr3
        stx ptr3+1
        rts

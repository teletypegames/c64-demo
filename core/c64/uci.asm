; acmelib core/c64/uci - the network target of the C64 Ultimate's Command Interface: a
; line-based TCP client (DNS, telnet IAC handling) for talking to a BBS-style server
;
; The Command Interface ($DF1C-$DF1F) is turned on in the Ultimate's menu; net_here says
; whether it is there. net_open calls net_host on NET_PORT, sends the bytes net_env ..
; net_env_end (e.g. a telnet NEW-ENVIRON naming the protocol) and waits for the line w_ready;
; then net_puts / net_putc / net_putdec / net_puthex / net_space / net_eol write (net_flush
; sends), net_line reads a line into NETLINE, line_is / line_dec / line_hexbyte /
; skip_space parse it, net_close hangs up. C set means failure everywhere.
;
; The game gives (anywhere):
;   NET_PORT, NETBUF (four pages for the buffers), net_host (!text "host", 0), net_env,
;   net_env_end, w_ready (!text "...", 0), ptr4 (zero page), frame_count, wait_frame
;   (irq.asm), num_to_dec / numbuf (screen/dec.asm), net_hex (uci_hex.asm) and the
;   variables of uci_vars.asm
; Switches:
;   NET_WAIT     frames of patience for an answer (default 250)
;   NET_CHUNK    bytes a write (default 120)
;   NET_READMAX  bytes a read (default 200)


UCI_CTRL    = $df1c                     ; control (write) and status (read)
UCI_CMD     = $df1d                     ; command bytes; reads $c9 when turned on
UCI_RESP    = $df1e
UCI_STAT    = $df1f
UCI_ID      = $c9
U_PUSH      = $01
U_ACC       = $02
U_ABORT     = $04
U_CLRERR    = $08
U_STATE     = $30
U_BUSY      = $10
U_MORE      = $30
U_ERROR     = $08
U_ABORTP    = $04
U_ACCEPTED  = $02
T_NET       = $03                       ; the network target
N_OPEN      = $07
N_CLOSE     = $09
N_READ      = $10
N_WRITE     = $11

!ifndef NET_WAIT { NET_WAIT = 250 }
!ifndef NET_CHUNK { NET_CHUNK = 120 }
!ifndef NET_READMAX { NET_READMAX = 200 }
NETOUT      = NETBUF                    ; what goes out next
NETRAW      = NETBUF + $100             ; the packet of the last command
NETIN       = NETBUF + $200             ; bytes read, not taken yet
NETLINE     = NETBUF + $300             ; the line in hand, 0 at its end

IAC         = $ff
TN_SB       = $fa
TN_SE       = $f0
TN_WILL     = $fb

; net_here: C set when there is no Command Interface
net_here
        lda UCI_CMD
        cmp #UCI_ID
        bne +
        clc
        rts
+       sec
        rts

; uci_wait: waits while the Ultimate is busy; A = its state, C set when it never answered
uci_wait
        lda frame_count
        sta nw_t
-       lda UCI_CTRL
        and #U_STATE
        cmp #U_BUSY
        bne +
        lda frame_count
        sec
        sbc nw_t
        cmp #NET_WAIT
        bcc -
        sec
        rts
+       clc
        rts

; uci_reset: back to idle whatever was left half done
uci_reset
        lda #U_CLRERR
        sta UCI_CTRL
        ldx #0
-       lda UCI_CTRL
        and #U_STATE
        beq ++
        cmp #U_BUSY
        beq +
        lda #U_ABORT
        sta UCI_CTRL
        ldy #0
--      lda UCI_CTRL
        and #U_ABORTP
        beq +++
        dey
        bne --
+++     lda #U_ACC
        sta UCI_CTRL
+       dex
        bne -
++      rts

; uci_begin: the Ultimate idle and ready for a command; then the bytes go to UCI_CMD
uci_begin
        jsr uci_wait
        bcs +
        cmp #0
        beq ++
+       jsr uci_reset
++      lda UCI_CTRL
        and #U_ERROR
        beq +
        lda #U_CLRERR
        sta UCI_CTRL
+       rts

; uci_go: pushes the command, reads the first packet (data to NETRAW, nr_len bytes; the
; status's first two characters to nstat) and releases it. C set when nothing answered.
uci_go
        lda #"9"
        sta nstat
        sta nstat+1
        lda #0
        sta nr_len
        lda #U_PUSH
        sta UCI_CTRL
        lda UCI_CTRL
        and #U_ERROR
        beq +
        lda #U_CLRERR
        sta UCI_CTRL
        sec
        rts
+       jsr uci_wait
        bcs ug_fail
        cmp #0
        beq ug_fail
        sta ug_state
        ldx #0
-       lda UCI_CTRL                    ; the data
        bpl +
        lda UCI_RESP
        cpx #$ff
        bcs -
        sta NETRAW,x
        inx
        bne -
+       stx nr_len
        ldy #0
-       bit UCI_CTRL                    ; the status text
        bvc +
        lda UCI_STAT
        cpy #2
        bcs -
        sta nstat,y
        iny
        bne -
+       lda ug_state
        cmp #U_MORE
        bne +
        jsr uci_reset                   ; more than we asked for: stop it
        clc
        rts
+       lda #U_ACC
        sta UCI_CTRL
        ldx #0
-       lda UCI_CTRL
        and #U_ACCEPTED
        beq +
        dex
        bne -
+       clc
        rts
ug_fail
        jsr uci_reset
        sec
        rts

; uci_ok: C clear when the status says success ("00" or "01")
uci_ok
        lda nstat
        cmp #"0"
        bne +
        lda nstat+1
        cmp #"2"
        rts
+       sec
        rts

; net_open: calls the board and waits for its WJ1 READY; C set when it could not
net_open
        jsr net_here
        bcs no_open
        lda #0
        sta net_up
        sta nout_len
        sta nin_len
        sta nin_pos
        jsr uci_begin
        lda #T_NET
        sta UCI_CMD
        lda #N_OPEN
        sta UCI_CMD
        lda #<NET_PORT
        sta UCI_CMD
        lda #>NET_PORT
        sta UCI_CMD
        ldx #0
-       lda net_host,x
        sta UCI_CMD
        beq +
        inx
        bne -
+       jsr uci_go
        bcs no_open
        jsr uci_ok
        bcs no_open
        lda nr_len
        beq no_open
        lda NETRAW
        sta net_sock
        lda #1
        sta net_up
        ldx #0                          ; the protocol's name, before anything else
-       lda net_env,x
        jsr net_putc
        inx
        cpx #net_env_end - net_env
        bne -
        jsr net_flush
        lda #4                          ; the board's first lines: READY among them
        sta no_tries
-       jsr net_line
        bcs no_fail
        lda #<w_ready
        ldx #>w_ready
        jsr line_is
        bcc +
        dec no_tries
        bne -
no_fail jsr net_close
no_open sec
+       rts

; net_close: hangs up
net_close
        lda net_up
        beq +
        lda #0
        sta net_up
        jsr uci_begin
        lda #T_NET
        sta UCI_CMD
        lda #N_CLOSE
        sta UCI_CMD
        lda net_sock
        sta UCI_CMD
        jsr uci_go
+       rts

; net_putc: A to the line going out (sent in chunks); keeps X and Y
net_putc
        stx np_x
        ldx nout_len
        sta NETOUT,x
        inx
        stx nout_len
        cpx #NET_CHUNK
        bcc +
        sty np_y
        jsr net_flush
        ldy np_y
+       ldx np_x
        rts

; net_flush: sends what is waiting; C set (and the line down) when the write failed
net_flush
        lda nout_len
        beq +
        lda net_up
        beq ++
        jsr uci_begin
        lda #T_NET
        sta UCI_CMD
        lda #N_WRITE
        sta UCI_CMD
        lda net_sock
        sta UCI_CMD
        ldx #0
-       lda NETOUT,x
        sta UCI_CMD
        inx
        cpx nout_len
        bne -
        lda #0
        sta nout_len
        jsr uci_go
        bcs ++
        jsr uci_ok
        bcs ++
+       clc
        rts
++      lda #0
        sta net_up
        sta nout_len
        sec
        rts

; net_eol: ends the command line and sends it
net_eol
        lda #13
        jsr net_putc
        lda #10
        jsr net_putc
        jmp net_flush

; net_puts: the ASCII text at A (low) / X (high), 0 at its end
net_puts
        sta ptr4
        stx ptr4+1
        ldy #0
-       lda (ptr4),y
        beq +
        jsr net_putc
        iny
        bne -
+       rts

; net_putdec: the number in A (low) / X (high) in decimal
net_putdec
        jsr num_to_dec                  ; the digits' screen codes are their ASCII codes
        ldy #0
-       lda numbuf,y
        cmp #"0"
        bne +
        iny
        cpy #4
        bne -
+
-       lda numbuf,y
        jsr net_putc
        iny
        cpy #5
        bne -
        rts

; net_puthex: A as two hex digits
net_puthex
        pha
        lsr
        lsr
        lsr
        lsr
        jsr +
        pla
        and #$0f
+       tax
        lda net_hex,x
        jmp net_putc

; net_space: a space between the words of a command
net_space
        lda #" "
        jmp net_putc

; net_getc: the next byte from the board in A; C set when none came in time
net_getc
        ldx nin_pos
        cpx nin_len
        bcs +
        lda NETIN,x
        inc nin_pos
        clc
        rts
+       lda net_up
        bne +
        sec
        rts
+       lda frame_count
        sta ng_t
ng_again
        jsr uci_begin
        lda #T_NET
        sta UCI_CMD
        lda #N_READ
        sta UCI_CMD
        lda net_sock
        sta UCI_CMD
        lda #NET_READMAX
        sta UCI_CMD
        lda #0
        sta UCI_CMD
        jsr uci_go
        bcs ng_lost
        jsr uci_ok
        bcs ng_wait                     ; "no data" yet
        lda nr_len
        cmp #3
        bcc ng_wait
        lda NETRAW+1
        cmp #$ff
        beq ng_wait
        ora NETRAW
        beq ng_lost                     ; 0: the board hung up
        lda NETRAW                      ; the bytes after the count
        clc
        adc #2
        cmp nr_len
        bcc +
        lda nr_len
+       sta ng_end
        ldx #2
        ldy #0
-       lda NETRAW,x
        sta NETIN,y
        iny
        inx
        cpx ng_end
        bne -
        sty nin_len
        lda #0
        sta nin_pos
        jmp net_getc
ng_wait
        jsr wait_frame
        lda frame_count
        sec
        sbc ng_t
        cmp #NET_WAIT
        bcc ng_again
ng_lost
        lda #0
        sta net_up
        sec
        rts

; net_line: the next line that is not empty into NETLINE (telnet negotiation and
; carriage returns left out); C set when none came
net_line
        lda #0
        sta nl_n
nl_next jsr net_getc
        bcs nl_fail
        cmp #IAC
        beq nl_iac
        cmp #13
        beq nl_next
        cmp #10
        beq nl_end
        ldx nl_n
        cpx #$ff
        bcs nl_next
        sta NETLINE,x
        inc nl_n
        jmp nl_next
nl_end  lda nl_n
        beq nl_next
        tax
        lda #0
        sta NETLINE,x
        sta nl_pos
        clc
        rts
nl_iac  jsr net_getc                    ; IAC: a command, an option, or a subnegotiation
        bcs nl_fail
        cmp #TN_SB
        beq nl_sb
        cmp #TN_WILL
        bcc nl_next
        jsr net_getc
        bcs nl_fail
        jmp nl_next
nl_sb   jsr net_getc
        bcs nl_fail
        cmp #IAC
        bne nl_sb
        jsr net_getc
        bcs nl_fail
        cmp #TN_SE
        bne nl_sb
        jmp nl_next
nl_fail rts

; line_is: C clear when the line starts with the word at A (low) / X (high); nl_pos is then past it
line_is
        sta ptr4
        stx ptr4+1
        ldy #0
-       lda (ptr4),y
        beq +
        cmp NETLINE,y
        bne ++
        iny
        bne -
+       lda NETLINE,y
        beq +
        cmp #" "
        bne ++
        iny
+       sty nl_pos
        clc
        rts
++      sec
        rts

; line_dec: the decimal number at nl_pos in A (low) / X (high), nl_pos past it and its space;
; C set when there is no digit
line_dec
        lda #0
        sta ld_lo
        sta ld_hi
        sta ld_n
        ldy nl_pos
-       lda NETLINE,y
        sec
        sbc #"0"
        cmp #10
        bcs +
        sta ld_d
        lda ld_lo                       ; * 10 + the digit
        ldx ld_hi
        asl ld_lo
        rol ld_hi
        asl ld_lo
        rol ld_hi
        clc
        adc ld_lo
        sta ld_lo
        txa
        adc ld_hi
        sta ld_hi
        asl ld_lo
        rol ld_hi
        lda ld_lo
        clc
        adc ld_d
        sta ld_lo
        bcc ++
        inc ld_hi
++      inc ld_n
        iny
        bne -
+       jsr skip_space
        lda ld_n
        beq ++
        lda ld_lo
        ldx ld_hi
        clc
        rts
++      sec
        rts

; skip_space: nl_pos (from Y) past a space
skip_space
        lda NETLINE,y
        cmp #" "
        bne +
        iny
+       sty nl_pos
        rts

; line_hexbyte: the two hex digits at nl_pos in A, nl_pos past them; C set when they are not
line_hexbyte
        ldy nl_pos
        jsr hex_nibble
        bcs +
        asl
        asl
        asl
        asl
        sta lh_hi
        iny
        jsr hex_nibble
        bcs +
        ora lh_hi
        iny
        sty nl_pos
        clc
+       rts
hex_nibble
        lda NETLINE,y
        sec
        sbc #"0"
        cmp #10
        bcc +
        sbc #$31                        ; "a" - "0"
        cmp #6
        bcs ++
        adc #10
+       clc
++      rts

; net_session: calls the board and says hello with the token on the disk (a new one is
; kept and saved); C set when the network is out of reach

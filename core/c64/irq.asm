; acmelib core/c64/irq - the raster interrupt at the bottom of the screen: sound and the frame tick
;
; irq_init installs it (KERNAL vector, CIA interrupts off), irq_bottom acknowledges the
; VIC, calls sound_tick, counts frame_count and sets frame_flag; wait_frame waits for the
; next one, wait_frames for A of them.
;
; The game gives (before this file):
;   frame_count (2 bytes, 1 with ACMELIB_FRAME8), frame_flag, tmp6, sound_tick,
;   RASTER_BOT, IRQ_EXIT (KERNAL $ea31 or $ea81), and the VIC/CIA names of hw.asm
; Switches:
;   ACMELIB_IRQ_FIRST       the handler irq_init installs first (default irq_bottom)
;   ACMELIB_IRQ_FIRST_LINE  its raster line (default RASTER_BOT)
;   ACMELIB_WAIT_TMP        the counter of wait_frames (default tmp6)
;   ACMELIB_FRAME8          frame_count is one byte
; Hooks (define the flag and the macro before this file):
;   ACMELIB_IRQ_HANDLERS    +acmelib_irq_handlers: more handlers, assembled before irq_bottom
;   ACMELIB_IRQ_BOTTOM_PRE  +acmelib_irq_bottom_pre: in irq_bottom before sound_tick
;   ACMELIB_IRQ_BOTTOM_POST +acmelib_irq_bottom_post: in irq_bottom after frame_flag is set

!ifndef ACMELIB_IRQ_FIRST { ACMELIB_IRQ_FIRST = irq_bottom }
!ifndef ACMELIB_IRQ_FIRST_LINE { ACMELIB_IRQ_FIRST_LINE = RASTER_BOT }
!ifndef ACMELIB_WAIT_TMP { ACMELIB_WAIT_TMP = tmp6 }

irq_init
        sei
        lda #$7f
        sta CIA1_ICR
        sta CIA2_ICR
        lda CIA1_ICR
        lda CIA2_ICR
        lda #<ACMELIB_IRQ_FIRST
        sta IRQVEC
        lda #>ACMELIB_IRQ_FIRST
        sta IRQVEC+1
        lda #ACMELIB_IRQ_FIRST_LINE
        sta VIC_RASTER
        lda #CR1_ON
        sta VIC_CR1
        lda #1
        sta VIC_IRQEN
        lda #$ff
        sta VIC_IRQ
        cli
        rts
!ifdef ACMELIB_IRQ_HANDLERS {
        +acmelib_irq_handlers
}

irq_bottom
        lda #$ff
        sta VIC_IRQ
!ifdef ACMELIB_IRQ_BOTTOM_PRE {
        +acmelib_irq_bottom_pre
}
        jsr sound_tick
        inc frame_count
!ifndef ACMELIB_FRAME8 {
        bne +
        inc frame_count+1
+
}
        lda #1
        sta frame_flag
!ifdef ACMELIB_IRQ_BOTTOM_POST {
        +acmelib_irq_bottom_post
}
        jmp IRQ_EXIT

; wait_frame: waits for the next bottom interrupt
wait_frame
        lda #0
        sta frame_flag
-       lda frame_flag
        beq -
        rts

; wait_frames: waits A frames
wait_frames
        sta ACMELIB_WAIT_TMP
-       jsr wait_frame
        dec ACMELIB_WAIT_TMP
        bne -
        rts

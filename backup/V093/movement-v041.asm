.setcpu "6502"

STICK0 = $0278
HPOSP0 = $D000
RTCLOK = $0014

.segment "CODE"

    pla

    lda RTCLOK
wait:
    cmp RTCLOK
    beq wait

    lda STICK0
    and #$04
    bne right

    lda xpos
    cmp #51
    bcc right
    beq right
    dec xpos

right:
    lda STICK0
    and #$08
    bne display

    lda xpos
    cmp #197
    bcs display
    inc xpos

display:
    lda xpos
    sta HPOSP0

    rts

xpos:
    .byte 88

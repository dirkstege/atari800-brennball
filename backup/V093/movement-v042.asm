.setcpu "6502"

STICK0 = $0278
HPOSP0 = $D000
RTCLOK = $0014
PMBASE = $D407
PTR    = $CB

.segment "CODE"

    pla

    lda RTCLOK
wait:
    cmp RTCLOK
    beq wait

    lda STICK0
    sta joy

    ; LEFT
    lda joy
    and #$04
    bne right
    lda xpos
    cmp #51
    bcc right
    beq right
    dec xpos

right:
    lda joy
    and #$08
    bne vertical
    lda xpos
    cmp #197
    bcs vertical
    inc xpos

vertical:
    lda xpos
    sta HPOSP0

    lda ypos
    sta oldy

    ; UP
    lda joy
    and #$01
    bne down
    lda ypos
    cmp #54
    bcc down
    beq down
    dec ypos

down:
    lda joy
    and #$02
    bne redraw
    lda ypos
    cmp #210
    bcs redraw
    inc ypos

redraw:
    lda ypos
    cmp oldy
    beq done

    lda #0
    sta PTR

    ; PMG address supplied by BASIC
    lda $06FF
    sta PTR+1

    ; Erase old player
    ldy oldy
    ldx #8
    lda #0

erase:
    sta (PTR),y
    iny
    dex
    bne erase

    ; Draw new player
    ldy ypos
    ldx #0

draw:
    lda sprite,x
    sta (PTR),y
    iny
    inx
    cpx #8
    bne draw

done:
    rts

xpos:
    .byte 88

ypos:
    .byte 140

oldy:
    .byte 140

joy:
    .byte 15

sprite:
    .byte 24,60,24,126,255,90,36,102

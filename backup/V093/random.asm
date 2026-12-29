; BRENNBALL V0.9.2
; RANDOM BALL POSITIONS

randfirst:
    lda randready
    bne randfirstend

    jsr randposition

    lda randx
    sta ballx
    lda randy
    sta bally
    lda randdx
    sta balldx
    lda randdy
    sta balldy

    inc randready

randfirstend:
    rts

randsecond:
    jsr randposition

    lda randx
    sta ball2x
    lda randy
    sta ball2y
    lda randdx
    sta ball2dx
    lda randdy
    sta ball2dy

    rts

; RANDOM POSITION

randposition:
    lda #8
    sta randtries

randtry:
    lda $D20A
    and #$7F
    clc
    adc #60
    sta randx

    lda $D20A
    and #$7F
    clc
    adc #64
    sta randy

    jsr randsafe
    bcs randdirection

    dec randtries
    bne randtry

; FALLBACK POSITIONS

    lda #0
    sta randcorner

randcornerloop:
    ldx randcorner

    lda randcornerx,x
    sta randx

    lda randcornery,x
    sta randy

    jsr randsafe
    bcs randdirection

    inc randcorner
    lda randcorner
    cmp #4
    bcc randcornerloop

; RANDOM DIRECTION

randdirection:
    lda $D20A
    sta randbits

    and #1
    beq randleft

    lda #1
    bne randstorex

randleft:
    lda #$FF

randstorex:
    sta randdx

    lda randbits
    and #2
    beq randup

    lda #1
    bne randstorey

randup:
    lda #$FF

randstorey:
    sta randdy
    rts

; CHECK DISTANCE TO PLAYERS

randsafe:
    lda alive0
    beq randcheckplayer1

    ldx #0
    jsr randnear
    bcs randunsafe

randcheckplayer1:
    lda NPLAY
    cmp #2
    bne randsafeyes

    lda alive1
    beq randsafeyes

    ldx #1
    jsr randnear
    bcs randunsafe

randsafeyes:
    sec
    rts

randunsafe:
    clc
    rts

randnear:
    lda randx
    sec
    sbc xpos,x
    clc
    adc #18
    cmp #37
    bcs randnotnear

    lda randy
    sec
    sbc ypos,x
    clc
    adc #18
    cmp #37
    bcs randnotnear

    sec
    rts

randnotnear:
    clc
    rts

; VARIABLES

randready:  .byte 0
randx:      .byte 124
randy:      .byte 100
randdx:     .byte 1
randdy:     .byte 1
randbits:   .byte 0
randtries:  .byte 0
randcorner: .byte 0

randcornerx:
    .byte 60,187,60,187

randcornery:
    .byte 64,64,191,191

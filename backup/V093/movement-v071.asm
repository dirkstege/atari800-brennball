.setcpu "6502"

STICK0 = $0278
HPOSP0 = $D000
RTCLOK = $0014
PTR    = $CB
NPLAY  = $8FFD
PMPAGE = $8FFF
TIMER  = $8FF0
SCORE0 = $8FF2
SCORE1 = $8FF4

.segment "CODE"

    pla

    lda timerinit
    bne timerready

    lda RTCLOK
    sta lasttick

    lda #1
    sta timerinit

timerready:

    lda RTCLOK
wait:
    cmp RTCLOK
    beq wait

      lda alive0
    beq checkplayer1

    ldx #0
    jsr move

checkplayer1:

    lda NPLAY
    cmp #2
    bne finish

    lda alive1
    beq finish

    ldx #1
    jsr move

finish:

    jsr ballmove
    jsr collision
    jsr timeupdate
    rts

move:     
    txa
    pha
    lda STICK0,x
    sta joy

    ; LEFT
    and #$04
    bne right
    lda xpos,x
    cmp #51
    bcc right
    beq right
    dec xpos,x

right:
    lda joy
    and #$08
    bne vertical
    lda xpos,x
    cmp #197
    bcs vertical
    inc xpos,x

vertical:
    lda xpos,x
    sta HPOSP0,x

    lda ypos,x
    sta oldy

    ; UP
    lda joy
    and #$01
    bne down
    lda ypos,x
    cmp #54
    bcc down
    beq down
    dec ypos,x

down:
    lda joy
    and #$02
    bne redraw
    lda ypos,x
    cmp #210
    bcs redraw
    inc ypos,x

redraw:
    lda ypos,x
    cmp oldy
    beq done

    stx player

    lda #0
    sta PTR

    txa
    clc
    adc PMPAGE
    sta PTR+1

    ldy oldy
    ldx #8
    lda #0

erase:
    sta (PTR),y
    iny
    dex
    bne erase

    ldx player
    ldy ypos,x
    ldx #0

draw:
    lda sprite,x
    sta (PTR),y
    iny
    inx
    cpx #8
    bne draw

done:
    pla
    tax
    rts

xpos:
    .byte 88,160

ypos:
    .byte 140,140

oldy:
    .byte 140

joy:
    .byte 15

player:
    .byte 0

sprite:
    .byte 24,60,24,126,255,90,36,102

; --------------------------------
; BRENNBALL - BALL 1
; --------------------------------

ballmove:

    ; Horizontal movement

    lda ballx
    clc
    adc balldx
    sta ballx
    sta $D002

    cmp #51
    beq reversex
    cmp #197
    bne ballvertical

reversex:
    lda balldx
    eor #$FE
    sta balldx

ballvertical:

    ; Player 2 graphics memory

    lda #0
    sta PTR

    lda PMPAGE
    clc
    adc #2
    sta PTR+1

    ; Erase old ball

    ldy bally
    ldx #8
    lda #0

ballerase:
    sta (PTR),y
    iny
    dex
    bne ballerase

    ; Vertical movement

    lda bally
    clc
    adc balldy
    sta bally

    cmp #54
    beq reversey
    cmp #210
    bne balldraw

reversey:
    lda balldy
    eor #$FE
    sta balldy

balldraw:

    ldy bally
    ldx #0

ballloop:
    lda ballsprite,x
    sta (PTR),y
    iny
    inx
    cpx #8
    bne ballloop

    rts

ballx:
    .byte 124

bally:
    .byte 100

balldx:
    .byte 1

balldy:
    .byte 1

ballsprite:
    .byte 0,24,60,60,60,60,24,0

; --------------------------------
; BRENNBALL - COLLISION DETECTION
; --------------------------------

collision:

    ; Player 2 collision register
    lda $D00E
    sta collisionbits

    ; Green player

    and #$01
    beq collision1

    lda #0
    sta alive0
    sta $D000

collision1:

    ; Red player

    lda NPLAY
    cmp #2
    bne checkgameover

    lda collisionbits
    and #$02
    beq checkgameover

    lda #0
    sta alive1
    sta $D001

checkgameover:

    ; Reset hardware collision registers

    lda #0
    sta $D01E

    ; Is green player alive?

    lda alive0
    bne collisionend

    ; Single player mode

    lda NPLAY
    cmp #2
    bne gameover

    ; Is red player alive?

    lda alive1
    bne collisionend

gameover:

    lda #1
    sta $8FFE

collisionend:

    rts

alive0:
    .byte 1

alive1:
    .byte 1

collisionbits:
    .byte 0

; --------------------------------
; BRENNBALL - TIMER AND SCORE
; --------------------------------

timeupdate:

    lda $8FFE
    bne timeend

    ; Count elapsed VBI ticks

    lda RTCLOK
    tax
    sec
    sbc lasttick
    stx lasttick

    clc
    adc framecounter
    sta framecounter

    ; PAL: 50 ticks = 1 second

    cmp #50
    bcc timeend

    sec
    sbc #50
    sta framecounter

    ; Increase game timer

    inc TIMER
    bne scoreplayer0
    inc TIMER+1

scoreplayer0:

    ; Green player still alive?

    lda alive0
    beq scoreplayer1

    inc SCORE0
    bne scoreplayer1
    inc SCORE0+1

scoreplayer1:

    ; Two player mode?

    lda NPLAY
    cmp #2
    bne timeend

    ; Red player still alive?

    lda alive1
    beq timeend

    inc SCORE1
    bne timeend
    inc SCORE1+1

timeend:

    rts

framecounter:
    .byte 0

lasttick:
    .byte 0

timerinit:
    .byte 0

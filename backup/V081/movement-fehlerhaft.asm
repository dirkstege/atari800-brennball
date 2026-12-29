.setcpu "6502"
.export hud_dli

STICK0 = $0278
HPOSP0 = $D000
RTCLOK = $0014
PTR    = $CB
NPLAY  = $8FFD
PMPAGE = $8FFF
TIMER  = $8FF0
SCORE0 = $8FF2
SCORE1 = $8FF4
SCREEN = $8FF6
HUDPTR = $CD
FONTPTR = $CF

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
    jsr hudupdate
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

; --------------------------------
; BRENNBALL - LIVE HUD
; --------------------------------

hudupdate:

    lda TIMER
    cmp hudlast
    bne hudrefresh
    lda TIMER+1
    cmp hudlast+1
    bne hudrefresh
    jmp hudend

hudrefresh:

    lda TIMER
    sta hudlast
    lda TIMER+1
    sta hudlast+1

    ; Screen position: row 4, column 1
    lda #$01
    sta hudcolor

    lda SCREEN
    clc
    adc #161
    sta HUDPTR
    lda SCREEN+1
    adc #0
    sta HUDPTR+1

    lda #$30
    jsr hudchar
    lda #$11
    jsr hudchar
    lda #$1A
    jsr hudchar
    lda #0
    jsr hudchar

    lda SCORE0
    sta hudvalue
    lda SCORE0+1
    sta hudvalue+1
    jsr hudnumber

    ; Screen position: row 4, column 17
    lda #$02
    sta hudcolor

    lda SCREEN
    clc
    adc #177
    sta HUDPTR
    lda SCREEN+1
    adc #0
    sta HUDPTR+1

    lda TIMER
    sta hudvalue
    lda TIMER+1
    sta hudvalue+1

    lda #0
    sta hudminutes

hudminloop:

    lda hudvalue+1
    bne hudsubmin
    lda hudvalue
    cmp #60
    bcc hudtime

hudsubmin:

    lda hudvalue
    sec
    sbc #60
    sta hudvalue
    lda hudvalue+1
    sbc #0
    sta hudvalue+1
    inc hudminutes
    jmp hudminloop

hudtime:

    lda hudminutes
    jsr hudtwo

    lda #$1A
    jsr hudchar

    lda hudvalue
    jsr hudtwo

    ; Player 2 only in two player mode
    lda #$03
    sta hudcolor

    lda NPLAY
    cmp #2
    bne hudend

    lda SCREEN
    clc
    adc #190
    sta HUDPTR
    lda SCREEN+1
    adc #0
    sta HUDPTR+1

    lda #$30
    jsr hudchar
    lda #$12
    jsr hudchar
    lda #$1A
    jsr hudchar
    lda #0
    jsr hudchar

    lda SCORE1
    sta hudvalue
    lda SCORE1+1
    sta hudvalue+1
    jsr hudnumber

hudend:

    rts

; --------------------------------
; TWO DIGITS
; --------------------------------

hudtwo:

    ldx #0

hudtenloop:

    cmp #10
    bcc hudtwodraw
    sec
    sbc #10
    inx
    jmp hudtenloop

hudtwodraw:

    pha
    txa
    clc
    adc #$10
    jsr hudchar
    pla
    clc
    adc #$10
    jmp hudchar

; --------------------------------
; FIVE DIGIT SCORE
; --------------------------------

hudnumber:

    ldx #0

hudnumloop:

    stx hudindex
    lda #0
    sta huddigit

hudsubtract:

    ldx hudindex
    lda hudvalue+1
    cmp huddivhi,x
    bcc hudnumdraw
    bne hudsub
    lda hudvalue
    cmp huddivlo,x
    bcc hudnumdraw

hudsub:

    lda hudvalue
    sec
    sbc huddivlo,x
    sta hudvalue
    lda hudvalue+1
    sbc huddivhi,x
    sta hudvalue+1
    inc huddigit
    jmp hudsubtract

hudnumdraw:

    lda huddigit
    clc
    adc #$10
    jsr hudchar

    ldx hudindex
    inx
    cpx #5
    bne hudnumloop
    rts

; --------------------------------
; DRAW ROM CHARACTER
; --------------------------------


hudchar:
    cmp #$10
    bcc hudspace
    cmp #$1B
    bcc huddigitfont
    cmp #$30
    beq hudletterp

hudspace:
    lda #12
    bne hudfontaddr

hudletterp:
    lda #11
    bne hudfontaddr

huddigitfont:
    sec
    sbc #$10

hudfontaddr:
    asl
    asl
    asl
    clc
    adc #<hudfont
    sta FONTPTR
    lda #>hudfont
    adc #0
    sta FONTPTR+1

    lda HUDPTR
    sta huddrawptr
    lda HUDPTR+1
    sta huddrawptr+1

    ldx #0

hudcharloop:
    txa
    tay
    lda (FONTPTR),y
    jsr hudconvert
    ldy #0
    sta (HUDPTR),y

    lda HUDPTR
    clc
    adc #40
    sta HUDPTR
    bcc hudcharnext
    inc HUDPTR+1

hudcharnext:
    inx
    cpx #8
    bne hudcharloop

    lda huddrawptr
    clc
    adc #1
    sta HUDPTR
    lda huddrawptr+1
    adc #0
    sta HUDPTR+1
    rts

hudfont:
    .byte 252,204,204,204,204,204,252,0
    .byte 48,240,48,48,48,48,252,0
    .byte 252,12,12,252,192,192,252,0
    .byte 252,12,12,252,12,12,252,0
    .byte 204,204,204,252,12,12,12,0
    .byte 252,192,192,252,12,12,252,0
    .byte 252,192,192,252,204,204,252,0
    .byte 252,12,12,48,48,48,48,0
    .byte 252,204,204,252,204,204,252,0
    .byte 252,204,204,252,12,12,252,0
    .byte 0,0,48,0,48,0,0,0
    .byte 240,204,204,240,192,192,192,0
    .byte 0,0,0,0,0,0,0,0

hudlast:
    .byte 255,255

hudvalue:
    .word 0

hudminutes:
    .byte 0

huddrawptr:
    .word 0

hudindex:
    .byte 0

huddigit:
    .byte 0

huddivlo:
    .byte 16,232,100,10,1

huddivhi:
    .byte 39,3,0,0,0

; --------------------------------
; BRENNBALL - DISPLAY LIST INTERRUPT
; --------------------------------

hud_dli:

    pha

    lda #0
    sta $D40A
    sta $D018

    pla
    rti

; --------------------------------
; BRENNBALL - COLOR FONT CONVERSION
; --------------------------------

hudconvert:

    sta hudsource

    lda #0
    sta hudresult

    ldy #4

hudconvertloop:

    asl hudresult
    asl hudresult

    lda hudsource
    and #$C0
    beq hudconvertblank

    lda hudresult
    ora hudcolor
    sta hudresult

hudconvertblank:

    asl hudsource
    asl hudsource

    dey
    bne hudconvertloop

    lda hudresult
    rts

hudcolor:
    .byte 1

hudsource:
    .byte 0

hudresult:
    .byte 0

python3 - <<'PY'
from pathlib import Path

p = Path("src/movement.asm")
s = p.read_text()

assert "ball2move:" not in s
assert "    jsr ballmove\n" in s
assert "    lda $D00E\n    sta collisionbits" in s

s = s.replace(
    "    jsr ballmove\n",
    "    jsr ballmove\n    jsr ball2move\n",
    1
)

s = s.replace(
    "    lda $D00E\n    sta collisionbits",
    """    lda $D00E
    sta collisionbits
    lda ball2active
    beq ballcollisionready
    lda $D00F
    ora collisionbits
    sta collisionbits
ballcollisionready:
    lda collisionbits""",
    1
)

s += """

; SECOND BALL - BRENNBALL V0.8.0

ball2move:
    lda ball2active
    bne ball2moving

    lda TIMER+1
    bne ball2spawn
    lda TIMER
    cmp #20
    bcs ball2spawn
    rts

ball2spawn:
    lda #1
    sta ball2active

    lda #14
    sta $02C3
    sta $D015

    lda #0
    sta $D00B

ball2moving:
    lda ball2x
    clc
    adc ball2dx
    sta ball2x
    sta $D003

    cmp #51
    beq ball2reversex
    cmp #197
    bne ball2vertical

ball2reversex:
    lda ball2dx
    eor #$FE
    sta ball2dx

ball2vertical:
    lda #0
    sta PTR

    lda PMPAGE
    clc
    adc #3
    sta PTR+1

    ldy ball2y
    ldx #8
    lda #0

ball2erase:
    sta (PTR),y
    iny
    dex
    bne ball2erase

    lda ball2y
    clc
    adc ball2dy
    sta ball2y

    cmp #54
    beq ball2reversey
    cmp #210
    bne ball2draw

ball2reversey:
    lda ball2dy
    eor #$FE
    sta ball2dy

ball2draw:
    ldy ball2y
    ldx #0

ball2loop:
    lda ballsprite,x
    sta (PTR),y
    iny
    inx
    cpx #8
    bne ball2loop
    rts

ball2active: .byte 0
ball2x:      .byte 180
ball2y:      .byte 70
ball2dx:     .byte $FF
ball2dy:     .byte 1
"""

p.write_text(s)

print("Zweiter Brennball hinzugefuegt")
PY

; BRENNBALL V0.8.1
; SOFTWARE BALLS

SWMAX = 14

swupdate:
    lda #0
    sta swmode
    sta swindex

sweraseloop:
    ldx swindex
    cpx swcount
    bcs swmovestart
    jsr swrender
    inc swindex
    jmp sweraseloop

swmovestart:
    lda #0
    sta swindex

swmoveloop:
    ldx swindex
    cpx swcount
    bcs swspawnstart
    jsr swmove
    inc swindex
    jmp swmoveloop

swspawnstart:
    jsr swspawn
    lda #1
    sta swmode
    lda #0
    sta swindex

swdrawloop:
    ldx swindex
    cpx swcount
    bcs swdone
    jsr swrender
    jsr swhit
    inc swindex
    jmp swdrawloop

swdone:
    rts

; --------------------------------
; SPAWN EVERY 20 SECONDS
; --------------------------------

swspawn:
    ldx swcount
    cpx #SWMAX
    bcs swspawnend

    lda TIMER+1
    cmp swnext+1
    bcc swspawnend
    bne swspawnnow

    lda TIMER
    cmp swnext
    bcc swspawnend

swspawnnow:
    lda $D20A
    and #$7F
    clc
    adc #60
    sta swx,x

    lda $D20A
    and #1
    beq swspawnleft

    lda #1
    bne swspawndx

swspawnleft:
    lda #$FF

swspawndx:
    sta swdx,x

    lda $D20A
    and #1
    beq swspawntop

    lda #210
    sta swy,x
    lda #$FF
    bne swspawndy

swspawntop:
    lda #54
    sta swy,x
    lda #1

swspawndy:
    sta swdy,x
    inc swcount

    lda swnext
    clc
    adc #20
    sta swnext
    bcc swspawnend
    inc swnext+1

swspawnend:
    rts

; --------------------------------
; BALL MOVEMENT
; --------------------------------

swmove:
    lda swx,x
    clc
    adc swdx,x
    sta swx,x

    cmp #51
    beq swreversex
    cmp #197
    bne swvertical

swreversex:
    jsr sndbounce
    lda swdx,x
    eor #$FE
    sta swdx,x

swvertical:
    lda swy,x
    clc
    adc swdy,x
    sta swy,x

    cmp #54
    beq swreversey
    cmp #210
    bne swmoveend

swreversey:
    jsr sndbounce
    lda swdy,x
    eor #$FE
    sta swdy,x

swmoveend:
    rts

; --------------------------------
; BITMAP GRAPHICS
; --------------------------------

swrender:
    ldx swindex

    lda swy,x
    sec
    sbc #32
    tay

    lda swx,x
    sec
    sbc #48
    pha

    and #3
    tax

    lda swmaskleft,x
    sta swfullleft
    lda swmaskright,x
    sta swfullright

    lda swmaskinnerleft,x
    sta swinnerleft
    sta swleft

    lda swmaskinnerright,x
    sta swinnerright
    sta swright

    pla
    lsr
    lsr

    clc
    adc SCREEN
    sta PTR

    lda SCREEN+1
    adc #0
    sta PTR+1

    lda PTR
    clc
    adc swrowlo,y
    sta PTR

    lda PTR+1
    adc swrowhi,y
    sta PTR+1

    ldy #0
    jsr swrow

    lda swfullleft
    sta swleft
    lda swfullright
    sta swright

    ldx #4

swrendermiddle:
    jsr swrow
    dex
    bne swrendermiddle

    lda swinnerleft
    sta swleft
    lda swinnerright
    sta swright

    jmp swrow

swrow:
    lda swmode
    beq swrowerase

    lda (PTR),y
    ora swleft
    sta (PTR),y

    iny
    lda (PTR),y
    ora swright
    sta (PTR),y

    jmp swrownext

swrowerase:
    lda swleft
    eor #$FF
    and (PTR),y
    sta (PTR),y

    iny
    lda swright
    eor #$FF
    and (PTR),y
    sta (PTR),y

swrownext:
    tya
    clc
    adc #39
    tay
    rts

; --------------------------------
; COLLISION WITH PLAYERS
; --------------------------------

swhit:
    ldx #0

    lda alive0
    beq swhitplayer1

    jsr swoverlap
    bcc swhitplayer1

    lda #0
    sta alive0
    sta $D000

swhitplayer1:
    lda NPLAY
    cmp #2
    bne swhitend

    lda alive1
    beq swhitend

    ldx #1
    jsr swoverlap
    bcc swhitend

    lda #0
    sta alive1
    sta $D001

swhitend:
    rts

swoverlap:
    ldy swindex

    lda swx,y
    sec
    sbc xpos,x
    clc
    adc #3
    cmp #11
    bcs swmiss

    lda swy,y
    sec
    sbc ypos,x
    clc
    adc #5
    cmp #13
    bcs swmiss

    sec
    rts

swmiss:
    clc
    rts

; --------------------------------
; VARIABLES AND TABLES
; --------------------------------

swcount:      .byte 0
swindex:      .byte 0
swmode:       .byte 0
swnext:       .word 40

swleft:       .byte 0
swright:      .byte 0
swfullleft:   .byte 0
swfullright:  .byte 0
swinnerleft:  .byte 0
swinnerright: .byte 0

swx:  .res SWMAX,0
swy:  .res SWMAX,0
swdx: .res SWMAX,0
swdy: .res SWMAX,0

swmaskleft:
    .byte $FF,$3F,$0F,$03

swmaskright:
    .byte $00,$C0,$F0,$FC

swmaskinnerleft:
    .byte $3C,$0F,$03,$00

swmaskinnerright:
    .byte $00,$00,$C0,$F0

swrowlo:
    .repeat 192, ROW
        .byte <(ROW*40)
    .endrepeat

swrowhi:
    .repeat 192, ROW
        .byte >(ROW*40)
    .endrepeat

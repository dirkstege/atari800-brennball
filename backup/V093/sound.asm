; BRENNBALL V0.9.0
; POKEY SOUND EFFECTS

.export sndgameover

SND_F0 = $D200
SND_C0 = $D201
SND_F1 = $D202
SND_C1 = $D203
SND_CTL = $D208

; BALL BOUNCE REQUEST

sndbounce:
    lda #1
    sta sndrequest
    rts

; SOUND UPDATE

sndupdate:
    lda sndinit
    bne sndrunning

    inc sndinit

    lda #0
    sta SND_CTL
    sta SND_C0
    sta SND_C1

    lda #1
    sta sndevent

    lda #12
    sta sndduration

    lda #65
    sta SND_F1

    lda #$AA
    sta SND_C1

sndrunning:
    jsr sndeffecttick
    jsr snddetect
    jmp sndpingtick

; EVENT CHANNEL

sndeffecttick:
    lda sndduration
    beq sndeffectend

    dec sndduration
    bne sndhalf

    lda #0
    sta SND_C1
    sta sndevent
    rts

sndhalf:
    lda sndduration
    cmp #6
    bne sndeffectend

    lda sndevent
    cmp #3
    beq sndfade

    cmp #2
    beq sndsecond

    lda #30
    sta SND_F1
    rts

sndsecond:
    lda #22
    sta SND_F1
    rts

sndfade:
    lda #110
    sta SND_F1

    lda #$86
    sta SND_C1

sndeffectend:
    rts

; DETECT NEW BALLS AND HITS

snddetect:
    lda ball2active
    cmp sndlastball2
    beq sndchecksw

    sta sndlastball2
    jsr sndspawn

sndchecksw:
    lda swcount
    cmp sndlastsw
    beq sndcheckp0

    sta sndlastsw
    jsr sndspawn

sndcheckp0:
    lda alive0
    cmp sndlastalive0
    beq sndcheckp1

    sta sndlastalive0
    jsr sndhit

sndcheckp1:
    lda NPLAY
    cmp #2
    bne snddetectend

    lda alive1
    cmp sndlastalive1
    beq snddetectend

    sta sndlastalive1
    jsr sndhit

snddetectend:
    rts

; NEW BALL SOUND

sndspawn:
    lda sndevent
    cmp #3
    beq sndspawnend

    lda #2
    sta sndevent

    lda #12
    sta sndduration

    lda #45
    sta SND_F1

    lda #$AC
    sta SND_C1

sndspawnend:
    rts

; PLAYER HIT SOUND

sndhit:
    lda #3
    sta sndevent

    lda #14
    sta sndduration

    lda #70
    sta SND_F1

    lda #$8F
    sta SND_C1

    rts

; BALL BOUNCE CHANNEL

sndpingtick:
    lda sndping
    beq sndcooldown

    dec sndping
    bne sndcooldown

    lda #0
    sta SND_C0

sndcooldown:
    lda sndcool
    beq sndcheckping
    dec sndcool

sndcheckping:
    lda sndrequest
    beq sndpingend

    lda #0
    sta sndrequest

    lda sndcool
    bne sndpingend

    lda sndevent
    cmp #3
    beq sndpingend

    lda #2
    sta sndping

    lda #5
    sta sndcool

    lda #22
    sta SND_F0

    lda #$A6
    sta SND_C0

sndpingend:
    rts

; GAME OVER SOUND

sndgameover:
    pla

    lda #0
    sta SND_C0
    sta SND_C1

    lda #70
    sta SND_F1

    lda #$8C
    sta SND_C1

    ldx #8
    jsr sndwait

    lda #0
    sta SND_C1

    lda #60
    sta SND_F0

    lda #$AA
    sta SND_C0

    ldx #8
    jsr sndwait

    lda #90
    sta SND_F0

    ldx #9
    jsr sndwait

    lda #130
    sta SND_F0

    ldx #14
    jsr sndwait

    lda #0
    sta SND_C0
    sta SND_C1

    rts

sndwait:
    lda RTCLOK

sndwaittick:
    cmp RTCLOK
    beq sndwaittick

    dex
    bne sndwait

    rts

; VARIABLES

sndinit:       .byte 0
sndevent:      .byte 0
sndduration:   .byte 0
sndrequest:    .byte 0
sndping:       .byte 0
sndcool:       .byte 0
sndlastball2:  .byte 0
sndlastsw:     .byte 0
sndlastalive0: .byte 1
sndlastalive1: .byte 1

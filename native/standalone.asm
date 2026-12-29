; BRENNBALL standalone starter - 6502, ca65 compatible
.setcpu "6502"
.segment "CODE"

RTC = $14
SRC = $CB
DST = $CD
CH = $02FC
DMA = $022F
DL = $0230
VDSL = $0200
CIO = $E456
IO = $0370
ENGINE = $8000
BACKUP = $4000
TEMPLATE = $5000
BITMAP = $6150
GAMEDL = $6036
MENUFONT = $9800
MENUSCREEN = $9A00
MENUDL = $9B00
RESULT = $9C00
TIMER = $8FF0
SCORE0 = $8FF2
SCORE1 = $8FF4
SCREEN = $8FF6
NPLAY = $8FFD
OVER = $8FFE
PMPAGE = $8FFF
.include "generated.inc"

start:
    cld
    ldx #$FF
    txs
    cli
    jsr display_off
    lda #0
    sta hi_record
    sta hi_record+1
    jsr read_record
menu_again:
    jsr show_menu
    lda #$FF
    sta CH
menu_wait:
    lda CH
    cmp #$1F
    beq choose_one
    cmp #$1E
    beq choose_two
    jmp menu_wait
choose_one:
    lda #1
    bne choose_mode
choose_two:
    lda #2
choose_mode:
    sta mode
    lda #$FF
    sta CH
    jsr init_game
play:
    jsr engine_step
    lda OVER
    beq play
    jsr display_off
    jsr check_record
    jsr show_result
    jsr engine_end_sound
    lda new_record
    beq wait_release
    jsr record_sound
wait_release:
    lda $0284
    and $0285
    beq wait_release
    lda #$FF
    sta CH
replay_wait:
    lda CH
    cmp #$FF
    bne replay
    lda $0284
    and $0285
    bne replay_wait
replay:
    lda #$FF
    sta CH
    jmp menu_again

; Match Atari BASIC USR's argument-count byte consumed by PLA.
engine_step:
    lda #0
    pha
    jmp ENGINE
engine_end_sound:
    lda #0
    pha
    jmp END_SOUND

display_off:
    lda #64
    sta $D40E
    lda #0
    sta DMA
    sta $D400
    sta $D01D
    sta $026F
    sta $D01B
    sta $D000
    sta $D001
    sta $D002
    sta $D003
    sta $D004
    sta $D005
    sta $D006
    sta $D007
    sta $D201
    sta $D203
    rts

wait_tick:
    lda RTC
tick_loop:
    cmp RTC
    beq tick_loop
    rts

; Copy X whole pages SRC -> DST.
copy_pages:
    ldy #0
copy_byte:
    lda (SRC),y
    sta (DST),y
    iny
    bne copy_byte
    inc SRC+1
    inc DST+1
    dex
    bne copy_byte
    rts

; Fill X whole pages at DST with zero.
clear_pages:
    lda #0
    ldy #0
clear_byte:
    sta (DST),y
    iny
    bne clear_byte
    inc DST+1
    dex
    bne clear_byte
    rts

show_menu:
    jsr display_off
    ldx #0
font_copy:
    lda $E000,x
    sta MENUFONT,x
    lda $E100,x
    sta MENUFONT+256,x
    inx
    bne font_copy
    ldx #0
font_patch:
    lda menu_patches,x
    sta scratch
    and #$20
    beq font_first_page
    lda #$99
    bne font_set_page
font_first_page:
    lda #$98
font_set_page:
    sta DST+1
    lda scratch
    asl
    asl
    asl
    sta DST
    inx
    ldy #0
font_patch_byte:
    lda menu_patches,x
    sta (DST),y
    inx
    iny
    cpy #8
    bne font_patch_byte
    cpx #216
    bne font_patch
    ldx #0
menu_copy:
    lda menu_screen,x
    sta MENUSCREEN,x
    inx
    cpx #160
    bne menu_copy
    ldx #0
menu_dl_copy:
    lda menu_dl,x
    sta MENUDL,x
    inx
    cpx #30
    bne menu_dl_copy
    lda #$98
    sta $02F4
    lda #2
    sta $02F3
    lda #202
    sta $02C4
    lda #54
    sta $02C5
    lda #14
    sta $02C6
    lda #8
    sta $02C7
    lda #0
    sta $02C8
    sta DL
    lda #$9B
    sta DL+1
    lda #34
    sta DMA
    jsr wait_tick
    rts

init_game:
    jsr display_off
    lda #0
    sta SRC
    sta DST
    lda #$40
    sta SRC+1
    lda #$80
    sta DST+1
    ldx #16
    jsr copy_pages
    lda #0
    sta DST
    lda #$60
    sta DST+1
    ldx #32
    jsr clear_pages
    lda #0
    sta DST
    lda #$90
    sta DST+1
    ldx #8
    jsr clear_pages
    ldx #0
copy_game_dl:
    lda game_dl,x
    sta GAMEDL,x
    inx
    cpx #GAME_DL_LEN
    bne copy_game_dl
    ; Draw horizontal edges and the two vertical lines.
    lda #<(BITMAP+20*40)
    sta DST
    lda #>(BITMAP+20*40)
    sta DST+1
    jsr hline
    lda #<(BITMAP+187*40)
    sta DST
    lda #>(BITMAP+187*40)
    sta DST+1
    jsr hline
    lda #<(BITMAP+21*40)
    sta DST
    lda #>(BITMAP+21*40)
    sta DST+1
    ldx #166
vertical_edges:
    ldy #0
    lda #8
    sta (DST),y
    ldy #39
    lda #16
    sta (DST),y
    lda DST
    clc
    adc #40
    sta DST
    bcc vline_next
    inc DST+1
vline_next:
    dex
    bne vertical_edges
    ; Player graphics and positions identical to BASIC version.
    ldx #0
player_draw:
    lda player_sprite,x
    sta $948C,x
    ldy mode
    cpy #2
    bne skip_red
    sta $958C,x
skip_red:
    inx
    cpx #8
    bne player_draw
    lda #88
    sta $D000
    lda mode
    cmp #2
    bne no_red
    lda #160
    bne red_position
no_red:
    lda #0
red_position:
    sta $D001
    lda #124
    sta $D002
    lda #0
    sta $D008
    sta $D009
    sta $D00A
    sta $D00B
    sta $D00C
    sta $D01E
    sta OVER
    lda mode
    sta NPLAY
    lda #$94
    sta PMPAGE
    lda #<BITMAP
    sta SCREEN
    lda #>BITMAP
    sta SCREEN+1
    lda #<GAMEDL
    sta $8FF8
    sta DL
    lda #>GAMEDL
    sta $8FF9
    sta DL+1
    lda #$E0
    sta $02F4
    lda #$90
    sta $D407
    lda #202
    sta $02C0
    sta $02C4
    lda #54
    sta $02C1
    sta $02C6
    lda #14
    sta $02C2
    sta $02C3
    sta $02C5
    lda #0
    sta $02C7
    sta $02C8
    lda #1
    sta $026F
    lda #3
    sta $D01D
    lda #<HUD_DLI
    sta VDSL
    lda #>HUD_DLI
    sta VDSL+1
    lda #62
    sta DMA
    jsr wait_tick
    lda #192
    sta $D40E
    rts

hline:
    ldy #0
    lda #$0F
    sta (DST),y
    iny
    lda #$FF
hline_middle:
    sta (DST),y
    iny
    cpy #39
    bne hline_middle
    lda #$F0
    sta (DST),y
    rts

; H1: compatible two-byte little-endian record. Missing or read-only
; device is not fatal: retain a session record even without storage.
file_open:
    sta IO+10
    lda #0
    sta IO+11
    lda #<record_filename
    sta IO+4
    lda #>record_filename
    sta IO+5
    lda #3
    sta IO+2
    ldx #$30
    jsr CIO
    tya
    rts
file_close:
    lda #12
    sta IO+2
    ldx #$30
    jsr CIO
    tya
    rts
file_transfer:
    sta IO+2
    lda #<file_buffer
    sta IO+4
    lda #>file_buffer
    sta IO+5
    lda #2
    sta IO+8
    lda #0
    sta IO+9
    ldx #$30
    jsr CIO
    tya
    rts
read_record:
    jsr file_close
    lda #4
    jsr file_open
    bpl record_read_transfer
    ; No H: handler on original hardware: try the DOS disk device.
    cmp #130
    bne record_read_end
    lda #68
    sta record_filename
    lda #4
    jsr file_open
    bmi record_read_end
record_read_transfer:
    lda #7
    jsr file_transfer
    bmi record_read_close
    lda file_buffer
    sta hi_record
    lda file_buffer+1
    sta hi_record+1
record_read_close:
    jsr file_close
record_read_end:
    rts

check_record:
    lda #0
    sta new_record
    sta save_failed
    lda SCORE0
    sta best
    lda SCORE0+1
    sta best+1
    lda mode
    cmp #2
    bne compare_record
    lda SCORE1+1
    cmp best+1
    bcc compare_record
    bne take_red_score
    lda SCORE1
    cmp best
    bcc compare_record
    beq compare_record
take_red_score:
    lda SCORE1
    sta best
    lda SCORE1+1
    sta best+1
compare_record:
    lda best+1
    cmp hi_record+1
    bcc record_unchanged
    bne new_best
    lda best
    cmp hi_record
    bcc record_unchanged
    beq record_unchanged
new_best:
    lda best
    sta hi_record
    sta file_buffer
    lda best+1
    sta hi_record+1
    sta file_buffer+1
    lda #1
    sta new_record
    lda #8
    jsr file_open
    bmi record_write_fail
    lda #11
    jsr file_transfer
    bmi record_write_close_fail
    jsr file_close
    bmi record_write_fail
    rts
record_write_close_fail:
    jsr file_close
record_write_fail:
    lda #1
    sta save_failed
record_unchanged:
    rts

show_result:
    lda #0
    sta SRC
    sta DST
    lda #$50
    sta SRC+1
    lda #$9C
    sta DST+1
    ldx #4
    jsr copy_pages
    ; Format elapsed minutes and seconds.
    lda TIMER
    sta value
    lda TIMER+1
    sta value+1
    lda #0
    sta minute_count
minute_loop:
    lda value+1
    bne subtract_minute
    lda value
    cmp #60
    bcc time_digits
subtract_minute:
    lda value
    sec
    sbc #60
    sta value
    lda value+1
    sbc #0
    sta value+1
    lda minute_count
    cmp #99
    beq minute_loop
    inc minute_count
    jmp minute_loop
time_digits:
    lda #<(RESULT+5*40+20)
    sta DST
    lda #>(RESULT+5*40+20)
    sta DST+1
    lda minute_count
    jsr print_two
    lda #26
    jsr out_char
    lda value
    jsr print_two
    lda #<(RESULT+8*40+20)
    sta DST
    lda #>(RESULT+8*40+20)
    sta DST+1
    lda SCORE0
    sta value
    lda SCORE0+1
    sta value+1
    jsr print_five
    lda mode
    cmp #2
    beq result_duo
    ldx #0
    lda #0
hide_player2:
    sta RESULT+10*40+10,x
    inx
    cpx #15
    bne hide_player2
    jmp print_record
result_duo:
    lda #<(RESULT+10*40+20)
    sta DST
    lda #>(RESULT+10*40+20)
    sta DST+1
    lda SCORE1
    sta value
    lda SCORE1+1
    sta value+1
    jsr print_five
    lda SCORE0+1
    cmp SCORE1+1
    bcc winner_two
    bne winner_one
    lda SCORE0
    cmp SCORE1
    bcc winner_two
    bne winner_one
    ldx #0
winner_draw_loop:
    lda text_draw,x
    sta RESULT+13*40+17,x
    inx
    cpx #5
    bne winner_draw_loop
    jmp print_record
winner_one:
    ldx #0
winner_one_loop:
    lda text_one,x
    sta RESULT+13*40+13,x
    inx
    cpx #14
    bne winner_one_loop
    jmp print_record
winner_two:
    ldx #0
winner_two_loop:
    lda text_two,x
    sta RESULT+13*40+13,x
    inx
    cpx #14
    bne winner_two_loop
print_record:
    lda #<(RESULT+16*40+12)
    sta DST
    lda #>(RESULT+16*40+12)
    sta DST+1
    lda new_record
    beq old_record_text
    lda #<(RESULT+16*40+10)
    sta DST
    lda #>(RESULT+16*40+10)
    sta DST+1
    ldx #0
new_text_loop:
    lda text_new,x
    jsr out_char
    inx
    cpx #15
    bne new_text_loop
    jmp record_digits
old_record_text:
    ldx #0
old_text_loop:
    lda text_old,x
    jsr out_char
    inx
    cpx #11
    bne old_text_loop
record_digits:
    lda hi_record
    sta value
    lda hi_record+1
    sta value+1
    jsr print_five
    lda save_failed
    beq result_display
    ldx #0
failed_text_loop:
    lda text_fail,x
    sta RESULT+18*40+10,x
    inx
    cpx #16
    bne failed_text_loop
result_display:
    ldx #0
result_dl_loop:
    lda result_dl,x
    sta MENUDL,x
    inx
    cpx #RESULT_DL_LEN
    bne result_dl_loop
    lda #$E0
    sta $02F4
    lda #14
    sta $02C5
    lda #0
    sta $02C6
    sta $02C8
    sta DL
    lda #$9B
    sta DL+1
    lda #34
    sta DMA
    jsr wait_tick
    rts

; A is screen code. Preserve X, advance output pointer.
out_char:
    ldy #0
    sta (DST),y
    inc DST
    bne out_done
    inc DST+1
out_done:
    rts

; A = 0..99, converted to two screen-code digits.
print_two:
    ldx #0
two_loop:
    cmp #10
    bcc two_output
    sec
    sbc #10
    inx
    bne two_loop
two_output:
    pha
    txa
    clc
    adc #16
    jsr out_char
    pla
    clc
    adc #16
    jmp out_char

; 16-bit value -> exactly five decimal digits.
print_five:
    ldx #0
five_digit:
    lda #0
    sta digit
five_trial:
    lda value+1
    cmp divisors_hi,x
    bcc five_emit
    bne five_sub
    lda value
    cmp divisors_lo,x
    bcc five_emit
five_sub:
    lda value
    sec
    sbc divisors_lo,x
    sta value
    lda value+1
    sbc divisors_hi,x
    sta value+1
    inc digit
    jmp five_trial
five_emit:
    lda digit
    clc
    adc #16
    jsr out_char
    inx
    cpx #5
    bne five_digit
    rts

record_sound:
    lda #$AA
    sta $D201
    lda #48
    sta $D200
    ldx #7
    jsr wait_frames
    lda #32
    sta $D200
    ldx #7
    jsr wait_frames
    lda #24
    sta $D200
    ldx #12
    jsr wait_frames
    lda #0
    sta $D201
    rts
wait_frames:
    jsr wait_tick
    dex
    bne wait_frames
    rts

player_sprite: .byte 24,60,24,126,255,90,36,102
divisors_lo: .byte 16,232,100,10,1
divisors_hi: .byte 39,3,0,0,0
record_filename: .byte 72,49,58,66,82,69,78,78,66,65,76,46,72,73,155
mode: .byte 1
scratch: .byte 0
hi_record: .word 0
best: .word 0
file_buffer: .word 0
new_record: .byte 0
save_failed: .byte 0
value: .word 0
digit: .byte 0
minute_count: .byte 0
.include "graphics.inc"

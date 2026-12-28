; The host. It runs at 0x0000, in place of the ROM, and starts the code of the
; player's tape as the tape's own BASIC loader does. The original program uses
; no ROM routine. main.c copies host_image to PAGE_HOST.

        SECTION code_user

        PUBLIC _host_unpack
        PUBLIC _host_play
        PUBLIC _h_pics
        PUBLIC _h_pic_count
        PUBLIC _h_ink
        PUBLIC _h_paper
        PUBLIC _h_part
        PUBLIC _host_image
        PUBLIC _host_image_end

        DEFC PAGE_GAME   = 32           ; as in host.h
        DEFC PAGE_HOST   = 37
        DEFC PAGE_SCREEN = 38
        DEFC PAGE_SHADOW = 43
        DEFC PAGE_TILES  = 48
        DEFC PAGE_L2     = 18

        DEFC PIC_SIZE    = 12           ; host_pic_t
        DEFC PIC_MAX     = 90
        DEFC LIST_MAX    = 32
        DEFC ENTRY       = 8

        DEFC SCREEN_ENTRY = 30000       ; the two USR addresses of the blocks
        DEFC CODE_ENTRY   = 24576
        DEFC GAME_ENTRY   = 60000       ; and the start of the game

        ; Memory of the host page after the image. main.c clears it.
        DEFC _h_ink       = 0x1000
        DEFC _h_paper     = 0x1040
        DEFC _h_pic_count = 0x1080
        DEFC list_a       = 0x1100
        DEFC list_b       = 0x1200
        DEFC _h_pics      = 0x1300      ; PIC_MAX * PIC_SIZE
        DEFC isr_stack    = 0x1D00
        DEFC _h_part      = 0x1E00      ; rows of 64: none, half, a third, two thirds
        DEFC host_stack   = 0x2000

        DEFC SPEED_3MHZ  = 0
        DEFC SPEED_28MHZ = 3

; void host_unpack(void): the original program, unpacked, in its pages.
_host_unpack:
        di
        push ix
        push iy
        ld (main_sp),sp
        nextreg 0x50,PAGE_HOST
        jp host_start
unpacked:
        ld sp,(main_sp)
        pop iy
        pop ix
        ret
main_sp:
        DEFW 0

; void host_play(void): does not return.
_host_play:
        di
        jp play_start

_host_image:
        PHASE 0x0000
host_start:
        ld sp,host_stack
        nextreg 0x52,10                 ; the ULA screen
        nextreg 0x53,PAGE_SCREEN
        nextreg 0x54,PAGE_SCREEN + 1
        xor a
        out (0xFE),a
        call SCREEN_ENTRY               ; unpacks and draws the loading screen
        di
        nextreg 0x68,0                  ; the ULA screen on

        nextreg 0x53,PAGE_GAME
        nextreg 0x54,PAGE_GAME + 1
        nextreg 0x55,PAGE_GAME + 2
        nextreg 0x56,PAGE_GAME + 3
        nextreg 0x57,PAGE_GAME + 4
        call CODE_ENTRY                 ; unpacks the program
        di
        nextreg 0x52,10                 ; main memory again
        nextreg 0x53,11
        nextreg 0x54,4
        nextreg 0x55,5
        nextreg 0x56,0
        nextreg 0x57,1
        jp unpacked

play_start:
        ld sp,host_stack
        nextreg 0x53,PAGE_GAME
        nextreg 0x54,PAGE_GAME + 1
        nextreg 0x55,PAGE_GAME + 2
        nextreg 0x56,PAGE_GAME + 3
        nextreg 0x57,PAGE_GAME + 4
        nextreg 0x07,SPEED_3MHZ
        ld hl,sound_shot + 15           ; the end of a sound: silence
        ld (sound_step),hl

key_wait:                               ; as PAUSE 0 in the BASIC loader
        xor a
        in a,(0xFE)
        cpl
        and 0x1F
        jr z,key_wait

        ld hl,patches                   ; an address, then the new word
        ld a,PATCHES
patch_next:
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ldi
        ldi
        dec a
        jr nz,patch_next
        jp GAME_ENTRY

; The operands of calls and jumps in the original program that go to the host.
; The game starts with a move of itself, 0x500 down, so the addresses here are
; those of the running game plus 0x500.
        DEFC MOVE = 0x500
patches:
        DEFW 0xC042 + MOVE, pass_start  ; the main loop: call 0xD7B9
        DEFW 0xC057 + MOVE, pass_events ; call 0xC079
        DEFW 0xC066 + MOVE, pass_sound  ; call 0xDDE0
        DEFW 0xC075 + MOVE, pass_end    ; call 0xCC26
        DEFW 0xC77B + MOVE, beep_note   ; call 0xDDA8
        DEFW 0xD975 + MOVE, beep_note   ; jp 0xDDA8
        DEFW 0xCD7E + MOVE, beep_tune   ; jp 0xDD96
        DEFW 0xCD97 + MOVE, beep_tune   ; jp 0xDD96
        DEFW 0xCDB0 + MOVE, beep_tune   ; jp 0xDD96
        DEFW 0x8688 + MOVE, frame_isr   ; the interrupt: jp 0xC0A7
        DEFW 0xC05D + MOVE, copy_none   ; the main loop: call 0xD30F
        DEFW 0xCFD2 + MOVE, copy_road   ; the road rolls in: call 0xD30F
        DEFW 0xC0B1 + MOVE, copy_text   ; the other calls of 0xD30F
        DEFW 0xDEEB + MOVE, copy_text
        DEFW 0xDF88 + MOVE, copy_text
        DEFW 0xE013 + MOVE, copy_text
        DEFW 0xE02E + MOVE, copy_text
        DEFW 0xBC59 + MOVE, 0xC3 + (plot & 0xFF) * 256  ; the four plotters: jp plot
        DEFW 0xBC5B + MOVE, plot / 256 + 0x0400
        DEFW 0xBCCD + MOVE, 0xC3 + (plot & 0xFF) * 256
        DEFW 0xBCCF + MOVE, plot / 256 + 0x0400
        DEFW 0xBD60 + MOVE, 0xC3 + (plot & 0xFF) * 256
        DEFW 0xBD62 + MOVE, plot / 256 + 0xD200
        DEFW 0xBE26 + MOVE, 0xC3 + (plot & 0xFF) * 256
        DEFW 0xBE28 + MOVE, plot / 256 + 0xD200
        DEFC PATCHES = (ASMPC - patches) / 4

; --- the speed of the game -------------------------------------------------
;
; The original has no frame timer. Its main loop takes about 2.5 frames of
; 50 Hz. The host draws at 28 MHz and gives each pass the original's time: 2 and
; 3 frames in turn at 50 Hz, 3 at 60 Hz. That is 20 passes in a second.
; The events, which have delay loops, run at 3.5 MHz.

pass_start:
        ld a,SPEED_28MHZ
        call speed_set
        jp 0xD7B9

pass_events:
        ld a,SPEED_3MHZ
        call speed_set
        call 0xC079
        jr speed_fast

speed_fast:
        ld a,SPEED_28MHZ
speed_set:
        ld (speed_now),a
        nextreg 0x07,a
        ret

; --- the sound -------------------------------------------------------------
;
; The original's beeper loops stop the game while they sound. The AY plays the
; same three sounds from the interrupt. A step is one frame: the tone period (a
; word), the noise period, the mixer and the volume. The periods are those of
; the original's loops at 3.5 MHz.

pass_sound:                             ; in place of 0xDDE0
        ld hl,0x5B1A
        dec (hl)
        ld hl,sound_crash
        jr sound_start
beep_note:                              ; in place of 0xDDA8
        ld hl,sound_shot
        jr sound_start
beep_tune:                              ; in place of 0xDD96
        ld hl,sound_sweep
sound_start:
        ld (sound_step),hl
        ret

sound_shot:
        DEFW 1
        DEFB 6, 0x37, 15
        DEFW 1
        DEFB 24, 0x37, 13
        DEFW 1
        DEFB 31, 0x37, 8
        DEFB 0, 0xFF
sound_crash:
        DEFW 1
        DEFB 29, 0x37, 15
        DEFW 1
        DEFB 31, 0x37, 14
        DEFW 1
        DEFB 31, 0x37, 12
        DEFB 0, 0xFF
sound_sweep:
        DEFW 190
        DEFB 0, 0x3E, 14
        DEFW 153
        DEFB 0, 0x3E, 14
        DEFW 117
        DEFB 0, 0x3E, 14
        DEFW 80
        DEFB 0, 0x3E, 14
        DEFW 43
        DEFB 0, 0x3E, 14
        DEFB 0, 0xFF

; Each frame. The high byte of a tone period is 0xFF at the end of a sound.
sound_frame:
        ld hl,(sound_step)
        inc hl
        ld a,(hl)
        dec hl
        inc a
        jr z,sound_silent
        ld d,0
        call ay_write                   ; 0, 1: the tone of channel A
        call ay_write
        ld d,6
        call ay_write                   ; 6: the noise
        call ay_write                   ; 7: the mixer
        call ay_write                   ; 8: the volume of channel A
        ld (sound_step),hl
        ret
sound_silent:
        ld d,8
        ld hl,sound_zero
; register d = (hl), then the next of both
ay_write:
        ld bc,0xFFFD
        out (c),d
        ld b,0xBF
        ld a,(hl)
        out (c),a
        inc hl
        inc d
        ret
sound_zero:     DEFB 0
sound_step:     DEFW 0                  ; set by play_start

pass_end:
        call road_draw
        call list_ready
        call road_show
        ld bc,0x243B
        ld a,0x05
        di
        out (c),a
        inc b
        in a,(c)
        ei
        and 0x04                        ; 60 Hz
        ld a,3
        jr nz,pass_wait
        ld hl,pass_odd
        ld a,(hl)
        xor 1
        ld (hl),a
        add a,2
pass_wait:
        ld c,a
pass_wait_frame:
        ld a,(frames)
        ld hl,pass_frame
        sub (hl)                        ; frames since the last pass
        cp c
        jr c,pass_wait_frame
        ld a,(frames)
        ld (hl),a
        ld a,c
        call list_swap
        jp 0xCC26

; --- what replaces the copy of the back buffer to the ULA screen -----------

copy_none:
        ret

copy_road:
        ld a,SPEED_28MHZ
        call speed_set
        call road_draw
        call list_ready
        ld a,1
        call list_swap
        call road_show
        ld a,SPEED_3MHZ
        call speed_set
        jp 0xD30F

copy_text:
        xor a
        ld (playing),a
        nextreg 0x69,0                  ; Layer 2 off
        nextreg 0x15,0                  ; sprites off
        ld (list_count),a
        jp 0xD30F

road_show:
        ld a,1
        ld (playing),a
        nextreg 0x69,0x80
        nextreg 0x15,1
        ret

; --- the road --------------------------------------------------------------
;
; The original keeps the road in a ring of 24 rows of characters: pixels at
; 0xE800, 256 bytes a row, and colours at 0xE500. Layer 2 holds the same ring.
; Only cells that differ from the copy in PAGE_SHADOW are drawn. In MMU1, the
; copy of address a is at (a & 0x1FFF) | 0x2000.

road_draw:
        nextreg 0x51,PAGE_SHADOW
        ld c,0                          ; the row
road_row:
        ld a,(0x5B00)                   ; the two rows that leave at the bottom:
        cp c                            ; the game has cleared them, and they
        jr z,road_row_done              ; still show
        inc a
        cp 24
        jr nz,road_row_second
        xor a
road_row_second:
        cp c
        jr z,road_row_done
        ld a,c
        add a,0xE8
        ld d,a
        ld e,1                          ; the column
road_cell:
        push de
        call cell_attr                  ; hl = the cell's colours
        ld a,(hl)
        res 7,h
        res 6,h
        cp (hl)
        jr nz,cell_new
        ld h,d
        res 7,h
        res 6,h
        ld b,8
cell_test:
        ld l,e
        ld a,(de)
        cp (hl)
        jr nz,cell_new
        ld a,e
        add a,32
        ld e,a
        djnz cell_test
cell_done:
        pop de
        inc e
        ld a,e
        cp 29
        jr nz,road_cell
road_row_done:
        inc c
        ld a,c
        cp 24
        jr nz,road_row
        ret

; hl = 0xE500 + row c * 32 + column e
cell_attr:
        ld a,c
        rrca
        rrca
        rrca
        ld l,a
        and 0x1F
        add a,0xE5
        ld h,a
        ld a,l
        and 0xE0
        or e
        ld l,a
        ret

cell_new:
        pop de
        push de
        push bc
        call cell_attr
        ld a,(hl)
        ld (cell_colours),a
        res 7,h
        res 6,h
        ld (hl),a
        ld hl,cell_bits
        ld b,8
cell_copy:
        ld a,(de)
        ld (hl),a
        inc hl
        push de
        res 7,d
        res 6,d
        ld (de),a
        pop de
        ld a,e
        add a,32
        ld e,a
        djnz cell_copy

        ld a,c                          ; the Layer 2 page and address
        rrca
        rrca
        and 0x07
        add a,PAGE_L2
        nextreg 0x51,a
        ld a,c
        and 3
        add a,a
        add a,a
        add a,a
        or 0x20
        ld h,a
        ld a,e
        inc a
        add a,a
        add a,a
        add a,a
        ld l,a
        exx
        ld a,(cell_colours)
        ld b,a
        and 7
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld hl,_h_ink
        add hl,de
        ld a,b
        and 0x38
        ld e,a
        push hl
        ld hl,_h_paper
        add hl,de
        ex de,hl
        pop hl                          ; hl' = the ink of each line, de' = the paper
        ld bc,cell_bits
        exx
        ld b,8
cell_line:
        exx
        ld a,(hl)
        inc hl
        ex af,af'
        ld a,(de)
        inc de
        exx
        ld e,a
        ex af,af'
        ld d,a
        exx
        ld a,(bc)
        inc bc
        exx
        ld c,8
        push hl
cell_pixel:
        add a,a
        jr c,cell_ink
        ld (hl),e
        inc l
        dec c
        jr nz,cell_pixel
        jr cell_line_done
cell_ink:
        ld (hl),d
        inc l
        dec c
        jr nz,cell_pixel
cell_line_done:
        pop hl
        inc h
        djnz cell_line
        nextreg 0x51,PAGE_SHADOW
        pop bc
        jp cell_done

; --- the objects -----------------------------------------------------------
;
; An entry of a list: x, y, the address of the record + 10, the number of the
; picture (its address in _h_pics is not needed often), then x and y one pass
; ago. There are two lists: the one that shows, and the one that the game fills.

; In place of the four plotters. DE = the picture, B = its width, C = its height.
; On the stack: the address in the back buffer, y and x there, the record + 10.
; The original goes on at 0xBF0C with HL at the colour after the picture: that
; part tests the ground.
plot:
        pop hl
        pop hl
        ex (sp),hl                      ; hl = the record + 10
        ld (plot_record),hl
        ex (sp),hl
        push hl
        push bc
        ld a,(_h_pic_count)
        ld b,a
        ld c,0
        ld hl,_h_pics
plot_find:
        ld a,(hl)
        cp e
        jr nz,plot_next
        inc hl
        ld a,(hl)
        dec hl
        cp d
        jr z,plot_found
plot_next:
        ld a,PIC_SIZE
        add hl,a
        inc c
        djnz plot_find
        ld hl,plot_white
        jp 0xBF0C
plot_found:
        inc hl
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        push de                         ; the colour
        ld a,(new_count)
        cp LIST_MAX
        jr nc,plot_full
        ld e,a
        inc a
        ld (new_count),a
        ld a,e
        add a,a
        add a,a
        add a,a
        ld hl,(new_list)
        add hl,a
        ex de,hl
        ld hl,(plot_record)
        dec hl
        dec hl
        ld a,(hl)
        ld (de),a                       ; x
        inc hl
        inc de
        ld a,(hl)
        ld (de),a                       ; y
        inc hl
        inc de
        ld a,l
        ld (de),a
        inc de
        ld a,h
        ld (de),a
        inc de
        ld a,c
        ld (de),a
plot_full:
        pop hl
        jp 0xBF0C
plot_white:
        DEFB 7

; hl = the picture with number a. Changes de.
pic_at:
        ld e,a
        ld d,PIC_SIZE
        mul d,e
        ld hl,_h_pics
        add hl,de
        ret

; Finds each new entry in the list that shows, for its last place, and puts its
; tiles in pattern RAM.
list_ready:
        ld hl,pass_stamp
        inc (hl)
        ld a,(new_count)
        or a
        ret z
        ld b,a
        ld hl,(new_list)
ready_entry:
        push bc
        push hl
        call entry_last
        pop hl
        push hl
        ld a,4
        add hl,a
        ld a,(hl)
        call pic_at
        call pic_load
        pop hl
        ld a,ENTRY
        add hl,a
        pop bc
        djnz ready_entry
        ret

; hl = a new entry. An entry of the last pass with the same record gives the
; last place, once. A jump of more than 40 pixels is not a movement.
entry_last:
        push hl
        ld e,(hl)
        inc hl
        ld d,(hl)                       ; e = x, d = y
        inc hl
        ld c,(hl)
        inc hl
        ld b,(hl)                       ; bc = the record
        inc hl
        inc hl
        ld (hl),e
        inc hl
        ld (hl),d
        ld a,(list_count)
        or a
        jr z,last_none
        ld hl,(shown_list)
        inc hl
        inc hl
last_find:
        ex af,af'
        ld a,(hl)
        cp c
        jr nz,last_next
        inc hl
        ld a,(hl)
        dec hl
        cp b
        jr z,last_found
last_next:
        ld a,ENTRY
        add hl,a
        ex af,af'
        dec a
        jr nz,last_find
last_none:
        pop hl
        ret
last_found:
        inc hl
        ld (hl),0                       ; found once
        dec hl
        dec hl
        ld b,(hl)                       ; y
        dec hl
        ld c,(hl)                       ; x
        ld a,e
        sub c
        call near
        jr nc,last_none
        ld a,d
        sub b
        call near
        jr nc,last_none
        pop hl
        ld a,5
        add hl,a
        ld (hl),c
        inc hl
        ld (hl),b
        ret
; carry when a, signed, is -40 to 39
near:
        add a,40
        cp 80
        ret

; hl = a picture. Its tiles go to pattern RAM when they are not there.
pic_load:
        ld a,10
        add hl,a
        ld a,(pass_stamp)
        ld (hl),a
        dec hl
        ld a,(hl)
        inc a
        ret nz
        push hl                         ; at `slot`
        dec hl
        ld c,(hl)                       ; the tiles
        dec hl
        ld b,(hl)                       ; the first tile
        ld a,8
        ld (slot_tries),a
slot_again:
        ld a,(slot_next)
        ld e,a
        add a,c
        cp 129
        jr c,slot_fits
        ld e,0
slot_fits:                              ; e = the first slot
        push bc
        ld a,(_h_pic_count)
        ld b,a
        ld hl,_h_pics + 8
slot_owner:
        ld a,(hl)                       ; the tiles of the other
        inc hl
        ld d,(hl)                       ; its slot
        inc d
        jr z,slot_free
        dec d
        add a,d
        dec a                           ; its last slot
        cp e
        jr c,slot_free
        ld a,e
        add a,c
        dec a                           ; our last slot
        cp d
        jr c,slot_free
        inc hl
        ld a,(pass_stamp)
        cp (hl)
        dec hl
        jr z,slot_busy
        ld (hl),0xFF
slot_free:
        ld a,PIC_SIZE - 1
        add hl,a
        djnz slot_owner
        pop bc
        jr slot_take
slot_busy:
        dec hl
        ld a,(hl)
        add a,d
        ld (slot_next),a
        pop bc
        ld hl,slot_tries
        dec (hl)
        jr nz,slot_again
slot_take:
        pop hl
        ld (hl),e
        ld a,e
        add a,c
        ld (slot_next),a
        ; b = the first tile, c = the number, e = the slot
tile_next:
        ld a,b
        rlca
        rlca
        and 3
        add a,PAGE_TILES
        nextreg 0x51,a
        ld a,b
        and 0x3F
        ld h,a
        ld l,0
        srl h
        rr l
        set 5,h                         ; 0x2000 + tile * 128
        push bc
        ld a,e
        rrca                            ; slot / 2, and bit 7 for the second half
        ld bc,0x303B
        di
        out (c),a
        ld bc,0x805B
        otir
        ei
        pop bc
        inc b
        inc e
        dec c
        jr nz,tile_next
        ret

; The new list shows from the next frame on. a = the frames of this pass.
list_swap:
        di
        ld (part_frames),a
        xor a
        ld (part_now),a
        ld a,(new_count)
        ld (list_count),a
        ld hl,(new_list)
        ld de,(shown_list)
        ld (shown_list),hl
        ld (new_list),de
        xor a
        ld (new_count),a
        ld a,(0x5B03)                   ; the start of the ring
        ld hl,road_at
        ld b,(hl)
        ld (hl),a
        ld c,a
        ld a,b
        sub c
        jr nc,swap_moved
        add a,192
swap_moved:
        cp 9
        jr c,swap_step
        xor a
swap_step:
        ld hl,road_to                   ; the lines that the road is behind
        add a,(hl)
        cp 9
        jr c,swap_from
        ld a,8
swap_from:
        ld (road_from),a
        ld b,a
        ld a,(0x5B0B)                   ; the speed: 2 lines a pass for each step,
        add a,a                         ; as the objects at the roadside move
        ld c,a
        ld a,b
        sub c
        jr nc,swap_to
        xor a
swap_to:
        ld (hl),a
        ei
        ret

; --- each frame ------------------------------------------------------------
;
; The original points SP at its pictures while it draws, so the interrupt
; pushes nothing on the stack that it finds.
frame_isr:
        ld (isr_sp),sp
        ld sp,isr_stack
        push af
        push bc
        push de
        push hl
        nextreg 0x07,SPEED_28MHZ
        ld hl,(frames)
        inc hl
        ld (frames),hl
        ld a,(playing)
        or a
        call nz,frame_show
        call sound_frame
        ld a,(speed_now)
        nextreg 0x07,a
        pop hl
        pop de
        pop bc
        pop af
        ld sp,(isr_sp)
        ei
        reti

frame_show:
        ld a,(part_frames)              ; how much of the pass is still to come
        ld b,a
        ld a,(part_now)
        cp b
        jr nc,show_last
        inc a
        ld (part_now),a
show_last:
        ld c,a
        ld a,b
        sub c                           ; 0, 1 or 2 frames
        jr z,show_part
        ld c,a
        ld a,b
        cp 3
        ld a,1                          ; a half
        jr nz,show_part
        ld a,c
        inc a                           ; 2: a third, 3: two thirds
show_part:
        rrca
        rrca
        ld (part_row),a                 ; the row of 64 in _h_part

        ld a,(road_to)
        ld b,a
        ld a,(road_from)
        sub b
        call part_of
        add a,b
        ld b,a
        ld a,(road_at)
        add a,b
        jr c,road_wrap
        add a,24
        jr c,road_wrap
        cp 192
        jr c,road_set
        sub 192
        jr road_set
road_wrap:
        add a,64
road_set:
        nextreg 0x17,a

        ld bc,0x303B
        xor a
        out (c),a                       ; from sprite 0
        ld (sprite_count),a
        ld a,(list_count)
        or a
        jr z,show_hide
        ld b,a
        ld hl,(shown_list)
show_entry:
        push bc
        push hl
        call entry_show
        pop hl
        ld a,ENTRY
        add hl,a
        pop bc
        djnz show_entry
show_hide:
        ld a,(sprite_count)
        ld hl,sprite_last
        ld b,(hl)
        ld (hl),a
        ld c,a
        ld a,b
        sub c
        ret z
        ret c
        ld b,a
show_hide_next:
        xor a
        out (0x57),a
        out (0x57),a
        out (0x57),a
        ld a,0x40                       ; not visible, with five bytes
        out (0x57),a
        xor a
        out (0x57),a
        djnz show_hide_next
        ret

; a = the part of a, 0 to 63, that is still to come
part_of:
        push hl
        ld hl,part_row
        or (hl)
        ld l,a
        ld h,_h_part / 256
        ld a,(hl)
        pop hl
        ret

; a = the place between the last one, a, and the new one, e
between:
        sub e                           ; back to the last place
        jr c,between_less
        call part_of
        add a,e
        ret
between_less:
        neg
        call part_of
        neg
        add a,e
        ret

entry_show:
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        inc hl
        inc hl
        ld b,(hl)                       ; the picture
        inc hl
        ld a,(hl)
        inc hl
        call between
        ld c,a                          ; x
        ld e,d
        ld a,(hl)
        call between
        add a,8                         ; the window starts 24 lines down the ring
        ld (sprite_y),a
        ld a,c
        ld (sprite_x),a
        ld a,b
        call pic_at
        inc hl
        inc hl
        inc hl
        inc hl
        ld c,(hl)                       ; tiles across
        inc hl
        ld b,(hl)                       ; and down
        inc hl
        ld a,(hl)
        ld (sprite_colours),a
        inc hl
        inc hl
        inc hl
        ld e,(hl)                       ; the slot
sprite_row:
        push bc
        ld a,(sprite_x)
        ld l,a
        ld h,0
        ld a,40                         ; 32, and 8 from the buffer to the screen
        add hl,a
sprite_next:
        ld a,l
        out (0x57),a
        ld a,(sprite_y)
        out (0x57),a
        ld a,(sprite_colours)
        or h
        out (0x57),a
        ld a,e
        srl a
        ld d,0x80
        jr nc,sprite_even
        ld d,0xC0
sprite_even:
        or 0xC0
        out (0x57),a
        ld a,d
        out (0x57),a
        inc e
        ld a,16
        add hl,a
        ld a,(sprite_count)
        inc a
        ld (sprite_count),a
        dec c
        jr nz,sprite_next
        ld a,(sprite_y)
        add a,16
        ld (sprite_y),a
        pop bc
        djnz sprite_row
        ret

; --- state -----------------------------------------------------------------

speed_now:      DEFB SPEED_3MHZ
frames:         DEFW 0
pass_frame:     DEFB 0
pass_odd:       DEFB 0
pass_stamp:     DEFB 0
playing:        DEFB 0
part_frames:    DEFB 1
part_now:       DEFB 0
part_row:       DEFB 0
road_at:        DEFB 0
road_from:      DEFB 0
road_to:        DEFB 0
new_list:       DEFW list_a
shown_list:     DEFW list_b
new_count:      DEFB 0
list_count:     DEFB 0
plot_record:    DEFW 0
slot_next:      DEFB 0
slot_tries:     DEFB 0
sprite_x:       DEFB 0
sprite_y:       DEFB 0
sprite_colours: DEFB 0
sprite_count:   DEFB 0
sprite_last:    DEFB 0
cell_colours:   DEFB 0
cell_bits:      DEFS 8
isr_sp:         DEFW 0
host_image_last:

        DEPHASE
_host_image_end:

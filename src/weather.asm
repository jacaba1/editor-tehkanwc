; Sub CPU, free ROM at 5400: pitch weather and ball colour.
;  - wx    : called from the sub IRQ hook (5100) every frame
;  - rowhk : sub 1529 (end of the routine that copies one pitch row into
;            the background videoram) jumps here
;  - balat : sub 18e9, the ball sprite uses sprite palette 6 (free) so its
;            colours can change without touching the goal nets (palette 4)
; Weather per round: 0 normal, 1 rain (mud puddles), 2 light snow (spots),
; 3 heavy snow (whole pitch). The round comes from the first glyph of the
; right-hand scoreboard label (d07f), the match flag from cfea bit 7.
; Puddles/spots are bg tiles switched from palette 0 to palette 14 (unused
; by the game), following a bitmap of 32 tiles x 128 rows for each round.
; DSLOP (blob, main side) is defined by the build.

CURW:   equ 0cdfah          ; weather in force (ff = no match)
COOL:   equ 0cdfbh          ; frames before a puddle can take the ball again
RSC:    equ 0cdfch          ; rows left to re-colour after a weather change
CURR:   equ 0cdfdh          ; round in force (0-7)
SEED:   equ 0cdfeh          ; random numbers
PARAMS: equ 05700h          ; patched by the editor:
MPL:    equ PARAMS+0        ;  mud: chance (0-255) that a dribbling push is halved
MBL:    equ PARAMS+1        ;  mud: ball brake, sum of v>>4..v>>8 by bits 4..0
MLOSS:  equ PARAMS+2        ;  mud: 1 = the dribbler loses the ball
SPL:    equ PARAMS+3        ;  snow: as MPL
SBL:    equ PARAMS+4        ;  snow: as MBL
PRECS:  equ 05b00h          ; 4 x 64 bytes: pal0 1-8, pal11 1-5, pal14, spr4 11-12
BMS:    equ 05c00h          ; 15 bitmaps of 512 bytes: matches 1-14, 2 players
; the championship: the main CPU counts matches in KCNT (instead of c0c0);
; the sub CPU gives it the opponent (TEAM) and the round number shown on the
; screens and used for difficulty (CAPB: 0-5, 6 = final), from the list below
NM:     equ 05780h          ; number of matches (1-14)
SEQ:    equ 05781h          ; opponent (0-6) of each match, 14 bytes
WCFG:   equ 05790h          ; weather of matches 1-14 and of 2 players (15 bytes)
KCNT:   equ 0cdffh
SBOOT:  equ 0c240h          ; sub CPU's own RAM, never used by the game
TEAM:   equ 0cfech
CAPB:   equ 0cfedh
KC:     equ 0cfeeh          ; match number, limited to NM-1

        org 05400h
wcfg:   db 0,0,0,0,0,0,0,0  ; patched by the editor (rounds 1-7, 2 players)
        jp wx               ; 5408
        jp rowhk            ; 540b
balat:  or b                ; 540e
        and 0f8h
        or 6
        ld (0c051h),a
        ret

rtab:   db 0a8h,0b0h,0b4h,0b8h,0bch,018h,01ch,0a0h
spr4:   db 000h,070h,007h,0a7h  ; ball shadow / radar greens (sprite pal 4)
zero4:  db 0,0,0,0

; ---- end of the pitch row copy: hl = map source, de = videoram row
rowhk:  ld bc,040h
        push de
        ldir
        pop hl
        ld a,(CURW)
        cp 4
        ret nc
        ld a,(0c07ch)
; hl = videoram row, a = world row
fixrow: push hl
        and 07fh
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        ld a,(CURW)
        dec a
        cp 2
        jr c,fr_bm
        ld hl,zero4
        jr fr_go
fr_bm:  ld a,(CURR)
        add a,a
        add a,BMS/256
        ld d,a
        ld e,0
        add hl,de
fr_go:  ex de,hl
        pop hl
        ld b,4
fr_byte:
        ld a,(de)
        ld c,a
        push bc
        ld b,8
fr_bit: inc hl
        rrc c
        ld a,(hl)
        jr c,fr_set
        and 0fh
        cp 0eh
        jr nz,fr_nx
        ld a,(hl)
        and 0f0h
        ld (hl),a
        jr fr_nx
fr_set: and 0fh
        jr nz,fr_nx
        ld a,(hl)
        or 0eh
        ld (hl),a
fr_nx:  inc hl
        djnz fr_bit
        pop bc
        inc de
        djnz fr_byte
        ret

; ---- every frame
wx:     call 057a0h             ; co-op (coop.asm)
        ld a,(KCNT)
        ld hl,NM
        cp (hl)
        jr c,sq_k
        ld a,(hl)
        dec a
sq_k:   ld (KC),a
        ld e,a
        ld d,0
        ld hl,SEQ
        add hl,de
        ld a,(hl)
        ld (TEAM),a
        ld a,(NM)
        dec a
        cp e
        ld a,6
        jr z,sq_c
        ld a,e
        cp 6
        jr c,sq_c
        ld a,5
sq_c:   ld (CAPB),a
        ld a,(0cfeah)
        rla
        jr c,wx_in
        ld a,(CURW)
        inc a
        ret z
        ld a,0ffh
        ld (CURW),a
        ld hl,spr4
        ld de,0da96h
        ld bc,4
        ldir
        ld a,0c9h
        ld (DSLOP),a
        ret
; the field is chosen once, when the match starts. The main CPU holds the sub
; CPU in reset between matches (and its boot clears c000-c7ff), so SBOOT = 0
; means a new match is starting.
wx_in:  ld a,(SBOOT)
        or a
        jr nz,wx_l
        inc a
        ld (SBOOT),a
        ld a,0ffh
        ld (CURW),a
wx_l:   ld hl,CURW
        ld a,(hl)
        inc a
        jr nz,wx_pal
        ld a,(0d07fh)
        ld e,14
        cp 0a0h
        jr z,wx_r
        ld a,(KC)
        ld e,a
wx_r:   ld d,0
        ld hl,WCFG
        add hl,de
        ld a,(hl)
        cp 4
        jr c,wx_w
        xor a
wx_w:   ld hl,CURR
        ld d,a
        ld a,e
        cp (hl)
        ld (hl),a
        ld a,d
        ld hl,CURW
        jr nz,wx_new
        cp (hl)
        jr z,wx_pal
wx_new: ld (hl),a
        ld a,32
        ld (RSC),a
wx_pal: ld a,(hl)
        rrca
        rrca
        ld l,a
        ld h,0
        ld de,PRECS
        add hl,de
        ld de,0dc02h
        ld bc,16
        ldir
        ld de,0dd62h
        ld c,10
        ldir
        ld de,0ddc0h
        ld c,32
        ldir
        ld de,0da96h
        ld c,4
        ldir
; re-colour the rows already on screen, 8 per frame
        ld b,8
rs_lp:  ld a,(RSC)
        or a
        jr z,phys
        dec a
        ld (RSC),a
        push bc
        ld c,a
        ld hl,(0c072h)
        ld de,0fe04h
        add hl,de
        bit 7,h
        jr nz,rs_nx
        srl h
        rr l
        srl h
        rr l
        srl h
        rr l
        ld a,l
        add a,c
        cp 128
        jr nc,rs_nx
        ld b,a
        and 01fh
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,0e000h
        add hl,de
        ld a,b
        call fixrow
rs_nx:  pop bc
        djnz rs_lp

; ---- ball and dribbler on the pitch
phys:   ld hl,COOL
        ld a,(hl)
        or a
        jr z,ph_1
        dec (hl)
ph_1:   ld a,(CURW)
        or a
        jr z,ph_dry
        cp 3
        jr z,ph_on              ; heavy snow: everywhere
        call ontile
        jr nc,ph_dry
ph_on:  ld a,(CURW)
        cp 1
        jr z,ph_mud
        ld a,(SBL)
        call bfric
        ld a,(SPL)
        jr ph_pl
ph_mud: ld a,(MBL)
        call bfric
        ld a,(MLOSS)
        or a
        call nz,lose
        ld a,(MPL)
ph_pl:  or a
        jr z,ph_dry
        ld b,a                  ; halve this frame's push with chance b/256
        ld a,(SEED)
        ld c,a
        add a,a
        add a,a
        add a,c
        inc a
        ld (SEED),a
        ld c,a
        ld a,r
        add a,c
        cp b
        ld a,0c9h
        jr nc,ph_s
        xor a
ph_s:   ld (DSLOP),a
        ret
ph_dry: ld a,0c9h
        ld (DSLOP),a
        ret

; carry set if the ball is low and on a puddle / snow spot tile
ontile: ld a,(0cda9h)
        cp 2
        ret nc
        ld hl,(0cd8bh)
        ld de,0fe00h
        add hl,de
        ld a,h
        cp 4
        ret nc
        srl h
        rr l
        srl h
        rr l
        srl h
        rr l
        add hl,hl
        add hl,hl
        push hl
        ld hl,(0cd85h)
        ld de,0fe01h
        add hl,de
        ld a,h
        cp 2
        jr nc,ot_out
        ld a,l
        rrca
        rrca
        rrca
        rrca
        and 0fh
        bit 0,h
        jr z,ot_c
        add a,16
ot_c:   ld c,a
        rrca
        rrca
        rrca
        and 3
        ld e,a
        ld d,0
        pop hl
        add hl,de
        ld a,(CURR)
        add a,a
        add a,BMS/256
        add a,h
        ld h,a
        ld a,c
        and 7
        ld b,a
        inc b
        ld a,(hl)
ot_l:   rrca
        djnz ot_l
        ret
ot_out: pop hl
        or a
        ret

; whoever is dribbling loses the ball (puddle)
lose:   ld a,(0cd80h)
        bit 3,a
        ret nz
        ld a,(0cda9h)
        cp 2
        ret nc
        ld a,(COOL)
        or a
        ret nz
        ld a,(0cdc2h)
        rla
        ret c
        ld ix,(0cdc0h)
        bit 1,(ix+0)
        ret nz
        ld a,40
        ld (COOL),a
        res 6,(ix+0)
        ld a,(ix+0)
        and 1
        or 080h
        ld (0cdc2h),a
        ld hl,(0cd87h)
        sra h
        rr l
        ld de,(0cd8dh)
        sra d
        rr e
        ld a,r
        rra
        jr c,dl_b
        push hl
        or a
        sbc hl,de
        ld (0cd87h),hl
        pop hl
        add hl,de
        ld (0cd8dh),hl
        ret
dl_b:   push hl
        add hl,de
        ld (0cd87h),hl
        pop hl
        ex de,hl
        or a
        sbc hl,de
        ld (0cd8dh),hl
        ret

; ball brake: a = mask (bit4 = v/16 ... bit0 = v/256), ball low and loose
bfric:  or a
        ret z
        ld c,a
        ld a,(0cda9h)
        cp 2
        ret nc
        ld a,(0cd80h)
        bit 3,a
        ret nz
        ld hl,0cd87h
        call fricm
        ld hl,0cd8dh
; (hl) = (hl) - |sum of masked shifts|, 16-bit signed, keeps c
fricm:  ld e,(hl)
        inc hl
        ld d,(hl)
        push hl
        bit 7,d
        push af
        jr z,fm_p
        call negde
fm_p:   push de
        ex de,hl
        sra h
        rr l
        sra h
        rr l
        sra h
        rr l
        sra h
        rr l
        ld de,0
        ld a,c
        rlca
        rlca
        rlca
        ld b,5
fm_l:   rla
        jr nc,fm_n
        ex de,hl
        add hl,de
        ex de,hl
fm_n:   sra h
        rr l
        djnz fm_l
        pop hl
        or a
        sbc hl,de
        ex de,hl
        pop af
        call nz,negde
        pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        ret
negde:  ld a,e
        cpl
        ld e,a
        ld a,d
        cpl
        ld d,a
        inc de
        ret
wend:

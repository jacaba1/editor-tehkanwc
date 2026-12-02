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
CPL:    equ PARAMS+5        ;  mud with water puddles: as MPL
CBL:    equ PARAMS+6        ;  as MBL
CLOSS:  equ PARAMS+7        ;  as MLOSS
SLIPT:  equ PARAMS+8        ;  frames dribbling on mud/spots before a fall (0 = never)
GMASK:  equ PARAMS+9        ;  grass 0-3: ball rolling mask (short = push, long = brake)
; weather 4 (mud with water puddles): records at 5a00 (as PRECS) and 5a40
; (palette 13, unused during matches, for the light blue puddles); 5a60 =
; grass shades (3 x 20 bytes: pal0 1-5, pal11 1-5); BLUET (7e00 + match*32):
; bit c>>2 of byte (row>>2)&31 set = that block of puddles is water
PREC4:  equ 05a00h
PAL13R: equ 05a40h
GSHADE: equ 05a60h
BALLT:  equ 05310h          ; ball colours of each match slot: 15 x 7 words (sprite palette 6, 1-7)
BLUET:  equ 05420h          ; 15 x 32 bytes, one table per match
TB:     equ 0c300h          ; sub RAM (only cleared at boot; c241-c247 belong to co-op): blue bits of this row
CURG:   equ 0c301h          ; grass of this match (0 short, 1 normal, 2 long, 3 very long, 4 dry)
SLIPC:  equ 0c302h          ; frames the dribbler has been on mud/spots
BOOSTF: equ 0c303h          ; fricm adds instead of subtracting
DRYT:   equ 0c304h          ; frame toggle for the dry grass extra push
PSHAD:  equ 0c250h          ; 22 players x 8 (c250-c2ff): x last raw, x written, y last raw, y written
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

; the code lives at 7a00 (free since the title logo option was dropped);
; the sub IRQ hook still calls 5408, where the editor puts 'jp 7a00'
        org 07a00h
        jp wx               ; 7a00
        jp rowhk            ; 7a03
balat:  or b                ; 7a06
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
        cp 5
        ret nc
        ld a,(0c07ch)
; hl = videoram row, a = world row
fixrow: push hl
        and 07fh
        push af
        rrca
        rrca
        and 01fh
        ld e,a
        ld d,0
        ld a,(CURR)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,de
        ld de,BLUET
        add hl,de
        ld a,(CURW)
        cp 4
        ld a,(hl)
        jr z,fr_t
        xor a
fr_t:   ld (TB),a
        pop af
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        ld a,(CURW)
        or a
        jr z,fr_z
        cp 3
        jr nz,fr_bm
fr_z:   ld hl,zero4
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
        cp 0dh
        jr c,fr_nx
        ld a,(hl)
        and 0f0h
        ld (hl),a
        jr fr_nx
fr_set: and 0fh
        jr nz,fr_nx
        ld a,b
        cp 5
        ld a,(TB)
        jr nc,fr_lo
        rrca
fr_lo:  rrca
        ld a,(hl)
        jr c,fr_w
        or 0eh
        jr fr_st
fr_w:   or 0dh
fr_st:  ld (hl),a
fr_nx:  inc hl
        djnz fr_bit
        pop bc
        inc de
        ld a,(TB)
        rrca
        rrca
        ld (TB),a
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
        ld b,a
        rrca
        rrca
        rrca
        rrca
        and 7
        ld (CURG),a
        ld a,b
        and 7
        cp 5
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
        cp 4
        push af
        ld hl,PREC4
        jr z,wp_4
        rrca
        rrca
        ld l,a
        ld h,0
        ld de,PRECS
        add hl,de
wp_4:   ld de,0dc02h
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
        ld a,(CURR)             ; this match's ball colours
        ld l,a
        ld h,0
        add hl,hl
        ld e,l
        ld d,h
        add hl,hl
        add hl,hl
        add hl,hl
        or a
        sbc hl,de               ; x14
        ld de,BALLT
        add hl,de
        ld de,0dac2h
        ld c,14
        ldir
        pop af
        jr nz,wp_g
        ld hl,PAL13R
        ld de,0dda0h            ; palette 13: the water puddles
        ld c,32
        ldir
wp_g:   cp 3
        jr z,wp_d               ; snow-covered pitch: no grass colour
        ld a,(CURG)
        cp 1
        jr z,wp_d
        jr c,wp_s
        dec a
wp_s:   ld e,a                  ; 0 short, 1 long, 2 very long
        add a,a
        add a,a
        add a,e
        add a,a
        add a,a                 ; x20
        ld l,a
        ld h,0
        ld de,GSHADE
        add hl,de
        ld de,0dc02h
        ld bc,10
        ldir
        ld de,0dd62h
        ld c,10
        ldir
wp_d:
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
phys:   call pspeed
        ld hl,COOL
        ld a,(hl)
        or a
        jr z,ph_g
        dec (hl)
; grass length: the rolling ball keeps more (short) or less speed (long)
ph_g:   ld a,(CURG)
        cp 4
        jr nz,ph_g0
        ld hl,DRYT              ; dry grass: short grass push plus the same
        inc (hl)                ; again every other frame (v*1.5/256)
        bit 0,(hl)
        ld a,(GMASK)
        call nz,boost
        xor a
ph_g0:  ld e,a
        ld d,0
        ld hl,GMASK
        add hl,de
        or a
        ld a,(hl)
        jr nz,ph_gb
        call boost
        jr ph_1
boost:  ld hl,BOOSTF
        inc (hl)
        call bfric
        xor a
        ld (BOOSTF),a
        ret
ph_gb:  call bfric
ph_1:   ld a,(CURW)
        or a
        jr z,ph_dry
        cp 3
        jr z,ph_on              ; heavy snow: everywhere
        call ontile
        jr nc,ph_dry
        call slip
ph_on:  ld a,(CURW)
        cp 1
        jr z,ph_mud
        cp 4
        jr z,ph_wat
        ld a,(SBL)
        call bfric
        ld a,(SPL)
        jr ph_pl
ph_wat: ld a,(CBL)
        call bfric
        ld a,(CLOSS)
        or a
        call nz,lose
        ld a,(CPL)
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
ph_dry: ld a,(0cdc2h)            ; off the spots: the slip count is kept
        rla                     ; while somebody still has the ball
        jr nc,ph_dk
        xor a
        ld (SLIPC),a
ph_dk:  ld a,0c9h
        ld (DSLOP),a
        ret

; grass length: every player runs 10 % faster (short), 10 % or 20 % slower.
; A velocity the game has just set (and kept for two frames, so a half-written
; one is never used) is scaled once; our own value is then left alone.
pspeed: ld a,(CURG)
        cp 1
        ret z
        ld ix,0c800h
        ld iy,PSHAD
        ld b,22
ps_l:   push bc
        ld c,7
        call ps_v
        ld c,0dh
        call ps_v
        ld de,040h
        add ix,de
        pop bc
        djnz ps_l
        ret
; ix+c = velocity, iy = its 4 shadow bytes (moved on by 4)
ps_v:   push ix
        pop hl
        ld b,0
        add hl,bc
        ld e,(hl)
        inc hl
        ld d,(hl)               ; de = velocity now
        push hl
        ld l,(iy+2)
        ld h,(iy+3)
        or a
        sbc hl,de
        jr z,ps_x               ; still ours
        ld l,(iy+0)
        ld h,(iy+1)
        or a
        sbc hl,de
        ld (iy+0),e
        ld (iy+1),d
        jr nz,ps_x              ; new: wait a frame
        call pscale
        pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        ld (iy+2),e
        ld (iy+3),d
        jr ps_n
ps_x:   pop hl
ps_n:   inc iy
        inc iy
        inc iy
        inc iy
        ret
; de = de * 1.094 (short), 1.141 (dry), 0.906 (long) or 0.781 (very long)
pscale: ld h,d
        ld l,e
        sra h
        rr l
        sra h
        rr l
        sra h
        rr l
        sra h
        rr l                    ; hl = q = v/16
        ld b,h
        ld c,l
        sra h
        rr l
        add hl,bc               ; 1.5 q
        ld a,(CURG)
        cp 3
        jr nz,psc_1
        add hl,bc
        add hl,bc               ; 3.5 q
psc_1:  ld a,(CURG)
        cp 4
        jr nz,psc_2
        sra b
        rr c
        add hl,bc
        sra b
        rr c
        add hl,bc               ; dry: 2.25 q
        jr psc_add
psc_2:  or a
        jr z,psc_add
        ex de,hl
        or a
        sbc hl,de
        ex de,hl
        ret
psc_add:
        add hl,de
        ex de,hl
        ret

; on mud / spots: after SLIPT frames with the ball at his feet the dribbler
; falls (the sliding tackle state) and loses the ball
slip:   ld a,(SLIPT)
        or a
        ret z
        ld b,a
        ld a,(0cdc2h)
        rla
        jr c,sl_0               ; nobody has the ball
        ld hl,SLIPC
        inc (hl)
        ld a,(hl)
        cp b
        ret c
        ld (hl),0
        ld a,(COOL)
        or a
        ret nz
        call lose
        ld a,(COOL)
        cp 40
        ret nz                  ; could not take the ball
        ld (ix+018h),6          ; the sliding tackle, already started
        ld (ix+019h),0          ; (as main 69ec does after its checks)
        ld (ix+01ah),4
        res 5,(ix+0)
        ret
sl_0:   xor a
        ld (SLIPC),a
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
        ld a,(BOOSTF)
        or a
        jr nz,fm_add
        sbc hl,de
        jr fm_d
fm_add: add hl,de
fm_d:   ex de,hl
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

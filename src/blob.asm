; Code blob copied by the sub CPU into spare shared RAM at CE40 (never used by the game) (visible to both CPUs)
; Main CPU hooks call these entry points.
SHORTMAG: equ 13        ; short pass magnitude (<16 => ground pass, table 663f)
DRIVEMAG: equ 64        ; strong shot magnitude (speed = 0x200 + 8*mag)

; RAM CDCC-CDFF is never touched by the game either: text buffer and variables
buf:    equ 0cdcch           ; 10-byte text buffer
swin:   equ 0cdd6h           ; spin: frames left to choose a side
stime:  equ 0cdd7h           ; spin: frames of curve left
sdir:   equ 0cdd8h           ; spin: push direction
        org 0ce40h
        jp sample               ; CE40
        jp label                ; CE43
        jp intro                ; CE46
        jp kwait                ; CE49
        jp spin                 ; CE4C

; ---- called from main 6543 with ix=player, iy=input struct --------------
; tap (button already released) -> short ground pass, normalised power
; still held -> keep long kick, normalised power
sample:
        ld e,(iy+0)
        ld d,(iy+1)
        ld a,(iy+2)
        ld (ix+01dh),a
        ld a,e
        cp d
        jr nc,s_maj
        ld a,d
s_maj:  or a
        jr z,s_store
        ld c,a                  ; c = major component
        ld b,SHORTMAG
        bit 5,(iy+3)
        jr z,s_scale
        ld b,DRIVEMAG
s_scale:
        ld a,e
        call scale
        push af
        ld a,d
        call scale
        ld d,a
        pop af
        ld e,a
s_store:
        ld (ix+01eh),e
        ld (ix+01fh),d
        ret

; a = a*b/c  (a <= c, b >= 1). keeps bc, de
scale:  push de
        push bc
        ld e,a
        ld d,0
        ld hl,0
        or a
        jr z,sc_done0
sc_mul: add hl,de
        djnz sc_mul
        ld b,0
        xor a
sc_div: or a
        sbc hl,bc
        jr c,sc_done
        inc a
        jr sc_div
sc_done0:
        xor a
sc_done:
        pop bc
        pop de
        ret

; ---- called from main 6561 (kick wind-up, substate 2) instead of
;      'dec (ix+1b) / ret nz': a human who releases the button kicks at once,
;      holding until the timer ends gives the strong shot.
kwait:  call 0afc3h
        jr nc,kw_t
        bit 5,(iy+3)
        jp z,06548h             ; released: main ROM 6548 sets the lob height (LOBV)
kw_t:   dec (ix+01bh)
        ret z
        pop hl                  ; drop the return to 6565 (5d84 ignores hl)
        ret

; ---- opponent data: otab = 7 x [label colour, 3 letters], fch = first glyph
;      of each opponent's scoreboard block. getopp: hl = entry, c = glyph,
;      de = buf
getopp: ld a,(0cfech)            ; opponent of this match (set by the sub CPU, 0-6)
        ld e,a
        ld d,0
        ld hl,fch
        add hl,de
        ld c,(hl)
        ld hl,otab
        add hl,de
        add hl,de
        add hl,de
        add hl,de
        ld de,buf
        ret

; ---- called (jp) from main 1936: scoreboard label of the right-hand team
label:  ld hl,019dbh
        ld a,(0c000h)
        bit 2,a
        jp nz,0b53h
        call getopp
        ld a,07fh
        ld (de),a
        inc de
        ld a,0d0h
        ld (de),a
        inc de
        ld a,(hl)               ; label colour (not ldi: it would change c)
        ld (de),a
        inc de
        ld a,c
        ld b,4
lb_lp:  ld (de),a
        inc de
        inc a
        djnz lb_lp
        xor a
        ld (de),a
        ld hl,buf
        jp 0b53h

; ---- called from main 1c54: intro texts, then the opponent's name over "(COM)"
intro:  ld hl,01c75h
        call 0986h
        call getopp
        ld a,024h
        ld (de),a
        inc de
        ld a,0d1h
        ld (de),a
        inc de
        ldi
        ld a,'('
        ld (de),a
        inc de
        ldi
        ldi
        ldi
        ld a,')'
        ld (de),a
        inc de
        xor a
        ld (de),a
        ld hl,buf
        jp 0991h

; ---- called from main 519c (ball update, every frame) instead of
;      'ld ix,0cd80h'. After a human's lofted kick, pushing the controller
;      sideways within SPWIN frames bends the ball that way, using the
;      game's own spin code (cd80 bit 4, push table 5390 indexed by cda1,
;      rate cda6).
SPWIN:  equ 24
SPDUR:  equ 60
SPTH:   equ 8
spin:   ld ix,0cd80h
        ld hl,swin
        ld a,(ix+0)
        bit 5,a
        jr z,sp_run
        ld (hl),0               ; new kick: cancel any spin state
        inc hl
        ld (hl),0
        dec hl
        cp 0a0h                 ; lofted/driven kick only
        ret nz
        ld (hl),SPWIN           ; (the computer never moves the controls)
        ret
sp_run: inc hl                  ; hl = stime
        ld a,(hl)
        or a
        jr z,sp_dec
        dec (hl)
        jr z,sp_off
        bit 2,(ix+0)
        jr nz,sp_off            ; rolling: no more curve
        ld a,(sdir)
        ld (0cda1h),a           ; keep pushing sideways after bounces
        ret
sp_off: ld (hl),0
        res 4,(ix+0)
        ret
sp_dec: dec hl                  ; hl = swin
        ld a,(hl)
        or a
        ret z
        dec (hl)
        push iy
        ld iy,0c068h
spown:  ld a,(0cdc2h)           ; co-op: the editor points this at CFFC
        rra
        jr nc,sp_p1
        ld iy,0c06ch
sp_p1:  ld a,(iy+0)
        bit 2,(iy+2)
        jr z,sp_mj
        ld a,(iy+1)
sp_mj:  cp SPTH
        jr c,sp_x
        call 0abe3h             ; a = pushed direction (0,2,4,6)
        ld hl,0cda0h            ; kick direction 0-7
        sub (hl)
        and 7
        ld b,a
        and 3
        jr z,sp_x               ; along the shot (or against it): nothing
        ld a,(hl)
        bit 2,b
        jr nz,sp_l
        add a,4                 ; to the right of the shot: dir + 2
sp_l:   add a,6                 ; to the left: dir - 2
        and 7
        ld (sdir),a
        ld (0cda1h),a
        xor a
        ld (swin),a
        ld a,SPDUR
        ld (stime),a
        set 4,(ix+0)
sprate: ld a,080h               ; curve strength (patched by the editor)
        ld (0cda6h),a
sp_x:   pop iy
        ret

; ---- called from main 6129 (human/CPU dribbling, new push) instead of
;      'call 0a9c4h'. The sub CPU writes 'ret' or 'nop' at dslop each frame:
;      on snow it is sometimes 'nop', which halves the dribbling speed.
dslow:  call 0a9c4h
dslop:  ret
        sra (ix+008h)
        rr (ix+007h)
        sra (ix+00eh)
        rr (ix+00dh)
        ret

fch:    db 0a8h,0b0h,0b4h,0b8h,0bch,018h,01ch
        include "tables.inc"
blob_end:

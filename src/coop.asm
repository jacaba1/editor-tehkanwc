; Sub CPU, free ROM at 57a0: two players on the same team against the CPU.
; Called from wx (weather.asm) every frame. The editor writes it only when the
; co-op option is on (otherwise a single 'ret' at 57a0).
; With the option, the "2 players" start button starts a 1-player game and
; writes c3 to COOPF; the 1-player button (main 01a0: ld a,0c3h; jp CHUNK)
; writes c3 to EV1P, and this code then clears both.
; The game picks each human's input by team bit 0; the editor patches the ten
; places to test bit 3 instead (the game only ever clears it), which only P2's footballer carries.
EV1P:   equ 0cfefh          ; c3 = the 1-player button was pressed
CHUNK:  equ 0cff0h          ; 9 bytes of main code, refreshed every frame
COOPF:  equ 0cffeh          ; c3 = co-op game
SPINF:  equ 0cffch          ; read by the curve code instead of cdc2 (bit 0 = P2 pad)
; sub CPU's own RAM (c241-c245 are never used by the game; cleared at sub boot,
; and the main CPU holds the sub in reset between matches)
P2I:    equ 0c241h          ; P2's footballer, team-0 index 0-10 (ff = none)
P1I:    equ 0c242h          ; P1's footballer as last seen in cdc4
LOWN:   equ 0c243h          ; team-0 footballer who last had the ball
RPT:    equ 0c244h          ; frame counter for re-picking while defending
CBOOT:  equ 0c245h          ; 0 = just booted
LTO:    equ 0c246h          ; team-0 ball owner last frame (index, ff = none)
TCOOL:  equ 0c247h          ; frames before a team-mate may take the ball again
NOSTL:  equ 0cffdh          ; read by main 617e: nonzero = no stealing from a team-mate

        org 057a0h
coop:   ld hl,chunk
        ld de,CHUNK
        ld bc,9
        ldir
        ld a,(EV1P)
        cp 0c3h
        jr nz,co_1
        xor a
        ld (EV1P),a
        ld (COOPF),a
co_1:   ld a,(COOPF)
        cp 0c3h
        jr z,co_2
        ld a,(0cdc2h)           ; no co-op: the curve pad follows the team
        ld (SPINF),a
        ret
co_2:   ld a,(CBOOT)            ; first frame after boot: nobody is P2's yet
        or a
        jr nz,co_3
        inc a
        ld (CBOOT),a
        ld a,0ffh
        ld (P2I),a
        ld (P1I),a
        ld (LOWN),a
        ld ix,0c800h
        ld de,040h
        ld b,11
co_clr: res 3,(ix+0)
        add ix,de
        djnz co_clr
co_3:
        ld a,(0cfeah)
        rla
        jr c,co_in
        ld a,(P2I)              ; no match: let go of P2's footballer
        cp 11
        jr nc,co_out
        call i2p
        res 3,(ix+0)
co_out: ld a,0ffh
        ld (P2I),a
        ld (P1I),a
        ld (LOWN),a
        ret

; ---- P1's footballer changed? (the game moved P1's control)
co_in:  ld hl,(0cdc4h)
        call p2i
        ld c,a                  ; c = new
        ld a,(P1I)
        ld b,a                  ; b = old
        cp c
        jr z,co_own
        inc a
        jr z,co_set
        ld a,c
        inc a
        jr z,co_set
        ld a,(0cdc2h)
        and 081h
        cp 1
        jr z,co_set             ; defending: P1 takes whoever the game chose
        ld a,(P2I)
        cp c
        jr z,co_back            ; P1 passed to P2: both keep their footballers
        cp 0ffh
        jr z,co_set
        ld d,a
        ld a,(LOWN)
        cp d
        jr nz,co_set            ; ordinary switch
        push bc                 ; P2 passed: the receiver is P2's, P1 keeps his
        call p2free
        pop bc
        ld a,c
        ld (P2I),a
        call i2p
        set 3,(ix+0)
co_back:
        ld a,b
        call i2p
        ld (0cdc4h),hl
        set 2,(ix+0)
        ld c,b
co_set: ld a,c
        ld (P1I),a
; ---- who had the ball last
co_own: ld a,(0cdc2h)
        and 081h
        jr nz,co_o1
        ld hl,(0cdc0h)
        call p2i
        ld (LOWN),a
        jr co_sp
co_o1:  cp 1
        jr nz,co_sp
        ld a,0ffh
        ld (LOWN),a
; ---- team-mates take the ball off each other by bumping into it, but not
;      again for 40 frames after the ball changes hands (no ping-pong)
        ld hl,(0cdc0h)
        call p2i
        ld b,a
        ld a,(0cdc2h)
        and 081h
        jr z,ts_t0
        ld b,0ffh
ts_t0:  ld a,(LTO)
        cp b
        ld a,b
        ld (LTO),a
        ld hl,TCOOL
        jr z,ts_dec
        ld (hl),40
ts_dec: ld a,(hl)
        or a
        jr z,ts_w
        dec (hl)
ts_w:   inc b                   ; the other team / nobody has it: the block
        jr nz,ts_s              ; must not stop steals from the opponents
        xor a
ts_s:   ld (NOSTL),a
; ---- curve pad: P2's trackball when P2's footballer kicked (or the CPU team)
co_sp:  ld hl,(0cdc0h)
        call p2i
        ld b,a
        ld c,1
        inc a
        jr z,co_sf
        ld a,(P2I)
        cp b
        jr z,co_sf
        dec c
co_sf:  ld a,c
        ld (SPINF),a
; ---- keep P2 on a valid footballer
        ld a,(P2I)
        cp 11
        jr nc,co_pick
        ld b,a
        ld a,(P1I)
        cp b
        jr z,co_pick
        ld a,b
        call i2p
        ld a,(ix+0)
        and 082h
        cp 080h
        jr nz,co_pick           ; not on the pitch, or the keeper
        ld hl,RPT
        dec (hl)
        ld a,(hl)
        and 0fh
        jr nz,co_keep
        ld a,(0cdc2h)
        and 081h
        cp 1
        jr nz,co_keep
co_pick:
        call pick
        ld b,a
        ld a,(P2I)
        cp b
        jr z,co_keep
        push bc
        call p2free
        pop bc
        ld a,b
        ld (P2I),a
co_keep:
        ld a,(P2I)
        cp 11
        ret nc
        call i2p
        set 3,(ix+0)            ; pad bit before the human bit
        set 2,(ix+0)
        ret

; let go of P2's footballer (as the game does in b0ae), P2I = ff
p2free: ld a,(P2I)
        cp 11
        jr nc,pf_x
        call i2p
        ld a,(P1I)
        ld b,a
        ld a,(P2I)
        cp b
        jr z,pf_p1              ; P1 controls it now
        res 2,(ix+0)            ; single-bit writes, human bit first: the main
pf_p1:  res 3,(ix+0)            ; CPU may run between two instructions
        jr z,pf_x
        ld a,(ix+018h)
        or (ix+030h)
        jr nz,pf_x
        set 5,(ix+0)
pf_x:   ld a,0ffh
        ld (P2I),a
        ret

; nearest team-0 outfield footballer to the ball, not P1's: a = index or ff
pick:   ld c,0ffh
        ld iy,0ffffh
        ld b,0
        ld ix,0c800h
pk_lp:  ld a,(ix+0)
        and 082h
        cp 080h
        jr nz,pk_nx
        ld a,(P1I)
        cp b
        jr z,pk_nx
        ld l,(ix+5)
        ld h,(ix+6)
        ld de,(0cd85h)
        or a
        sbc hl,de
        call abshl
        push hl
        ld l,(ix+0bh)
        ld h,(ix+0ch)
        ld de,(0cd8bh)
        or a
        sbc hl,de
        call abshl
        pop de
        add hl,de
        push iy
        pop de
        or a
        sbc hl,de
        jr nc,pk_nx
        add hl,de
        push hl
        pop iy
        ld c,b
pk_nx:  ld de,040h
        add ix,de
        inc b
        ld a,b
        cp 11
        jr c,pk_lp
        ld a,c
        ret
abshl:  bit 7,h
        ret z
        ld a,l
        cpl
        ld l,a
        ld a,h
        cpl
        ld h,a
        inc hl
        ret

; hl = footballer pointer -> a = team-0 index 0-10, or ff
p2i:    ld de,03800h
        add hl,de
        jr nc,p2i_n
        ld a,h
        cp 3
        jr nc,p2i_n
        add hl,hl
        add hl,hl
        ld a,h
        cp 11
        ret c
p2i_n:  ld a,0ffh
        ret
; a = index -> ix = hl = pointer
i2p:    ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,0c800h
        add hl,de
        push hl
        pop ix
        ret

; sub 00a0 (P2's cursor, only drawn in 2-player games) -> call cchk
cchk:   bit 2,a
        ret nz                  ; 2-player game: as before
        ld a,(COOPF)
        cp 0c3h
        jr nz,cc_no
        pop hl
        ld a,(0cfe7h)           ; P1's cursor shown now? then P2's too
        bit 0,a
        jp z,000ach             ; hide it
        ld a,(P2I)
        cp 11
        jp nc,000ach
        call i2p
        jp 000cah               ; draw it on P2's footballer
cc_no:  pop hl
        jp 0015dh

; main code for the 1-player start button (01a0: ld a,0c3h; jp CHUNK)
chunk:  ld (0c000h),a
        ld (EV1P),a
        jp 01a5h
cend:

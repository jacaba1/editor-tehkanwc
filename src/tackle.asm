; Second code chunk, copied by the sub CPU on every interrupt into CDD9
; (RAM never touched by the game; the copy is identical each time).
        org 0cdd9h
; ---- called from main 61ba (human player without the ball) instead of
;      'ld iy,(0c220h)': pressing the button while the other team has the
;      ball starts the computer players' sliding tackle (state 6, 69a3).
tackle: ld iy,(0c220h)
        ld a,(0cdc2h)
        rla
        ret c                   ; loose ball
        bit 0,(iy+3)
        ret nz                  ; button still held from before
        bit 5,(iy+3)
        ret z
        set 0,(iy+3)
        ld (ix+018h),6
        set 5,(ix+0)
        pop hl                  ; leave the player routine
        ret
tackle_end:

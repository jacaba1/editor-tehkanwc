; Sub CPU: called from its IRQ handler (0041, all registers saved).
; Copies the blob to BLOBAT whenever it is missing (the main CPU clears RAM
; at boot) and refreshes the small second chunk at CDD9 every time.
        org 05100h
        ld a,(BLOBAT)
        cp 0c3h
        jr nz,copy
        ld a,(BLOBAT+1)
        cp SIGLO
        jr z,done
copy:   ld hl,blobsrc
        ld de,BLOBAT
        ld bc,BLOBLEN
        ldir
done:   ld hl,blobsrc+BLOBLEN
        ld de,0cdd9h
        ld bc,TLEN
        ldir
        call 05408h             ; weather / pitch (weather.asm)
        ld hl,0c001h
        ret
blobsrc:

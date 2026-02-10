; ==============================================================
; Game Variables (WRAM) - player's x and y location
; ==============================================================
DEF player_x EQU $C000
DEF player_y EQU $C001

; ==============================================================
; Game Code
; ==============================================================

GameInit:
    ; Place sprite at center of screen
    ld a, 76            ; (160 - 8) / 2
    ld [player_x], a
    ld a, 68            ; (144 - 8) / 2
    ld [player_y], a
    ld b, 76
    ld c, 68
    call MoveSprite
    ret

GameLoop:
    call WaitVblank
    call UpdateInputs

    ; -- Right --
    call KeyRight
    jr z, .noRight
    ld a, [player_x]
    cp 152              ; 160 - 8
    jr nc, .noRight
    inc a
    ld [player_x], a
.noRight:

    ; -- Left --
    call KeyLeft
    jr z, .noLeft
    ld a, [player_x]
    or a
    jr z, .noLeft
    dec a
    ld [player_x], a
.noLeft:

    ; -- Up --
    call KeyUp
    jr z, .noUp
    ld a, [player_y]
    or a
    jr z, .noUp
    dec a
    ld [player_y], a
.noUp:

    ; -- Down --
    call KeyDown
    jr z, .noDown
    ld a, [player_y]
    cp 136              ; 144 - 8
    jr nc, .noDown
    inc a
    ld [player_y], a
.noDown:

    ; Update sprite position
    ld a, [player_x]
    ld b, a
    ld a, [player_y]
    ld c, a
    call MoveSprite

    jp GameLoop

; ==============================================================
; Sprite Tile Data (8x8 diamond, 2bpp — both planes identical = color 3)
; ==============================================================
SpriteTileData:
    db $18, $18         ; ...XX...  binary for 0001 1000
    db $3C, $3C         ; ..XXXX..  binary for 0011 1100, etc
    db $7E, $7E         ; .XXXXXX.
    db $FF, $FF         ; XXXXXXXX
    db $FF, $FF         ; XXXXXXXX
    db $7E, $7E         ; .XXXXXX.
    db $3C, $3C         ; ..XXXX..
    db $18, $18         ; ...XX...
SpriteTileDataEnd:

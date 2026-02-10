INCLUDE "hardware.inc"

; ==============================================================
; Constants
; ==============================================================
DEF SHADOW_OAM     EQU $C100   ; Must be $XX00-aligned for OAM DMA
DEF JOYPAD_CURRENT EQU $C010   ; Stores combined joypad state

; ==============================================================
; Interrupt Handlers
; ==============================================================
SECTION "VBlank Handler", ROM0[INT_HANDLER_VBLANK]
    reti

; ==============================================================
; Entry Point - GB boot ROM jumps to $100 after it finishes the logo scroll
; then we jump to the Init section
; ==============================================================
SECTION "Header", ROM0[$0100]
    nop
    jp Init

; Reserve space for the ROM header (rgbfix fills in logo, title, checksums)
ds $0150 - @, 0

; ==============================================================
; Initialization
; ==============================================================
SECTION "Main", ROM0

Init:
    di
    ld sp, $FFFE

    ; Wait for VBlank before disabling LCD (required by hardware)
.waitLCD:
    ldh a, [rLY]
    cp LY_VBLANK
    jr c, .waitLCD

    ; Turn off LCD so we can safely write to VRAM
    xor a
    ldh [rLCDC], a

    ; Clear VRAM ($8000-$9FFF = 8192 bytes = 32 pages of 256)
    ld hl, $8000
    xor a
    ld b, $20
.clearVRAMOuter:
    ld c, 0
.clearVRAMInner:
    ld [hli], a
    dec c
    jr nz, .clearVRAMInner
    dec b
    jr nz, .clearVRAMOuter

    ; Clear shadow OAM (160 bytes)
    ld hl, SHADOW_OAM
    xor a
    ld b, 160
.clearOAM:
    ld [hli], a
    dec b
    jr nz, .clearOAM

    ; Load sprite tile into VRAM at tile index 1 ($8010)
    ; Tile 0 stays blank (all zeros) so the background is empty
    ld hl, $8010
    ld de, SpriteTileData
    ld b, SpriteTileDataEnd - SpriteTileData
.loadTile:
    ld a, [de]
    ld [hli], a
    inc de
    dec b
    jr nz, .loadTile

    ; Set up sprite 0 in shadow OAM: tile index = 1, attributes = 0
    ; Y and X will be set by GameInit -> MoveSprite
    ld a, 1
    ld [SHADOW_OAM + 2], a
    xor a
    ld [SHADOW_OAM + 3], a

    ; Copy OAM DMA routine to HRAM ($FF80)
    ld hl, OAMDMACode
    ld b, OAMDMACodeEnd - OAMDMACode
    ld c, $80
.copyDMA:
    ld a, [hli]
    ldh [c], a
    inc c
    dec b
    jr nz, .copyDMA

    ; Set palettes (11 10 01 00 = black, dark gray, light gray, white)
    ld a, $E4
    ldh [rBGP], a
    ldh [rOBP0], a

    ; Enable LCD: display on, sprites on, background on
    ld a, LCDC_ON | LCDC_OBJ_ON | LCDC_BG_ON
    ldh [rLCDC], a

    ; Enable VBlank interrupt
    ld a, IE_VBLANK
    ldh [rIE], a
    ei

    ; Initialize game variables
    call GameInit

    ; Enter game loop (never returns)
    jp GameLoop

; ==============================================================
; Runtime Functions
; ==============================================================

; Wait for VBlank using halt (wakes on VBlank interrupt),
; then copy shadow OAM to real OAM via DMA.
WaitVblank:
    halt
    nop
    call $FF80
    ret

; Read the joypad and store the result.
; Combined byte: upper nibble = buttons (A/B/Select/Start),
; lower nibble = directions (Right/Left/Up/Down).
; Bits are 1 when pressed (inverted from hardware).
UpdateInputs:
    ; Read d-pad directions
    ld a, JOYP_GET_CTRL_PAD
    ldh [rJOYP], a
    ; Multiple reads for input to stabilize
    ldh a, [rJOYP]
    ldh a, [rJOYP]
    ldh a, [rJOYP]
    ldh a, [rJOYP]
    cpl
    and $0F
    ld b, a

    ; Read buttons
    ld a, JOYP_GET_BUTTONS
    ldh [rJOYP], a
    ldh a, [rJOYP]
    ldh a, [rJOYP]
    ldh a, [rJOYP]
    ldh a, [rJOYP]
    cpl
    and $0F
    swap a
    or b
    ld [JOYPAD_CURRENT], a

    ; Reset joypad register
    ld a, JOYP_GET_NONE
    ldh [rJOYP], a
    ret

; Key check functions.
; Each tests one bit of the stored joypad state.
; Returns: NZ = pressed, Z = not pressed.
; The compiler's "if (key_xxx())" emits "call KeyXxx / jr z, .skip".
KeyRight:
    ld a, [JOYPAD_CURRENT]
    bit B_JOYP_RIGHT, a
    ret

KeyLeft:
    ld a, [JOYPAD_CURRENT]
    bit B_JOYP_LEFT, a
    ret

KeyUp:
    ld a, [JOYPAD_CURRENT]
    bit B_JOYP_UP, a
    ret

KeyDown:
    ld a, [JOYPAD_CURRENT]
    bit B_JOYP_DOWN, a
    ret

; Move sprite 0 to screen position.
; Input: b = X (0-160 screen coords), c = Y (0-144 screen coords).
; Applies the OAM offset (Y+16, X+8) so callers use intuitive coordinates.
MoveSprite:
    ld a, c
    add 16
    ld [SHADOW_OAM + 0], a
    ld a, b
    add 8
    ld [SHADOW_OAM + 1], a
    ret

; ==============================================================
; OAM DMA Routine (copied to HRAM $FF80 during init)
; ==============================================================
; When called, copies 160 bytes from SHADOW_OAM to OAM ($FE00).
; Must run from HRAM because main RAM is inaccessible during DMA.
OAMDMACode:
    ld a, HIGH(SHADOW_OAM)
    ldh [rDMA], a
    ld a, 40
.wait:
    dec a
    jr nz, .wait
    ret
OAMDMACodeEnd:

; ==============================================================
; Game Code
; ==============================================================
INCLUDE "game-1.asm"

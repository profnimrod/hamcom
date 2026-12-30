// HamCom for the Commodore 64 - game/actors.asm - the actors and how they move. Part of hamcom.asm.

// =================================================================================================
// The actors
//
// Six of them: number 0 is the hero, 1-5 the bullies. Each has an entry in the arrays
//    oxl/oxh  x in world pixels          oy    y of his feet (the screen line)
//    ofc      1 if facing left           ost   state (S_IDLE ... S_CHEER)
//    otm      trips left in that state   ocd   trips until he may attack again
//    ocol     colour                     omv   1 while walking
//    ohit     1 once his charge has gone past the hero
//    ohp      knocks he can still take (top deck only)
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// actors - everyone to the playground's starting places
// -------------------------------------------------------------------------------------------------
actors:         ldx #nobj-1
!loop:          lda ixl,x                       // starting place...
                sta oxl,x
                lda ixh,x
                sta oxh,x
                lda iy,x
                sta oy,x
                lda icol,x                      // ...colour...
                sta ocol,x
                lda icd,x                       // ...and how long before his first attack
                sta ocd,x
                lda #0                          // standing, in no state, facing right...
                sta ost,x
                sta otm,x
                sta omv,x
                sta ohit,x
                cpx #0                          // ...except that the bullies face left
                beq !skip+
                lda #1
!skip:          sta ofc,x
                dex
                bpl !loop-
                rts
ixl:            .byte 80,<300,<400,<520,<640,<760  // starting x of the six (low bytes)...
ixh:            .byte 0,>300,>400,>520,>640,>760  // ...and high bytes
iy:             .byte 224,215,236,226,210,239   // starting y
icol:           .byte 6,2,5,4,8,13              // colours: the hero's blazer blue, then red, green, purple, orange, light green
icd:            .byte 0,90,150,60,220,190       // how long each bully waits before his first attack
binl:           .byte <600,<1240,<1560          // (not used any more)
        .const nbin    = 4                      // four dustbins at the back of the playground...
binxl:          .byte <292,<612,<772,<948       // ...and where they stand: a charging bully who runs into one comes off worst
binxh:          .byte >292,>612,>772,>948

// -------------------------------------------------------------------------------------------------
// dist - how far is the hero from actor X?
// out: adx = distance across (255 if more), sdx = 1 if the hero is to the left of him
//      ady = distance up or down,           sdy = 1 if the hero is above him
// -------------------------------------------------------------------------------------------------
dist:           sec                             // across: hero's x - his x
                lda oxl
                sbc oxl,x
                sta adx
                lda oxh
                sbc oxh,x
                bpl dist_pos
                tay                             // negative: the hero is to the left; make it positive
                lda #1
                sta sdx
                sec                             // adx = 0 - adx...
                lda #0
                sbc adx
                sta adx
                tya                             // ...and the same for the high byte
                eor #$ff
                adc #0
                jmp !skip+
dist_pos:       ldy #0
                sty sdx
!skip:          beq !skip+                      // more than a byte's worth: call it 255
                lda #255
                sta adx
!skip:          ldy #0                          // up and down the same way
                sec                             // hero's y - his
                lda oy
                sbc oy,x
                bcs !skip+
                eor #$ff                        // negative: the hero is above; make it positive
                adc #1
                iny
!skip:          sta ady
                sty sdy
                rts

// -------------------------------------------------------------------------------------------------
// fwd, back, left, right - move actor X by A pixels
// fwd is the way he faces and back the opposite; left and right are what they say.
// out: carry set if he came up against the end of the room (he is stopped there)
// -------------------------------------------------------------------------------------------------
fwd:            ldy ofc,x
                beq right
left:           sta t0                          // --- left: x = x - A
                sec
                lda oxl,x
                sbc t0
                sta oxl,x
                bcs !skip+
                dec oxh,x
!skip:          lda oxh,x                       // not past the left-hand end (x = 14)
                bmi left_z                      // (gone below nought)
                bne !skip+
                lda oxl,x
                cmp #14
                bcs !skip+
left_z:         lda #0                          // stop him there
                sta oxh,x
                lda #14
                sta oxl,x
                sec                             // carry set = hit the wall
                rts
!skip:          clc
                rts
back:           ldy ofc,x                       // back: the opposite of fwd
                beq left
right:          clc                             // --- right: x = x + A
                adc oxl,x
                sta oxl,x
                bcc !skip+
                inc oxh,x
!skip:          lda oxh,x                       // not past the right-hand end (wmax)
                cmp wmax+1
                bcc right_in
                bne right_z
                lda oxl,x
                cmp wmax
                bcc right_in
right_z:        lda wmax                        // stop him there
                sta oxl,x
                lda wmax+1
                sta oxh,x
                sec                             // carry set = hit the wall
                rts
right_in:       clc
                rts

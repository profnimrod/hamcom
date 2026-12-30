// HamCom for the Commodore 64 - game/paperdata.asm - text and tables for the paper screens; the ripple's waves; the demo recordings. Part of hamcom.asm.

// -------------------------------------------------------------------------------------------------
// Text and tables for the paper screens - and, because there was room up here, the ripple's
// ready-made waves and the recordings the demos play back
// -------------------------------------------------------------------------------------------------
hsh:            .byte $05,$03,$02,$01,$00       // the board as it starts out: scores (four BCD digits; a nought is added on screen)...
hsl:            .byte $00,$50,$50,$50,$01
hnm:            ham("SIRMUMANNTOMBAZ")          // ...and initials, three each
dtxt:           ham(" DEMO: FIRE ")             // the demo's reminder
days:           ham("MONDAY   TUESDAY  WEDNESDAYTHURSDAY FRIDAY   ")  // nine letters for each day

// Pages of text for ptext: row, column, colour (0 black, 2 red, 5 green, 6 blue), text, $ff. Another $ff ends a page.
fint:           .byte 2,10,0                    // the end of term
                ham("HAMBLE COMPREHENSIVE")
                .byte $ff,4,14,2
                ham("END OF TERM")
                .byte $ff,7,9,6
                ham("FIVE DAYS. FIVE GANGS.")
                .byte $ff,9,11,6
                ham("NOT ONE STEP BACK.")
                .byte $ff,12,3,0
                ham("BAZ HAS ASKED TO SIT AT THE FRONT.")
                .byte $ff,14,9,0
                ham("TERM PRIZE     1000")
                .byte $ff,16,9,0
                ham("FINAL MARKS")
                .byte $ff,19,7,6
                ham(@"\"A CREDIT TO THE SCHOOL.\"")
                .byte $ff,20,22,0
                ham("SIGNED, SIR")
                .byte $ff,23,7,2
                ham("FIRE FOR THE HONOURS BOARD")
                .byte $ff,$ff
cardt:          .byte 1,10,0                    // the report form
                ham("HAMBLE COMPREHENSIVE")
                .byte $ff,3,13,2
                ham("SCHOOL REPORT")
                .byte $ff,6,4,0
                ham("DAY")
                .byte $ff,8,4,0
                ham("SUBJECT")
                .byte $ff,10,4,0
                ham("KNOCKS TAKEN")
                .byte $ff,12,4,0
                ham("PLASTERS LEFT")
                .byte $ff,14,4,0
                ham("MARKS")
                .byte $ff,7,28,0
                ham("GRADE")
                .byte $ff,21,22,0
                ham("SIGNED, SIR")
                .byte $ff,23,12,2
                ham("FIRE TO CARRY ON")
                .byte $ff,$ff
cardd:          .byte 16,4,2                    // the end-of-day lines
                ham("BAZ GOT OFF AT THE WRONG STOP!")
                .byte $ff,$ff
cardm:          .byte 17,4,5
                ham("MATRON SENDS A FRESH PLASTER.")
                .byte $ff,$ff
sub0:           .byte 8,14,6                    // subjects
                ham("PLAYTIME")
                .byte $ff,$ff
sub2:           .byte 8,14,6
                ham("THE WAY HOME")
                .byte $ff,$ff
sub4:           .byte 8,14,6
                ham("CLASSROOM")
                .byte $ff,$ff
sub5:           .byte 8,14,6
                ham("DINNER")
                .byte $ff,$ff
com0:           .byte 19,4,6                    // Sir's remarks, for grades A to E
                ham(@"\"INSUFFERABLY GOOD.\"")
                .byte $ff,$ff
com1:           .byte 19,4,6
                ham(@"\"CLEVER. AND HE KNOWS IT.\"")
                .byte $ff,$ff
com2:           .byte 19,4,6
                ham(@"\"BRUISED BUT UNBOWED.\"")
                .byte $ff,$ff
com3:           .byte 19,4,6
                ham(@"\"SEE THE NURSE. AGAIN.\"")
                .byte $ff,$ff
com4:           .byte 19,4,6
                ham(@"\"STILL STANDING. SOMEHOW.\"")
                .byte $ff,$ff
boardt:         .byte 2,10,0                    // the honours board
                ham("HAMBLE COMPREHENSIVE")
                .byte $ff,4,13,2
                ham("HONOURS BOARD")
                .byte $ff,$ff
boardy:         .byte 19,11,0
                ham("YOUR MARKS")
                .byte $ff,$ff
boarde:         .byte 21,2,0
                ham("UP AND DOWN FOR LETTERS, FIRE TO SET")
                .byte $ff,$ff
boardf:         .byte 21,2,0
                ham("     FIRE FOR THE TITLE SCREEN      ")
                .byte $ff,$ff
subl:           .byte <sub0,<sub2,<sub2,<sub2,<sub4,<sub5  // subject for each stage
subh:           .byte >sub0,>sub2,>sub2,>sub2,>sub4,>sub5
coml:           .byte <com0,<com1,<com2,<com3,<com4  // remark for each grade
comh:           .byte >com0,>com1,>com2,>com3,>com4
riplo:          .fill 16, <(ripw+i*65)          // the ripple's sixteen ready-made waves, 65 bytes each (see ripple)
riphi:          .fill 16, >(ripw+i*65)
ripw:           .import binary "data/ripple.bin"
demo0:          .import binary "data/demo0.bin" // the classroom demo
demo1:          .import binary "data/demo1.bin" // the playground demo

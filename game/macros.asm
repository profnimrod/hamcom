// HamCom for the Commodore 64 - game/macros.asm - the three macros. Part of hamcom.asm.

// =================================================================================================
// Macros
// =================================================================================================

// -------------------------------------------------------------------------------------------------
// ham("TEXT") - text in the game's own character set
// The set begins at the space, so a character's code is its ASCII code less 32: A is 33, 0 is 16.
// -------------------------------------------------------------------------------------------------
.macro ham(text) {
                .fill text.size(), text.charAt(i) - $20
}

// -------------------------------------------------------------------------------------------------
// setirq(line, handler) - name the next raster interrupt
// The video chip will interrupt at "line", and irq will pass it on to "handler" (see "The interrupt chain").
// -------------------------------------------------------------------------------------------------
.macro setirq(line, handler) {
                lda #line
                sta $d012
                lda #<handler
                sta irqv
                lda #>handler
                sta irqv+1
}

// -------------------------------------------------------------------------------------------------
// region(map, row, rows) - redraw a strip of the playground
// Copies 40 columns of "rows" map rows to the screen from screen row "row" down, starting at map
// column Y. The map is 256 columns wide and Y simply wraps round it. The loop is unrolled by the
// assembler: every row gets its own lda/sta pair, and two columns are done on each pass.
// -------------------------------------------------------------------------------------------------
.macro region(map, row, rows) {
                ldx #0                          // X = screen column
region_c:
        .for (var r=0; r<rows; r++) {           // this column, every row of the strip
                lda map+r*256,y
                sta scr+(row+r)*40,x
        }
                iny
        .for (var r=0; r<rows; r++) {           // and the next column
                lda map+r*256,y
                sta scr+(row+r)*40+1,x
        }
                iny
                inx
                inx
                cpx #40
                bne region_c
}

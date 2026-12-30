// From ../generators/mkpic.py, which draws the picture: the cells of colour memory that the shimmer recolours (see fx).
// One bit for each cell of the first GROWS rows, 40 bits (five bytes) to a row, lowest bit first.
gmask:
                .byte $04,$00,$00,$00,$00
                .byte $7f,$ef,$fe,$ff,$ff
                .byte $11,$2d,$13,$44,$1a
                .byte $19,$35,$11,$44,$12
                .byte $91,$37,$10,$44,$02
                .byte $91,$34,$d3,$77,$2a
                .byte $91,$2c,$33,$1c,$6a
                .byte $c0,$00,$70,$00,$40
                .byte $e0,$00,$f0,$00,$00
                .byte $e0,$00,$f0,$00,$00
                .byte $60,$00,$60,$00,$00
                .byte $20,$00,$c0,$00,$00

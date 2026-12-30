// Where things are, and how big. These depend on how well the game packs, so build.py works the
// numbers out afresh each time and writes them into this file (the comments are left alone).
        .label ORG     = $0801                  // where the game begins in memory
        .label SPLIT   = $9100                  // where part A ends and part B begins
        .label START   = $080d                  // the game's first instruction
        .label PKA     = $4806                  // where packed part A sits while it is unpacked (the packed game is moved to end at $c000)
        .label PKB     = $d11a                  // where packed part B sits for the last second (moved to end at $fffa)
        .const PKLEN   = 30714                  // length of the packed game, both parts
        .const PKBLEN  = 12000                  // length of packed part B
        .label SCAN0   = $9120                  // the first byte the border stripes are read from (packed part B)
        .const RATE    = 6235                   // bytes of part A the unpacker may advance each tick of the tune, times 256
        .const BARLEN  = 120                    // notches in the progress bar
        .const BARSTEP = 292                    // bytes unpacked for each notch
        .label MSG     = $0400+12*40            // where the last second's message must sit: row 12 of the text screen

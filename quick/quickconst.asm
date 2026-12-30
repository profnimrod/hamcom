// made by build.py: where things are, and how big
        .label ORG     = $0801                  // where the game begins in memory
        .label START   = $080d                  // the game's first instruction
        .const PACKLEN = 29952                  // length of the packed game
        .label PACKTOP = $8b00                  // where it starts once it has been moved to the top of memory

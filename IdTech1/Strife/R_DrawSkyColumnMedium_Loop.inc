  // Invert Sky Texture if below horizont level
    LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;

    LDest^ := TRendererColumnDrawers.dc_source[LSpot];

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

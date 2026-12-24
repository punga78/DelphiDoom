  // Invert Sky Texture if below horizont level
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > 127 then
      LSpot := 127 - (LSpot and 127);

    LDest^ := TRendererColumnDrawers.dc_source[LSpot];

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

  // Invert Sky Texture if below horizont level
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > 199 then
      LSpot := 399 - LSpot;

    LDest^ := TRendererColumnDrawers.dc_source[LSpot];

    inc(LDest, LSwidth);
    inc(LFrac, LFracstep);

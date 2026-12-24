  // Invert Sky Texture if below horizont level
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > LAnd_mask then
      LSpot := LAnd_mask - (LSpot and LAnd_mask);

    LDestl^ := TRendererColumnDrawers.dc_source32[LSpot];

    LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);

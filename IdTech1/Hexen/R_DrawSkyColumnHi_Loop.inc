  // Invert Sky Texture if below horizont level
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > LSky_max then
      LSpot := LSky_sub - LSpot;

    LDestl^ := TRendererColumnDrawers.dc_source32[LSpot];

    LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);

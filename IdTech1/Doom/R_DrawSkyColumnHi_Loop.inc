  // Invert Sky Texture if below horizont level
    spot := Cardinal(frac) shr FRACBITS;
    if spot > and_mask then
      spot := and_mask - (spot and and_mask);

    destl^ := TRendererColumnDrawers.dc_source32[spot];

    destl := PCardinal(NativeInt(destl) + swidth);
    inc(frac, fracstep);

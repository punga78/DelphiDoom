  // Invert Sky Texture if below horizont level
    spot := Cardinal(frac) shr FRACBITS;
    if spot > 199 then
      spot := 399 - spot;

    dest^ := TRendererColumnDrawers.dc_source[spot];

    inc(dest, swidth);
    inc(frac, fracstep);

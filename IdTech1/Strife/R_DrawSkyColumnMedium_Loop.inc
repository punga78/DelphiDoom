  // Invert Sky Texture if below horizont level
    spot := (Cardinal(frac) shr FRACBITS) and 127;

    dest^ := TRendererColumnDrawers.dc_source[spot];

    inc(dest, swidth);
    inc(frac, fracstep);

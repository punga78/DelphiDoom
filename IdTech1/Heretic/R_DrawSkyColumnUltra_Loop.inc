  // Invert Sky Texture if below horizont level
    cfrac2 := frac and (FRACUNIT - 1);
    spot := Cardinal(frac) shr FRACBITS;
    if spot > and_mask then
    begin
      spot := and_mask - (spot and and_mask);
      c1 := TRendererColumnDrawers.dc_source32[spot];
      c2 := TRendererColumnDrawers.dc_source32[spot - 1];
      {$I ..\Base\R_ColorAverage.inc}
      destl^ := r + g shl 8 + b;
    end
    else
    begin
      c1 := TRendererColumnDrawers.dc_source32[spot];
      c2 := TRendererColumnDrawers.dc_source32[spot + 1];
      {$I ..\Base\R_ColorAverage.inc}
      destl^ := r + g shl 8 + b;
    end;

    destl := PCardinal(NativeInt(destl) + swidth);
    inc(frac, fracstep);

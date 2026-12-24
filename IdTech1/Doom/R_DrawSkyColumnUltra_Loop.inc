  // Invert Sky Texture if below horizont level
    LCfrac2 := LFrac and (FRACUNIT - 1);
    LSpot := Cardinal(LFrac) shr FRACBITS;
    if LSpot > LAnd_mask then
    begin
      LSpot := LAnd_mask - (LSpot and LAnd_mask);
      LC1 := TRendererColumnDrawers.dc_source32[LSpot];
      LC2 := TRendererColumnDrawers.dc_source32[LSpot - 1];
      {$I ..\Base\R_ColorAverage.inc}
      LDestl^ := LR + LG shl 8 + LB;
    end
    else
    begin
      LC1 := TRendererColumnDrawers.dc_source32[LSpot];
      LC2 := TRendererColumnDrawers.dc_source32[LSpot + 1];
      {$I ..\Base\R_ColorAverage.inc}
      LDestl^ := LR + LG shl 8 + LB;
    end;

    LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);

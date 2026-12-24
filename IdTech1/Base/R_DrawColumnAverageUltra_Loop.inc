    //  Average with the next pixel
    LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
    if LLightSpot <> LSpot then
    begin
      LLightSpot := LSpot;
      LC1 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[LSpot]];
      LSpot2 := (Cardinal(LSpot) + 1) and 127;
      LC2 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[LSpot2]];
    end;

    LCfrac2 := Cardinal(LFrac) and (FRACUNIT - 1);
    {$I R_ColorAverage.inc}
    LC3 := LR + LG shl 8 + LB;
    LC4 := LDestl^;
    {$I R_ColorMidAverage.inc}

    LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);

      LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
      if LSpot <> LLightSpot then
      begin
        LLightSpot := LSpot;
        LC3 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[LSpot]];
      end;
      LC4 := LDestl^;
      {$I R_ColorMidAverage.inc}

      LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
      inc(LFrac, LFracstep);

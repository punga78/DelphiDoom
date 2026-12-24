      LC3 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LC4 := LDestl^;
      {$I R_ColorMidAverage.inc}

      LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
      inc(LFrac, LFracstep);

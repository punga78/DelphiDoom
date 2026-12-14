      c3 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(LongWord(frac) shr FRACBITS) and 127]];
      c4 := destl^;
      {$I R_ColorMidAverage.inc}

      destl := PLongWord(NativeInt(destl) + swidth);
      inc(frac, fracstep);

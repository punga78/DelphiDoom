      c3 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(frac) shr FRACBITS) and 127]];
      c4 := destl^;
      {$I R_ColorMidAverage.inc}

      destl := PCardinal(NativeInt(destl) + swidth);
      inc(frac, fracstep);

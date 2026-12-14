      spot := (LongWord(frac) shr FRACBITS) and 127;
      if spot <> lspot then
      begin
        lspot := spot;
        c3 := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[spot]];
      end;
      c4 := destl^;
      {$I R_ColorMidAverage.inc}

      destl := PLongWord(NativeInt(destl) + swidth);
      inc(frac, fracstep);

      LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
      if LSpot <> LLastSpot then
      begin
        LLastSpot := LSpot;
        LSource := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[LSpot]];
      end;
      LBack := LDest^;
      {$I R_ColorFuzzAverage.inc}

      LDest := PCardinal(NativeInt(LDest) + LPitch);
      inc(LFrac, LFracStep);

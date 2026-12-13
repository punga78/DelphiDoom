      LSpot := (LongWord(LFrac) shr FRACBITS) and 127;
      if LSpot <> LLastSpot then
      begin
        LLastSpot := LSpot;
        LSource := dc_colormap32[dc_source[LSpot]];
      end;
      LBack := LDest^;
      {$I R_ColorFuzzAverage.inc}

      LDest := PLongWord(NativeInt(LDest) + LPitch);
      inc(LFrac, LFracStep);

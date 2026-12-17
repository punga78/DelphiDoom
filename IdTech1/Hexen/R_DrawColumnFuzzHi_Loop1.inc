      LSource := TRendererColumnDrawers.dc_colormap32[TRendererColumnDrawers.dc_source[(Cardinal(LFrac) shr FRACBITS) and 127]];
      LBack := LDest^;
      {$I R_ColorFuzzAverage.inc}

      LDest := PCardinal(NativeInt(LDest) + LPitch);
      inc(LFrac, LFracStep);

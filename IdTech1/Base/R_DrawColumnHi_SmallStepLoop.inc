    //  Average with the next column and next pixel
    LSpot := (Cardinal(LFrac) shr FRACBITS) and LAndMask;
    if LLightSpot = LSpot then
    begin
      LFraclimit2 := (Cardinal(LFrac) and not (FRACUNIT - 1)) + FRACUNIT;
      if LFraclimit2 > LFraclimit then
        LFraclimit2 := LFraclimit;
      while LFrac <= LFraclimit2 do
      begin
        LDestl^ := LLightDest;
        LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
        inc(LFrac, LFracstep);
      end;
    end
    else
    begin
      LLightSpot := LSpot;

      LC := TRendererColumnDrawers.dc_source32[LSpot];
{$IFDEF MASKEDCOLUMN}
      if LC <> 0 then
      begin
{$ENDIF}
{$IFDEF INVERSECOLORMAPS}
        LR1 := LC;
        LG1 := LC shr 8;
        LB1 := LC shr 16;
        LDestl^ := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];
{$ELSE}
      LDestl^ := LBfR[LC and $FF] + LBfG[(LC shr 8) and $FF] + LBfB[(LC shr 16) and $FF];
{$ENDIF}
{$IFDEF MASKEDCOLUMN}
      end;
{$ENDIF}

      LLightDest := LDestl^;

      LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
      inc(LFrac, LFracstep);

    end;


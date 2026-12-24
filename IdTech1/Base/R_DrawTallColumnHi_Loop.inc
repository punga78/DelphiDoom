    //  Average with the next column and next pixel
    LSpot := (Cardinal(LFrac) shr FRACBITS) mod LMod_height;
{$IFDEF SMALLSTEPOPTIMIZER}
    if LLightSpot = LSpot then
    begin
      LDestl^ := LLightDest;
      LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
      inc(LFrac, LFracstep);
    end
    else
    begin
      LLightSpot := LSpot;
{$ENDIF}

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
        LDestl^ := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];
{$ENDIF}
{$IFDEF MASKEDCOLUMN}
      end;
{$ENDIF}

{$IFDEF SMALLSTEPOPTIMIZER}
      LLightDest := LDestl^;
{$ENDIF}

      LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
      inc(LFrac, LFracstep);

{$IFDEF SMALLSTEPOPTIMIZER}
    end;
{$ENDIF}

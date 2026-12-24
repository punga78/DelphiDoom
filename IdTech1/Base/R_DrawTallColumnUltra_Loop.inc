      //  Average with the next column of 32 bit dc_source
      LSpot := (Cardinal(LFrac) shr FRACBITS) mod LMod_height;
      LCfrac2 := Cardinal(LFrac) and (FRACUNIT - 1);
      LC1 := TRendererColumnDrawers.dc_source32[LSpot];
{$IFDEF MASKEDCOLUMN}
      if LC1 <> 0 then
      begin
{$ENDIF}
        LR1 := LC1;
        LG1 := LC1 shr 8;
        LB1 := LC1 shr 16;
        LC2 := TRendererColumnDrawers.dc_source32[LSpot + 1];
        LR2 := LC2;
        LG2 := LC2 shr 8;
        LB2 := LC2 shr 16;

{$IFDEF INVERSECOLORMAPS}
        LFactor1 := FRACUNIT - 1 - LCfrac2;

        LR := ((LR2 * LCfrac2) + (LR1 * LFactor1));
        LG := ((LG2 * LCfrac2) + (LG1 * LFactor1));
        LB := ((LB2 * LCfrac2) + (LB1 * LFactor1));
        LR := 255 - (LR + LG + LB) div (FRACUNIT * 3);
        LDestl^ := LR + LR shl 8 + LR shl 16;

{$ELSE}
        LFactor1 := ((FRACUNIT - 1 - LCfrac2) * LFactor) shr FRACBITS;
        LFactor2 := (LCfrac2 * LFactor) shr FRACBITS;

{$IFDEF FOG}
        LR := ((LR2 * LFactor2) + (LR1 * LFactor1)) shr FRACBITS;
        LG := ((LG2 * LFactor2) + (LG1 * LFactor1)) shr FRACBITS;
        LB := ((LB2 * LFactor2) + (LB1 * LFactor1)) shr FRACBITS;
        LDestl^ := LBf_r[LR] + LBf_g[LG] + LBf_b[LB];
{$ELSE}
        LR := ((LR2 * LFactor2) + (LR1 * LFactor1)) shr FRACBITS;
        LG := ((LG2 * LFactor2) + (LG1 * LFactor1)) shr FRACBITS;
        LB := ((LB2 * LFactor2) + (LB1 * LFactor1)) shr FRACBITS;
        LDestl^ := LR + LG shl 8 + LB shl 16;
{$ENDIF}

{$ENDIF}

{$IFDEF MASKEDCOLUMN}
      end;
{$ENDIF}

      LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
      inc(LFrac, LFracstep);

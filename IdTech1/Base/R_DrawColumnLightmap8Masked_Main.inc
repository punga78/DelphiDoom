  LDest := @((TRendererDraw.ylookup[LYl]^)[TRendererDraw.columnofs[LX]]);
  LPitch := TGameDefState.SCREENWIDTH;
  for LY := LYl to LYh do
  begin
    LDb := LCache[LY];
    if LDb.pass = 0 then
    begin
      inc(LDest, LPitch);
      inc(LFrac, LFracstep);
      Continue;
    end;
    LDepth := LDb.depth;
    if (LOkself or (LDb.mo <> AParms.lightsourcemo)) and ((LDepth - LDbmin) <= LDbrange) then
    begin
      if LSeg <> LDb.seg then
      begin
        LSameseg := (LSeg = LDb.seg) and (LSeg <> nil);
        LSeg := LDb.seg;
        if LSeg <> nil then
          LSkip := TRendererMain.R_PointOnSegSide(AParms.lightsourcex, AParms.lightsourcey, LSeg)
        else
          LSkip := false;
      end;

      if not LSkip then
      begin
        if not LSameseg then
        begin
          LDfactor := LDepth - LScale;
          if LDfactor < 0 then
            LDfactor := ASM_CalcFactor(-LDfactor, LDbdmin)
          else
            LDfactor := ASM_CalcFactor(LDfactor, LDbdmax);
        end;

        if LDfactor > 0 then
        begin
          LFactor := TEngineFixedRoutines.FixedMulDiv256(LSource32[(Cardinal(LFrac) shr FRACBITS) and (LIGHTTEXTURESIZE - 1)], LDfactor);

          if LFactor > 0 then
          begin
            {$IFDEF DOOM_OR_STRIFE}
            LC := TVideoRoutines.cvideopal[LDest^];
            {$ELSE}
            LC := TVideoRoutines.curpal[LDest^];
            {$ENDIF}

            LRr := (LC shr 16) and $FF;
            {$IFDEF TBL_R}
            LRr := LRr + (LTbl_r[LRr] * LFactor) shr 16;
            {$ENDIF}
            LRr := LRr shr FASTTABLESHIFT;

            LGg := (LC shr 8) and $FF;
            {$IFDEF TBL_G}
            LGg := LGg + (LTbl_g[LGg] * LFactor) shr 16;
            {$ENDIF}
            LGg := LGg shr FASTTABLESHIFT;

            LBb := (LC) and $FF;
            {$IFDEF TBL_B}
            LBb := LBb + (LTbl_b[LBb] * LFactor) shr 16;
            {$ENDIF}
            LBb := LBb shr FASTTABLESHIFT;

            LDest^ := TRendererTrans8.approxcolorindexarray[LRr shl (16 - FASTTABLESHIFT - FASTTABLESHIFT) + LGg shl (8 - FASTTABLESHIFT) + LBb];
          end;

        {  Slower code:
            factor := FixedMul(dls, dfactor);
            if factor > 0 then
            begin
              r1 := FixedMul(r, factor);
              g1 := FixedMul(g, factor);
              b1 := FixedMul(b, factor);
              dest^ := R_FastApproxColorIndex(R_ColorLightAdd(curpal[dest^], r1, g1, b1));
            end; }

        end;
      end;

    end;
    inc(LDest, LPitch);
    inc(LFrac, LFracstep);
  end;

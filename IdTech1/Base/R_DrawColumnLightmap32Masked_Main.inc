  LDestb := @((TRendererDraw.ylookupl[LYl]^)[TRendererDraw.columnofs[LX]]);
  LPitch := TGameDefState.SCREENWIDTH * SizeOf(Cardinal);
  for LY := LYl to LYh do
  begin
    LDb := LCache[LY];
    if LDb.pass = 0 then
    begin
      inc(LDestb, LPitch);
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
            {$IFDEF TBL_B}
            LDestb^ := LDestb^ + (LTbl_b[LDestb^] * LFactor) shr 16;
            {$ENDIF}
            {$IFDEF TBL_G}
            PByteArray(LDestb)[1] := PByteArray(LDestb)[1] + (LTbl_g[PByteArray(LDestb)[1]] * LFactor) shr 16;
            {$ENDIF}
            {$IFDEF TBL_R}
            PByteArray(LDestb)[2] := PByteArray(LDestb)[2] + (LTbl_r[PByteArray(LDestb)[2]] * LFactor) shr 16;
            {$ENDIF}
          end;

        end;
      end;

    end;
    inc(LDestb, LPitch);
    inc(LFrac, LFracstep);
  end;

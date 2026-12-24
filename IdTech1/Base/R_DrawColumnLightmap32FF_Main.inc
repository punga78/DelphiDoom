  LDestb := @((TRendererDraw.ylookupl[AParms.dl_yl]^)[TRendererDraw.columnofs[LX]]);
  LPitch := TGameDefState.SCREENWIDTH * SizeOf(Cardinal);
  for LY := AParms.dl_yl to AParms.dl_yh do
  begin
    LDls := LSource32[(Cardinal(LFrac) shr FRACBITS) and (LIGHTTEXTURESIZE - 1)];
    if LDls <> 0 then
    begin
      LDb := TRendererZBuffer.R_ZBufferAt(LX, LY);
      LDepth := LDb.depth;
      if (LDepth - LDbmin) <= LDbrange then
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

        if not LSkip and (LSeg = nil) and (LDb.planeheightz < MAXINT) then
          if (AParms.lightplanez < 0) = (LDb.planeheightz < 0) then
            LSkip := LAbslightplanez > abs(LDb.planeheightz);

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
            LFactor := TEngineFixedRoutines.FixedMulDiv256(LDls, LDfactor);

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
    end;
    inc(LDestb, LPitch);
    inc(LFrac, LFracstep);
  end;

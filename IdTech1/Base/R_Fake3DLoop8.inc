      LY := LF3d_ylookup[LI];
      LIdx := TRendererDraw.viewwindowx + (LY + TRendererDraw.viewwindowy) * TGameDefState.SCREENWIDTH + AStart;
      LSrc := @TVideoDataRoutines.screens[SCN_FG][LIdx];
      TDelphiRoutines.memcpy(ABuffer, LSrc, LRange);
      LIdx := TRendererDraw.viewwindowx + (LI + TRendererDraw.viewwindowy) * TGameDefState.SCREENWIDTH + AStart;
      LDest := @TVideoDataRoutines.screens[SCN_FG][LIdx];
      LFracstep := LF3d.fracstep[LY];
      LFrac := LF3d.left[LY] * FRACUNIT + AStart * (LFracstep - FRACUNIT);
      if LFrac < 0 then
        LFrac := 0;
      LLimit := @PByteArray(LDest)[LRange];
      LLimit2 := PByte(NativeInt(LLimit) - 16);

      while NativeInt(LDest) < NativeInt(LLimit2) do
      begin
        LFb.byte1 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        LFb.byte2 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        LFb.byte3 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        LFb.byte4 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        PCardinal(LDest)^ := PCardinal(@LFb)^;
        Inc(LDest, 4);

        LFb.byte1 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        LFb.byte2 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        LFb.byte3 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        LFb.byte4 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        PCardinal(LDest)^ := PCardinal(@LFb)^;
        Inc(LDest, 4);

        LFb.byte1 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        LFb.byte2 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        LFb.byte3 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        LFb.byte4 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        PCardinal(LDest)^ := PCardinal(@LFb)^;
        Inc(LDest, 4);

        LFb.byte1 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        LFb.byte2 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        LFb.byte3 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        LFb.byte4 := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        PCardinal(LDest)^ := PCardinal(@LFb)^;
        Inc(LDest, 4);
      end;

      while NativeInt(LDest) < NativeInt(LLimit) do
      begin
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
      end;

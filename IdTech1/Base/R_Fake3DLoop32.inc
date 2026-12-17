      LY := LF3d_ylookup[LI];
      LIdx := TRendererDraw.viewwindowx + (LY + TRendererDraw.viewwindowy) * TGameDefState.SCREENWIDTH + AStart;
      LSrc := @TVideoDataRoutines.screen32[LIdx];
      TDelphiRoutines.memcpy(ABuffer, LSrc, LBsize);
      LIdx := TRendererDraw.viewwindowx + (LI + TRendererDraw.viewwindowy) * TGameDefState.SCREENWIDTH + AStart;
      LDest := @TVideoDataRoutines.screen32[LIdx];
      LFracstep := LF3d.fracstep[LY];
      LFrac := LF3d.left[LY] * FRACUNIT + AStart * (LFracstep - FRACUNIT);
      if LFrac < 0 then
        LFrac := 0;
      LLimit := @PLongWordArray(LDest)[LRange];
      LLimit2 := @PLongWordArray(LDest)[LRange - 16];

      while NativeInt(LDest) < NativeInt(LLimit2) do
      begin
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
      end;

      while NativeInt(LDest) < NativeInt(LLimit) do
      begin
        LDest^ := ABuffer[LFrac div FRACUNIT];
        LFrac := LFrac + LFracstep;
        Inc(LDest);
      end;

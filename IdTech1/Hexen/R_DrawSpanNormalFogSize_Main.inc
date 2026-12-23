    LXfrac := TRendererSpanRegisters.ds_xfrac;
    LYfrac := TRendererSpanRegisters.ds_yfrac;
    LXstep := TRendererSpanRegisters.ds_xstep;
    LYstep := TRendererSpanRegisters.ds_ystep;
{$IFNDEF NO_INLINE_LOOPS}
    while LCount >= 16 do
    begin
      {$I R_DrawSpanNormalFogSize_Loop4.inc}
      {$I R_DrawSpanNormalFogSize_Loop4.inc}
      {$I R_DrawSpanNormalFogSize_Loop4.inc}
      {$I R_DrawSpanNormalFogSize_Loop4.inc}
      LCount := LCount - 16;
    end;
    while LCount >= 4 do
    begin
      {$I R_DrawSpanNormalFogSize_Loop4.inc}
      LCount := LCount - 4;
    end;
{$ENDIF}

    for LI := 0 to LCount do
    begin
      {$I R_DrawSpanNormalFogSize_Loop.inc}
    end;

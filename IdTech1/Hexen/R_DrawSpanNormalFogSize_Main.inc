    xfrac := TRendererSpanRegisters.ds_xfrac;
    yfrac := TRendererSpanRegisters.ds_yfrac;
    xstep := TRendererSpanRegisters.ds_xstep;
    ystep := TRendererSpanRegisters.ds_ystep;
{$IFNDEF NO_INLINE_LOOPS}
    while count >= 16 do
    begin
      {$I R_DrawSpanNormalFogSize_Loop4.inc}
      {$I R_DrawSpanNormalFogSize_Loop4.inc}
      {$I R_DrawSpanNormalFogSize_Loop4.inc}
      {$I R_DrawSpanNormalFogSize_Loop4.inc}
      count := count - 16;
    end;
    while count >= 4 do
    begin
      {$I R_DrawSpanNormalFogSize_Loop4.inc}
      count := count - 4;
    end;
{$ENDIF}

    for i := 0 to count do
    begin
      {$I R_DrawSpanNormalFogSize_Loop.inc}
    end;

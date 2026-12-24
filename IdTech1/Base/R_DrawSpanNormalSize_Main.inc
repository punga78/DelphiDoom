    LXfrac := ds_xfrac;
    LYfrac := ds_yfrac;
    LXstep := ds_xstep;
    LYstep := ds_ystep;
{$IFNDEF NO_INLINE_LOOPS}
    while LCount >= 16 do
    begin
      {$I R_DrawSpanNormalSize_Loop4.inc}
      {$I R_DrawSpanNormalSize_Loop4.inc}
      {$I R_DrawSpanNormalSize_Loop4.inc}
      {$I R_DrawSpanNormalSize_Loop4.inc}
      LCount := LCount - 16;
    end;
    while LCount >= 4 do
    begin
      {$I R_DrawSpanNormalSize_Loop4.inc}
      LCount := LCount - 4;
    end;
{$ENDIF}

    while LCount >= 0 do
    begin
      {$I R_DrawSpanNormalSize_Loop.inc}
      dec(LCount);
    end;

{$IFDEF SCALE64x64}
    LXfrac := ds_xfrac;
    LYfrac := ds_yfrac;
    LXstep := ds_xstep;
    LYstep := ds_ystep;
{$ENDIF}
{$IFDEF SCALE128x128}
    LXfrac := ds_xfrac * 2;
    LYfrac := ds_yfrac * 2;
    LXstep := ds_xstep * 2;
    LYstep := ds_ystep * 2;
{$ENDIF}
{$IFDEF SCALE256x256}
    LXfrac := ds_xfrac * 4;
    LYfrac := ds_yfrac * 4;
    LXstep := ds_xstep * 4;
    LYstep := ds_ystep * 4;
{$ENDIF}
{$IFDEF SCALE512x512}
    LXfrac := ds_xfrac * 8;
    LYfrac := ds_yfrac * 8;
    LXstep := ds_xstep * 8;
    LYstep := ds_ystep * 8;
{$ENDIF}
{$IFNDEF NO_INLINE_LOOPS}
    while LCount >= 16 do
    begin
      {$I R_DrawSpanNormal_Loop4.inc}
      {$I R_DrawSpanNormal_Loop4.inc}
      {$I R_DrawSpanNormal_Loop4.inc}
      {$I R_DrawSpanNormal_Loop4.inc}
      LCount := LCount - 16;
    end;
    while LCount >= 4 do
    begin
      {$I R_DrawSpanNormal_Loop4.inc}
      LCount := LCount - 4;
    end;
{$ENDIF}

    for LI := 0 to LCount do
    begin
      {$I R_DrawSpanNormal_Loop.inc}
    end;

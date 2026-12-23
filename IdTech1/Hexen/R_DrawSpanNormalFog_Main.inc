{$IFDEF SCALE64x64}
    LXfrac := TRendererSpanRegisters.ds_xfrac;
    LYfrac := TRendererSpanRegisters.ds_yfrac;
    LXstep := TRendererSpanRegisters.ds_xstep;
    LYstep := TRendererSpanRegisters.ds_ystep;
{$ENDIF}
{$IFDEF SCALE128x128}
    LXfrac := TRendererSpanRegisters.ds_xfrac * 2;
    LYfrac := TRendererSpanRegisters.ds_yfrac * 2;
    LXstep := TRendererSpanRegisters.ds_xstep * 2;
    LYstep := TRendererSpanRegisters.ds_ystep * 2;
{$ENDIF}
{$IFDEF SCALE256x256}
    LXfrac := TRendererSpanRegisters.ds_xfrac * 4;
    LYfrac := TRendererSpanRegisters.ds_yfrac * 4;
    LXstep := TRendererSpanRegisters.ds_xstep * 4;
    LYstep := TRendererSpanRegisters.ds_ystep * 4;
{$ENDIF}
{$IFDEF SCALE512x512}
    LXfrac := TRendererSpanRegisters.ds_xfrac * 8;
    LYfrac := TRendererSpanRegisters.ds_yfrac * 8;
    LXstep := TRendererSpanRegisters.ds_xstep * 8;
    LYstep := TRendererSpanRegisters.ds_ystep * 8;
{$ENDIF}
{$IFNDEF NO_INLINE_LOOPS}
    while LCount >= 16 do
    begin
      {$I R_DrawSpanNormalFog_Loop4.inc}
      {$I R_DrawSpanNormalFog_Loop4.inc}
      {$I R_DrawSpanNormalFog_Loop4.inc}
      {$I R_DrawSpanNormalFog_Loop4.inc}
      LCount := LCount - 16;
    end;
    while LCount >= 4 do
    begin
      {$I R_DrawSpanNormalFog_Loop4.inc}
      LCount := LCount - 4;
    end;
{$ENDIF}

    for LI := 0 to LCount do
    begin
      {$I R_DrawSpanNormalFog_Loop.inc}
    end;

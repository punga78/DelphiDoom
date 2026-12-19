{$IFDEF SCALE64x64}
    xfrac := TRendererSpanRegisters.ds_xfrac;
    yfrac := TRendererSpanRegisters.ds_yfrac;
    xstep := TRendererSpanRegisters.ds_xstep;
    ystep := TRendererSpanRegisters.ds_ystep;
{$ENDIF}
{$IFDEF SCALE128x128}
    xfrac := TRendererSpanRegisters.ds_xfrac * 2;
    yfrac := TRendererSpanRegisters.ds_yfrac * 2;
    xstep := TRendererSpanRegisters.ds_xstep * 2;
    ystep := TRendererSpanRegisters.ds_ystep * 2;
{$ENDIF}
{$IFDEF SCALE256x256}
    xfrac := TRendererSpanRegisters.ds_xfrac * 4;
    yfrac := TRendererSpanRegisters.ds_yfrac * 4;
    xstep := TRendererSpanRegisters.ds_xstep * 4;
    ystep := TRendererSpanRegisters.ds_ystep * 4;
{$ENDIF}
{$IFDEF SCALE512x512}
    xfrac := TRendererSpanRegisters.ds_xfrac * 8;
    yfrac := TRendererSpanRegisters.ds_yfrac * 8;
    xstep := TRendererSpanRegisters.ds_xstep * 8;
    ystep := TRendererSpanRegisters.ds_ystep * 8;
{$ENDIF}
{$IFNDEF NO_INLINE_LOOPS}
    while count >= 16 do
    begin
      {$I R_DrawSpanNormalFog_Loop4.inc}
      {$I R_DrawSpanNormalFog_Loop4.inc}
      {$I R_DrawSpanNormalFog_Loop4.inc}
      {$I R_DrawSpanNormalFog_Loop4.inc}
      count := count - 16;
    end;
    while count >= 4 do
    begin
      {$I R_DrawSpanNormalFog_Loop4.inc}
      count := count - 4;
    end;
{$ENDIF}

    for i := 0 to count do
    begin
      {$I R_DrawSpanNormalFog_Loop.inc}
    end;

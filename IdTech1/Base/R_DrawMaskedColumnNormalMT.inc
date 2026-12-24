{$IFNDEF NO_INLINE_LOOPS}
  while LCount >= 16 do
  begin
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    LCount := LCount - 16;
  end;
  while LCount >= 4 do
  begin
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    LCount := LCount - 4;
  end;
{$ENDIF}

  LFraclimit := LFrac + LCount * LFracstep;

  while LFrac < LFraclimit do
  begin
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
  end;
  while LFrac <= LFraclimit do
  begin
    {$I R_DrawMaskedColumnNormalMT_Loop.inc}
  end;

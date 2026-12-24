{$IFNDEF NO_INLINE_LOOPS}
  while LCount >= 16 do
  begin
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    LCount := LCount - 16;
  end;
  while LCount >= 4 do
  begin
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    {$I R_DrawColumnAverageHi_Loop1.inc}
    LCount := LCount - 4;
  end;
{$ENDIF}

  for LI := 0 to LCount do
  begin
    {$I R_DrawColumnAverageHi_Loop1.inc}
  end;

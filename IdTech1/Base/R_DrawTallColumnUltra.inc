  if LFracstep < FRACUNIT then
  begin
{$IFNDEF NO_INLINE_LOOPS}
    while LCount >= 16 do
    begin
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      LCount := LCount - 16;
    end;
    while LCount >= 4 do
    begin
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
      LCount := LCount - 4;
    end;
{$ENDIF}

    LFraclimit := LFrac + LFracstep * LCount;
    while LFrac < LFraclimit do
    begin
      {$I R_DrawTallColumnUltra_Loop.inc}
      {$I R_DrawTallColumnUltra_Loop.inc}
    end;
    while LFrac <= LFraclimit do
    begin
      {$I R_DrawTallColumnUltra_Loop.inc}
    end;
  end
  else
  begin
  {$UNDEF SMALLSTEPOPTIMIZER}
{$IFNDEF NO_INLINE_LOOPS}
    while LCount >= 16 do
    begin
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      LCount := LCount - 16;
    end;
    while LCount >= 4 do
    begin
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
      LCount := LCount - 4;
    end;
{$ENDIF}

    LFraclimit := LFrac + LFracstep * LCount;
    while LFrac < LFraclimit do
    begin
      {$I R_DrawTallColumnHi_Loop.inc}
      {$I R_DrawTallColumnHi_Loop.inc}
    end;
    while LFrac <= LFraclimit do
    begin
      {$I R_DrawTallColumnHi_Loop.inc}
    end;
  end;

var
  LCount: integer;
  LDestl: PCardinal;
  LFrac: fixed_t;
  LFracstep: fixed_t;
  LFraclimit: fixed_t;
  LSpot: integer;
  LSwidth: integer;

  LR1, LG1, LB1: byte;
  LR2, LG2, LB2: byte;
  LC, LC1, LR, LG, LB: Cardinal;
  LFactor: integer;
  LAndMask: integer;
  LBfR: PIntegerArray;
  LBfG: PIntegerArray;
  LBfB: PIntegerArray;
begin
  LCount := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if LCount < 0 then
    exit;

  LDestl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  LFracstep := TRendererColumnDrawers.dc_iscale;
  LFrac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * LFracstep;

  if TRendererColumnDrawers.dc_texturefactorbits > 0 then
  begin
    LFracstep := LFracstep * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    LFrac := LFrac * (1 shl TRendererColumnDrawers.dc_texturefactorbits);
    LAndMask := 128 * (1 shl TRendererColumnDrawers.dc_texturefactorbits) - 1;
  end
  else
    LAndMask := 127;

  LSwidth := TGameDefState.SCREENWIDTH32PITCH;
  LFactor := TRendererColumnDrawers.dc_lightlevel;

  if LFactor >= 0 then
  begin
    TRendererPrecalc.R_GetPrecalc32Tables(LFactor, LBfR, LBfG, LBfB, TRendererColumnDrawers.dc_fog);  // JVAL: Mars fog sectors
    while LCount > 0 do
    begin
      LSpot := (Cardinal(LFrac) shr FRACBITS) and LAndMask;
      LC1 := LDestl^;

      // Color averaging
      LR1 := LC1;
      LG1 := LC1 shr 8;
      LB1 := LC1 shr 16;

      LC := TRendererColumnDrawers.dc_source32[LSpot];
      LR2 := LBfR[LC and $FF];
      LG2 := LBfR[(LC shr 8) and $FF];
      LB2 := LBfR[(LC shr 16) and $FF];

{$IFDEF ONE}
      LR := ((LR2 * (FRACUNIT div 4 - 1)) + (LR1 * (3 * (FRACUNIT div 4)))) shr FRACBITS;
      LG := ((LG2 * (FRACUNIT div 4 - 1)) + (LG1 * (3 * (FRACUNIT div 4)))) shr FRACBITS;
      LB := ((LB2 * (FRACUNIT div 4 - 1)) + (LB1 * (3 * (FRACUNIT div 4)))) and $FF0000;
{$ELSE}
      LR := ((LR2 * (3 * (FRACUNIT div 4))) + (LR1 * (FRACUNIT div 4 - 1))) shr FRACBITS;
      LG := ((LG2 * (3 * (FRACUNIT div 4))) + (LG1 * (FRACUNIT div 4 - 1))) shr FRACBITS;
      LB := ((LB2 * (3 * (FRACUNIT div 4))) + (LB1 * (FRACUNIT div 4 - 1))) and $FF0000;
{$ENDIF}

      LDestl^ := LR + LG shl 8 + LB;

      LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
      inc(LFrac, LFracstep);

      dec(LCount);
    end;

  end
  else
  begin
    {$DEFINE INVERSECOLORMAPS}
    {$UNDEF MASKEDCOLUMN}
    {$UNDEF SMALLSTEPOPTIMIZER}
    {$I ..\Base\R_DrawColumnHi.inc}
  end;
end;


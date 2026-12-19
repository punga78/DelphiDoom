var
  count: integer;
  i: integer;
  destl: PCardinal;
  frac: fixed_t;
  fracstep: fixed_t;
  spot: integer;
  swidth: integer;

  c: Cardinal;
  lfactor: fixed_t;
  r1, g1, b1: byte;
  r, g, b: Cardinal;
begin
  count := TRendererColumnDrawers.dc_yh - TRendererColumnDrawers.dc_yl;

  if count < 0 then
    exit;

  destl := @((TRendererDraw.ylookupl[TRendererColumnDrawers.dc_yl]^)[TRendererDraw.columnofs[TRendererColumnDrawers.dc_x]]);

  swidth := TGameDefState.SCREENWIDTH32PITCH;

  fracstep := TRendererColumnDrawers.dc_iscale;
  frac := TRendererColumnDrawers.dc_texturemid + (TRendererColumnDrawers.dc_yl - TRendererMain.centery) * fracstep;

  while count > 8 do
  begin
    //  Average with the next column and next pixel
    spot := (Cardinal(frac) shr FRACBITS) and 255;
    lfactor := TRendererColumnDrawers.dc_source32[spot];
    c := destl^;
    {$I R_ColorBoost.inc}
    destl^ := r + g shl 8 + b shl 16;
    destl := PCardinal(NativeInt(destl) + swidth);
    inc(frac, fracstep);

    //  Average with the next column and next pixel
    spot := (Cardinal(frac) shr FRACBITS) and 255;
    lfactor := TRendererColumnDrawers.dc_source32[spot];
    c := destl^;
    {$I R_ColorBoost.inc}
    destl^ := r + g shl 8 + b shl 16;
    destl := PCardinal(NativeInt(destl) + swidth);
    inc(frac, fracstep);

    //  Average with the next column and next pixel
    spot := (Cardinal(frac) shr FRACBITS) and 255;
    lfactor := TRendererColumnDrawers.dc_source32[spot];
    c := destl^;
    {$I R_ColorBoost.inc}
    destl^ := r + g shl 8 + b shl 16;
    destl := PCardinal(NativeInt(destl) + swidth);
    inc(frac, fracstep);

    //  Average with the next column and next pixel
    spot := (Cardinal(frac) shr FRACBITS) and 255;
    lfactor := TRendererColumnDrawers.dc_source32[spot];
    c := destl^;
    {$I R_ColorBoost.inc}
    destl^ := r + g shl 8 + b shl 16;
    destl := PCardinal(NativeInt(destl) + swidth);
    inc(frac, fracstep);

    //  Average with the next column and next pixel
    spot := (Cardinal(frac) shr FRACBITS) and 255;
    lfactor := TRendererColumnDrawers.dc_source32[spot];
    c := destl^;
    {$I R_ColorBoost.inc}
    destl^ := r + g shl 8 + b shl 16;
    destl := PCardinal(NativeInt(destl) + swidth);
    inc(frac, fracstep);

    //  Average with the next column and next pixel
    spot := (Cardinal(frac) shr FRACBITS) and 255;
    lfactor := TRendererColumnDrawers.dc_source32[spot];
    c := destl^;
    {$I R_ColorBoost.inc}
    destl^ := r + g shl 8 + b shl 16;
    destl := PCardinal(NativeInt(destl) + swidth);
    inc(frac, fracstep);

    //  Average with the next column and next pixel
    spot := (Cardinal(frac) shr FRACBITS) and 255;
    lfactor := TRendererColumnDrawers.dc_source32[spot];
    c := destl^;
    {$I R_ColorBoost.inc}
    destl^ := r + g shl 8 + b shl 16;
    destl := PCardinal(NativeInt(destl) + swidth);
    inc(frac, fracstep);

    //  Average with the next column and next pixel
    spot := (Cardinal(frac) shr FRACBITS) and 255;
    lfactor := TRendererColumnDrawers.dc_source32[spot];
    c := destl^;
    {$I R_ColorBoost.inc}
    destl^ := r + g shl 8 + b shl 16;
    destl := PCardinal(NativeInt(destl) + swidth);
    inc(frac, fracstep);

    count := count - 8;
  end;

  for i := 0 to count do
  begin
    //  Average with the next column and next pixel
    spot := (Cardinal(frac) shr FRACBITS) and 255;
    lfactor := TRendererColumnDrawers.dc_source32[spot];
    c := destl^;
    {$I R_ColorBoost.inc}
    destl^ := r + g shl 8 + b shl 16;
    destl := PCardinal(NativeInt(destl) + swidth);
    inc(frac, fracstep);
  end;
end;


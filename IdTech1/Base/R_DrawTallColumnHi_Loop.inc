    //  Average with the next column and next pixel
    spot := (Cardinal(frac) shr FRACBITS) mod mod_height;
{$IFDEF SMALLSTEPOPTIMIZER}
    if lspot = spot then
    begin
      destl^ := ldest;
      destl := PCardinal(NativeInt(destl) + swidth);
      inc(frac, fracstep);
    end
    else
    begin
      lspot := spot;
{$ENDIF}

      c := TRendererColumnDrawers.dc_source32[spot];
{$IFDEF MASKEDCOLUMN}
      if c <> 0 then
      begin
{$ENDIF}
{$IFDEF INVERSECOLORMAPS}
        r1 := c;
        g1 := c shr 8;
        b1 := c shr 16;
        destl^ := TRendererPrecalc.precal32_ic[r1 + g1 + b1];
{$ELSE}
        destl^ := bf_r[c and $FF] + bf_g[(c shr 8) and $FF] + bf_b[(c shr 16) and $FF];
{$ENDIF}
{$IFDEF MASKEDCOLUMN}
      end;
{$ENDIF}

{$IFDEF SMALLSTEPOPTIMIZER}
      ldest := destl^;
{$ENDIF}

      destl := PCardinal(NativeInt(destl) + swidth);
      inc(frac, fracstep);

{$IFDEF SMALLSTEPOPTIMIZER}
    end;
{$ENDIF}

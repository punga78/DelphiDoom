    fmod := (Cardinal(frac) and (FRACUNIT - 1)) * DC_HIRESFACTOR div FRACUNIT;
    spot := (Cardinal(frac) shr FRACBITS) and 127;
    spot2 := (Cardinal(spot) + 1) and 127;
    c := TRendererHires.hirestable[fmod, TRendererColumnDrawers.dc_source[spot], TRendererColumnDrawers.dc_source[spot2]];
{$IFDEF INVERSECOLORMAPS}
        r1 := c;
        g1 := c shr 8;
        b1 := c shr 16;
        destl^ := TRendererPrecalc.precal32_ic[r1 + g1 + b1];
{$ELSE}
    destl^ := bf_r[c and $FF] + bf_g[(c shr 8) and $FF] + bf_b[(c shr 16) and $FF];
{$ENDIF}

    destl := PCardinal(NativeInt(destl) + swidth);
    inc(frac, fracstep);

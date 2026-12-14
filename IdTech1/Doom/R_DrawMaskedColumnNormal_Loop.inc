    spot := (LongWord(frac) shr FRACBITS) and 127;
{$IFDEF CUSTOMCOLORMAP}
    c := TVideoRoutines.cvideopal[TRendererColumnDrawers.dc_source[spot]];
{$ELSE}
    c := TVideoRoutines.curpal[TRendererColumnDrawers.dc_source[spot]];
{$ENDIF}
{$IFDEF INVERSECOLORMAPS}
    r1 := c;
    g1 := c shr 8;
    b1 := c shr 16;
    destl^ := TRendererPrecalc.precal32_ic[r1 + g1 + b1];
{$ELSE}
    destl^ := bf_r[c and $FF] + bf_g[(c shr 8) and $FF] + bf_b[(c shr 16) and $FF];
{$ENDIF}

    destl := PLongWord(NativeInt(destl) + swidth);
    inc(frac, fracstep);

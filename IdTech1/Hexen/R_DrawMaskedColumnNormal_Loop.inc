    LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
    LC := TVideoRoutines.curpal[TRendererColumnDrawers.dc_source[LSpot]];
{$IFDEF INVERSECOLORMAPS}
    LR1 := LC;
    LG1 := LC shr 8;
    LB1 := LC shr 16;
    LDestl^ := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];
{$ELSE}
    {$I R_ColorLight.inc}
{$ENDIF}

    LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);

    LFmod := (Cardinal(LFrac) and (FRACUNIT - 1)) * DC_HIRESFACTOR div FRACUNIT;
    LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
    LSpot2 := (Cardinal(LSpot) + 1) and 127;
    LC := TRendererHires.hirestable[LFmod, TRendererColumnDrawers.dc_source[LSpot], TRendererColumnDrawers.dc_source[LSpot2]];
{$IFDEF INVERSECOLORMAPS}
        LR1 := LC;
        LG1 := LC shr 8;
        LB1 := LC shr 16;
        LDestl^ := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];
{$ELSE}
    LDestl^ := LBfR[LC and $FF] + LBfG[(LC shr 8) and $FF] + LBfB[(LC shr 16) and $FF];
{$ENDIF}

    LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);

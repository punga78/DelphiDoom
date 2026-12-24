    LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
{$IFDEF CUSTOMCOLORMAP}
    LC := TVideoRoutines.cvideopal[LDc_local[LSpot]];
{$ELSE}
    LC := TVideoRoutines.curpal[LDc_local[LSpot]];
{$ENDIF}
{$IFDEF INVERSECOLORMAPS}
    LR1 := LC;
    LG1 := LC shr 8;
    LB1 := LC shr 16;
    LDestl^ := TRendererPrecalc.precal32_ic[LR1 + LG1 + LB1];
{$ELSE}
    LDestl^ := LBf_r[LC and $FF] + LBf_g[(LC shr 8) and $FF] + LBf_b[(LC shr 16) and $FF];
{$ENDIF}

    LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);

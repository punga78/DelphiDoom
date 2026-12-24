    LSpot := (Cardinal(LFrac) shr FRACBITS) and 127;
{$IFDEF CUSTOMCOLORMAP}
    LC := TVideoRoutines.cvideopal[TRendererColumnDrawers.dc_source[LSpot]];
{$ELSE}
    LC := TVideoRoutines.curpal[TRendererColumnDrawers.dc_source[LSpot]];
{$ENDIF}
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

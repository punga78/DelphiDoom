    LCfrac2 := LFrac and (FRACUNIT - 1);
    LFactor1 := FRACUNIT - 1 - LCfrac2;
    LSpot := (Cardinal(LFrac) shr FRACBITS) and LAnd_mask;
    LC1 := TRendererColumnDrawers.dc_source32[LSpot];
    LC2 := TRendererColumnDrawers.dc_source32[LSpot + 1];
    {$I ..\Base\R_ColorAverage.inc}
    LDestl^ := LR + LG shl 8 + LB;

    LDestl := PCardinal(NativeInt(LDestl) + LSwidth);
    inc(LFrac, LFracstep);

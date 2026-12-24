  // Color averaging
  LR1 := LC1;
  LG1 := LC1 shr 8;
  LB1 := LC1 shr 16;
  LR2 := LC2;
  LG2 := LC2 shr 8;
  LB2 := LC2 shr 16;

  LFactor1 := FRACUNIT - 1 - LCfrac2;
  LR := ((LR2 * LCfrac2) + (LR1 * LFactor1)) shr FRACBITS;
  LG := ((LG2 * LCfrac2) + (LG1 * LFactor1)) shr FRACBITS;
  LB := ((LB2 * LCfrac2) + (LB1 * LFactor1)) and $FF0000;


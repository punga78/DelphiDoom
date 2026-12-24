  LR1 := LC;
  LG1 := LC shr 8;
  LB1 := LC shr 16;
  LR := (LR1 * LFactor) shr FRACBITS;
  LG := (LG1 * LFactor) shr FRACBITS;
  LB := (LB1 * LFactor) and $FF0000;

  LDestl^ := LR + LG shl 8 + LB;



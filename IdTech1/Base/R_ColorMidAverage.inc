  LR1 := LC3;
  LG1 := LC3 shr 8;
  LB1 := LC3 shr 16;
  LR2 := LC4;
  LG2 := LC4 shr 8;
  LB2 := LC4 shr 16;
  LR := (LR1 + LR2) shr 1;
  LG := (LG1 + LG2) shr 1;
  LB := (LB1 + LB2) shr 1;

  LDestl^ := LR + LG shl 8 + LB shl 16;


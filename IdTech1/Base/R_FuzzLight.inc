  LRed1 := LColor;
  LGreen1 := LColor shr 8;
  LBlue1 := LColor shr 16;
  LRed := LRed1 shr 3 * 7;
  LGreen := LGreen1 shr 3 * 7;
  LBlue := LBlue1 shr 3 * 7;

  LDest^ := LRed + LGreen shl 8 + LBlue shl 16;


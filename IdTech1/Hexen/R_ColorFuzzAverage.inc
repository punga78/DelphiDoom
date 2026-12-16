  LRed1 := LSource;
  LGreen1 := LSource shr 8;
  LBlue1 := LSource shr 16;
  LRed2 := LBack;
  LGreen2 := LBack shr 8;
  LBlue2 := LBack shr 16;
  LRed := Cardinal(LRed1 + LRed2 * 3) shr 2;
  LGreen := Cardinal(LGreen1 + LGreen2 * 3) shr 2;
  LBlue := Cardinal(LBlue1 + LBlue2 * 3) shr 2;

  LDest^ := LRed + LGreen shl 8 + LBlue shl 16;


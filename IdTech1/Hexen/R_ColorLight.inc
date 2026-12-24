  {$IFDEF FOG}
  LDestl^ := LBfR[LC and $FF] + LBfG[(LC shr 8) and $FF] + LBfB[(LC shr 16) and $FF];
  {$ELSE}
  LDestl^ := LBfR[LC and $FF] + LBfG[(LC shr 8) and $FF] + LBfB[(LC shr 16) and $FF];
  {$ENDIF}




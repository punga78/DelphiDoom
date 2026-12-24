{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the OpenGL texture buffers - the OLD routines          }
{                                                                              }
{  The text of gld_InitPalettedTextures, gld_SetTexturePalette,                }
{  gld_AddPatchToTexture(_UnTranslated), gld_RippleTransform,                  }
{  gld_AddFlatToTexture, gld_AddPatchForTransparencyCheck and the scan of      }
{  gld_CheckTextureTransparency of gl_tex.pas as they were before issue #177   }
{  (slice 5), with shims where they touched the engine (the zone memory, the   }
{  palette lump, the ripple table): the reference of the parity tests.         }
{  The pointer casts through Integer are the old ones: Win32 only.             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.OpenGl.OldTextureBuffers;

interface

type
  OldGLTexture = record
    realtexwidth: integer;
    realtexheight: integer;
    buffer_width: integer;
    buffer_height: integer;
  end;
  POldGLTexture = ^OldGLTexture;

  OldByteArray = array[0..MaxInt div 2] of byte;
  POldByteArray = ^OldByteArray;
  OldIntegerArray = array[0..MaxInt div 8] of integer;
  POldIntegerArray = ^OldIntegerArray;

var
  old_palmap: array[0..255] of byte;
  old_transparent_pal_index: integer;
  // the palette lump (V_ReadPalette) and the ripple row (r_defripple[ripple]) of the test
  old_playpal: POldByteArray;
  old_ripple: POldIntegerArray;

procedure Old_InitPalettedTextures;
procedure Old_SetTexturePalette(var APal: array of byte);
procedure Old_AddPatchToTexture_UnTranslated(AGltexture: POldGLTexture; ABuffer: POldByteArray;
  const APatch: pointer; AOriginx, AOriginy: integer; APaletted: boolean);
procedure Old_AddPatchToTexture(AGltexture: POldGLTexture; ABuffer: POldByteArray;
  const APatch: pointer; AOriginx, AOriginy: integer; ATrans: POldByteArray; APaletted: boolean);
procedure Old_RippleTransform(const ABuffer: pointer; const AW, AH: integer; const ABytepp: integer);
procedure Old_AddFlatToTexture(AGltexture: POldGLTexture; ABuffer: POldByteArray; const AFlat: POldByteArray;
  APaletted: boolean; const ARipple: boolean);
procedure Old_AddPatchForTransparencyCheck(AGltexture: POldGLTexture; ABuffer: POldByteArray;
  const APatch: pointer; AOriginx, AOriginy: integer);
/// <summary>The scan at the end of gld_CheckTextureTransparency</summary>
function Old_ScanTransparency(ABuffer: POldByteArray; ABufsize: integer): boolean;

implementation

type
  PCardinal = ^LongWord;
  PLongWordArray = ^TLongWordArray;
  TLongWordArray = array[0..MaxInt div 8] of LongWord;
  Pcolumn_t = ^column_t;
  column_t = packed record
    topdelta: byte;
    length: byte;
  end;
  Ppatch_t = ^patch_t;
  patch_t = packed record
    width: smallint;
    height: smallint;
    leftoffset: smallint;
    topoffset: smallint;
    columnofs: array[0..7] of integer;
  end;

function _SHL(const AX: integer; const ABits: integer): integer;
begin
  Result := AX shl ABits;
end;

procedure Old_InitPalettedTextures;
var
  LPlaypal: POldByteArray;
  LPal: array[0..255] of LongWord;
  LI, LJ: integer;
begin
  LPlaypal := old_playpal;
  for LI := 0 to 255 do
  begin
    LPal[LI] := _SHL(LPlaypal[LI * 3], 16) or _SHL(LPlaypal[LI * 3 + 1], 8) or LPlaypal[LI * 3 + 2];
    old_palmap[LI] := LI;
  end;
  old_transparent_pal_index := -1;
  for LI := 0 to 255 do
  begin
    for LJ := LI + 1 to 255 do
      if LPal[LI] = LPal[LJ] then
      begin
        old_transparent_pal_index := LJ;
        old_palmap[LJ] := LI;
        break;
      end;
    if old_transparent_pal_index >= 0 then
      break;
  end;
end;

// the old code wrote the transparent entry at index -1 when there was none: the test never asks for that
procedure Old_SetTexturePalette(var APal: array of byte);
var
  LPlaypal: POldByteArray;
  LPl, LPp: PCardinal;
  LI: integer;
begin
  LPlaypal := old_playpal;
  LPl := PCardinal(LPlaypal);
  LPp := PCardinal(@APal[0]);
  for LI := 0 to 255 do
  begin
    LPp^ := LPl^ or $FF000000;
    LPp := PCardinal(NativeInt(LPp) + 4);
    LPl := PCardinal(NativeInt(LPl) + 3);
  end;
  PLongWordArray(@APal[0])[old_transparent_pal_index] := 0;
end;

procedure Old_AddPatchToTexture_UnTranslated(AGltexture: POldGLTexture; ABuffer: POldByteArray;
  const APatch: pointer; AOriginx, AOriginy: integer; APaletted: boolean);
var
  LX, LY, LJ: integer;
  LXs, LXe: integer;
  LJs,LJe: integer;
  LColumn: Pcolumn_t;
  LSource: POldByteArray;
  LPos: integer;
  LPlaypal: POldByteArray;
  LSs: integer;
  LDelta, LPrevdelta: integer;
  LTallpatch: boolean;
  LP: Ppatch_t;
begin
  LP := Ppatch_t(APatch);
  if (not Assigned(AGltexture)) or (not Assigned(APatch)) then
    exit;

  LPlaypal := old_playpal;
  LXs := 0;
  LXe := LP.width;
  if (LXs + AOriginx) >= AGltexture.realtexwidth then
    exit;
  if (LXe + AOriginx) <= 0 then
    exit;
  if (LXs + AOriginx) < 0 then
    LXs := -AOriginx;
  if (LXe + AOriginx) > AGltexture.realtexwidth then
    LXe := LXe + AGltexture.realtexwidth - (LXe + AOriginx);
  for LX := LXs to LXe - 1 do
  begin
    LDelta := 0;
    LTallpatch := false;
    LColumn := Pcolumn_t(NativeInt(APatch) + LP.columnofs[LX]);
    while LColumn.topdelta <> 255 do
    begin
      LDelta := LDelta + LColumn.topdelta;
      LY := (LDelta + AOriginy);
      LJs := 0;
      LJe := LColumn.length;
      if (LJs + LY >= AGltexture.realtexheight) or (LJe + LY <= 0) then
      begin
        LColumn := Pcolumn_t(NativeInt(LColumn) + LColumn.length + 4);
        LDelta := 0;
        continue;
      end;
      if LJs + LY < 0 then
        LJs := -LY;
      if LJe + LY > AGltexture.realtexheight then
        LJe := LJe + AGltexture.realtexheight - (LJe + LY);
      LSource := POldByteArray(NativeInt(LColumn) + 3);
      if APaletted then
      begin
        LPos := (LJs + LY) * AGltexture.buffer_width + LX + AOriginx;
        LJ := LJs;
        while LJ < LJe do
        begin
          ABuffer[LPos] := old_palmap[LSource[LJ]];
          inc(LJ);
          LPos := LPos + AGltexture.buffer_width;
        end;
      end
      else
      begin
        LPos := 4 * ((LJs + LY) * AGltexture.buffer_width + LX + AOriginx);
        LJ := LJs;
        while LJ < LJe do
        begin
          LSs := LSource[LJ] * 3;
          ABuffer[LPos] := LPlaypal[LSs];
          ABuffer[LPos + 1] := LPlaypal[LSs + 1];
          ABuffer[LPos + 2] := LPlaypal[LSs + 2];
          ABuffer[LPos + 3] := 255;
          inc(LJ);
          LPos := LPos + 4 * AGltexture.buffer_width;
        end;
      end;
      if not LTallpatch then
      begin
        LPrevdelta := LColumn.topdelta;
        LColumn := Pcolumn_t(NativeInt(LColumn) + LColumn.length + 4);
        if LColumn.topdelta > LPrevdelta then
          LDelta := 0
        else
          LTallpatch := true;
      end
      else
        LColumn := Pcolumn_t(NativeInt(LColumn) + LColumn.length + 4);
    end;
  end;
end;

procedure Old_AddPatchToTexture(AGltexture: POldGLTexture; ABuffer: POldByteArray;
  const APatch: pointer; AOriginx, AOriginy: integer; ATrans: POldByteArray; APaletted: boolean);
var
  LX, LY, LJ: integer;
  LXs, LXe: integer;
  LJs,LJe: integer;
  LColumn: Pcolumn_t;
  LSource: POldByteArray;
  LPos: integer;
  LPlaypal: POldByteArray;
  LSs: integer;
  LDelta, LPrevdelta: integer;
  LTallpatch: boolean;
  LP: Ppatch_t;
begin
  LP := Ppatch_t(APatch);
  if (not Assigned(AGltexture)) or (not Assigned(APatch)) then
    exit;

  LPlaypal := old_playpal;
  LXs := 0;
  LXe := LP.width;
  if LXs + AOriginx >= AGltexture.realtexwidth then
    exit;
  if LXe + AOriginx <= 0 then
    exit;
  if LXs + AOriginx < 0 then
    LXs := -AOriginx;
  if LXe + AOriginx > AGltexture.realtexwidth then
    LXe := LXe + AGltexture.realtexwidth - (LXe + AOriginx);
  for LX := LXs to LXe - 1 do
  begin
    LDelta := 0;
    LTallpatch := false;
    LColumn := Pcolumn_t(NativeInt(APatch) + LP.columnofs[LX]);
    while LColumn.topdelta <> 255 do
    begin
      LDelta := LDelta + LColumn.topdelta;
      LY := (LDelta + AOriginy);
      LJs := 0;
      LJe := LColumn.length;
      if (LJs + LY >= AGltexture.realtexheight) or (LJe + LY <= 0) then
      begin
        LColumn := Pcolumn_t(NativeInt(LColumn) + LColumn.length + 4);
        LDelta := 0;
        continue;
      end;
      if LJs + LY < 0 then
        LJs := -LY;
      if LJe + LY > AGltexture.realtexheight then
        LJe := LJe + AGltexture.realtexheight - (LJe + LY);
      LSource := POldByteArray(NativeInt(LColumn) + 3);
      if APaletted then
      begin
        LPos := (LJs + LY) * AGltexture.buffer_width + LX + AOriginx;
        LJ := LJs;
        while LJ < LJe do
        begin
          ABuffer[LPos] := old_palmap[ATrans[LSource[LJ]]];
          inc(LJ);
          LPos := LPos + AGltexture.buffer_width;
        end;
      end
      else
      begin
        LPos := 4 * ((LJs + LY) * AGltexture.buffer_width + LX + AOriginx);
        LJ := LJs;
        while LJ < LJe do
        begin
          LSs := ATrans[LSource[LJ]] * 3;
          ABuffer[LPos] := LPlaypal[LSs];
          ABuffer[LPos + 1] := LPlaypal[LSs + 1];
          ABuffer[LPos + 2] := LPlaypal[LSs + 2];
          ABuffer[LPos + 3] := 255;
          inc(LJ);
          LPos := LPos + 4 * AGltexture.buffer_width;
        end;
      end;
      if not LTallpatch then
      begin
        LPrevdelta := LColumn.topdelta;
        LColumn := Pcolumn_t(NativeInt(LColumn) + LColumn.length + 4);
        if LColumn.topdelta > LPrevdelta then
          LDelta := 0
        else
          LTallpatch := true;
      end
      else
        LColumn := Pcolumn_t(NativeInt(LColumn) + LColumn.length + 4);
    end;
  end;
end;

procedure Old_RippleTransform(const ABuffer: pointer; const AW, AH: integer; const ABytepp: integer);
var
  LT: POldIntegerArray;
  LX, LY, LRx, LRy, LDx, LDy: integer;
  LNewbuf: POldByteArray;
  LSrcbuf: POldByteArray;

  procedure _transformpixel;
  var
    LNewp, LSrcp: integer;
  begin
    LSrcp := LRx + LRy * AW;
    LNewp := LX + LY * AW;
    if ABytepp = 1 then
    begin
      LNewbuf[LNewp] := LSrcbuf[LSrcp];
    end
    else if ABytepp = 4 then
    begin
      LNewp := LNewp * 4;
      LSrcp := LSrcp * 4;
      PCardinal(@LNewbuf[LNewp])^ := PCardinal(@LSrcbuf[LSrcp])^;
    end
    else if ABytepp = 3 then
    begin
      LNewp := LNewp * 3;
      LSrcp := LSrcp * 3;
      LNewbuf[LNewp] := LSrcbuf[LSrcp];
      LNewbuf[LNewp + 1] := LSrcbuf[LSrcp + 1];
      LNewbuf[LNewp + 2] := LSrcbuf[LSrcp + 2];
    end;
  end;

begin
  LT:= old_ripple;
  GetMem(LNewbuf, AW * AH * ABytepp);
  LSrcbuf := ABuffer;
  for LX := 0 to AW - 1 do
    for LY := 0 to AH - 1 do
    begin
      LDx := Round((LT[Round(LY * 128 / AH) and 127] / $10000) * AH / 64);
      LDy := Round((LT[Round(LX * 128 / AW) and 127] / $10000) * AW / 64);
      LRx := (LX + LDx) mod AW;
      while LRx < 0 do
        LRx := LRx + AW;
      while LRx >= AW do
        LRx := LRx - AW;
      LRy := (LY + LDy) mod AH;
      while LRy < 0 do
        LRy := LRy + AH;
      while LRy >= AH do
        LRy := LRy + AH;
      _transformpixel;
    end;
  Move(LNewbuf^, ABuffer^, AW * AH * ABytepp);
  FreeMem(LNewbuf);
end;

procedure Old_AddFlatToTexture(AGltexture: POldGLTexture; ABuffer: POldByteArray; const AFlat: POldByteArray;
  APaletted: boolean; const ARipple: boolean);
var
  LX, LY, LPos: integer;
  LYy: integer;
  LPlaypal: POldByteArray;
begin
  if (not Assigned(AGltexture)) or (not Assigned(AFlat)) then
    exit;

  if APaletted then
  begin
    for LY := 0 to AGltexture.realtexheight - 1 do
    begin
      LPos := LY * AGltexture.buffer_width;
      LYy := LY * AGltexture.realtexwidth;
      for LX := 0 to AGltexture.realtexwidth - 1 do
      begin
        ABuffer[LPos] := old_palmap[AFlat[LYy + LX]];
        inc(LPos);
      end;
    end;
    if ARipple then
      Old_RippleTransform(ABuffer, AGltexture.buffer_width, AGltexture.buffer_height, 1);
  end
  else
  begin
    LPlaypal := old_playpal;
    for LY := 0 to AGltexture.realtexheight - 1 do
    begin
      LPos := 4 * (LY * AGltexture.buffer_width);
      for LX := 0 to AGltexture.realtexwidth - 1 do
      begin
        LYy := AFlat[LY * AGltexture.realtexwidth + LX] * 3;
        ABuffer[LPos] := LPlaypal[LYy];
        ABuffer[LPos + 1] := LPlaypal[LYy + 1];
        ABuffer[LPos + 2] := LPlaypal[LYy + 2];
        ABuffer[LPos + 3] := 255;
        inc(LPos, 4);
      end;
    end;
    if ARipple then
      Old_RippleTransform(ABuffer, AGltexture.buffer_width, AGltexture.buffer_height, 4);
  end;
end;

procedure Old_AddPatchForTransparencyCheck(AGltexture: POldGLTexture; ABuffer: POldByteArray;
  const APatch: pointer; AOriginx, AOriginy: integer);
var
  LX, LY, LJ: integer;
  LXs, LXe: integer;
  LJs,LJe: integer;
  LColumn: Pcolumn_t;
  LPos: integer;
  LDelta, LPrevdelta: integer;
  LTallpatch: boolean;
  LP: Ppatch_t;
begin
  LP := Ppatch_t(APatch);
  LXs := 0;
  LXe := LP.width;
  if LXs + AOriginx >= AGltexture.realtexwidth then
    exit;
  if LXe + AOriginx <= 0 then
    exit;
  if LXs + AOriginx < 0 then
    LXs := -AOriginx;
  if LXe + AOriginx > AGltexture.realtexwidth then
    LXe := LXe + AGltexture.realtexwidth - (LXe + AOriginx);
  for LX := LXs to LXe - 1 do
  begin
    LDelta := 0;
    LTallpatch := false;
    LColumn := Pcolumn_t(NativeInt(APatch) + LP.columnofs[LX]);
    while LColumn.topdelta <> 255 do
    begin
      LDelta := LDelta + LColumn.topdelta;
      LY := (LDelta + AOriginy);
      LJs := 0;
      LJe := LColumn.length;
      if (LJs + LY >= AGltexture.realtexheight) or (LJe + LY <= 0) then
      begin
        LColumn := Pcolumn_t(NativeInt(LColumn) + LColumn.length + 4);
        LDelta := 0;
        continue;
      end;
      if LJs + LY < 0 then
        LJs := -LY;
      if LJe + LY > AGltexture.realtexheight then
        LJe := LJe + AGltexture.realtexheight - (LJe + LY);
      LPos := ((LJs + LY) * AGltexture.realtexwidth + LX + AOriginx);
      LJ := LJs;
      while LJ < LJe do
      begin
        ABuffer[LPos] := 255;
        inc(LJ);
        LPos := LPos + AGltexture.realtexwidth;
      end;
      if not LTallpatch then
      begin
        LPrevdelta := LColumn.topdelta;
        LColumn := Pcolumn_t(NativeInt(LColumn) + LColumn.length + 4);
        if LColumn.topdelta > LPrevdelta then
          LDelta := 0
        else
          LTallpatch := true;
      end
      else
        LColumn := Pcolumn_t(NativeInt(LColumn) + LColumn.length + 4);
    end;
  end;
end;

function Old_ScanTransparency(ABuffer: POldByteArray; ABufsize: integer): boolean;
var
  LPl: PCardinal;
  LSpot: integer;
  LI: integer;
begin
  result := false;
  if ABufsize > 3 then // JVAL: prevent extra small textures, unused ?
  begin
    LSpot := (ABufsize - 3) and (not 3);
    LPl := @ABuffer[LSpot];
    for LI := 0 to (LSpot shr 2) - 1 do
    begin
      if LPl^ <> $FFFFFFFF then
      begin
        result := true;
        break;
      end;
      dec(LPl);
    end;

    for LI := LSpot to ABufsize - 1 do
    begin
      if ABuffer[LI] <> 255 then
      begin
        result := true;
        break;
      end;
    end;
  end
  else
  begin
    for LI := 0 to ABufsize - 1 do
    begin
      if ABuffer[LI] <> 255 then
      begin
        result := true;
        break;
      end;
    end;
  end;
end;

end.

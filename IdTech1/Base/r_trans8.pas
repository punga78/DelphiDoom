//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_trans8;

// Description
// Transparency for 8 bit color modes

interface

uses
  d_delphi,
  m_fixed;

type
  trans8table_t = packed array[0..$FFFF] of byte;
  Ptrans8table_t = ^trans8table_t;

const
  NUMTRANS8TABLES = 8; // Actual tables are NUMTRANS8TABLES + 1

//==============================================================================
//
// R_FastApproxColorIndex
//
//==============================================================================

//==============================================================================
//
// R_FastApproxColorIndex
//
//==============================================================================

const
  FASTTABLESHIFT = 3;
  FASTTABLEBIT = 1 shl FASTTABLESHIFT;
  FASTTABLECHANNEL = 256 div FASTTABLEBIT;
  FASTTABLESIZE = FASTTABLECHANNEL * FASTTABLECHANNEL * FASTTABLECHANNEL;

type
  approxcolorindexarray_t = array[0..FASTTABLESIZE - 1] of byte;
  Papproxcolorindexarray_t = ^approxcolorindexarray_t;

type
  approxparms_t = record
    pal: PByteArray;
    id: integer;
  end;
  Papproxparms_t = ^approxparms_t;

type
  /// <summary>
  ///   The 8 bit transparency and approximate colour tables as static methods (issue #266)
  /// </summary>
  TRendererTrans8 = class sealed
  public
    class var
      trans8tablescalced: boolean;
      trans8tables: array[0..NUMTRANS8TABLES] of Ptrans8table_t;
      additive8tables: array[0..NUMTRANS8TABLES] of Ptrans8table_t;
      subtractive8tables: array[0..NUMTRANS8TABLES] of Ptrans8table_t;
      averagetrans8table: Ptrans8table_t;
      curtrans8table: Ptrans8table_t;
      curadd8table: Ptrans8table_t;
      cursubtract8table: Ptrans8table_t;
      approxcolorindexarray: Papproxcolorindexarray_t;
  strict private
    class function R_GetPaletteHash(const AP: PLongWordArray): Cardinal; static;
    class procedure R_ExpandPalette(const AInpal: PByteArray; const AOutpal: PLongWordArray; const AGamma: integer); static;
    class function R_MakeTrans8_thr(APal: PByteArray): Integer; stdcall; static;
    class function R_MakeAdd8_thr(APal: PByteArray): Integer; stdcall; static;
    class function R_MakeSub8_thr(APal: PByteArray): Integer; stdcall; static;
    class function R_MakeApprox_thr(AParms: Papproxparms_t): Integer; stdcall; static;
    class function R_PaletteEquals(const AP1, AP2: PLongWordArray): Boolean; static;
  public
    //==============================================================================
    //
    // R_InitTransparency8Tables
    //
    //==============================================================================
    /// <summary>Builds the 8 bit transparency tables.</summary>
    class procedure R_InitTransparency8Tables; static;
    //==============================================================================
    //
    // R_FreeTransparency8Tables
    //
    //==============================================================================
    /// <summary>Frees the 8 bit transparency tables.</summary>
    class procedure R_FreeTransparency8Tables; static;
    //==============================================================================
    //
    // R_GetTransparency8table
    //
    //==============================================================================
    /// <summary>Returns the translucency table of the nearest factor.</summary>
    class function R_GetTransparency8table(const AFactor: fixed_t = FRACUNIT div 2): Ptrans8table_t; static;
    //==============================================================================
    //
    // R_GetAdditive8table
    //
    //==============================================================================
    /// <summary>Returns the additive table of the nearest factor.</summary>
    class function R_GetAdditive8table(const AFactor: fixed_t = FRACUNIT div 2): Ptrans8table_t; static;
    //==============================================================================
    //
    // R_GetSubtractive8table
    //
    //==============================================================================
    /// <summary>Returns the subtractive table of the nearest factor.</summary>
    class function R_GetSubtractive8table(const AFactor: fixed_t = FRACUNIT div 2): Ptrans8table_t; static;
    //==============================================================================
    //
    // R_Calc8bitTables
    //
    //==============================================================================
    /// <summary>Selects or computes the approximate colour tables of the current palette.</summary>
    class procedure R_Calc8bitTables; static;
  end;

implementation

uses
  i_system,
  mt_utils,
  r_hires,
  v_video,
  w_wad,
  z_zone;

type
  approxcolorstructitem_t = record
    hash: array[0..GAMMASIZE - 1] of Cardinal;
    palette: array[0..GAMMASIZE - 1] of array[0..255] of Cardinal;
    table: array[0..GAMMASIZE - 1] of approxcolorindexarray_t;
  end;
  approxcolorstructitem_tArray = array[0..$FF] of approxcolorstructitem_t;
  Papproxcolorstructitem_tArray = ^approxcolorstructitem_tArray;

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererTrans8Data = class sealed
  public
    class var
      numapproxcolorstructitem: integer;
      approxcolorstruct: Papproxcolorstructitem_tArray;
      currpalettehash: Cardinal;
      last8pal: array[0..255] of Cardinal;
      overflowapproxcolorindexarray: approxcolorindexarray_t;
  end;

//==============================================================================
//
// R_GetPaletteHash
//
//==============================================================================
class function TRendererTrans8.R_GetPaletteHash(const AP: PLongWordArray): Cardinal;
var
  LI: integer;
begin
  result := AP[0];
  for LI := 1 to 255 do
    result := result xor (AP[LI] and $FFFFFF);
end;

//==============================================================================
//
// R_ExpandPalette
//
//==============================================================================
class procedure TRendererTrans8.R_ExpandPalette(const AInpal: PByteArray; const AOutpal: PLongWordArray; const AGamma: integer);
var
  LDest: PLongWord;
  LSrc: PByteArray;
begin
  LSrc := @AInpal[0];
  LDest := @AOutpal[0];
  while LSrc <> @AInpal[256 * 3] do
  begin
    LDest^ := (Cardinal(TVideoRoutines.gammatable[AGamma][LSrc[0]]) shl 16) or
             (Cardinal(TVideoRoutines.gammatable[AGamma][LSrc[1]]) shl 8) or
             (Cardinal(TVideoRoutines.gammatable[AGamma][LSrc[2]]));
    inc(LDest);
    LSrc := @LSrc[3];
  end;
end;

//==============================================================================
//
// R_MakeTrans8_thr
//
//==============================================================================
class function TRendererTrans8.R_MakeTrans8_thr(APal: PByteArray): Integer; stdcall;
var
  LPalL: array[0..255] of Cardinal; // Longword palette indexes
  LI, LJ, LK: integer;
  LFactor: fixed_t;
  LC1: Cardinal;
  LC: Cardinal;
  LPtrans8: PByte;
begin
  R_ExpandPalette(APal, @LPalL, 0);

  for LI := 0 to NUMTRANS8TABLES do
  begin
    trans8tables[LI] := TDelphiRoutines.malloc(SizeOf(trans8table_t));
    LPtrans8 := PByte(trans8tables[LI]);
    LFactor := LI * (FRACUNIT div NUMTRANS8TABLES);
    for LJ := 0 to 255 do
    begin
      LC1 := LPalL[LJ];
      for LK := 0 to 255 do
      begin
        LC := TRendererHires.R_ColorAverage(LPalL[LK], LC1, LFactor);
        LPtrans8^ := TVideoRoutines.V_FindAproxColorIndex(@LPalL, LC) and $FF;
        inc(LPtrans8);
      end;
    end;
  end;

  averagetrans8table := trans8tables[NUMTRANS8TABLES div 2];

  Result := 0;
end;

//==============================================================================
//
// R_MakeAdd8_thr
//
//==============================================================================
class function TRendererTrans8.R_MakeAdd8_thr(APal: PByteArray): Integer; stdcall;
var
  LPalL: array[0..255] of Cardinal; // Longword palette indexes
  LI, LJ, LK: integer;
  LC1: Cardinal;
  LC: Cardinal;
  LPtrans8: PByte;
  LR, LG, LB: Cardinal;
begin
  R_ExpandPalette(APal, @LPalL, 0);

  for LI := 0 to NUMTRANS8TABLES do
  begin
    additive8tables[LI] := TDelphiRoutines.malloc(SizeOf(trans8table_t));
    LPtrans8 := PByte(additive8tables[LI]);
    for LJ := 0 to 255 do
    begin
      LC1 := LPalL[LJ];
      LR := ((LC1 and $FF) * Cardinal(LI) * (FRACUNIT div NUMTRANS8TABLES)) div FRACUNIT;
      if LR > 255 then
        LR := 255;
      LG := (((LC1 shr 8) and $FF) * Cardinal(LI) * (FRACUNIT div NUMTRANS8TABLES)) div FRACUNIT;
      if LG > 255 then
        LG := 255;
      LB := (((LC1 shr 16) and $FF) * Cardinal(LI) * (FRACUNIT div NUMTRANS8TABLES)) div FRACUNIT;
      if LB > 255 then
        LB := 255;
      LC1 := LR + LG shl 8 + LB shl 16;
      for LK := 0 to 255 do
      begin
        LC := TRendererHires.R_ColorAdd(LPalL[LK], LC1);
        if (LI = 0) or (LI = 8) then
          LPtrans8^ := TVideoRoutines.V_FindAproxColorIndex(@LPalL, LC) and $FF
        else
          LPtrans8^ := TVideoRoutines.V_FindAproxColorIndexExcluding(@LPalL, LC, 0, 255, LK) and $FF;
        inc(LPtrans8);
      end;
    end;
  end;

  Result := 0;
end;

//==============================================================================
//
// R_MakeSub8_thr
//
//==============================================================================
class function TRendererTrans8.R_MakeSub8_thr(APal: PByteArray): Integer; stdcall;
var
  LPalL: array[0..255] of Cardinal; // Longword palette indexes
  LI, LJ, LK: integer;
  LC1: Cardinal;
  LC: Cardinal;
  LPtrans8: PByte;
  LR, LG, LB: Cardinal;
begin
  R_ExpandPalette(APal, @LPalL, 0);

  for LI := 0 to NUMTRANS8TABLES do
  begin
    subtractive8tables[LI] := TDelphiRoutines.malloc(SizeOf(trans8table_t));
    LPtrans8 := PByte(subtractive8tables[LI]);
    for LJ := 0 to 255 do
    begin
      LC1 := LPalL[LJ];
      LR := ((LC1 and $FF) * Cardinal(LI) * (FRACUNIT div NUMTRANS8TABLES)) div FRACUNIT;
      if LR > 255 then
        LR := 255;
      LG := (((LC1 shr 8) and $FF) * Cardinal(LI) * (FRACUNIT div NUMTRANS8TABLES)) div FRACUNIT;
      if LG > 255 then
        LG := 255;
      LB := (((LC1 shr 16) and $FF) * Cardinal(LI) * (FRACUNIT div NUMTRANS8TABLES)) div FRACUNIT;
      if LB > 255 then
        LB := 255;
      LC1 := LR + LG shl 8 + LB shl 16;
      for LK := 0 to 255 do
      begin
        LC := TRendererHires.R_ColorSubtract(LPalL[LK], LC1);
        if (LI = 0) or (LI = 8) then
          LPtrans8^ := TVideoRoutines.V_FindAproxColorIndex(@LPalL, LC) and $FF
        else
          LPtrans8^ := TVideoRoutines.V_FindAproxColorIndexExcluding(@LPalL, LC, 0, 255, LK) and $FF;
        inc(LPtrans8);
      end;
    end;
  end;

  Result := 0;
end;

//==============================================================================
//
// R_MakeApprox_thr
//
//==============================================================================
class function TRendererTrans8.R_MakeApprox_thr(AParms: Papproxparms_t): Integer; stdcall;
var
  LPal: PByteArray;
  LI: integer;
  LGamma: integer;
  LPtrans8: PByte;
  LR, LG, LB: Cardinal;
  LPalL: PLongWordArray;
begin
  LPal := AParms.pal;
  LGamma := AParms.id;
  for LI := 0 to TRendererTrans8Data.numapproxcolorstructitem - 1 do
  begin
    LPalL := @TRendererTrans8Data.approxcolorstruct[LI].palette[LGamma];
    R_ExpandPalette(@LPal[LI * 768], LPalL, LGamma);
    TRendererTrans8Data.approxcolorstruct[LI].hash[LGamma] := R_GetPaletteHash(LPalL);

    LPtrans8 := @TRendererTrans8Data.approxcolorstruct[LI].table[LGamma];
    for LR := 0 to FASTTABLECHANNEL - 1 do
      for LG := 0 to FASTTABLECHANNEL - 1 do
        for LB := 0 to FASTTABLECHANNEL - 1 do
        begin
          LPtrans8^ := TVideoRoutines.V_FindAproxColorIndex(LPalL,
                          LR shl (16 + FASTTABLESHIFT) + LG shl (8 + FASTTABLESHIFT) + LB shl FASTTABLESHIFT +
                          // extra parenthesis help the compiler to precalc the whole expresion below
                          (((1 shl FASTTABLESHIFT) shr 1) shl 16 + ((1 shl FASTTABLESHIFT) shr 1) shl 8 + ((1 shl FASTTABLESHIFT) shr 1))
                    ) and $FF;
          inc(LPtrans8);
        end;
  end;

  Result := 0;
end;

//==============================================================================
//
// R_InitTransparency8Tables
//
//==============================================================================
class procedure TRendererTrans8.R_InitTransparency8Tables;
var
  LPal: PByteArray; // Palette lump data
  LLump: integer;
  LR1, LR2, LR3, LR4, LR5: approxparms_t;
begin
  if trans8tablescalced then
    exit;

// Expand WAD palette to longword values
  LLump := TWadRoutines.W_GetNumForName('PLAYPAL');
  TRendererTrans8Data.numapproxcolorstructitem := TWadRoutines.W_LumpLength(LLump) div 768;
  TRendererTrans8Data.approxcolorstruct := TDelphiRoutines.mallocz(TRendererTrans8Data.numapproxcolorstructitem * SizeOf(approxcolorstructitem_t));

  LPal := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
  LR1.pal := LPal;
  LR1.id := 0;
  LR2.pal := LPal;
  LR2.id := 1;
  LR3.pal := LPal;
  LR3.id := 2;
  LR4.pal := LPal;
  LR4.id := 3;
  LR5.pal := LPal;
  LR5.id := 4;

  if TSystemRoutines.usemultithread then
    TWorkerRoutines.MT_Execute(
      @R_MakeTrans8_thr, LPal,
      @R_MakeAdd8_thr, LPal,
      @R_MakeSub8_thr, LPal,
      @R_MakeApprox_thr, @LR1,
      @R_MakeApprox_thr, @LR2,
      @R_MakeApprox_thr, @LR3,
      @R_MakeApprox_thr, @LR4,
      @R_MakeApprox_thr, @LR5
    )
  else
  begin
    R_MakeTrans8_thr(LPal);
    R_MakeAdd8_thr(LPal);
    R_MakeSub8_thr(LPal);
    R_MakeApprox_thr(@LR1);
    R_MakeApprox_thr(@LR2);
    R_MakeApprox_thr(@LR3);
    R_MakeApprox_thr(@LR4);
    R_MakeApprox_thr(@LR5);
  end;

  approxcolorindexarray := @TRendererTrans8Data.approxcolorstruct[0].table[0];
  TRendererTrans8Data.currpalettehash := TRendererTrans8Data.approxcolorstruct[0].hash[0];

  TZoneRoutines.Z_ChangeTag(LPal, PU_CACHE);
  trans8tablescalced := true;
end;

//==============================================================================
//
// R_FreeTransparency8Tables
//
//==============================================================================
class procedure TRendererTrans8.R_FreeTransparency8Tables;
var
  LI: integer;
begin
  for LI := 0 to NUMTRANS8TABLES do
  begin
    TDelphiRoutines.memfree(pointer(trans8tables[LI]), SizeOf(trans8table_t));
    TDelphiRoutines.memfree(pointer(additive8tables[LI]), SizeOf(trans8table_t));
    TDelphiRoutines.memfree(pointer(subtractive8tables[LI]), SizeOf(trans8table_t));
  end;

  TDelphiRoutines.memfree(pointer(TRendererTrans8Data.approxcolorstruct), TRendererTrans8Data.numapproxcolorstructitem * SizeOf(approxcolorstructitem_t));

  averagetrans8table := nil;

  trans8tablescalced := false;

end;

//==============================================================================
//
// R_GetTransparency8table
//
//==============================================================================
class function TRendererTrans8.R_GetTransparency8table(const AFactor: fixed_t = FRACUNIT div 2): Ptrans8table_t;
var
  LIdx: integer;
begin
  LIdx := (AFactor * NUMTRANS8TABLES) div FRACUNIT;
  if LIdx < 0 then
    result := trans8tables[0]
  else if LIdx > NUMTRANS8TABLES then
    result := trans8tables[NUMTRANS8TABLES]
  else
    result := trans8tables[LIdx];
end;

//==============================================================================
//
// R_GetAdditive8table
//
//==============================================================================
class function TRendererTrans8.R_GetAdditive8table(const AFactor: fixed_t = FRACUNIT div 2): Ptrans8table_t;
var
  LIdx: integer;
begin
  LIdx := (AFactor * NUMTRANS8TABLES) div FRACUNIT;
  if LIdx < 0 then
    result := additive8tables[0]
  else if LIdx > NUMTRANS8TABLES then
    result := additive8tables[NUMTRANS8TABLES]
  else
    result := additive8tables[LIdx];
end;

//==============================================================================
//
// R_GetSubtractive8table
//
//==============================================================================
class function TRendererTrans8.R_GetSubtractive8table(const AFactor: fixed_t = FRACUNIT div 2): Ptrans8table_t;
var
  LIdx: integer;
begin
  LIdx := (AFactor * NUMTRANS8TABLES) div FRACUNIT;
  if LIdx < 0 then
    result := subtractive8tables[0]
  else if LIdx > NUMTRANS8TABLES then
    result := subtractive8tables[NUMTRANS8TABLES]
  else
    result := subtractive8tables[LIdx];
end;

//==============================================================================
//
// R_PaletteEquals
//
//==============================================================================
class function TRendererTrans8.R_PaletteEquals(const AP1, AP2: PLongWordArray): Boolean;
var
  LI: integer;
begin
  for LI := 0 to 255 do
    if AP1[LI] <> AP2[LI] then
    begin
      Result := False;
      Exit;
    end;

  Result := True;
end;

//==============================================================================
//
// R_Calc8bitTables
//
//==============================================================================
class procedure TRendererTrans8.R_Calc8bitTables;
var
  LI: integer;
  LPtrans8: PByte;
  LR, LG, LB: Cardinal;
  LPal: PLongWordArray;
  LChanged: integer;
begin
  if TRendererHires.videomode = vm32bit then
    exit;

{$IFDEF DOOM_OR_STRIFE}
  LPal := @TVideoRoutines.cvideopal;
{$ELSE}
  LPal := @TVideoRoutines.curpal;
{$ENDIF}

  LChanged := -1;
  for LI := 0 to 255 do
    if LPal[LI] <> TRendererTrans8Data.last8pal[LI] then
    begin
      LChanged := LI;
      break;
    end;

  if LChanged < 0 then
    exit;

  for LI := LChanged to 255 do
    TRendererTrans8Data.last8pal[LI] := LPal[LI];

  TRendererTrans8Data.currpalettehash := R_GetPaletteHash(LPal);

  for LI := 0 to TRendererTrans8Data.numapproxcolorstructitem - 1 do
    if TRendererTrans8Data.currpalettehash = TRendererTrans8Data.approxcolorstruct[LI].hash[TVideoRoutines.usegamma] then
      if R_PaletteEquals(LPal, @TRendererTrans8Data.approxcolorstruct[LI].palette[TVideoRoutines.usegamma]) then
      begin
        approxcolorindexarray := @TRendererTrans8Data.approxcolorstruct[LI].table[TVideoRoutines.usegamma];
        exit;
      end;

  approxcolorindexarray := @TRendererTrans8Data.overflowapproxcolorindexarray;

  LPtrans8 := @approxcolorindexarray[0];
  for LR := 0 to FASTTABLECHANNEL - 1 do
    for LG := 0 to FASTTABLECHANNEL - 1 do
      for LB := 0 to FASTTABLECHANNEL - 1 do
      begin
        LPtrans8^ := TVideoRoutines.V_FindAproxColorIndex(LPal,
                          LR shl (16 + FASTTABLESHIFT) + LG shl (8 + FASTTABLESHIFT) + LB shl FASTTABLESHIFT +
                          // extra parenthesis help the compiler to precalc the whole expresion below
                          (((1 shl FASTTABLESHIFT) shr 1) shl 16 + ((1 shl FASTTABLESHIFT) shr 1) shl 8 + ((1 shl FASTTABLESHIFT) shr 1))
                    ) and $FF;
        inc(LPtrans8);
      end;
end;

end.

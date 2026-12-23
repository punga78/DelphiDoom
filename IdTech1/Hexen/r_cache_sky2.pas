//------------------------------------------------------------------------------
//
//  DelphiHexen is a source port of the game Hexen and it is
//  based on original Linux Doom as published by "id Software", on
//  Hexen source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_cache_sky2;

{$I Doom32.inc}

interface

//==============================================================================
// R_ReadDC32InternalSkyCache2
//
// Sky Cache, dc_mod <> 0
//
//==============================================================================
procedure R_ReadDC32InternalSkyCache2(const ARtex, ARcol: integer);

implementation

uses
  d_delphi,
  m_fixed,
  r_hires,
  r_cache_main,
  r_cache_walls,
  r_column,
  r_data;

//==============================================================================
// R_ReadDC32InternalSkyCache2
//
// R_ReadDC32InternalCache
//
// JVAL
//  Create dc_source32 from internal (IWAD) texture
//
//==============================================================================
procedure R_ReadDC32InternalSkyCache2(const ARtex, ARcol: integer);
var
  LPlw: PLongWord;
{$IFDEF FPC}
  LPdc32: Pdc32_t;
{$ENDIF}
  LSrc1, LSrc2: PByte;
  LTbl: Phiresmodtable_t;
  LCachemiss: boolean;
  LUID: Cardinal;
  LHash: integer;
  LIndex: integer;
  LDc_source2: PByteArray;
  LFrac, LFracstep: fixed_t;
{$IFDEF NO_INLINE_LOOPS}
  LI: integer;
{$ENDIF}
begin
  // Cache read of the caclulated dc_source32, 98-99% propability not to recalc...
  LHash := TRendererCacheWalls.R_GetHash(ARtex, ARcol, TRendererColumnDrawers.dc_mod);
  LUID := TRendererCacheWalls.R_GetUID(ARtex, ARcol, TRendererColumnDrawers.dc_mod);
  LIndex := 0;
  LCachemiss := true;
  if Assigned(TRendererCacheWalls.dc32cache[LHash]) then
  begin
    while Assigned(TRendererCacheWalls.dc32cache[LHash][LIndex]) do
    begin
      if TRendererCacheWalls.dc32cache[LHash][LIndex].UID = $FFFFFFFF then
        break;
      LCachemiss := TRendererCacheWalls.dc32cache[LHash][LIndex].UID <> LUID;
      if not LCachemiss then
        break;
      if LIndex = MAXEQUALHASH - 1 then
        break;
      inc(LIndex);
    end;
  end
  else
    TRendererCacheWalls.dc32cache[LHash] := TDelphiRoutines.mallocz(SizeOf(dc32cacheinfo_t));

  if LCachemiss then
  begin
    TRendererData.textures[ARtex].factorbits := 0;
    if not Assigned(TRendererCacheWalls.dc32cache[LHash][LIndex]) then
      TRendererCacheWalls.dc32cache[LHash][LIndex] := TDelphiRoutines.mallocz(SizeOf(dc32cacheitem_t));

    inc(TRendererCacheMain.c_cmiss); // Cache miss
{$IFDEF FPC}
    LPdc32 := TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[LHash][LIndex], 256);
    LPlw := @LPdc32[0];
{$ELSE}
    LPlw := @TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[LHash][LIndex], 256)[0];
{$ENDIF}
    TRendererData.textures[ARtex].factorbits := 0;
    LTbl := @TRendererHires.hirestable[TRendererColumnDrawers.dc_mod];
    TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(ARtex, ARcol);
    LSrc1 := @TRendererColumnDrawers.dc_source[0];
    LDc_source2 := TRendererData.R_GetColumn(ARtex, ARcol + 1);
    LSrc2 := @LDc_source2[0];
    LFrac := 0;
    LFracstep := FRACUNIT * 200 div 256 - 1;
    {$UNDEF LASTLOOP}
    {$UNDEF PRELASTLOOP}
{$IFDEF NO_INLINE_LOOPS}
    for LI := 0 to 254 do
    begin
      {$I R_ReadDC32SkyCache_Loop2.inc}
    end;
{$ELSE}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$DEFINE PRELASTLOOP}
    {$I R_ReadDC32SkyCache_Loop2.inc}
    {$DEFINE LASTLOOP}
    {$I R_ReadDC32SkyCache_Loop2.inc}
{$ENDIF}
    LPlw^ := TRendererCacheWalls.dc32cache[LHash][LIndex].dc32[254];
    TRendererCacheWalls.dc32cache[LHash][LIndex].UID := LUID;
  end;
  TRendererColumnDrawers.dc_texturefactorbits := 0;
  TRendererCacheWalls.dc_columnsize := 256;
  TRendererColumnDrawers.dc_source32 := PLongWordArray(TRendererCacheWalls.dc32cache[LHash][LIndex].dc32);
end;

end.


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

{$I Doom32.inc}

unit r_cache_sky2;

interface

//==============================================================================
// R_ReadDC32InternalSkyCache2
//
// Sky Cache, dc_mod <> 0
//
//==============================================================================
procedure R_ReadDC32InternalSkyCache2(const rtex, rcol: integer);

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
procedure R_ReadDC32InternalSkyCache2(const rtex, rcol: integer);
var
  plw: PLongWord;
{$IFDEF FPC}
  pdc32: Pdc32_t;
{$ENDIF}
  src1, src2: PByte;
  tbl: Phiresmodtable_t;
  cachemiss: boolean;
  UID: Cardinal;
  hash: integer;
  index: integer;
  dc_source2: PByteArray;
  frac, fracstep: fixed_t;
{$IFDEF NO_INLINE_LOOPS}
  i: integer;
{$ENDIF}
begin
  // Cache read of the caclulated dc_source32, 98-99% propability not to recalc...
  hash := TRendererCacheWalls.R_GetHash(rtex, rcol, TRendererColumnDrawers.dc_mod);
  UID := TRendererCacheWalls.R_GetUID(rtex, rcol, TRendererColumnDrawers.dc_mod);
  index := 0;
  cachemiss := true;
  if TRendererCacheWalls.dc32cache[hash] <> nil then
  begin
    while TRendererCacheWalls.dc32cache[hash][index] <> nil do
    begin
      if TRendererCacheWalls.dc32cache[hash][index].UID = $FFFFFFFF then
        break;
      cachemiss := TRendererCacheWalls.dc32cache[hash][index].UID <> UID;
      if not cachemiss then
        break;
      if index = MAXEQUALHASH - 1 then
        break;
      inc(index);
    end;
  end
  else
    TRendererCacheWalls.dc32cache[hash] := TDelphiRoutines.mallocz(SizeOf(dc32cacheinfo_t));

  if cachemiss then
  begin
    TRendererData.textures[rtex].factorbits := 0;
    if TRendererCacheWalls.dc32cache[hash][index] = nil then
      TRendererCacheWalls.dc32cache[hash][index] := TDelphiRoutines.mallocz(SizeOf(dc32cacheitem_t));

    inc(TRendererCacheMain.c_cmiss); // Cache miss
{$IFDEF FPC}
    pdc32 := TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[hash][index], 256);
    plw := @pdc32[0];
{$ELSE}
    plw := @TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[hash][index], 256)[0];
{$ENDIF}
    TRendererData.textures[rtex].factorbits := 0;
    tbl := @TRendererHires.hirestable[TRendererColumnDrawers.dc_mod];
    TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(rtex, rcol);
    src1 := @TRendererColumnDrawers.dc_source[0];
    dc_source2 := TRendererData.R_GetColumn(rtex, rcol + 1);
    src2 := @dc_source2[0];
    frac := 0;
    fracstep := FRACUNIT * 200 div 256 - 1;
    {$UNDEF LASTLOOP}
    {$UNDEF PRELASTLOOP}
{$IFDEF NO_INLINE_LOOPS}
    for i := 0 to 254 do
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
    plw^ := TRendererCacheWalls.dc32cache[hash][index].dc32[254];
    TRendererCacheWalls.dc32cache[hash][index].UID := UID;
  end;
  TRendererColumnDrawers.dc_texturefactorbits := 0;
  TRendererCacheWalls.dc_columnsize := 256;
  TRendererColumnDrawers.dc_source32 := PLongWordArray(TRendererCacheWalls.dc32cache[hash][index].dc32);
end;

end.


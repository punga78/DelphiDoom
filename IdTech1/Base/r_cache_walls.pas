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
// DESCRIPTION:
//  32 bit software rendering column cache (walls)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_cache_walls;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Engine.Texture.Intf;

const
  MAXBATCHWALLS = 8;

const
// Columns cache
  COL32CACHESIZE = $2000;
  CACHECOLSHIFT = 15;
  CACHECOLBITS = 10;

const
  MAXTEXTUREHEIGHT = 1024;
  MAXEQUALHASH = MAXBATCHWALLS * 2; // Allow MAXEQUALHASH same hash values to
                                    // increase performance.
type
  dc32_t = array[0..MAXTEXTUREHEIGHT] of Cardinal;
  Pdc32_t = ^dc32_t;

  dc32cacheitem_t = record
    dc32: Pdc32_t;
    columnsize: integer;
    UID: Cardinal;
    tic: integer;
  end;
  Pdc32cacheitem_t = ^dc32cacheitem_t;

  dc32cacheinfo_t = array[0..MAXEQUALHASH - 1] of Pdc32cacheitem_t;
  Pdc32cacheinfo_t = ^dc32cacheinfo_t;

  dc32cacheinfo_tPArray = array[0..COL32CACHESIZE - 1] of Pdc32cacheinfo_t;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererCacheWalls = class sealed
  public
    class var
{$IFDEF HEXEN}
      dc_columnsize: integer;
{$ENDIF}
      dc32cache: dc32cacheinfo_tPArray;
  public
    //==============================================================================
    //
    // R_ConfigureWallTextures
    // The external textures (useexternaltextures), given by the composition root
    //
    //==============================================================================
    /// <summary>
    ///   Receives the external texture loader (AFiles) from the composition root and keeps it for the wall column
    ///   cache. It must be called before the cache loads an external hi-resolution wall texture.
    /// </summary>
    class procedure R_ConfigureWallTextures(const AFiles: IEngineTextureFiles); static;
    //==============================================================================
    //
    // R_ReadDC32Cache
    //
    //==============================================================================
    /// <summary>
    ///   Makes the 32 bit source column for column rcol of wall texture rtex ready in the column cache and sets
    ///   dc_source32 of the column drawers. It tries the external hi-resolution texture first, else the internal one
    ///   (Hexen sky textures have their own path), and counts the access in c_ctot.
    /// </summary>
    class procedure R_ReadDC32Cache(const ARtex, ARcol: integer); static;
    //==============================================================================
    //
    // R_Precache32bittexture
    //
    //==============================================================================
    /// <summary>
    ///   Loads column 0 of wall texture rtex into the cache by calling R_ReadDC32Cache, so the texture is converted
    ///   before it is drawn.
    /// </summary>
    class procedure R_Precache32bittexture(const ARtex: integer); static;
    //==============================================================================
    //
    // R_ClearDC32Cache
    //
    //==============================================================================
    /// <summary>
    ///   Frees every external 32 bit texture of the texture table and every cached column and cache bucket, leaving
    ///   the hash table empty. Called when the textures are reloaded and by R_ShutDownDC32Cache.
    /// </summary>
    class procedure R_ClearDC32Cache; static;
    //==============================================================================
    //
    // R_ResetDC32Cache
    //
    //==============================================================================
    /// <summary>
    ///   Invalidates the whole column cache without freeing memory: the UID of every cached item is set to $FFFFFFFF,
    ///   so the next reads recompute the columns. Used when something that changes the columns changes, such as the
    ///   palette or gamma.
    /// </summary>
    class procedure R_ResetDC32Cache; static;
    //==============================================================================
    //
    // R_InitDC32Cache
    //
    //==============================================================================
    /// <summary>
    ///   Sets every bucket of the dc32cache hash table to nil. Called when the renderer starts, before any column is
    ///   cached.
    /// </summary>
    class procedure R_InitDC32Cache; static;
    //==============================================================================
    //
    // R_ShutDownDC32Cache
    //
    //==============================================================================
    /// <summary>
    ///   Frees the column cache (R_ClearDC32Cache) and the buckets that remain, at renderer shutdown.
    /// </summary>
    class procedure R_ShutDownDC32Cache; static;
    //==============================================================================
    //
    // R_GetHash
    //
    //==============================================================================
    /// <summary>
    ///   Returns the slot of the column cache for texture tex, column col and texture modifier dmod: a simple hash of
    ///   the three values masked to COL32CACHESIZE, which hits the right slot about 98 to 99.9 percent of the time.
    /// </summary>
    class function R_GetHash(const ATex, ACol, ADmod: integer): integer; static;
    //==============================================================================
    //
    // R_GetUID
    //
    //==============================================================================
    /// <summary>
    ///   Returns the unique id of a cached column: the texture number in the low bits, the column from bit 15 and the
    ///   modifier dmod from bit 25. It tells apart columns that hash to the same slot.
    /// </summary>
    class function R_GetUID(const ATex, ACol, ADmod: integer): Cardinal; static;
    //==============================================================================
    //
    // R_Get_dc32
    //
    //==============================================================================
    /// <summary>
    ///   Returns the column buffer of cache item p for a column of columnsize pixels: allocates it the first time and
    ///   reallocates it when the size changed. The buffer has one extra entry.
    /// </summary>
    class function R_Get_dc32(AP: Pdc32cacheitem_t; AColumnsize: integer): Pdc32_t; static;
  end;

implementation

uses
  i_system,
  m_fixed,
  g_game,
  r_wall32,
  r_cache_main,
{$IFDEF DOOM_OR_STRIFE}
  r_colormaps,
  r_diher,
{$ENDIF}
  r_defs,
  r_hires,
  r_column,
  r_tallcolumn,
  r_sky,
  r_data,
  r_mmx,
{$IFDEF HEXEN}
  r_cache_sky,
{$ENDIF}
  DelphiDoom.Engine.Texture.Item,
  v_video;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererCacheWallsLocal = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      wall_texturefiles: IEngineTextureFiles = nil;
    class function R_ReadDC32ExternalCache(const rtex, rcol: integer): boolean; static;
    class procedure R_ReadDC32InternalCache(const rtex, rcol: integer); static;
  end;

//==============================================================================
//
// R_ConfigureWallTextures
//
//==============================================================================
class procedure TRendererCacheWalls.R_ConfigureWallTextures(const AFiles: IEngineTextureFiles);
begin
  TRendererCacheWallsLocal.wall_texturefiles := AFiles;
end;

//==============================================================================
//
// R_GetHash
//
//==============================================================================
class function TRendererCacheWalls.R_GetHash(const ATex, ACol, ADmod: integer): integer;
// JVAL
// Get a hash value depending on tex, col and dc_mod.
// Although the followng hash is elementary, simple
// and it 's not the best gives good results,
// (about 98-99.9% hits correctly to cache (for standard resolution textures))
begin
  result := (97 * ATex + ACol * 3833 + ADmod * 7867) and (COL32CACHESIZE - 1);
end;

//==============================================================================
//
// R_GetUID
//
//==============================================================================
class function TRendererCacheWalls.R_GetUID(const ATex, ACol, ADmod: integer): Cardinal;
// JVAL
// In addition the UID depending on tex, col and dc_mod
// gives 100% correct hit to cache (of course we can't afford
// a table of some billions elements for direct addressing :)
// bits  0-14 -> texture (larger than safe limit...)  (32768 textures max)
// bits 15-24 -> column (1024 columns max) (=MAXTEXTUREWIDTH)
// next bits -> dc_mod
// NOTE: In order to have a unique ID, DC_HIRESBITS can not be
// greater than 8, but considering that a value of DC_HIRESBITS of 8 gives
// all the range of 3 byte color (~16M different colors)
// it's meaningless to set DC_HIRESBITS in a higher value
// In fact a value of DC_HIRESBITS equal to 5 is far beyond the eye can see.
// ->  UID := tex + _SHL(col and 1023, 15) + _SHL(dc_mod, 25);
begin
  result := ATex + TDelphiRoutines._SHL(ACol, CACHECOLSHIFT) + TDelphiRoutines._SHL(ADmod, CACHECOLSHIFT + CACHECOLBITS);
end;

//==============================================================================
//
// R_Get_dc32
//
//==============================================================================
class function TRendererCacheWalls.R_Get_dc32(AP: Pdc32cacheitem_t; AColumnsize: integer): Pdc32_t;
begin
  if not Assigned(AP.dc32) then
  begin
    AP.dc32 := TDelphiRoutines.malloc((AColumnsize + 1) * SizeOf(Cardinal));
    AP.columnsize := AColumnsize;
  end
  else if AP.columnsize <> AColumnsize then
  begin
    TDelphiRoutines.realloc(pointer(AP.dc32), (AP.columnsize + 1) * SizeOf(Cardinal), (AColumnsize + 1) * SizeOf(Cardinal));
    AP.columnsize := AColumnsize;
  end;
  result := AP.dc32;
end;

//==============================================================================
//
// R_ReadDC32ExternalCache
//
// JVAL
//  Create dc_source32 from an external texture
//
//==============================================================================
class function TRendererCacheWallsLocal.R_ReadDC32ExternalCache(const rtex, rcol: integer): boolean;
var
  plw: PLongWord;
  plw2: PLongWord;
{$IFDEF FPC}
  pdc32: Pdc32_t;
{$ENDIF}
  cachemiss: boolean;
  t: PTexture;
  col: integer;
  i: integer;
  dc32_a: dc32_t;
  cfrac2: fixed_t;
  r1, b1, g1: byte;
  r2, g2, b2: byte;
  r, g, b: Cardinal;
  c: Cardinal;
  inf: Pdc32cacheinfo_t;
{$IFDEF DOOM_OR_STRIFE}
  dihertable: Pdihertable_t;
{$ENDIF}
  twidth: integer;
  theight: integer;
  tfactor: integer;
  columnsize: integer;
  mod_c, mod_d: integer;
  loops: integer;
  UID: Cardinal;
  hash: integer;
  curgamma: PByteArray;
  pb: PByte;
  index: integer;
  ptex: Ptexture_t;
begin
  if not TRendererHires.useexternaltextures then
  begin
    result := false;
    exit;
  end;

  // Cache read of the caclulated dc_source32, 98-99% propability not to recalc...
  hash := TRendererCacheWalls.R_GetHash(rtex, rcol, TRendererColumnDrawers.dc_texturemod);
  UID := TRendererCacheWalls.R_GetUID(rtex, rcol, TRendererColumnDrawers.dc_texturemod);
  index := 0;
  cachemiss := true;
  inf := TRendererCacheWalls.dc32cache[hash];
  if Assigned(inf) then
  begin
    while Assigned(inf[index]) do
    begin
      if inf[index].UID = $FFFFFFFF then
        break;
      cachemiss := inf[index].UID <> UID;
      if not cachemiss then
        break;
      if index = MAXEQUALHASH - 1 then
        break;
      inc(index);
    end;
  end
  else
    TRendererCacheWalls.dc32cache[hash] := TDelphiRoutines.mallocz(SizeOf(dc32cacheinfo_t));

  ptex := TRendererData.textures[rtex];
  if cachemiss then
  begin
    if TSystemRoutines.usemultithread then
      if Assigned(TRendererCacheWalls.dc32cache[hash][index]) then
        if TRendererCacheWalls.dc32cache[hash][index].tic = TGameSession.GameTic then
        begin
          TRendererWall32.R_RenderMultiThreadWalls32;
          TRendererWall32.R_WaitWallsCache32;
          TRendererWall32.R_ClearWallsCache32;
        end;

    inc(TRendererCacheMain.c_cmiss); // Cache miss
    t := ptex.texture32;

    if not Assigned(t) then
    begin
      t := wall_texturefiles.LoadTexture(ptex.name);
      if not Assigned(t) then
        ptex.texture32 := pointer($1) // Mark as missing
      else
      begin
        ptex.texture32 := t;
        // JVAL Adjust very big textures
        theight := t.GetHeight;
        tfactor := theight div ptex.height; // Scaling
        i := 0;
        while i < MAXTEXTUREFACTORBITS do
        begin
          if tfactor <= 1 shl i then
            break;
          inc(i);
        end;
        // JVAL Final adjustment of hi resolution textures
        twidth := (1 shl i) * ptex.width;
        theight := (1 shl i) * ptex.height;
        while ((twidth > MAXTEXTUREHEIGHT) or (theight > MAXTEXTUREHEIGHT)) and (i > 0) do
        begin
          dec(i);
          twidth := (1 shl i) * ptex.width;
          theight := (1 shl i) * ptex.height;
        end;
        t.ScaleTo(twidth, theight); // JVAL Scale the texture if needed
{$IFDEF DOOM_OR_STRIFE}
        if rtex = TRendererSky.skytexture then
          t.Mirror;
{$ENDIF}
        ptex.factorbits := i;
      end;
    end;

    if Cardinal(t) > $1 then // if we have a hi resolution texture
    begin
      // JVAL
      // Does not use [and (t.GetWidth - 1)] but [mod t.GetWidth] because
      // we don't require textures to have width equals to a power of 2.
      if rcol < 0 then
        col := abs(rcol - ptex.width) mod ptex.width
      else
        col := rcol mod ptex.width;
      if ptex.factorbits > 0 then
      begin
      // JVAL: Handle hi resolution texture
        tfactor := 1 shl ptex.factorbits;
        columnsize := TRendererData.texturecolumnheight[rtex] * tfactor;
        mod_c := (TRendererColumnDrawers.dc_texturemod  * tfactor) shr DC_HIRESBITS;
        mod_d := TRendererColumnDrawers.dc_texturemod - mod_c * (1 shl (DC_HIRESBITS - ptex.factorbits));
        col := col * tfactor + mod_c;
        TRendererColumnDrawers.dc_texturemod := mod_d;
      end
      else
      begin
        TRendererColumnDrawers.dc_texturemod := TRendererColumnDrawers.dc_mod;
        columnsize := TRendererData.texturecolumnheight[rtex];
      end;
{$IFDEF HEXEN}
      if (rtex = TRendererSky.SkyTexture) or (rtex = TRendererSky.Sky2Texture) then
        columnsize := columnsize * 2;
{$ENDIF}
      if not Assigned(TRendererCacheWalls.dc32cache[hash][index]) then
        TRendererCacheWalls.dc32cache[hash][index] := TDelphiRoutines.mallocz(SizeOf(dc32cacheitem_t));
{$IFDEF FPC}
      pdc32 := TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[hash][index], columnsize);
      plw := @pdc32[0];
{$ELSE}
      plw := @TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[hash][index], columnsize)[0];
{$ENDIF}

      curgamma := @TVideoRoutines.gammatable[TVideoRoutines.usegamma]; // To Adjust gamma

      c := 0;
      if (t.GetBytesPerPixel = 1)
{$IFDEF DOOM_OR_STRIFE}and (not Assigned(TRendererColormapsState.customcolormap))
{$ENDIF} then
      begin
        r1 := TRendererHires.pal_color;
        g1 := TRendererHires.pal_color shr 8;
        b1 := TRendererHires.pal_color shr 16;
        c := curgamma[r1] + curgamma[g1] shl 8 + curgamma[b1] shl 16;
        t.GetPalettedColumn32(col, columnsize, plw, c);
      end
      else
        t.GetColumn32(col, columnsize, plw);

      // Texture filtering if dc_texturemod <> 0
      if TRendererColumnDrawers.dc_texturemod <> 0 then
      begin
        if (t.GetBytesPerPixel = 1)
{$IFDEF DOOM_OR_STRIFE}and (not Assigned(TRendererColormapsState.customcolormap))
{$ENDIF} then
          t.GetPalettedColumn32(col + 1, columnsize, @dc32_a, c)
        else
          t.GetColumn32(col + 1, columnsize, @dc32_a);
        plw2 := @dc32_a;
        cfrac2 := TRendererColumnDrawers.dc_texturemod shl (FRACBITS - DC_HIRESBITS);
        for i := 0 to columnsize - 1 do
        begin
          plw^ := TRendererHires.R_ColorAverage(plw^, plw2^, cfrac2);
          inc(plw);
          inc(plw2);
        end;
      end;

      if (t.GetBytesPerPixel <> 1)
{$IFDEF DOOM_OR_STRIFE}or (Assigned(TRendererColormapsState.customcolormap))
{$ENDIF} then
      begin
{$IFDEF FPC}
        pdc32 := TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[hash][index], columnsize);
        plw := @pdc32[0];
{$ELSE}
        plw := @TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[hash][index], columnsize)[0];
{$ENDIF}
{$IFDEF DOOM_OR_STRIFE}
        if Assigned(TRendererColormapsState.customcolormap) then
        begin
          dihertable := @TRendererColormapsState.customcolormap.dihertable;
          for i := 0 to columnsize - 1 do
          begin
            c := plw^;
            b2 := (c shr 16) shr DIHERSHIFT;
            g2 := ((c shr 8) and $FF) shr DIHERSHIFT;
            r2 := (c and $FF) shr DIHERSHIFT;
            plw^ := dihertable[b2, g2, r2];
            inc(plw);
          end;
          dec(plw, columnsize);
        end;
{$ENDIF}
        // Simulate palette changes
        if TRendererHires.dc_32bittexturepaletteeffects and (TRendererHires.pal_color <> 0) then
        begin
          TRendererColumnDrawers.dc_palcolor := TRendererHires.pal_color; // JVAL: needed for transparent textures.
          r1 := TRendererHires.pal_color;
          g1 := TRendererHires.pal_color shr 8;
          b1 := TRendererHires.pal_color shr 16;
          loops := columnsize;
          if TVideoRoutines.usegamma > 0 then
          begin
            {$DEFINE USEGAMMA}
            {$DEFINE TRANSPARENCYNEEDED}
            while loops >= 64 do
            begin
              {$I R_CachePaletteSimulation64.inc}
              loops := loops - 64;
            end;
            while loops >= 8 do
            begin
              {$I R_CachePaletteSimulation8.inc}
              loops := loops - 8;
            end;
            while loops >= 0 do
            begin
              {$I R_CachePaletteSimulation_Loop.inc}
              loops := loops - 1;
            end;
          end
          else
          begin
            if not TRendererMmx.R_BatchColorAdd32_MMX(plw, TRendererHires.pal_color, columnsize) then
            begin
              {$UNDEF USEGAMMA}
              {$DEFINE TRANSPARENCYNEEDED}
              while loops >= 64 do
              begin
                {$I R_CachePaletteSimulation64.inc}
                loops := loops - 64;
              end;
              while loops >= 8 do
              begin
                {$I R_CachePaletteSimulation8.inc}
                loops := loops - 8;
              end;
              while loops >= 0 do
              begin
                {$I R_CachePaletteSimulation_Loop.inc}
                loops := loops - 1;
              end;
            end;
          end;
        end
        else
        begin
          TRendererColumnDrawers.dc_palcolor := 0;
          if TVideoRoutines.usegamma > 0 then
          begin
            pb := PByte(plw);
            loops := columnsize;
            while loops > 0 do
            begin
              if PLongWord(pb)^ <> 0 then
              begin
                pb^ := curgamma[pb^];
                inc(pb);
                pb^ := curgamma[pb^];
                inc(pb);
                pb^ := curgamma[pb^];
                inc(pb, 2);
              end
              else
                inc(pb, 4);
              dec(loops);
            end;
          end;
        end;
      end;
    end
    else // We don't have hi resolution texture
    begin
      dec(TRendererCacheMain.c_cmiss); // JVAL: reset stats
      result := false;
      exit;
    end;

{$IFDEF HEXEN}
    if (rtex = TRendererSky.SkyTexture) or (rtex = TRendererSky.Sky2Texture) then
{$ELSE}
    if rtex = TRendererSky.skytexture then
{$ENDIF}
      TRendererCacheWalls.dc32cache[hash][index].dc32[columnsize] := TRendererCacheWalls.dc32cache[hash][index].dc32[columnsize - 1]
    else
      TRendererCacheWalls.dc32cache[hash][index].dc32[columnsize] := TRendererCacheWalls.dc32cache[hash][index].dc32[0];

    TRendererCacheWalls.dc32cache[hash][index].UID := UID;
  end;
  TRendererColumnDrawers.dc_mod := TRendererColumnDrawers.dc_texturemod;
  TRendererColumnDrawers.dc_texturefactorbits := ptex.factorbits;
  TRendererCacheWalls.dc32cache[hash][index].tic := TGameSession.GameTic;
  TRendererColumnDrawers.dc_source32 := PLongWordArray(TRendererCacheWalls.dc32cache[hash][index].dc32);
  TRendererTallColumnDrawers.dc_height := TRendererData.texturecolumnheight[rtex];
{$IFDEF HEXEN}
  TRendererCacheWalls.dc_columnsize := TRendererCacheWalls.dc32cache[hash][index].columnsize;
{$ENDIF}
  result := true;
end;

//==============================================================================
//
// R_ReadDC32InternalCache
//
// JVAL
//  Create dc_source32 from internal (IWAD) texture
//
//==============================================================================
class procedure TRendererCacheWallsLocal.R_ReadDC32InternalCache(const rtex, rcol: integer);
var
  plw: PLongWord;
{$IFDEF FPC}
  pdc32: Pdc32_t;
{$ENDIF}
  src1, src2: PByte;
  inf: Pdc32cacheinfo_t;
  tbl: Phiresmodtable_t;
  cachemiss: boolean;
  UID: Cardinal;
  hash: integer;
  index: integer;
  dc_source2: PByteArray;
  count: integer;
begin
  // Cache read of the caclulated dc_source32, 98-99% propability not to recalc...
  hash := TRendererCacheWalls.R_GetHash(rtex, rcol, TRendererColumnDrawers.dc_mod);
  UID := TRendererCacheWalls.R_GetUID(rtex, rcol, TRendererColumnDrawers.dc_mod);
  index := 0;
  cachemiss := true;
  inf := TRendererCacheWalls.dc32cache[hash];
  if Assigned(inf) then
  begin
    while Assigned(inf[index]) do
    begin
      if inf[index].UID = $FFFFFFFF then
        break;
      cachemiss := inf[index].UID <> UID;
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
    if not Assigned(TRendererCacheWalls.dc32cache[hash][index]) then
      TRendererCacheWalls.dc32cache[hash][index] := TDelphiRoutines.mallocz(SizeOf(dc32cacheitem_t))
    else
    begin
      if TSystemRoutines.usemultithread then
        if TRendererCacheWalls.dc32cache[hash][index].tic = TGameSession.GameTic then
        begin
          TRendererWall32.R_RenderMultiThreadWalls32;
          TRendererWall32.R_WaitWallsCache32;
          TRendererWall32.R_ClearWallsCache32;
        end;
    end;

    inc(TRendererCacheMain.c_cmiss); // Cache miss
    TRendererData.R_GetColumn(rtex, rcol);
{$IFDEF FPC}
    pdc32 := TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[hash][index], TRendererTallColumnDrawers.dc_height);
    plw := @pdc32[0];
{$ELSE}
    plw := @TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[hash][index], TRendererTallColumnDrawers.dc_height)[0];
{$ENDIF}
    TRendererData.textures[rtex].factorbits := 0;
    if TRendererColumnDrawers.dc_mod = 0 then
    begin
      TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(rtex, rcol);
      src1 := @TRendererColumnDrawers.dc_source[0];
      if TRendererTallColumnDrawers.dc_height = 128 then
      begin
        {$UNDEF LASTLOOP}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$I R_ReadDC32Cache_Loop1.inc}
        {$DEFINE LASTLOOP}
        {$I R_ReadDC32Cache_Loop1.inc}
      end
      else
      begin
        count := TRendererTallColumnDrawers.dc_height;
        while count >= 16 do
        begin
          {$UNDEF LASTLOOP}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          {$I R_ReadDC32Cache_Loop1.inc}
          count := count - 16;
        end;
        while count > 0 do
        begin
          {$UNDEF LASTLOOP}
          {$I R_ReadDC32Cache_Loop1.inc}
          dec(count);
        end;
      end;
    end
    else
    begin
      tbl := @TRendererHires.hirestable[TRendererColumnDrawers.dc_mod];
      TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(rtex, rcol);
      src1 := @TRendererColumnDrawers.dc_source[0];
      dc_source2 := TRendererData.R_GetColumn(rtex, rcol + 1);
      src2 := @dc_source2[0];
      if TRendererTallColumnDrawers.dc_height = 128 then
      begin
        {$UNDEF LASTLOOP}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$I R_ReadDC32Cache_Loop2.inc}
        {$DEFINE LASTLOOP}
        {$I R_ReadDC32Cache_Loop2.inc}
      end
      else
      begin
        count := TRendererTallColumnDrawers.dc_height;
        while count >= 16 do
        begin
          {$UNDEF LASTLOOP}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          {$I R_ReadDC32Cache_Loop2.inc}
          count := count - 16;
        end;
        while count > 0 do
        begin
          {$UNDEF LASTLOOP}
          {$I R_ReadDC32Cache_Loop2.inc}
          dec(count);
        end;
      end;
    end;
{$IFNDEF HEXEN}
    if rtex = TRendererSky.skytexture then
      plw^ := TRendererCacheWalls.dc32cache[hash][index].dc32[127]
    else
{$ENDIF}
      plw^ := TRendererCacheWalls.dc32cache[hash][index].dc32[0];
    TRendererCacheWalls.dc32cache[hash][index].UID := UID;
  end;
  TRendererColumnDrawers.dc_texturefactorbits := 0;
  TRendererCacheWalls.dc32cache[hash][index].tic := TGameSession.GameTic;
  TRendererColumnDrawers.dc_source32 := PLongWordArray(TRendererCacheWalls.dc32cache[hash][index].dc32);
  TRendererTallColumnDrawers.dc_height := TRendererData.texturecolumnheight[rtex];
end;

//==============================================================================
//
// R_ReadDC32Cache
//
//==============================================================================
class procedure TRendererCacheWalls.R_ReadDC32Cache(const ARtex, ARcol: integer);
begin
  if not TRendererCacheWallsLocal.R_ReadDC32ExternalCache(ARtex, ARcol) then
  begin
{$IFDEF HEXEN}
    if (ARtex = TRendererSky.SkyTexture) or (ARtex = TRendererSky.Sky2Texture) then
      R_ReadDC32InternalSkyCache(ARtex, ARcol)
    else
{$ENDIF}
    TRendererCacheWallsLocal.R_ReadDC32InternalCache(ARtex, ARcol);
  end;
  inc(TRendererCacheMain.c_ctot);
end;

//==============================================================================
//
// R_Precache32bittexture
//
//==============================================================================
class procedure TRendererCacheWalls.R_Precache32bittexture(const ARtex: integer);
begin
  R_ReadDC32Cache(ARtex, 0);
end;

//==============================================================================
//
// R_ResetDC32Cache
//
//==============================================================================
class procedure TRendererCacheWalls.R_ResetDC32Cache;
var
  LI, LJ: integer;
begin
  for LI := 0 to COL32CACHESIZE - 1 do
    if Assigned(dc32cache[LI]) then
      for LJ := 0 to MAXEQUALHASH - 1 do
        if Assigned(dc32cache[LI][LJ]) then
          dc32cache[LI][LJ].UID := $FFFFFFFF;
end;

//==============================================================================
//
// R_ClearDC32Cache
//
//==============================================================================
class procedure TRendererCacheWalls.R_ClearDC32Cache;
var
  LI, LJ: integer;
begin
  for LI := 0 to TRendererData.numtextures - 1 do
    if Assigned(TRendererData.textures[LI]) then  // JVAL: This could happen if wrong IWAD used
                                //  with PWAD, eg sunlust.wad with DOOM.WAD
    begin
      if Cardinal(TRendererData.textures[LI].texture32) > 1 then
        dispose(TRendererData.textures[LI].texture32, destroy);
      TRendererData.textures[LI].texture32 := nil;
    end;

  for LI := 0 to COL32CACHESIZE - 1 do
    if Assigned(dc32cache[LI]) then
    begin
      for LJ := 0 to MAXEQUALHASH - 1 do
        if Assigned(dc32cache[LI][LJ]) then
        begin
          if Assigned(dc32cache[LI][LJ].dc32) then
            TDelphiRoutines.memfree(pointer(dc32cache[LI][LJ].dc32),
                   (dc32cache[LI][LJ].columnsize + 1) * SizeOf(Cardinal));
          TDelphiRoutines.memfree(pointer(dc32cache[LI][LJ]), SizeOf(dc32cacheitem_t));
        end;
      TDelphiRoutines.memfree(pointer(dc32cache[LI]), SizeOf(dc32cacheinfo_t));
    end;
end;

//==============================================================================
//
// R_InitDC32Cache
//
//==============================================================================
class procedure TRendererCacheWalls.R_InitDC32Cache;
var
  LI: integer;
begin
  for LI := 0 to COL32CACHESIZE - 1 do
    dc32cache[LI] := nil;
end;

//==============================================================================
//
// R_ShutDownDC32Cache
//
//==============================================================================
class procedure TRendererCacheWalls.R_ShutDownDC32Cache;
var
  LI: integer;
begin
  R_ClearDC32Cache;
  for LI := 0 to COL32CACHESIZE - 1 do
    if Assigned(dc32cache[LI]) then
      TDelphiRoutines.memfree(pointer(dc32cache[LI]), SizeOf(dc32cacheinfo_t));
end;

end.

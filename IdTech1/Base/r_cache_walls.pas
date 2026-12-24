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
    class function R_ReadDC32ExternalCache(const ARtex, ARcol: integer): boolean; static;
    class procedure R_ReadDC32InternalCache(const ARtex, ARcol: integer); static;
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
class function TRendererCacheWallsLocal.R_ReadDC32ExternalCache(const ARtex, ARcol: integer): boolean;
var
  LPlw: PLongWord;
  LPlw2: PLongWord;
{$IFDEF FPC}
  LPdc32: Pdc32_t;
{$ENDIF}
  LCachemiss: boolean;
  LT: PTexture;
  LCol: integer;
  LI: integer;
  LDc32_a: dc32_t;
  LCfrac2: fixed_t;
  LR1, LB1, LG1: byte;
  LR2, LG2, LB2: byte;
  LR, LG, LB: Cardinal;
  LC: Cardinal;
  LInf: Pdc32cacheinfo_t;
{$IFDEF DOOM_OR_STRIFE}
  LDihertable: Pdihertable_t;
{$ENDIF}
  LTwidth: integer;
  LTheight: integer;
  LTfactor: integer;
  LColumnsize: integer;
  LMod_c, LMod_d: integer;
  LLoops: integer;
  LUID: Cardinal;
  LHash: integer;
  LCurgamma: PByteArray;
  LPb: PByte;
  LIndex: integer;
  LPtex: Ptexture_t;
begin
  if not TRendererHires.useexternaltextures then
  begin
    result := false;
    exit;
  end;

  // Cache read of the caclulated dc_source32, 98-99% propability not to recalc...
  LHash := TRendererCacheWalls.R_GetHash(ARtex, ARcol, TRendererColumnDrawers.dc_texturemod);
  LUID := TRendererCacheWalls.R_GetUID(ARtex, ARcol, TRendererColumnDrawers.dc_texturemod);
  LIndex := 0;
  LCachemiss := true;
  LInf := TRendererCacheWalls.dc32cache[LHash];
  if Assigned(LInf) then
  begin
    while Assigned(LInf[LIndex]) do
    begin
      if LInf[LIndex].UID = $FFFFFFFF then
        break;
      LCachemiss := LInf[LIndex].UID <> LUID;
      if not LCachemiss then
        break;
      if LIndex = MAXEQUALHASH - 1 then
        break;
      inc(LIndex);
    end;
  end
  else
    TRendererCacheWalls.dc32cache[LHash] := TDelphiRoutines.mallocz(SizeOf(dc32cacheinfo_t));

  LPtex := TRendererData.textures[ARtex];
  if LCachemiss then
  begin
    if TSystemRoutines.usemultithread then
      if Assigned(TRendererCacheWalls.dc32cache[LHash][LIndex]) then
        if TRendererCacheWalls.dc32cache[LHash][LIndex].tic = TGameSession.GameTic then
        begin
          TRendererWall32.R_RenderMultiThreadWalls32;
          TRendererWall32.R_WaitWallsCache32;
          TRendererWall32.R_ClearWallsCache32;
        end;

    inc(TRendererCacheMain.c_cmiss); // Cache miss
    LT := LPtex.texture32;

    if not Assigned(LT) then
    begin
      LT := wall_texturefiles.LoadTexture(LPtex.name);
      if not Assigned(LT) then
        LPtex.texture32 := pointer($1) // Mark as missing
      else
      begin
        LPtex.texture32 := LT;
        // JVAL Adjust very big textures
        LTheight := LT.GetHeight;
        LTfactor := LTheight div LPtex.height; // Scaling
        LI := 0;
        while LI < MAXTEXTUREFACTORBITS do
        begin
          if LTfactor <= 1 shl LI then
            break;
          inc(LI);
        end;
        // JVAL Final adjustment of hi resolution textures
        LTwidth := (1 shl LI) * LPtex.width;
        LTheight := (1 shl LI) * LPtex.height;
        while ((LTwidth > MAXTEXTUREHEIGHT) or (LTheight > MAXTEXTUREHEIGHT)) and (LI > 0) do
        begin
          dec(LI);
          LTwidth := (1 shl LI) * LPtex.width;
          LTheight := (1 shl LI) * LPtex.height;
        end;
        LT.ScaleTo(LTwidth, LTheight); // JVAL Scale the texture if needed
{$IFDEF DOOM_OR_STRIFE}
        if ARtex = TRendererSky.skytexture then
          LT.Mirror;
{$ENDIF}
        LPtex.factorbits := LI;
      end;
    end;

    if Cardinal(LT) > $1 then // if we have a hi resolution texture
    begin
      // JVAL
      // Does not use [and (t.GetWidth - 1)] but [mod t.GetWidth] because
      // we don't require textures to have width equals to a power of 2.
      if ARcol < 0 then
        LCol := abs(ARcol - LPtex.width) mod LPtex.width
      else
        LCol := ARcol mod LPtex.width;
      if LPtex.factorbits > 0 then
      begin
      // JVAL: Handle hi resolution texture
        LTfactor := 1 shl LPtex.factorbits;
        LColumnsize := TRendererData.texturecolumnheight[ARtex] * LTfactor;
        LMod_c := (TRendererColumnDrawers.dc_texturemod  * LTfactor) shr DC_HIRESBITS;
        LMod_d := TRendererColumnDrawers.dc_texturemod - LMod_c * (1 shl (DC_HIRESBITS - LPtex.factorbits));
        LCol := LCol * LTfactor + LMod_c;
        TRendererColumnDrawers.dc_texturemod := LMod_d;
      end
      else
      begin
        TRendererColumnDrawers.dc_texturemod := TRendererColumnDrawers.dc_mod;
        LColumnsize := TRendererData.texturecolumnheight[ARtex];
      end;
{$IFDEF HEXEN}
      if (ARtex = TRendererSky.SkyTexture) or (ARtex = TRendererSky.Sky2Texture) then
        LColumnsize := LColumnsize * 2;
{$ENDIF}
      if not Assigned(TRendererCacheWalls.dc32cache[LHash][LIndex]) then
        TRendererCacheWalls.dc32cache[LHash][LIndex] := TDelphiRoutines.mallocz(SizeOf(dc32cacheitem_t));
{$IFDEF FPC}
      LPdc32 := TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[LHash][LIndex], LColumnsize);
      LPlw := @LPdc32[0];
{$ELSE}
      LPlw := @TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[LHash][LIndex], LColumnsize)[0];
{$ENDIF}

      LCurgamma := @TVideoRoutines.gammatable[TVideoRoutines.usegamma]; // To Adjust gamma

      LC := 0;
      if (LT.GetBytesPerPixel = 1)
{$IFDEF DOOM_OR_STRIFE}and (not Assigned(TRendererColormapsState.customcolormap))
{$ENDIF} then
      begin
        LR1 := TRendererHires.pal_color;
        LG1 := TRendererHires.pal_color shr 8;
        LB1 := TRendererHires.pal_color shr 16;
        LC := LCurgamma[LR1] + LCurgamma[LG1] shl 8 + LCurgamma[LB1] shl 16;
        LT.GetPalettedColumn32(LCol, LColumnsize, LPlw, LC);
      end
      else
        LT.GetColumn32(LCol, LColumnsize, LPlw);

      // Texture filtering if dc_texturemod <> 0
      if TRendererColumnDrawers.dc_texturemod <> 0 then
      begin
        if (LT.GetBytesPerPixel = 1)
{$IFDEF DOOM_OR_STRIFE}and (not Assigned(TRendererColormapsState.customcolormap))
{$ENDIF} then
          LT.GetPalettedColumn32(LCol + 1, LColumnsize, @LDc32_a, LC)
        else
          LT.GetColumn32(LCol + 1, LColumnsize, @LDc32_a);
        LPlw2 := @LDc32_a;
        LCfrac2 := TRendererColumnDrawers.dc_texturemod shl (FRACBITS - DC_HIRESBITS);
        for LI := 0 to LColumnsize - 1 do
        begin
          LPlw^ := TRendererHires.R_ColorAverage(LPlw^, LPlw2^, LCfrac2);
          inc(LPlw);
          inc(LPlw2);
        end;
      end;

      if (LT.GetBytesPerPixel <> 1)
{$IFDEF DOOM_OR_STRIFE}or (Assigned(TRendererColormapsState.customcolormap))
{$ENDIF} then
      begin
{$IFDEF FPC}
        LPdc32 := TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[LHash][LIndex], LColumnsize);
        LPlw := @LPdc32[0];
{$ELSE}
        LPlw := @TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[LHash][LIndex], LColumnsize)[0];
{$ENDIF}
{$IFDEF DOOM_OR_STRIFE}
        if Assigned(TRendererColormapsState.customcolormap) then
        begin
          LDihertable := @TRendererColormapsState.customcolormap.dihertable;
          for LI := 0 to LColumnsize - 1 do
          begin
            LC := LPlw^;
            LB2 := (LC shr 16) shr DIHERSHIFT;
            LG2 := ((LC shr 8) and $FF) shr DIHERSHIFT;
            LR2 := (LC and $FF) shr DIHERSHIFT;
            LPlw^ := LDihertable[LB2, LG2, LR2];
            inc(LPlw);
          end;
          dec(LPlw, LColumnsize);
        end;
{$ENDIF}
        // Simulate palette changes
        if TRendererHires.dc_32bittexturepaletteeffects and (TRendererHires.pal_color <> 0) then
        begin
          TRendererColumnDrawers.dc_palcolor := TRendererHires.pal_color; // JVAL: needed for transparent textures.
          LR1 := TRendererHires.pal_color;
          LG1 := TRendererHires.pal_color shr 8;
          LB1 := TRendererHires.pal_color shr 16;
          LLoops := LColumnsize;
          if TVideoRoutines.usegamma > 0 then
          begin
            {$DEFINE USEGAMMA}
            {$DEFINE TRANSPARENCYNEEDED}
            while LLoops >= 64 do
            begin
              {$I R_CachePaletteSimulation64.inc}
              LLoops := LLoops - 64;
            end;
            while LLoops >= 8 do
            begin
              {$I R_CachePaletteSimulation8.inc}
              LLoops := LLoops - 8;
            end;
            while LLoops >= 0 do
            begin
              {$I R_CachePaletteSimulation_Loop.inc}
              LLoops := LLoops - 1;
            end;
          end
          else
          begin
            if not TRendererMmx.R_BatchColorAdd32_MMX(LPlw, TRendererHires.pal_color, LColumnsize) then
            begin
              {$UNDEF USEGAMMA}
              {$DEFINE TRANSPARENCYNEEDED}
              while LLoops >= 64 do
              begin
                {$I R_CachePaletteSimulation64.inc}
                LLoops := LLoops - 64;
              end;
              while LLoops >= 8 do
              begin
                {$I R_CachePaletteSimulation8.inc}
                LLoops := LLoops - 8;
              end;
              while LLoops >= 0 do
              begin
                {$I R_CachePaletteSimulation_Loop.inc}
                LLoops := LLoops - 1;
              end;
            end;
          end;
        end
        else
        begin
          TRendererColumnDrawers.dc_palcolor := 0;
          if TVideoRoutines.usegamma > 0 then
          begin
            LPb := PByte(LPlw);
            LLoops := LColumnsize;
            while LLoops > 0 do
            begin
              if PLongWord(LPb)^ <> 0 then
              begin
                LPb^ := LCurgamma[LPb^];
                inc(LPb);
                LPb^ := LCurgamma[LPb^];
                inc(LPb);
                LPb^ := LCurgamma[LPb^];
                inc(LPb, 2);
              end
              else
                inc(LPb, 4);
              dec(LLoops);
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
    if (ARtex = TRendererSky.SkyTexture) or (ARtex = TRendererSky.Sky2Texture) then
{$ELSE}
    if ARtex = TRendererSky.skytexture then
{$ENDIF}
      TRendererCacheWalls.dc32cache[LHash][LIndex].dc32[LColumnsize] := TRendererCacheWalls.dc32cache[LHash][LIndex].dc32[LColumnsize - 1]
    else
      TRendererCacheWalls.dc32cache[LHash][LIndex].dc32[LColumnsize] := TRendererCacheWalls.dc32cache[LHash][LIndex].dc32[0];

    TRendererCacheWalls.dc32cache[LHash][LIndex].UID := LUID;
  end;
  TRendererColumnDrawers.dc_mod := TRendererColumnDrawers.dc_texturemod;
  TRendererColumnDrawers.dc_texturefactorbits := LPtex.factorbits;
  TRendererCacheWalls.dc32cache[LHash][LIndex].tic := TGameSession.GameTic;
  TRendererColumnDrawers.dc_source32 := PLongWordArray(TRendererCacheWalls.dc32cache[LHash][LIndex].dc32);
  TRendererTallColumnDrawers.dc_height := TRendererData.texturecolumnheight[ARtex];
{$IFDEF HEXEN}
  TRendererCacheWalls.dc_columnsize := TRendererCacheWalls.dc32cache[LHash][LIndex].columnsize;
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
class procedure TRendererCacheWallsLocal.R_ReadDC32InternalCache(const ARtex, ARcol: integer);
var
  LPlw: PLongWord;
{$IFDEF FPC}
  LPdc32: Pdc32_t;
{$ENDIF}
  LSrc1, LSrc2: PByte;
  LInf: Pdc32cacheinfo_t;
  LTbl: Phiresmodtable_t;
  LCachemiss: boolean;
  LUID: Cardinal;
  LHash: integer;
  LIndex: integer;
  LDc_source2: PByteArray;
  LCount: integer;
begin
  // Cache read of the caclulated dc_source32, 98-99% propability not to recalc...
  LHash := TRendererCacheWalls.R_GetHash(ARtex, ARcol, TRendererColumnDrawers.dc_mod);
  LUID := TRendererCacheWalls.R_GetUID(ARtex, ARcol, TRendererColumnDrawers.dc_mod);
  LIndex := 0;
  LCachemiss := true;
  LInf := TRendererCacheWalls.dc32cache[LHash];
  if Assigned(LInf) then
  begin
    while Assigned(LInf[LIndex]) do
    begin
      if LInf[LIndex].UID = $FFFFFFFF then
        break;
      LCachemiss := LInf[LIndex].UID <> LUID;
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
    if not Assigned(TRendererCacheWalls.dc32cache[LHash][LIndex]) then
      TRendererCacheWalls.dc32cache[LHash][LIndex] := TDelphiRoutines.mallocz(SizeOf(dc32cacheitem_t))
    else
    begin
      if TSystemRoutines.usemultithread then
        if TRendererCacheWalls.dc32cache[LHash][LIndex].tic = TGameSession.GameTic then
        begin
          TRendererWall32.R_RenderMultiThreadWalls32;
          TRendererWall32.R_WaitWallsCache32;
          TRendererWall32.R_ClearWallsCache32;
        end;
    end;

    inc(TRendererCacheMain.c_cmiss); // Cache miss
    TRendererData.R_GetColumn(ARtex, ARcol);
{$IFDEF FPC}
    LPdc32 := TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[LHash][LIndex], TRendererTallColumnDrawers.dc_height);
    LPlw := @LPdc32[0];
{$ELSE}
    LPlw := @TRendererCacheWalls.R_Get_dc32(TRendererCacheWalls.dc32cache[LHash][LIndex], TRendererTallColumnDrawers.dc_height)[0];
{$ENDIF}
    TRendererData.textures[ARtex].factorbits := 0;
    if TRendererColumnDrawers.dc_mod = 0 then
    begin
      TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(ARtex, ARcol);
      LSrc1 := @TRendererColumnDrawers.dc_source[0];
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
        LCount := TRendererTallColumnDrawers.dc_height;
        while LCount >= 16 do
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
          LCount := LCount - 16;
        end;
        while LCount > 0 do
        begin
          {$UNDEF LASTLOOP}
          {$I R_ReadDC32Cache_Loop1.inc}
          dec(LCount);
        end;
      end;
    end
    else
    begin
      LTbl := @TRendererHires.hirestable[TRendererColumnDrawers.dc_mod];
      TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(ARtex, ARcol);
      LSrc1 := @TRendererColumnDrawers.dc_source[0];
      LDc_source2 := TRendererData.R_GetColumn(ARtex, ARcol + 1);
      LSrc2 := @LDc_source2[0];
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
        LCount := TRendererTallColumnDrawers.dc_height;
        while LCount >= 16 do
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
          LCount := LCount - 16;
        end;
        while LCount > 0 do
        begin
          {$UNDEF LASTLOOP}
          {$I R_ReadDC32Cache_Loop2.inc}
          dec(LCount);
        end;
      end;
    end;
{$IFNDEF HEXEN}
    if ARtex = TRendererSky.skytexture then
      LPlw^ := TRendererCacheWalls.dc32cache[LHash][LIndex].dc32[127]
    else
{$ENDIF}
      LPlw^ := TRendererCacheWalls.dc32cache[LHash][LIndex].dc32[0];
    TRendererCacheWalls.dc32cache[LHash][LIndex].UID := LUID;
  end;
  TRendererColumnDrawers.dc_texturefactorbits := 0;
  TRendererCacheWalls.dc32cache[LHash][LIndex].tic := TGameSession.GameTic;
  TRendererColumnDrawers.dc_source32 := PLongWordArray(TRendererCacheWalls.dc32cache[LHash][LIndex].dc32);
  TRendererTallColumnDrawers.dc_height := TRendererData.texturecolumnheight[ARtex];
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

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
//  32 bit software rendering span cache (flats)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_cache_flats;

{$I Doom32.inc}

interface

uses
  r_flatinfo,
  DelphiDoom.Imaging.Intf,
  DelphiDoom.Imaging.ImagingSpanGrower.Intf,
  DelphiDoom.Engine.Texture.Intf;

const
// Flat cache
  FLAT32CACHESIZE = 2048;
  CACHEFLATMASK = FLAT32CACHESIZE - 1;

type
  ds32_t = array[0..4096 * 4096 - 1] of Cardinal;
  Pds32_t = ^ds32_t;

  ds32cacheinfo_t = record
    ds32: array[FS64x64..FS4096x4096] of Pds32_t;
    lump: integer;
    scale: dsscale_t;
    size: integer;
  end;
  Pds32cacheinfo_t = ^ds32cacheinfo_t;
  ds32cacheinfo_tPArray = array[0..FLAT32CACHESIZE - 1] of Pds32cacheinfo_t;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererCacheFlats = class sealed
  public
    //==============================================================================
    //
    // R_ConfigureFlatCache
    // The grower of the 64x64 flats of Framework\Formati\Imaging, given by the composition root
    //
    //==============================================================================
    /// <summary>
    ///   Stores the span grower that scales 64x64 flats up to 128, 256 or 512 pixels; given by the composition root
    ///   and used by the flat cache when a larger flat is needed. Without it R_GrowSpan stops with an I_Error.
    /// </summary>
    class procedure R_ConfigureFlatCache(const AGrower: IImagingSpanGrower); static;
    //==============================================================================
    //
    // R_ConfigureFlatTextures
    // The external textures (useexternaltextures), given by the composition root
    //
    //==============================================================================
    /// <summary>
    ///   Stores the external texture files service used to load replacement flat textures (useexternaltextures);
    ///   given by the composition root.
    /// </summary>
    class procedure R_ConfigureFlatTextures(const AFiles: IEngineTextureFiles); static;
    //==============================================================================
    //
    // R_ReadDS32Cache
    //
    //==============================================================================
    /// <summary>
    ///   Prepares the 32 bit flat for FLAT before spans are drawn. It looks the flat up in the hashed cache, on a
    ///   miss converts the lump or external texture to 32 bit pixels with the current palette and gamma (growing it
    ///   for hires detail), and sets the span registers ds_source32, ds_scale and ds_size for the span drawers.
    ///   Counts hits and misses in the cache statistics.
    /// </summary>
    class procedure R_ReadDS32Cache(const flat: integer); static;
    //==============================================================================
    //
    // R_Get_ds32
    //
    //==============================================================================
    /// <summary>
    ///   Returns the pixel buffer of cache item P for its current scale or size, allocating it the first time it is
    ///   needed.
    /// </summary>
    class function R_Get_ds32(AP: Pds32cacheinfo_t): Pds32_t; static;
    //==============================================================================
    //
    // R_FlatScaleFromSize
    //
    //==============================================================================
    /// <summary>
    ///   Determines the scale of a flat lump of SIZE bytes: if the lump size matches one of the hires flat sizes of
    ///   the table (and the flat has no size set yet) that scale is returned, otherwise the normal 64x64 scale.
    /// </summary>
    class function R_FlatScaleFromSize(const AFlat, ASize: integer): dsscale_t; static;
    //==============================================================================
    //
    // R_ClearDS32Cache
    //
    //==============================================================================
    /// <summary>
    ///   Destroys the external 32 bit flat textures of all flats and frees the pixel buffers and the items of the
    ///   span cache. Used when the cache must be rebuilt, for example at level change or when detail settings change.
    /// </summary>
    class procedure R_ClearDS32Cache; static;
    //==============================================================================
    //
    // R_ResetDS32Cache
    //
    //==============================================================================
    /// <summary>
    ///   Invalidates every cache item (sets its lump to -1) without freeing memory, so each flat is converted again
    ///   the next time it is drawn.
    /// </summary>
    class procedure R_ResetDS32Cache; static;
    //==============================================================================
    //
    // R_InitDS32Cache
    //
    //==============================================================================
    /// <summary>
    ///   Sets all the items of the flat span cache to nil; called when the renderer starts.
    /// </summary>
    class procedure R_InitDS32Cache; static;
    //==============================================================================
    //
    // R_ShutDownDS32Cache
    //
    //==============================================================================
    /// <summary>
    ///   Clears the flat cache with R_ClearDS32Cache and frees whatever cache items are left; called when the
    ///   renderer shuts down.
    /// </summary>
    class procedure R_ShutDownDS32Cache; static;
  end;

implementation

uses
  d_delphi,
  mt_utils,
  i_system,
  DelphiDoom.Engine.Texture.Item,
  r_cache_main,
{$IFDEF DOOM_OR_STRIFE}
  r_colormaps,
  r_diher,
{$ENDIF}
  r_data,
  r_span,
  r_flat32,
  r_span32,
  r_hires,
  r_mmx,
  v_video,
  w_wad,
  z_zone,
  DelphiDoom.Imaging.Types;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererCacheFlatsLocal = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      span_grower: IImagingSpanGrower = nil;
      flat_texturefiles: IEngineTextureFiles = nil;
    class var
      ds32cache: ds32cacheinfo_tPArray;
  public
    class procedure R_GrowSpan(const AP: Pds32cacheinfo_t; const ANewscale: dsscale_t); static;
  end;

//==============================================================================
//
// R_ConfigureFlatCache
//
//==============================================================================
class procedure TRendererCacheFlats.R_ConfigureFlatCache(const AGrower: IImagingSpanGrower);
begin
  TRendererCacheFlatsLocal.span_grower := AGrower;
end;

//==============================================================================
//
// R_ConfigureFlatTextures
//
//==============================================================================
class procedure TRendererCacheFlats.R_ConfigureFlatTextures(const AFiles: IEngineTextureFiles);
begin
  TRendererCacheFlatsLocal.flat_texturefiles := AFiles;
end;

//==============================================================================
//
// R_GrowSpan
// The 64x64 pixels of the cache go to the grower of Framework\Formati\Imaging and the
// bigger flat comes back in the same cache item (it was r_grow.pas)
//
//==============================================================================
class procedure TRendererCacheFlatsLocal.R_GrowSpan(const AP: Pds32cacheinfo_t; const ANewscale: dsscale_t);
var
  LSource: TImagingPixels;
  LGrown: TImagingPixels;
begin
  if not Assigned(span_grower) then
    I_Error('R_GrowSpan(): the images are not configured (ComposeEngine was not called)');

  if AP.scale <> ds64x64 then
    exit;

  SetLength(LSource, 4096);
  Move(TRendererCacheFlats.R_Get_ds32(AP)[0], LSource[0], 4096 * SizeOf(Cardinal));

  case ANewscale of
    ds128x128: LGrown := span_grower.Grow64to128(LSource);
    ds256x256: LGrown := span_grower.Grow64to256(LSource);
  else
    LGrown := span_grower.Grow64to512(LSource);
  end;

  AP.scale := ANewscale;
  Move(LGrown[0], TRendererCacheFlats.R_Get_ds32(AP)[0], Length(LGrown) * SizeOf(Cardinal));
end;

//==============================================================================
//
// R_ReadDS32Cache
//
//==============================================================================
class procedure TRendererCacheFlats.R_ReadDS32Cache(const flat: integer);
var
  cachemiss: boolean;
  hash: integer;
  t: PTexture;
  pds: Pds32cacheinfo_t;
  pds32: Pds32_t;
  plw: PLongWord;
  src1: PByte;
  i: integer;
  fsize: integer;
  r1, b1, g1: byte;
  r2, g2, b2: byte;
  r, g, b: Cardinal;
  c: Cardinal;
{$IFDEF DOOM_OR_STRIFE}
  dihertable: Pdihertable_t;
{$ENDIF}
  lump: integer;
  lumplen: integer;
  loops: integer;
  curgamma: PByteArray;
  pb: PByte;
  pbstop: PByte;
  tpal: PLongWordArray;
  numpixels: integer;
  flatname: string;
begin
  TRendererSpanDrawers.ds_source := nil;
  cachemiss := false;
  hash := flat and CACHEFLATMASK;
  if not Assigned(TRendererCacheFlatsLocal.ds32cache[hash]) then
  begin
    TRendererCacheFlatsLocal.ds32cache[hash] := TDelphiRoutines.mallocz(SizeOf(ds32cacheinfo_t));
    cachemiss := true;
  end;
  pds := TRendererCacheFlatsLocal.ds32cache[hash];
  lump := TRendererData.R_GetLumpForFlat(flat);
  if cachemiss or (pds.lump <> lump) then
  begin
    // JVAL
    // 32 bit span cache miss
    // We render the flats buffer in a single thread (why not multiple threads here?)
    // This is just a tiny performance loss because:
    //  1) the column drawing threads are still working parallel
    //  2) we will render in single thread only a portion of the total flats of the frame
    if TSystemRoutines.usemultithread then
      if pds.lump <> lump then
        TRendererFlats32.R_RenderSingleThreadFlats32;

    inc(TRendererCacheMain.c_smiss);
    pds.lump := lump;
    t := TRendererData.flats[TRendererData.flats[flat].translation].flat32;
    if TRendererHires.useexternaltextures and (not Assigned(t)) then
    begin
      flatname := TWadRoutines.W_GetNameForNum(lump);
      t := TRendererCacheFlatsLocal.flat_texturefiles.LoadTexture(flatname);
      if not Assigned(t) then // JVAL: This allow to use Doomsday resource pack
        t := TRendererCacheFlatsLocal.flat_texturefiles.LoadTexture('flat-' + flatname);
      if not Assigned(t) then
        TRendererData.flats[TRendererData.flats[flat].translation].flat32 := pointer($1) // Mark as missing
      else
      begin
        if TRendererData.flats[TRendererData.flats[flat].translation].size > 0 then
          fsize := dsscalesize[TRendererData.flats[TRendererData.flats[flat].translation].size].flatsize
        else
        begin
          if t.GetWidth <= 64 then
            fsize := 64
          else if t.GetWidth <= 128 then
            fsize := 128
          else if t.GetWidth <= 256 then
            fsize := 256
          else
            fsize := 512;
        end;
        t.ScaleTo(fsize, fsize);
        TRendererData.flats[TRendererData.flats[flat].translation].flat32 := t;
      end;
    end;

    pds.size := TRendererData.flats[TRendererData.flats[flat].translation].size;
    if TRendererHires.useexternaltextures and (NativeInt(t) > $1) then // if we have a hi resolution flat
    begin
      fsize := t.GetWidth;
      if pds.size > 0 then
        pds.scale := ds64x64
      else
      begin
        if fsize = 512 then
          pds.scale := ds512x512
        else if fsize = 256 then
          pds.scale := ds256x256
        else if fsize = 128 then
          pds.scale := ds128x128
        else
          pds.scale := ds64x64;
      end;
      numpixels := fsize * fsize;
      pds32 := R_Get_ds32(pds);
      curgamma := @TVideoRoutines.gammatable[TVideoRoutines.usegamma]; // To Adjust gamma

      if (t.GetBytesPerPixel = 1)
{$IFDEF DOOM_OR_STRIFE} and (not Assigned(TRendererColormapsState.customcolormap))
{$ENDIF} then
      begin
        r1 := TRendererHires.pal_color;
        g1 := TRendererHires.pal_color shr 8;
        b1 := TRendererHires.pal_color shr 16;
        c := curgamma[r1] + curgamma[g1] shl 8 + curgamma[b1] shl 16;
        t.SetPalColor(c);
        plw := @pds32[0];
        tpal := PLongWordArray(t.GetTransformedPalette);
        pb := PByte(t.GetImage);
        pbstop := PByte(NativeInt(pb) + numpixels);
        while NativeInt(pb) < NativeInt(pbstop) do
        begin
          plw^ := tpal[pb^];
          inc(plw);
          inc(pb);
        end;
      end
      else
      begin
{$IFDEF DOOM_OR_STRIFE}
        if t.GetBytesPerPixel = 1 then
          t.ConvertTo32bit;
{$ENDIF}

        TWorkerRoutines.MT_memcpy(pds32, t.GetImage, numpixels * SizeOf(Cardinal), 2);

        // Simulate palette changes
        plw := @pds32[0];

{$IFDEF DOOM_OR_STRIFE}
{        if customcolormap <> nil then
        begin
          for i := 0 to numpixels - 1 do
          begin
            plw^ := R_CustomColorMapColor32(customcolormap, plw^);
            inc(plw);
          end;
          dec(plw, numpixels);
        end;}
        if Assigned(TRendererColormapsState.customcolormap) then
        begin
          dihertable := @TRendererColormapsState.customcolormap.dihertable;
          for i := 0 to numpixels - 1 do
          begin
            c := plw^;
            b2 := (c shr 16) shr DIHERSHIFT;
            g2 := ((c shr 8) and $FF) shr DIHERSHIFT;
            r2 := (c and $FF) shr DIHERSHIFT;
            plw^ := dihertable[b2, g2, r2];
            inc(plw);
          end;
          dec(plw, numpixels);
        end;
{$ENDIF}

        if TRendererHires.dc_32bittexturepaletteeffects and (TRendererHires.pal_color <> 0) then
        begin
          r1 := TRendererHires.pal_color;
          g1 := TRendererHires.pal_color shr 8;
          b1 := TRendererHires.pal_color shr 16;
          loops := numpixels div 64;
          if TVideoRoutines.usegamma > 0 then
          begin
            {$DEFINE USEGAMMA}
            {$UNDEF TRANSPARENCYNEEDED}
            for i := 0 to loops - 1 do
            begin
              {$I R_CachePaletteSimulation64.inc}
            end;
          end
          else
          begin
            if not TRendererMmx.R_BatchColorAdd32_MMX(plw, TRendererHires.pal_color, numpixels) then
            begin
              {$UNDEF USEGAMMA}
              {$UNDEF TRANSPARENCYNEEDED}
              for i := 0 to loops - 1 do
              begin
                {$I R_CachePaletteSimulation64.inc}
              end;
            end;
          end
        end
        else
        begin
          if TVideoRoutines.usegamma > 0 then
          begin
            pb := PByte(plw);
            loops := numpixels;
            while loops > 0 do
            begin
              pb^ := curgamma[pb^];
              inc(pb);
              pb^ := curgamma[pb^];
              inc(pb);
              pb^ := curgamma[pb^];
              inc(pb, 2);
              dec(loops);
            end;
          end;
        end;
      end;

    end
    else
    begin
      TRendererSpanDrawers.ds_source := TWadRoutines.W_CacheLumpNum(lump, PU_STATIC);
      lumplen := TWadRoutines.W_LumpLength(lump);
      pds.size := TRendererData.flats[TRendererData.flats[flat].translation].size;
      if pds.size = 0 then
        pds.scale := R_FlatScaleFromSize(flat, lumplen)
      else
        pds.scale := ds64x64;

      src1 := @TRendererSpanDrawers.ds_source[0];
      pds32 := R_Get_ds32(pds);
      plw := @pds32[0];
      if lumplen < $1000 then
        loops := lumplen div 64
      else
{$IFNDEF NO_INLINE_LOOPS}
        loops := dsscalesize[TDelphiRoutines.MaxI(Ord(pds.scale), pds.size)].memsize div 64;
      for i := 0 to loops - 1 do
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
{$ELSE}
        loops := dsscalesize[TDelphiRoutines.MaxI(Ord(pds.scale), pds.size)].memsize;
      for i := 0 to loops - 1 do
      begin
        {$UNDEF LASTLOOP}
        {$I R_ReadDC32Cache_Loop1.inc}
{$ENDIF}
      end;
      TZoneRoutines.Z_ChangeTag(TRendererSpanDrawers.ds_source, PU_CACHE);
    end;
    if (TRendererHires.detailLevel >= DL_NORMAL) and (pds.scale = ds64x64) and (pds.size = FS64x64) then
    begin
      if TRendererHires.extremeflatfiltering then
      begin
        if pds.size = 0 then
        begin
          if TRendererHires.detailLevel = DL_ULTRARES then
            TRendererCacheFlatsLocal.R_GrowSpan(pds, ds512x512)
          else if TRendererHires.detailLevel = DL_HIRES then
            TRendererCacheFlatsLocal.R_GrowSpan(pds, ds256x256)
          else
            TRendererCacheFlatsLocal.R_GrowSpan(pds, ds128x128);
        end;
      end
      else
      begin
        if pds.size = 0 then
        begin
          if TRendererHires.detailLevel = DL_ULTRARES then
            TRendererCacheFlatsLocal.R_GrowSpan(pds, ds256x256)
          else if TRendererHires.detailLevel = DL_HIRES then
            TRendererCacheFlatsLocal.R_GrowSpan(pds, ds128x128);
        end;
      end;
      pds32 := R_Get_ds32(pds);
    end;
  end
  else
    pds32 := R_Get_ds32(pds);
  TRendererSpan32Registers.ds_source32 := PLongWordArray(pds32);
  TRendererFlatInfo.ds_scale := pds.scale;
  TRendererSpanRegisters.ds_size := pds.size;
  inc(TRendererCacheMain.c_stot);
end;

//==============================================================================
//
// R_Get_ds32
//
//==============================================================================
class function TRendererCacheFlats.R_Get_ds32(AP: Pds32cacheinfo_t): Pds32_t;
begin
  result := AP.ds32[TDelphiRoutines.MaxI(Ord(AP.scale), AP.size)];
  if not Assigned(result) then
  begin
    result := TDelphiRoutines.malloc(dsscalesize[TDelphiRoutines.MaxI(Ord(AP.scale), AP.size)].memsize * SizeOf(Cardinal));
    AP.ds32[TDelphiRoutines.MaxI(Ord(AP.scale), AP.size)] := result;
  end;
end;

//==============================================================================
//
// R_ResetDS32Cache
//
//==============================================================================
class procedure TRendererCacheFlats.R_ResetDS32Cache;
var
  LI: integer;
begin
  for LI := 0 to FLAT32CACHESIZE - 1 do
    if Assigned(TRendererCacheFlatsLocal.ds32cache[LI]) then
      TRendererCacheFlatsLocal.ds32cache[LI].lump := -1;
end;

//==============================================================================
//
// R_ClearDS32Cache
//
//==============================================================================
class procedure TRendererCacheFlats.R_ClearDS32Cache;
var
  LI, LJ: integer;
begin
  for LI := 0 to TRendererData.numflats - 1 do
  begin
    if Cardinal(TRendererData.flats[LI].flat32) > 1 then
      dispose(TRendererData.flats[LI].flat32, destroy);
    TRendererData.flats[LI].flat32 := nil;
  end;

  for LI := 0 to FLAT32CACHESIZE - 1 do
    if Assigned(TRendererCacheFlatsLocal.ds32cache[LI]) then
    begin
      for LJ := FS64x64 to FS4096x4096 do
        if Assigned(TRendererCacheFlatsLocal.ds32cache[LI].ds32[LJ]) then
          TDelphiRoutines.memfree(pointer(TRendererCacheFlatsLocal.ds32cache[LI].ds32[LJ]), dsscalesize[LJ].memsize * SizeOf(Cardinal));
      TDelphiRoutines.memfree(pointer(TRendererCacheFlatsLocal.ds32cache[LI]), SizeOf(ds32cacheinfo_t));
    end
end;

//==============================================================================
//
// R_FlatScaleFromSize
//
//==============================================================================
class function TRendererCacheFlats.R_FlatScaleFromSize(const AFlat, ASize: integer): dsscale_t;
var
  LI: integer;
begin
  // JVAL
  // Determine hi-resolution flats inside wad
  // The lump size of a hi resolution flat must fit dsscalesize
  if TRendererData.flats[TRendererData.flats[AFlat].translation].size = 0 then
    for LI := FS64x64 to FS4096x4096 do
      if ASize = dsscalesize[LI].memsize then
      begin
        result := dsscale_t(LI);
        exit;
      end;
  result := ds64x64;
end;

//==============================================================================
//
// R_InitDS32Cache
//
//==============================================================================
class procedure TRendererCacheFlats.R_InitDS32Cache;
var
  LI: integer;
begin
  for LI := 0 to FLAT32CACHESIZE - 1 do
    TRendererCacheFlatsLocal.ds32cache[LI] := nil;
end;

//==============================================================================
//
// R_ShutDownDS32Cache
//
//==============================================================================
class procedure TRendererCacheFlats.R_ShutDownDS32Cache;
var
  LI: integer;
begin
  R_ClearDS32Cache;
  for LI := 0 to FLAT32CACHESIZE - 1 do
    if Assigned(TRendererCacheFlatsLocal.ds32cache[LI]) then
      TDelphiRoutines.memfree(pointer(TRendererCacheFlatsLocal.ds32cache[LI]), SizeOf(ds32cacheinfo_t));
end;

end.

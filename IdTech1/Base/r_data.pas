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
//  Refresh module, data I/O, caching, retrieval of graphics
//  by name.
//  Preparation of data for rendering,
//  generation of lookups, caching, retrieval by name.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_data;

{$I Doom32.inc}

interface

uses
  d_delphi,
  m_fixed,
  r_defs,
  w_wad,
  DelphiDoom.TextureDefs.Intf,
  DelphiDoom.Imaging.Intf,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Engine.Palette.Intf,
  DelphiDoom.Engine.Voxel.Intf,
  DelphiDoom.MathCore.Intf,
  DelphiDoom.Pak.Intf,
  DelphiDoom.Renderer.Types,
  DelphiDoom.Renderer.Intf;

// Retrieve column data for span blitting.
{$IFNDEF OPENGL}

{$ENDIF}

{$IFNDEF OPENGL}

//==============================================================================
// R_GetDSs
//
// Retrieve ds_sources
//
//==============================================================================
procedure R_GetDSs(const AFlat: integer);
{$ENDIF}

//==============================================================================
//
// R_GetLumpForFlat
//
//==============================================================================
function R_GetLumpForFlat(const AFlat: integer): integer;

{$IFNDEF OPENGL}

//==============================================================================
// R_GetDCs
//
// Retrieve dc_sources
//
//==============================================================================
procedure R_GetDCs(const ATexture: integer; const AColumn: integer);
{$ENDIF}

//==============================================================================
// R_InitData
//
// I/O, setting up the stuff.
//
//==============================================================================
procedure R_InitData;

//==============================================================================
//
// R_ConfigureTextureDefs
//
//==============================================================================
procedure R_ConfigureTextureDefs(const ALoader: ITextureDefsLoader);

//==============================================================================
//
// R_ConfigureFlatInfo
// The parser of FLATINFO, the catalog of the flats and the PAK file system
// (FLATINFO files), given by the composition root
//
//==============================================================================
procedure R_ConfigureFlatInfo(const AParser: ITextureDefsFlatInfoParser; const ACatalog: ITextureDefsFlatCatalog;
  const APakFiles: IPakFileSystem);

//==============================================================================
//
// R_ConfigureColormaps
//
//==============================================================================
procedure R_ConfigureColormaps(const AMatcher: IColorMatcher; const APreparer: IColormapPreparer;
  const APalette: IEngineDefaultPalette);

//==============================================================================
//
// R_ConfigureComposite
//
//==============================================================================
procedure R_ConfigureComposite(const APainter: IImagingColumnPainter;
  const ARebuilder: IImagingColumnRebuilder);

//==============================================================================
//
// R_ConfigureVoxelSprites
// The maker of the sprites of the voxels without a patch (R_InitSpriteLumps)
//
//==============================================================================
procedure R_ConfigureVoxelSprites(const ASprites: IEngineVoxelSprites);

//==============================================================================
//
// R_ConfigureNameHash
//
//==============================================================================
procedure R_ConfigureNameHash(const ATable: IStringHashTable);

//==============================================================================
//
// R_ConfigureTextureLookup
// The builder of the column tables of the textures (R_GenerateLookup)
//
//==============================================================================
procedure R_ConfigureTextureLookup(const ALookup: IRendererTextureLookup);

//==============================================================================
//
// R_ConfigureLumpRanges
// The finder of the ranges of the flats and of the sprites and the reader of the
// sprite headers (R_InitFlats, R_InitSpriteLumps)
//
//==============================================================================
procedure R_ConfigureLumpRanges(const ARanges: IRendererLumpRanges;
  const ASpriteTable: IRendererSpriteTableBuilder);

//==============================================================================
//
// R_ConfigurePrecache
// The planner of what a level uses (R_PrecacheLevel) and the rules of the game for the
// textures of the sides
//
//==============================================================================
procedure R_ConfigurePrecache(const APlanner: IRendererPrecachePlanner;
  const AProfile: TRendererProfile);

//==============================================================================
//
// R_FreeMemory
//
//==============================================================================
procedure R_FreeMemory;

//==============================================================================
//
// R_PrecacheLevel
//
//==============================================================================
procedure R_PrecacheLevel;

//==============================================================================
// R_FlatNumForName
//
// Retrieval.
// Floor/ceiling opaque texture tiles,
// lookup by name. For animation?
//
//==============================================================================
function R_FlatNumForName(const AName: string): integer;

//==============================================================================
//
// R_SafeFlatNumForName
//
//==============================================================================
function R_SafeFlatNumForName(const AName: string): integer;

//==============================================================================
//
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
// R_NewFlatNumForLump
//
//==============================================================================
function R_NewFlatNumForLump(const ALump: integer): integer;

//==============================================================================
//
{$ENDIF}
// R_CacheFlat
//
//==============================================================================

//==============================================================================
// R_CheckTextureNumForName
//
// Called by P_Ticker for switches and animations,
// returns the texture number for the texture name.
//
//==============================================================================
function R_CheckTextureNumForName(const AName: string): integer;

//==============================================================================
//
// R_SafeTextureNumForName
//
//==============================================================================
function R_SafeTextureNumForName(const AName: string): integer;

//==============================================================================
//
// R_NameForSideTexture
//
//==============================================================================
function R_NameForSideTexture(const ASide: SmallInt): char8_t;

//==============================================================================
//
// R_TextureNumForName
//
//==============================================================================
function R_TextureNumForName(const AName: string): integer;

var
// for global animation
  texturetranslation: PIntegerArray;

// needed for texture pegging
  textureheight: Pfixed_tArray;
// JVAL: 20200112 - For tall textures
  texturecolumnheight: PIntegerArray;
  texturecolumnheightfrac: PIntegerArray;
  texturecompositesize: PIntegerArray;

  firstspritelump: integer;
  lastspritelump: integer;

// needed for pre rendering
  spritewidth: Pfixed_tArray;
  spriteoffset: Pfixed_tArray;
  spritetopoffset: Pfixed_tArray;
  spritepresent: PBooleanArray;

{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  def_colormaps: PByteArray;
{$ENDIF}
  fog_colormaps: PByteArray;  // JVAL: Mars fog sectors
  colormaps: PByteArray;
  colormaps32: PLongWordArray;
  fog_colormaps32: PLongWordArray;  // JVAL: Mars fog sectors
{$IFDEF DOOM}
  inversecolormap32: array[0..255] of LongWord;
{$ENDIF}

var
  firstflat: integer;
  lastflat: integer;
  numflats: integer;
  maxvisplane: integer = -1;

//==============================================================================
//
// R_SetupLevel
//
//==============================================================================
procedure R_SetupLevel;

var
  numtextures: integer;
  textures: Ptexture_tPArray;
  flats: PflatPArray;
{$IF DEFINED(HERETIC)}
  aprox_black: byte = 254;
  aprox_red: byte = 160;
{$ELSEIF DEFINED(HEXEN)}
  aprox_black: byte = 186;
  aprox_red: byte = 181;
  LevelUseFog: boolean;
  fogmaplump: integer = -1;
  colormaplump: integer = -1;

var
  enableflatscrolling: boolean;

//==============================================================================
//
// R_ChangeColormap
//
//==============================================================================
procedure R_ChangeColormap(const ALumpName: string);
{$ELSEIF DEFINED(STRIFE)}
  aprox_black: byte = 239;
  aprox_red: byte = 234;
{$ELSE}
  aprox_black: byte = 247;
  aprox_red: byte = 176;
{$ENDIF}

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererData = class sealed
  public
{$IFNDEF OPENGL}
    //==============================================================================
    //
    // R_GetColumn
    //
    //==============================================================================
    /// <summary>The column AColumn (wrapped on the width) of the texture ATexture, ready to draw</summary>
    class function R_GetColumn(const ATexture: integer; AColumn: integer): PByteArray; static;
{$ENDIF}
  end;

implementation

uses
  DelphiDoom.Renderer.Profiles,
  DelphiDoom.Renderer.TextureNameSearch,
  DelphiDoom.TextureDefs.Types,
  DelphiDoom.Imaging.Types,
  DelphiDoom.Palette.Types,
  DelphiDoom.Definitions.Types,
  DelphiDoom.Definitions.TerrainTables,
{$IFDEF FPC}
  d_fpc,
{$ENDIF}
  d_think,
{$IFDEF STRIFE}
  d_check,
{$ENDIF}
  i_system,
  p_setup,
  p_tick,
  p_mobj_h,
  p_mobj,
  p_local,
{$IFDEF HEXEN}
  p_anim,
{$ENDIF}
  r_sky,
  r_things,
  r_bsp,
  r_hires,
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  r_colormaps,
{$ENDIF}
  r_pk3textures,
{$IFNDEF OPENGL}
  r_column,
  r_tallcolumn,
  r_span,
  r_cache_walls,
  r_cache_flats,
{$IFNDEF STRIFE}
  r_col_fz,
{$ENDIF}
  r_3dfloors, // JVAL: 3d Floors
  r_slopes, // JVAL: Slopes
  r_patch,
{$ENDIF}
  r_flatinfo,
{$IFDEF HEXEN}
  r_main,
{$ENDIF}
  v_data,
  v_video,
  w_sprite,
  z_zone;

var
  voxel_sprites: IEngineVoxelSprites = nil;
  color_matcher: IColorMatcher = nil;
  colormap_preparer: IColormapPreparer = nil;
  default_palette: IEngineDefaultPalette = nil;
  texturedefs_loader: ITextureDefsLoader;
  flatinfo_parser: ITextureDefsFlatInfoParser = nil;
  flatinfo_catalog: ITextureDefsFlatCatalog = nil;
  flatinfo_pakfiles: IPakFileSystem = nil;
  composite_painter: IImagingColumnPainter = nil;
  composite_rebuilder: IImagingColumnRebuilder = nil;
  texture_lookup: IRendererTextureLookup = nil;
  lump_ranges: IRendererLumpRanges = nil;
  sprite_table_builder: IRendererSpriteTableBuilder = nil;
  precache_planner: IRendererPrecachePlanner = nil;
  renderer_profile: TRendererProfile;
  // the last index found for a name of a flat or of a texture (one table for both, as the
  // old global hash of m_hash): every answer is checked against flats[] or textures[]
  name_hash: IStringHashTable = nil;

//==============================================================================
//
// R_ConfigureNameHash
// The hash table of the names of Framework\MathCore, given by the composition root
//
//==============================================================================
procedure R_ConfigureNameHash(const ATable: IStringHashTable);
begin
  name_hash := ATable;
end;

//==============================================================================
//
// R_ConfigureTextureLookup
// The builder of the column tables of IdTech1\Renderer, given by the composition root
//
//==============================================================================
procedure R_ConfigureTextureLookup(const ALookup: IRendererTextureLookup);
begin
  texture_lookup := ALookup;
end;

//==============================================================================
//
// R_ConfigureLumpRanges
// The finder of the ranges of the flats and of the sprites and the reader of the
// sprite headers, given by the composition root
//
//==============================================================================
procedure R_ConfigureLumpRanges(const ARanges: IRendererLumpRanges;
  const ASpriteTable: IRendererSpriteTableBuilder);
begin
  lump_ranges := ARanges;
  sprite_table_builder := ASpriteTable;
end;

//==============================================================================
//
// R_ConfigurePrecache
// The planner of what a level uses and the rules of the game, given by the composition root
//
//==============================================================================
procedure R_ConfigurePrecache(const APlanner: IRendererPrecachePlanner;
  const AProfile: TRendererProfile);
begin
  precache_planner := APlanner;
  renderer_profile := AProfile;
end;

//==============================================================================
//
// R_RendererProfile
//
//==============================================================================
function R_RendererProfile: TRendererProfile;
begin
  if not Assigned(precache_planner) then
    I_Error('R_RendererProfile(): R_ConfigurePrecache() was not called');
  Result := renderer_profile;
end;

//==============================================================================
//
// R_NameHash
//
//==============================================================================
function R_NameHash: IStringHashTable;
begin
  if not Assigned(name_hash) then
    I_Error('R_NameHash(): R_ConfigureNameHash() was not called');
  result := name_hash;
end;

//==============================================================================
//
// R_ConfigureColormaps
// The color matcher and the colormap preparer of Framework\Palette, given by the
// composition root
//
//==============================================================================
procedure R_ConfigureColormaps(const AMatcher: IColorMatcher; const APreparer: IColormapPreparer;
  const APalette: IEngineDefaultPalette);
begin
  color_matcher := AMatcher;
  colormap_preparer := APreparer;
  default_palette := APalette;
end;

//==============================================================================
//
// R_ConfigureComposite
// The painter and the rebuilder of columns of Framework\Imaging, given by the
// composition root
//
//==============================================================================
procedure R_ConfigureComposite(const APainter: IImagingColumnPainter;
  const ARebuilder: IImagingColumnRebuilder);
begin
  composite_painter := APainter;
  composite_rebuilder := ARebuilder;
end;

//==============================================================================
//
// Graphics.
// DOOM graphics for walls and sprites
// is stored in vertical runs of opaque pixels (posts).
// A column is composed of zero or more posts,
// a patch or sprite is composed of zero or more columns.
//
// R_GenerateCompositeInto
// Using the texture definition,
//  the composite texture is created from the patches,
//  and each column is cached.
// The columns are clipped and drawn by the painter and the multipatched
//  ones are rebuilt from the transparency marks by the rebuilder
//
//==============================================================================
procedure R_GenerateCompositeInto(const ATextureNumber: integer; ABlock: PByteArray);
var
  LTexture: Ptexture_t;
  LPatch: Ptexpatch_t;
  LRealpatch: Ppatch_t;
  LX1: integer;
  LX2: integer;
  LIndex: integer;
  LCofs: PIntegerArray;
  LCollump: PSmallIntArray;
  LColofs: PIntegerArray;
  LTextureWidth: integer;
  LTextureHeight: integer;
  LLumpSize: integer;
  LComposite: TArray<Byte>;
  LPatchbytes: TArray<Byte>;
  LMarks: TArray<Byte>;
begin
  if (not Assigned(composite_painter)) or (not Assigned(composite_rebuilder)) then
    I_Error('R_GenerateComposite(): the composite builders are not configured (ComposeEngine was not called)');

  LTexture := textures[ATextureNumber];
  LTextureWidth := LTexture.width;
  LTextureHeight := LTexture.height;

  SetLength(LComposite, texturecompositesize[ATextureNumber]);
  if LTexture.patchcount > 1 then
    SetLength(LMarks, LTextureWidth * LTextureHeight);

  LCollump := texturecolumnlump[ATextureNumber];
  LColofs := texturecolumnofs[ATextureNumber];

  LPatch := @(LTexture.patches[0]);

  try
    // Composite the columns together.
    for LIndex := 0 to LTexture.patchcount - 1 do
    begin
{$IFDEF DOOM}
      // the same patches that R_GenerateLookup counted: it ignores what is not a patch
      if (LPatch.patch < 0) or (TWadRoutines.W_LumpFlags(LPatch.patch) and (TYPE_PATCH or TYPE_SPRITE) = 0) then
      begin
        inc(LPatch);
        Continue;
      end;
{$ENDIF}
      LRealpatch := TWadRoutines.W_CacheLumpNum(LPatch.patch, PU_STATIC);
      LLumpSize := TWadRoutines.W_LumpLength(LPatch.patch);
      SetLength(LPatchbytes, LLumpSize);
      if LLumpSize > 0 then
        memcpy(@LPatchbytes[0], LRealpatch, LLumpSize);
      Z_ChangeTag(LRealpatch, PU_CACHE);

      LX1 := LPatch.originx;
      LX2 := LX1 + Ppatch_t(@LPatchbytes[0]).width;

      LCofs := PIntegerArray(NativeInt(@Ppatch_t(@LPatchbytes[0]).columnofs) - LX1 * SizeOf(integer));

      if LX1 < 0 then
        LX1 := 0;

      if LX2 > LTextureWidth then
        LX2 := LTextureWidth;

      while LX1 < LX2 do
      begin
        // Column does not have multiple patches?
        if LCollump[LX1] < 0 then
          composite_painter.Paint(LPatchbytes, LCofs[LX1], LComposite, LColofs[LX1], LPatch.originy,
            LTextureHeight, LMarks, LX1 * LTextureHeight);
        inc(LX1);
      end;
      inc(LPatch);
    end;

    if LTexture.patchcount > 1 then
      for LIndex := 0 to LTextureWidth - 1 do
        if LCollump[LIndex] < 0 then // process only multipatched columns
          composite_rebuilder.Rebuild(LComposite, LColofs[LIndex] - 3, LMarks, LIndex * LTextureHeight, LTextureHeight);
  except
    on E: EImagingException do
      I_Error('R_GenerateComposite(): %s (texture %s, %dx%d, %d patches)', [E.Message, TWadRoutines.char8tostring(LTexture.name), LTextureWidth, LTextureHeight, LTexture.patchcount]);
  end;

  if Length(LComposite) > 0 then
    memcpy(ABlock, @LComposite[0], Length(LComposite));
end;

//==============================================================================
//
// R_GenerateComposite
// Using the texture definition,
//  the composite texture is created from the patches,
//  and each column is cached.
//
//==============================================================================
procedure R_GenerateComposite(const ATextureNumber: integer);
var
  LBlock: PByteArray;
begin
  LBlock := Z_Malloc(texturecompositesize[ATextureNumber], PU_STATIC, @texturecomposite[ATextureNumber]);

  R_GenerateCompositeInto(ATextureNumber, LBlock);

  // Now that the texture has been built in column cache,
  //  it is purgable from zone memory.
  Z_ChangeTag(LBlock, PU_CACHE);
end;

//==============================================================================
//
// R_GenerateLookup
//
//==============================================================================
procedure R_GenerateLookup(const ATextureNumber: integer);
var
  LTexture: Ptexture_t;
  LPatch: Ptexpatch_t;
  LCollump: PSmallIntArray;
  LColofs: PIntegerArray;  //PWordArray; // 64k
  LInfo: TRendererTextureInfo;
  LLookuplump: TArray<Integer>;
  LLookupofs: TArray<Integer>;
  LIndex: integer;
begin
  if not Assigned(texture_lookup) then
    I_Error('R_GenerateLookup(): the texture lookup is not configured (ComposeEngine was not called)');

  LTexture := textures[ATextureNumber];

  // Composited texture not created yet.
  texturecomposite[ATextureNumber] := nil;

  texturecompositesize[ATextureNumber] := 0;
  LCollump := texturecolumnlump[ATextureNumber];
  LColofs := texturecolumnofs[ATextureNumber];

  // The placement of the patches on the texture
  LInfo.Number := ATextureNumber;
  LInfo.Name := TWadRoutines.char8tostring(LTexture.name);
  LInfo.Width := LTexture.width;
  LInfo.Height := LTexture.height;
  SetLength(LInfo.Patches, LTexture.patchcount);
  LPatch := @LTexture.patches[0];
  for LIndex := 0 to LTexture.patchcount - 1 do
  begin
    LInfo.Patches[LIndex].Lump := LPatch.patch;
    LInfo.Patches[LIndex].OriginX := LPatch.originx;
    inc(LPatch);
  end;

  // The columns that the library does not write keep what they have now
  SetLength(LLookuplump, LTexture.width);
  SetLength(LLookupofs, LTexture.width);
  for LIndex := 0 to LTexture.width - 1 do
  begin
    LLookuplump[LIndex] := LCollump[LIndex];
    LLookupofs[LIndex] := LColofs[LIndex];
  end;

  // Now count the number of columns
  //  that are covered by more than one patch.
  // Fill in the lump / offset, so columns
  //  with only a single patch are all done.
  texturecompositesize[ATextureNumber] := texture_lookup.Build(LInfo, LLookuplump, LLookupofs);

  for LIndex := 0 to LTexture.width - 1 do
  begin
    LCollump[LIndex] := LLookuplump[LIndex];
    LColofs[LIndex] := LLookupofs[LIndex];
  end;
end;

//
// R_GetColumn
//
{$IFNDEF OPENGL}
type
  TBlankPost = packed record
    topdelta: byte;
    length: byte;
    pad: byte;
    data: byte;
  end;

const
  blancpost: TBlankPost = (
    topdelta: $ff;
    length: 0;
    pad: 0;
    data: 0
  );

//==============================================================================
//
// R_GetColumn
//
//==============================================================================
class function TRendererData.R_GetColumn(const ATexture: integer; AColumn: integer): PByteArray;
var
  LLump: integer;
  LOffset: integer;
begin
// JVAL: 20200105 - Texture width is not requiered to be power of 2
  AColumn := AColumn mod texturewidth[ATexture];
  if AColumn < 0 then
    AColumn := AColumn + texturewidth[ATexture];
  LLump := texturecolumnlump[ATexture][AColumn];
  LOffset := texturecolumnofs[ATexture][AColumn];

// JVAL: 20200112 - For tall textures
  dc_height := texturecolumnheight[ATexture];

  if LLump = -2 then
  begin
    result := @blancpost.data;
    exit;
  end;

  if LLump > 0 then
  begin
    result := R_GetFixedColumn(PByteArray(NativeInt(TWadRoutines.W_CacheLumpNum(LLump, PU_LEVEL)) + LOffset), ATexture, AColumn, false);
    exit;
  end;

  if not Assigned(texturecomposite[ATexture]) then
    R_GenerateComposite(ATexture);

  result := R_GetFixedColumn(PByteArray(NativeInt(texturecomposite[ATexture]) + LOffset), ATexture, AColumn, true);
end;
{$ENDIF}

{$IFNDEF OPENGL}

//==============================================================================
//
// R_GetDSs
//
//==============================================================================
procedure R_GetDSs(const AFlat: integer);
var
  LLump: integer;
begin
  if videomode = vm8bit then
  begin
    LLump := R_GetLumpForFlat(AFlat);
    ds_source := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
    ds_scale := TRendererCacheFlats.R_FlatScaleFromSize(AFlat, TWadRoutines.W_LumpLength(LLump));
    ds_size := flats[flats[AFlat].translation].size;
  end
  else
    TRendererCacheFlats.R_ReadDS32Cache(AFlat);
end;
{$ENDIF}

//==============================================================================
//
// R_GetLumpForFlat
//
//==============================================================================
function R_GetLumpForFlat(const AFlat: integer): integer;
begin
  result := flats[flats[AFlat].translation].lump;
end;

{$IFNDEF OPENGL}

//==============================================================================
//
// R_GetDCs
//
//==============================================================================
procedure R_GetDCs(const ATexture: integer; const AColumn: integer);
begin
  if videomode = vm8bit then
    dc_source := TRendererData.R_GetColumn(ATexture, AColumn)
  else
    TRendererCacheWalls.R_ReadDC32Cache(ATexture, AColumn);
end;
{$ENDIF}

//==============================================================================
{$IFDEF STRIFE}
// R_InitTexturesOld
{$ENDIF}
//
// R_InitTextures
// Initializes the texture list
//  with the textures from the world map.
{$IFDEF STRIFE}
//
//==============================================================================
procedure R_InitTexturesOld;
var
  LMtexture2: Pmaptexture2_t;
  LMtexture: Pmaptexture_t;
  LTexture: Ptexture_t;
  LMpatch2: Pmappatch2_t;
  LMpatch: Pmappatch_t;
  LPatch: Ptexpatch_t;
  LIndex: integer;
  LSecond: integer;
  LMaptex: PIntegerArray;
  LMaptex0: PIntegerArray;
  LMaptex1: PIntegerArray;
  LMaptex2: PIntegerArray;
  LMaptex3: PIntegerArray;
  LName: char8_t;
  LNames: PByteArray;
  LNamePointer: PByteArray;
  LPatchlookup: PIntegerArray;
  LNummappatches: integer;
  LOffset: integer;
  LMaxoff: integer;
  LMaxoff2: integer;
  LMaxoff3: integer;
  LNumtextures0: integer;
  LNumtextures1: integer;
  LNumtextures2: integer;
  LNumtextures3: integer;
  LDirectory: PIntegerArray;
  LT2lump: integer;
  LT3lump: integer;
  LPname: string;
begin
{$IFNDEF OPENGL}
  R_InitFixedColumn;
{$ENDIF}
  // Load the patch names from pnames.lmp.
  ZeroMemory(@LName, SizeOf(char8_t));
  LNames := TWadRoutines.W_CacheLumpName('PNAMES', PU_STATIC);
  LNummappatches := PInteger(LNames)^;
  LNamePointer := PByteArray(NativeInt(LNames) + 4);

  LPatchlookup := malloc(LNummappatches * SizeOf(integer));

  for LIndex := 0 to LNummappatches - 1 do
  begin
    LSecond := 0;
    while LSecond < 8 do
    begin
      LName[LSecond] := toupper(AnsiChar(LNamePointer[LIndex * 8 + LSecond]));
      if LName[LSecond] = #0 then
      begin
        inc(LSecond);
        break;
      end;
      inc(LSecond);
    end;
    while LSecond < 8 do
    begin
      LName[LSecond] := #0;
      inc(LSecond);
    end;
    LPname := strtrim(TWadRoutines.char8tostring(LName));
    LPatchlookup[LIndex] := TWadRoutines.W_CheckNumForName(LPname, TYPE_PATCH or TYPE_SPRITE);
    if LPatchlookup[LIndex] = -1 then
    begin
      I_DevWarning('R_InitTextures(): Can not find patch "%s" inside patch or sprite markers, retrying...'#13#10, [LPname]);
      LPatchlookup[LIndex] := TWadRoutines.W_CheckNumForName(LPname);
      if LPatchlookup[LIndex] = -1 then
      // JVAL: Display warning only if not teaser
        if teaser = 0 then
          I_Warning('R_InitTextures(): Can not find patch "%s"'#13#10, [LPname]);
    end;
  end;
  Z_Free(LNames);

  // Load the map texture definitions from textures.lmp.
  // The data is contained in one or two lumps,
  //  TEXTURE1 for shareware, plus TEXTURE2 for commercial.
  // JVAL: TEXTURE3 for more textures
  LMaptex1 := TWadRoutines.W_CacheLumpName('TEXTURE1', PU_STATIC);
  LMaptex := LMaptex1;
  LNumtextures1 := LMaptex[0];
  LMaxoff := TWadRoutines.W_LumpLength(TWadRoutines.W_GetNumForName('TEXTURE1'));
  LDirectory := PintegerArray(NativeInt(LMaptex) + SizeOf(integer));

  LT2lump := TWadRoutines.W_CheckNumForName('TEXTURE2');
  if LT2lump <> -1 then
  begin
    LMaptex2 := TWadRoutines.W_CacheLumpNum(LT2lump, PU_STATIC);
    LNumtextures2 := LMaptex2[0];
    LMaxoff2 := TWadRoutines.W_LumpLength(LT2lump);
  end
  else
  begin
    LMaptex2 := nil;
    LNumtextures2 := 0;
    LMaxoff2 := 0;
  end;

  LT3lump := TWadRoutines.W_CheckNumForName('TEXTURE3');
  if LT3lump <> -1 then
  begin
    LMaptex3 := TWadRoutines.W_CacheLumpNum(LT3lump, PU_STATIC);
    LNumtextures3 := LMaptex3[0];
    LMaxoff3 := TWadRoutines.W_LumpLength(LT3lump);
  end
  else
  begin
    LMaptex3 := nil;
    LNumtextures3 := 0;
    LMaxoff3 := 0;
  end;

  numtextures := LNumtextures1 + LNumtextures2 + LNumtextures3;

  textures := mallocz(numtextures * SizeOf(Ptexture_t));
  texturecolumnlump := mallocz(numtextures * SizeOf(PSmallIntArray));
  texturecolumnofs := mallocz(numtextures * SizeOf(PIntegerArray));
  texturecomposite := mallocz(numtextures * SizeOf(PByteArray));
  texturecompositesize := mallocz(numtextures * SizeOf(integer));
  texturewidth := mallocz(numtextures * SizeOf(integer));
  textureheight := mallocz(numtextures * SizeOf(fixed_t));
// JVAL: 20200112 - For tall textures
  texturecolumnheight := mallocz(numtextures * SizeOf(integer));
  texturecolumnheightfrac := mallocz(numtextures * SizeOf(integer));

  for LIndex := 0 to numtextures - 1 do
  begin
    if LIndex = LNumtextures1 then
    begin
      // Start looking in second texture file.
      LMaptex := LMaptex2;
      LMaxoff := LMaxoff2;
      LDirectory := PIntegerArray(NativeInt(LMaptex) + SizeOf(integer));
    end;
    if LIndex = LNumtextures1 + LNumtextures2 then
    begin
      // Start looking in third texture file.
      LMaptex := LMaptex3;
      LMaxoff := LMaxoff3;
      LDirectory := PIntegerArray(NativeInt(LMaptex) + SizeOf(integer));
    end;

    LOffset := LDirectory[0];

    if LOffset > LMaxoff then
      I_Error('R_InitTextures(): bad texture directory');

    LMtexture2 := Pmaptexture2_t(NativeInt(LMaptex) + LOffset);

    textures[LIndex] := malloc(SizeOf(texture_t) + SizeOf(texpatch_t) * (LMtexture2.patchcount - 1));
    LTexture := textures[LIndex];

    LTexture.width := LMtexture2.width;
    LTexture.height := LMtexture2.height;
    LTexture.patchcount := LMtexture2.patchcount;
{$IFNDEF OPENGL}
    LTexture.texture32 := nil;
{$ENDIF}

    LSecond := 0;
    while LSecond < 8 do
    begin
      if LMtexture2.name[LSecond] = #0 then
        break;
      LTexture.name[LSecond] := toupper(LMtexture2.name[LSecond]);
      inc(LSecond);
    end;
    while LSecond < 8 do
    begin
      LTexture.name[LSecond] := #0;
      inc(LSecond);
    end;

    LMpatch2 := @LMtexture2.patches[0];
    LPatch := @LTexture.patches[0];

    for LSecond := 0 to LTexture.patchcount - 1 do
    begin
      LPatch.originx := LMpatch2.originx;
      LPatch.originy := LMpatch2.originy;
      LPatch.patch := LPatchlookup[LMpatch2.patch];
      if LPatch.patch = -1 then
        I_Error('R_InitTextures(): Missing patch in texture %s', [TWadRoutines.char8tostring(LTexture.name)]);
      inc(LMpatch2);
      inc(LPatch);
    end;
    texturecolumnlump[LIndex] := malloc(LTexture.width * SizeOf(texturecolumnlump[0][0]));
    texturecolumnofs[LIndex] := malloc(LTexture.width * SizeOf(texturecolumnofs[0][0]));

    texturewidth[LIndex] := LTexture.width;
    textureheight[LIndex] := LTexture.height * FRACUNIT;
    // JVAL: 20200112 - For tall textures
    texturecolumnheight[LIndex] := LTexture.height;
    if texturecolumnheight[LIndex] < 128 then
      texturecolumnheight[LIndex] := 128;
    texturecolumnheightfrac[LIndex] := texturecolumnheight[LIndex] * FRACUNIT;

    incp(pointer(LDirectory), SizeOf(integer));
  end;

  memfree(pointer(LPatchlookup), LNummappatches * SizeOf(integer));

  Z_Free(LMaptex1);
  if Assigned(LMaptex2) then
    Z_Free(LMaptex2);
  if Assigned(LMaptex3) then
    Z_Free(LMaptex3);

  if R_InitPK3Textures then
  begin
    // Load the map textures directly from PK3
    LMaptex0 := TWadRoutines.W_CacheLumpName('TEXTURE0', PU_STATIC);
    LMaptex := LMaptex0;
    LNumtextures0 := LMaptex[0];

    realloc(pointer(textures), numtextures * SizeOf(Ptexture_t), (LNumtextures0 + numtextures) * SizeOf(Ptexture_t));
    realloc(pointer(texturecolumnlump), numtextures * SizeOf(PSmallIntArray), (LNumtextures0 + numtextures) * SizeOf(PSmallIntArray));
    realloc(pointer(texturecolumnofs), numtextures * SizeOf(PIntegerArray), (LNumtextures0 + numtextures) * SizeOf(PIntegerArray));
    realloc(pointer(texturecomposite), numtextures * SizeOf(PByteArray), (LNumtextures0 + numtextures) * SizeOf(PByteArray));
    realloc(pointer(texturecompositesize), numtextures * SizeOf(integer), (LNumtextures0 + numtextures) * SizeOf(integer));
    realloc(pointer(texturewidth), numtextures * SizeOf(integer), (LNumtextures0 + numtextures) * SizeOf(integer));
    realloc(pointer(textureheight), numtextures * SizeOf(fixed_t), (LNumtextures0 + numtextures) * SizeOf(fixed_t));
    // JVAL: 20200112 - For tall textures
    realloc(pointer(texturecolumnheight), numtextures * SizeOf(integer), (LNumtextures0 + numtextures) * SizeOf(integer));
    realloc(pointer(texturecolumnheightfrac), numtextures * SizeOf(integer), (LNumtextures0 + numtextures) * SizeOf(integer));

    LMtexture := Pmaptexture_t(NativeInt(LMaptex) + SizeOf(integer));
    for LIndex := numtextures to LNumtextures0 + numtextures - 1 do
    begin
      textures[LIndex] := malloc(SizeOf(texture_t) + SizeOf(texpatch_t));
      LTexture := textures[LIndex];

      LTexture.width := LMtexture.width;
      LTexture.height := LMtexture.height;
      LTexture.patchcount := 1;
{$IFNDEF OPENGL}
      LTexture.texture32 := nil;
{$ENDIF}

      LSecond := 0;
      while LSecond < 8 do
      begin
        if LMtexture.name[LSecond] = #0 then
          break;
        LTexture.name[LSecond] := toupper(LMtexture.name[LSecond]);
        inc(LSecond);
      end;
      while LSecond < 8 do
      begin
        LTexture.name[LSecond] := #0;
        inc(LSecond);
      end;

      LMpatch := @LMtexture.patches[0];
      LPatch := @LTexture.patches[0];

      LPatch.originx := LMpatch.originx;
      LPatch.originy := LMpatch.originy;
      LPatch.patch := TWadRoutines.W_CheckNumForName(TWadRoutines.char8tostring(LTexture.name), TYPE_PATCH);

      texturecolumnlump[LIndex] := malloc(LTexture.width * SizeOf(texturecolumnlump[0][0]));
      texturecolumnofs[LIndex] := malloc(LTexture.width * SizeOf(texturecolumnofs[0][0]));

      texturewidth[LIndex] := LTexture.width;
      textureheight[LIndex] := LTexture.height * FRACUNIT;
      // JVAL: 20200112 - For tall textures
      texturecolumnheight[LIndex] := LTexture.height;
      if texturecolumnheight[LIndex] < 128 then
        texturecolumnheight[LIndex] := 128;
      texturecolumnheightfrac[LIndex] := texturecolumnheight[LIndex] * FRACUNIT;

      inc(LMtexture);
    end;

    numtextures := numtextures + LNumtextures0;

    Z_Free(LMaptex0);
  end;

  // Precalculate whatever possible.
  for LIndex := 0 to numtextures - 1 do
    R_GenerateLookup(LIndex);

  // Create translation table for global animation.
  texturetranslation := malloc((numtextures + 1) * SizeOf(integer));

  for LIndex := 0 to numtextures - 1 do
    texturetranslation[LIndex] := LIndex;
end;

//==============================================================================
//
// R_InitTextures
{$ENDIF}
//
//==============================================================================
procedure R_InitTextures;
var
  LTexture: Ptexture_t;
  LPatch: Ptexpatch_t;
  LIndex: integer;
  LSecond: integer;
  LPatchlookup: PIntegerArray;
  LNumpatchnames: integer;
  LTexdefs: TTextureDefsSet;
  LTexdef: TTextureDefsTexture;
  LNumtextures0: integer;
  LFirstpk3: integer;
  LPname: string;

  // The tables of the textures: the ones of the textures of the WADs and the ones of the PK3
  procedure _SetTextureTables(const AIndex: integer; const AWidth, AHeight: integer);
  begin
    texturecolumnlump[AIndex] := malloc(AWidth * SizeOf(texturecolumnlump[0][0]));
    texturecolumnofs[AIndex] := malloc(AWidth * SizeOf(texturecolumnofs[0][0]));

    texturewidth[AIndex] := AWidth;
    textureheight[AIndex] := AHeight * FRACUNIT;
    // JVAL: 20200112 - For tall textures
    texturecolumnheight[AIndex] := AHeight;
    if texturecolumnheight[AIndex] < 128 then
      texturecolumnheight[AIndex] := 128;
    texturecolumnheightfrac[AIndex] := texturecolumnheight[AIndex] * FRACUNIT;
  end;

  procedure _SetTextureName(const ATexture: Ptexture_t; const AName: string);
  var
    LThird: integer;
  begin
    LThird := 0;
    while (LThird < 8) and (LThird < Length(AName)) do
    begin
      ATexture.name[LThird] := toupper(AnsiChar(AName[LThird + 1]));
      inc(LThird);
    end;
    while LThird < 8 do
    begin
      ATexture.name[LThird] := #0;
      inc(LThird);
    end;
  end;

  function _Load(const AWithPk3: boolean): TTextureDefsSet;
  begin
    try
      result := texturedefs_loader.Load(AWithPk3);
    except
      on E: ETextureDefsException do
        if E.Code = TTextureDefsError.BadDirectory then
          I_Error('R_InitTextures(): bad texture directory')
        else
          I_Error('R_InitTextures(): %s', [E.Message]);
    end;
  end;

begin
  if not Assigned(texturedefs_loader) then
    I_Error('R_InitTextures(): the texture definitions are not configured (ComposeEngine was not called)');

{$IFNDEF OPENGL}
  R_InitFixedColumn;
{$ENDIF}

  // The patch names from PNAMES and the definitions from TEXTURE1, TEXTURE2 and TEXTURE3
  LTexdefs := _Load(false);

  LNumpatchnames := Length(LTexdefs.PatchNames);
  LPatchlookup := malloc(LNumpatchnames * SizeOf(integer));

  for LIndex := 0 to LNumpatchnames - 1 do
  begin
    LPname := LTexdefs.PatchNames[LIndex];
    LPatchlookup[LIndex] := TWadRoutines.W_CheckNumForName(LPname, TYPE_PATCH or TYPE_SPRITE);
    if LPatchlookup[LIndex] = -1 then
    begin
      I_DevWarning('R_InitTextures(): Can not find patch "%s" inside patch or sprite markers, retrying...'#13#10, [LPname]);
      LPatchlookup[LIndex] := TWadRoutines.W_CheckNumForName(LPname);
      if LPatchlookup[LIndex] = -1 then
{$IFDEF STRIFE}
      // JVAL: Display warning only if not teaser
        if teaser = 0 then
          I_Warning('R_InitTextures(): Can not find patch "%s"'#13#10, [LPname]);
{$ELSE}
      begin
        I_Warning('R_InitTextures(): Can not find patch "%s"'#13#10, [LPname]);
        LPatchlookup[LIndex] := TWadRoutines.W_CheckNumForName('NULLA0');
      end;
{$ENDIF}
    end;
  end;

  numtextures := Length(LTexdefs.Textures);

  textures := mallocz(numtextures * SizeOf(Ptexture_t));
  texturecolumnlump := mallocz(numtextures * SizeOf(PSmallIntArray));
  texturecolumnofs := mallocz(numtextures * SizeOf(PIntegerArray));
  texturecomposite := mallocz(numtextures * SizeOf(PByteArray));
  texturecompositesize := mallocz(numtextures * SizeOf(integer));
  texturewidth := mallocz(numtextures * SizeOf(integer));
  textureheight := mallocz(numtextures * SizeOf(fixed_t));
// JVAL: 20200112 - For tall textures
  texturecolumnheight := mallocz(numtextures * SizeOf(integer));
  texturecolumnheightfrac := mallocz(numtextures * SizeOf(integer));

  for LIndex := 0 to numtextures - 1 do
  begin
    LTexdef := LTexdefs.Textures[LIndex];

    textures[LIndex] := malloc(SizeOf(texture_t) + SizeOf(texpatch_t) * (Length(LTexdef.Patches) - 1));
    LTexture := textures[LIndex];

    LTexture.width := LTexdef.Width;
    LTexture.height := LTexdef.Height;
    LTexture.patchcount := Length(LTexdef.Patches);
{$IFNDEF OPENGL}
    LTexture.texture32 := nil;
{$ENDIF}
    _SetTextureName(LTexture, LTexdef.Name);

    LPatch := @LTexture.patches[0];
    for LSecond := 0 to LTexture.patchcount - 1 do
    begin
      LPatch.originx := LTexdef.Patches[LSecond].OriginX;
      LPatch.originy := LTexdef.Patches[LSecond].OriginY;
      LPatch.patch := LPatchlookup[LTexdef.Patches[LSecond].PatchIndex];
      if LPatch.patch = -1 then
        I_Error('R_InitTextures(): Missing patch in texture %s', [TWadRoutines.char8tostring(LTexture.name)]);
      inc(LPatch);
    end;

    _SetTextureTables(LIndex, LTexture.width, LTexture.height);
  end;

  memfree(pointer(LPatchlookup), LNumpatchnames * SizeOf(integer));

  if R_InitPK3Textures then
  begin
    // Load the map textures directly from PK3
    LFirstpk3 := numtextures;
    LTexdefs := _Load(true);
    LNumtextures0 := Length(LTexdefs.Textures) - LFirstpk3;

    realloc(pointer(textures), numtextures * SizeOf(Ptexture_t), (LNumtextures0 + numtextures) * SizeOf(Ptexture_t));
    realloc(pointer(texturecolumnlump), numtextures * SizeOf(PSmallIntArray), (LNumtextures0 + numtextures) * SizeOf(PSmallIntArray));
    realloc(pointer(texturecolumnofs), numtextures * SizeOf(PIntegerArray), (LNumtextures0 + numtextures) * SizeOf(PIntegerArray));
    realloc(pointer(texturecomposite), numtextures * SizeOf(PByteArray), (LNumtextures0 + numtextures) * SizeOf(PByteArray));
    realloc(pointer(texturecompositesize), numtextures * SizeOf(integer), (LNumtextures0 + numtextures) * SizeOf(integer));
    realloc(pointer(texturewidth), numtextures * SizeOf(integer), (LNumtextures0 + numtextures) * SizeOf(integer));
    realloc(pointer(textureheight), numtextures * SizeOf(fixed_t), (LNumtextures0 + numtextures) * SizeOf(fixed_t));
    // JVAL: 20200112 - For tall textures
    realloc(pointer(texturecolumnheight), numtextures * SizeOf(integer), (LNumtextures0 + numtextures) * SizeOf(integer));
    realloc(pointer(texturecolumnheightfrac), numtextures * SizeOf(integer), (LNumtextures0 + numtextures) * SizeOf(integer));

    for LIndex := numtextures to LNumtextures0 + numtextures - 1 do
    begin
      LTexdef := LTexdefs.Textures[LIndex];

      textures[LIndex] := malloc(SizeOf(texture_t) + SizeOf(texpatch_t));
      LTexture := textures[LIndex];

      LTexture.width := LTexdef.Width;
      LTexture.height := LTexdef.Height;
      LTexture.patchcount := 1;
{$IFNDEF OPENGL}
      LTexture.texture32 := nil;
{$ENDIF}
      _SetTextureName(LTexture, LTexdef.Name);

      LPatch := @LTexture.patches[0];
      LPatch.originx := LTexdef.Patches[0].OriginX;
      LPatch.originy := LTexdef.Patches[0].OriginY;
      LPatch.patch := TWadRoutines.W_CheckNumForName(TWadRoutines.char8tostring(LTexture.name), TYPE_PATCH);

      _SetTextureTables(LIndex, LTexture.width, LTexture.height);
    end;

    numtextures := numtextures + LNumtextures0;
  end;

  // Precalculate whatever possible.
  for LIndex := 0 to numtextures - 1 do
    R_GenerateLookup(LIndex);

  // Create translation table for global animation.
  texturetranslation := malloc((numtextures + 1) * SizeOf(integer));

  for LIndex := 0 to numtextures - 1 do
    texturetranslation[LIndex] := LIndex;
end;

//==============================================================================
//
// R_ConfigureTextureDefs
//
//==============================================================================
procedure R_ConfigureTextureDefs(const ALoader: ITextureDefsLoader);
begin
  texturedefs_loader := ALoader;
end;

// The terrain of the flats is the compiled list of IdTech1\Definitions (TTerrainTables, without
// state); the numbers of the floors are the FLOOR_* of p_local, different in every game.
// Before, they were the four p_terrain.pas (P_TerrainTypeForName).
const
{$IF DEFINED(DOOM)}
  TERRAIN_GAME = TDefGame.Doom;
{$ELSEIF DEFINED(HERETIC)}
  TERRAIN_GAME = TDefGame.Heretic;
{$ELSEIF DEFINED(HEXEN)}
  TERRAIN_GAME = TDefGame.Hexen;
{$ELSE}
  TERRAIN_GAME = TDefGame.Strife;
{$ENDIF}

  // Solid, Water, Lava, Sludge, Nukage, Ice
{$IF DEFINED(HEXEN)}
  TERRAIN_FLOORS: array[TDefTerrainKind] of integer = (
    FLOOR_SOLID, FLOOR_WATER, FLOOR_LAVA, FLOOR_SLUDGE, FLOOR_SOLID, FLOOR_ICE
  );
{$ELSEIF DEFINED(HERETIC)}
  TERRAIN_FLOORS: array[TDefTerrainKind] of integer = (
    FLOOR_SOLID, FLOOR_WATER, FLOOR_LAVA, FLOOR_SLUDGE, FLOOR_SOLID, FLOOR_SOLID
  );
{$ELSE}
  TERRAIN_FLOORS: array[TDefTerrainKind] of integer = (
    FLOOR_SOLID, FLOOR_WATER, FLOOR_LAVA, FLOOR_SLUDGE, FLOOR_NUKAGE, FLOOR_SOLID
  );
{$ENDIF}

//==============================================================================
//
// R_FlatTerrainType
//
// JVAL: 9 December 2007, Added terrain types
//
//==============================================================================
function R_FlatTerrainType(const AFlatname: string): integer;
begin
  result := TERRAIN_FLOORS[TTerrainTables.KindForName(TERRAIN_GAME, strupper(AFlatname))];
end;

//==============================================================================
//
// R_ConfigureVoxelSprites
//
//==============================================================================
procedure R_ConfigureVoxelSprites(const ASprites: IEngineVoxelSprites);
begin
  voxel_sprites := ASprites;
end;

//==============================================================================
//
// R_ConfigureFlatInfo
// The parser of FLATINFO of IdTech1\TextureDefs and the catalog of the flats of
// the engine, given by the composition root
//
//==============================================================================
procedure R_ConfigureFlatInfo(const AParser: ITextureDefsFlatInfoParser; const ACatalog: ITextureDefsFlatCatalog;
  const APakFiles: IPakFileSystem);
begin
  flatinfo_parser := AParser;
  flatinfo_catalog := ACatalog;
  flatinfo_pakfiles := APakFiles;
end;

const
  FLATINFOLUMPNAME = 'FLATINFO';

var
  fl_text: string;

//==============================================================================
//
// R_RetrieveFlatInfo
//
//==============================================================================
procedure R_RetrieveFlatInfo(const AText: string);
begin
  if fl_text = '' then
    fl_text := AText
  else
    fl_text := fl_text + #13#10 + AText;
end;

//==============================================================================
//
// R_ParseFlatInfoLumps
// The FLATINFO lumps of the WADs and the PAKs give their sizes to the flats
// (it was in r_flatinfo.pas)
//
//==============================================================================
procedure R_ParseFlatInfoLumps;
var
  LIndex: integer;
  LSizes: TArray<TTextureDefsFlatSize>;
  LText: string;
begin
  if not Assigned(flatinfo_parser) then
    I_Error('R_ParseFlatInfoLumps(): FLATINFO is not configured (ComposeEngine was not called)');

  fl_text := '';
  for LIndex := 0 to TWadRoutines.W_NumLumps - 1 do
    if TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(LIndex)) = FLATINFOLUMPNAME then
      R_RetrieveFlatInfo(TWadRoutines.W_TextLumpNum(LIndex));

  for LText in flatinfo_pakfiles.Texts(FLATINFOLUMPNAME) do
    R_RetrieveFlatInfo(LText);
  for LText in flatinfo_pakfiles.Texts(FLATINFOLUMPNAME + '.txt') do
    R_RetrieveFlatInfo(LText);

  LSizes := flatinfo_parser.Parse(fl_text, flatinfo_catalog);
  for LIndex := 0 to Length(LSizes) - 1 do
    flats[LSizes[LIndex].FlatIndex].size := LSizes[LIndex].SizeCode;
  fl_text := '';
end;

//==============================================================================
//
// R_InitFlats
//
//==============================================================================
procedure R_InitFlats;
var
  LIndex: integer;
  LFlat: Pflat_t;
  LRange: TRendererLumpRange;
begin
  if not Assigned(lump_ranges) then
    I_Error('R_InitFlats(): R_ConfigureLumpRanges() was not called');
  try
    LRange := lump_ranges.FlatRange;
  except
    on E: ERendererException do
      I_Error('%s', [E.Message]);
  end;
  firstflat := LRange.First;
  lastflat := LRange.Last;
  numflats := lastflat - firstflat + 1;

  // Create translation table for global animation.
{$IFDEF STRIFE}
  flats := malloc(numflats * SizeOf(pointer));
{$ELSE}
  flats := mallocz(numflats * SizeOf(pointer));
{$ENDIF}

  for LIndex := 0 to numflats - 1 do
  begin
    LFlat := malloc(SizeOf(flat_t));
    LFlat.name := TWadRoutines.W_GetNameForNum(firstflat + LIndex);
    LFlat.translation := LIndex;
    LFlat.lump := TWadRoutines.W_GetNumForName(string(LFlat.name));
{$IFNDEF OPENGL}
    LFlat.flat32 := nil;
{$ENDIF}
    // JVAL: 9 December 2007, Added terrain types
    LFlat.terraintype := R_FlatTerrainType(LFlat.name);
    flats[LIndex] := LFlat;
    flats[LIndex].size := 0;
  end;
  R_ParseFlatInfoLumps;
end;

//==============================================================================
//
// R_InitSpriteLumps
// Finds the width and hoffset of all sprites in the wad,
//  so the sprite does not need to be cached completely
//  just for having the header info ready during rendering.
//
//==============================================================================
procedure R_InitSpriteLumps;
var
  LIndex: integer;
  LRange: TRendererLumpRange;
  LTable: TRendererSpriteTable;
begin
  if not Assigned(voxel_sprites) then
    I_Error('R_InitSpriteLumps(): the voxel sprites are not configured (call ComposeEngine first)');
  voxel_sprites.Generate;

  if (not Assigned(lump_ranges)) or (not Assigned(sprite_table_builder)) then
    I_Error('R_InitSpriteLumps(): R_ConfigureLumpRanges() was not called');

  try
    LRange := lump_ranges.SpriteRange;
  except
    on E: ERendererException do
      I_Error('%s', [E.Message]);
  end;
  firstspritelump := LRange.First;
  lastspritelump := LRange.Last;

  W_InitSprites; // JVAL: Images as sprites
  numspritelumps := lastspritelump - firstspritelump + 1;
  spritewidth := malloc(numspritelumps * SizeOf(fixed_t));
  spriteoffset := malloc(numspritelumps * SizeOf(fixed_t));
  spritetopoffset := malloc(numspritelumps * SizeOf(fixed_t));
  spritepresent := malloc(numspritelumps * SizeOf(boolean));

  LTable := sprite_table_builder.Build(LRange);
  for LIndex := 0 to numspritelumps - 1 do
  begin
    spritewidth[LIndex] := LTable.Width[LIndex];
    spriteoffset[LIndex] := LTable.LeftOffset[LIndex];
    spritetopoffset[LIndex] := LTable.TopOffset[LIndex];
    spritepresent[LIndex] := LTable.Present[LIndex];
  end;
end;
//==============================================================================
// R_SafeFreeMemory
//
// R_FreeMemory
// JVAL: Free memory allocated without using zone
//
//==============================================================================
procedure R_SafeFreeMemory;
var
  LIndex: integer;
begin
// textures
  for LIndex := 0 to numtextures - 1 do
    if Assigned(textures[LIndex]) then
    begin
      memfree(pointer(texturecolumnlump[LIndex]), textures[LIndex].width * SizeOf(texturecolumnlump[0][0]));
      memfree(pointer(texturecolumnofs[LIndex]), textures[LIndex].width * SizeOf(texturecolumnofs[0][0]));
      memfree(pointer(textures[LIndex]), SizeOf(texture_t) + SizeOf(texpatch_t) * (textures[LIndex].patchcount - 1));
    end;

  memfree(pointer(textures), numtextures * SizeOf(Ptexture_t));
  memfree(pointer(texturecolumnlump), numtextures * SizeOf(PSmallIntArray));
  memfree(pointer(texturecolumnofs), numtextures * SizeOf(PIntegerArray));
  memfree(pointer(texturecomposite), numtextures * SizeOf(PByteArray));
  memfree(pointer(texturecompositesize), numtextures * SizeOf(integer));
  memfree(pointer(texturewidth), numtextures * SizeOf(integer));
  memfree(pointer(textureheight), numtextures * SizeOf(fixed_t));
// JVAL: 20200112 - For tall textures
  memfree(pointer(texturecolumnheight), numtextures * SizeOf(integer));
  memfree(pointer(texturecolumnheightfrac), numtextures * SizeOf(integer));
  memfree(pointer(texturetranslation), (numtextures + 1) * SizeOf(integer));

// flats
  if Assigned(flats) then
    for LIndex := 0 to numflats - 1 do
      memfree(pointer(flats[LIndex]), SizeOf(flat_t));
  memfree(pointer(flats), numflats * SizeOf(pointer));

// sprites
  memfree(pointer(spritewidth), numspritelumps * SizeOf(fixed_t));
  memfree(pointer(spriteoffset), numspritelumps * SizeOf(fixed_t));
  memfree(pointer(spritetopoffset), numspritelumps * SizeOf(fixed_t));
  memfree(pointer(spritepresent), numspritelumps * SizeOf(boolean));

end;

//==============================================================================
//
// R_FreeMemory
//
//==============================================================================
procedure R_FreeMemory;
var
  LIndex: integer;
begin
  if in_i_error then
  begin
    R_SafeFreeMemory;
    exit;
  end;
// textures
  for LIndex := 0 to numtextures - 1 do
  begin
    memfree(pointer(texturecolumnlump[LIndex]), textures[LIndex].width * SizeOf(texturecolumnlump[0][0]));
    memfree(pointer(texturecolumnofs[LIndex]), textures[LIndex].width * SizeOf(texturecolumnofs[0][0]));
    memfree(pointer(textures[LIndex]), SizeOf(texture_t) + SizeOf(texpatch_t) * (textures[LIndex].patchcount - 1));
  end;

  memfree(pointer(textures), numtextures * SizeOf(Ptexture_t));
  memfree(pointer(texturecolumnlump), numtextures * SizeOf(PSmallIntArray));
  memfree(pointer(texturecolumnofs), numtextures * SizeOf(PIntegerArray));
  memfree(pointer(texturecomposite), numtextures * SizeOf(PByteArray));
  memfree(pointer(texturecompositesize), numtextures * SizeOf(integer));
  memfree(pointer(texturewidth), numtextures * SizeOf(integer));
  memfree(pointer(textureheight), numtextures * SizeOf(fixed_t));
// JVAL: 20200112 - For tall textures
  memfree(pointer(texturecolumnheight), numtextures * SizeOf(integer));
  memfree(pointer(texturecolumnheightfrac), numtextures * SizeOf(integer));
  memfree(pointer(texturetranslation), (numtextures + 1) * SizeOf(integer));

// flats
  for LIndex := 0 to numflats - 1 do
    memfree(pointer(flats[LIndex]), SizeOf(flat_t));
  memfree(pointer(flats), numflats * SizeOf(pointer));

// sprites
  memfree(pointer(spritewidth), numspritelumps * SizeOf(fixed_t));
  memfree(pointer(spriteoffset), numspritelumps * SizeOf(fixed_t));
  memfree(pointer(spritetopoffset), numspritelumps * SizeOf(fixed_t));
  memfree(pointer(spritepresent), numspritelumps * SizeOf(boolean));

  W_ShutDownSprites; // JVAL: Images as sprites
end;

//==============================================================================
//
// R_InitColormaps
//
//==============================================================================
procedure R_InitColormaps;
var
  LLump: integer;
  LLength: integer;
  LIndex: integer;
  LCpal: array[0..255] of LongWord;
  LColors: TArray<Cardinal>;
  LColormapbytes: TArray<Byte>;
  LFogbytes: TArray<Byte>;
  LFogdata: TFogMapData;
{$IFDEF DOOM}
  LInverse: TArray<Cardinal>;
{$ENDIF}
begin
  if (not Assigned(color_matcher)) or (not Assigned(colormap_preparer)) or (not Assigned(default_palette)) then
    I_Error('R_InitColormaps(): the colormap services are not configured (ComposeEngine was not called)');

  Move(default_palette.Colors^, LCpal, SizeOf(LCpal));
  SetLength(LColors, 256);
  for LIndex := 0 to 255 do
    LColors[LIndex] := LCpal[LIndex];

  aprox_black := color_matcher.FindApproximateIndex(LColors, $0, 1, 255);
  aprox_red := color_matcher.FindApproximateIndex(LColors, $FF0000, 1, 255);

  // Load in the light tables,
  //  256 byte align tables.
{$IFDEF HEXEN}
  fogmaplump := TWadRoutines.W_GetNumForName('FOGMAP');
{$ENDIF}
  LLump := TWadRoutines.W_GetNumForName('COLORMAP');
{$IFDEF HEXEN}
  colormaplump := LLump;
{$ENDIF}
  LLength := TWadRoutines.W_LumpLength(LLump);
  SetLength(LColormapbytes, LLength);
  TWadRoutines.W_ReadLump(LLump, @LColormapbytes[0]);
  // where the colormap is 0 the color is the nearest to black
  LColormapbytes := colormap_preparer.ReplaceZeros(LColormapbytes, aprox_black);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  colormaps := Z_Malloc(LLength, PU_STATIC, nil);
  memcpy(colormaps, @LColormapbytes[0], LLength);
  v_translation := colormaps;
{$ELSE}
  def_colormaps := Z_Malloc(LLength, PU_STATIC, nil);
  memcpy(def_colormaps, @LColormapbytes[0], LLength);
  v_translation := def_colormaps;
{$ENDIF}
  colormaps32 := Z_Malloc(LLength * SizeOf(LongWord), PU_STATIC, nil);
{$IFDEF DOOM}
  LInverse := colormap_preparer.RowColors(LColormapbytes, NUMCOLORMAPS, LColors);
  for LIndex := 0 to 255 do
    inversecolormap32[LIndex] := LInverse[LIndex];
{$ENDIF}

  // JVAL: Mars fog sectors
{$IFDEF HEXEN}
  LLength := TWadRoutines.W_LumpLength(fogmaplump);
{$ELSE}
  LLump := TWadRoutines.W_GetNumForName('FOGMAP');
  LLength := TWadRoutines.W_LumpLength(LLump);
{$ENDIF}
  fog_colormaps := Z_Malloc(LLength, PU_STATIC, nil);
  fog_colormaps32 := Z_Malloc(LLength * SizeOf(LongWord), PU_STATIC, nil);
  SetLength(LFogbytes, LLength);
{$IFDEF HEXEN}
  TWadRoutines.W_ReadLump(fogmaplump, @LFogbytes[0]);
{$ELSE}
  TWadRoutines.W_ReadLump(LLump, @LFogbytes[0]);
{$ENDIF}
  LFogdata := colormap_preparer.PrepareFog(LFogbytes, LColormapbytes, aprox_black, LColors);
  memcpy(fog_colormaps, @LFogdata.Indexes[0], LLength);
  for LIndex := 0 to LLength - 1 do
    fog_colormaps32[LIndex] := LFogdata.Colors[LIndex]; // JVAL: Mars fog sectors

{$IFDEF HEXEN}
end;

//==============================================================================
//
// R_ChangeColormap
//
//==============================================================================
procedure R_ChangeColormap(const ALumpName: string);
var
  LLump: integer;
  LLength: integer;
  LBytes: TArray<Byte>;
begin
  // Load in the light tables,
  //  256 byte align tables.
  LLump := TWadRoutines.W_GetNumForName(ALumpName);
  LevelUseFog := LLump = fogmaplump;
  LLength := TWadRoutines.W_LumpLength(LLump);
  SetLength(LBytes, LLength);
  TWadRoutines.W_ReadLump(LLump, @LBytes[0]);
  LBytes := colormap_preparer.ReplaceZeros(LBytes, aprox_black);
  memcpy(colormaps, @LBytes[0], LLength);
  v_translation := colormaps;
{$IFNDEF OPENGL}
  TRendererMain.R_SetRenderingFunctions;
  TRendererMain.R_SetPalette64;
  if usemultithread then
    TRendererHires.R_CalcHiResTables_MultiThread
  else
    TRendererHires.R_CalcHiResTables_SingleThread;
{$ENDIF}
{$ENDIF}
end;

//==============================================================================
//
// R_InitData
// Locates all the lumps
//  that will be used by all views
// Must be called after W_Init.
//
//==============================================================================
procedure R_InitData;
begin
  TRendererHires.R_InitHiRes;
{$IFDEF STRIFE}
  if D_UseOldTexture1 then
    R_InitTexturesOld
  else
    R_InitTextures;
{$ELSE}
  R_InitTextures;
{$ENDIF}
  R_InitFlats;
  R_InitSpriteLumps;
  R_InitColormaps;
{$IFNDEF STRIFE}
{$IFNDEF OPENGL}
  R_InitFuzzTable;
{$ENDIF}
{$ENDIF}
end;

//==============================================================================
//
// R_FlatNumForName
// Retrieval, get a flat number for a flat name.
//
//==============================================================================
function R_FlatNumForName(const AName: string): integer;
var
  LIndex: integer;
  LText: string;
begin
{$IFDEF STRIFE}
  LIndex := TWadRoutines.W_CheckNumForName(AName, TYPE_FLOOR);
{$ELSE}
  LIndex := TWadRoutines.W_CheckNumForName2(AName, firstflat, lastflat);
{$ENDIF}
  if LIndex > -1 then
    result := LIndex - firstflat
  else
  begin
    LIndex := TWadRoutines.W_CheckNumForName(AName);
    if LIndex = -1 then  // JVAL: VERSION 204
    begin
      LIndex := TWadRoutines.W_CheckNumForName('-NO-FLAT');
      if LIndex = -1 then
        I_Error('R_FlatNumForName(): %s not found!', [AName]);
    end;

    LText := strupper(AName);
    result := R_NameHash.IndexOf(LText);
    if result >= 0 then
      if result < numflats then
        if flats[result].lump = LIndex then
          Exit;

    result := numflats;
    while result > 0 do
    begin
      dec(result);
      if flats[result].lump = LIndex then
      begin
        R_NameHash.Update(LText, result);
        exit;
      end;
    end;

    // JVAL: Found a flat outside F_START, F_END
    result := numflats;
    realloc(pointer(flats), numflats * SizeOf(pointer), (numflats + 1) * SizeOf(pointer));
    inc(numflats);

    flats[result] := malloc(SizeOf(flat_t));
    flats[result].name := TWadRoutines.W_GetNameForNum(LIndex);
    flats[result].translation := result;
    flats[result].lump := LIndex;
{$IFNDEF OPENGL}
    flats[result].flat32 := nil;
{$ENDIF}
    // JVAL: 9 December 2007, Added terrain types
    flats[result].terraintype := R_FlatTerrainType(flats[result].name);
    R_NameHash.Update(LText, result);
  end;
end;

//==============================================================================
//
// R_SafeFlatNumForName
//
//==============================================================================
function R_SafeFlatNumForName(const AName: string): integer;
var
  LIndex: integer;
  LText: string;
begin
  LIndex := TWadRoutines.W_CheckNumForName2(AName, firstflat, lastflat);
  if LIndex > -1 then
    result := LIndex - firstflat
  else
  begin
    LIndex := TWadRoutines.W_CheckNumForName(AName);
    if LIndex = -1 then
    begin
      result := -1;
      exit;
    end;

    LText := strupper(AName);
    result := R_NameHash.IndexOf(LText);
    if result >= 0 then
      if result < numflats then
        if flats[result].lump = LIndex then
          Exit;

    result := numflats;
    while result > 0 do
    begin
      dec(result);
      if flats[result].lump = LIndex then
      begin
        R_NameHash.Update(LText, result);
        exit;
      end;
    end;

    // JVAL: Found a flat outside F_START, F_END
    result := numflats;
    realloc(pointer(flats), numflats * SizeOf(pointer), (numflats + 1) * SizeOf(pointer));
    inc(numflats);

    flats[result] := malloc(SizeOf(flat_t));
    flats[result].name := TWadRoutines.W_GetNameForNum(LIndex);
    flats[result].translation := result;
    flats[result].lump := LIndex;
{$IFNDEF OPENGL}
    flats[result].flat32 := nil;
{$ENDIF}
    // JVAL: 9 December 2007, Added terrain types
    flats[result].terraintype := R_FlatTerrainType(flats[result].name);
    R_NameHash.Update(LText, result);
  end
end;

//==============================================================================
//
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
// R_NewFlatNumForLump
//
//==============================================================================
function R_NewFlatNumForLump(const ALump: integer): integer;
begin
  if (ALump >= firstflat) and (ALump <= lastflat) then
    result := ALump - firstflat
  else
  begin
    if (ALump < 0) or (ALump >= TWadRoutines.W_NumLumps) then
      I_Error('R_NewFlatNumForLump(): Invalid lump = %d', [ALump]);

    // JVAL: Found a flat outside F_START, F_END
    result := numflats;
    realloc(pointer(flats), numflats * SizeOf(pointer), (numflats + 1) * SizeOf(pointer));
    inc(numflats);

    flats[result] := malloc(SizeOf(flat_t));
    flats[result].name := TWadRoutines.W_GetNameForNum(ALump);
    flats[result].translation := result;
    flats[result].lump := ALump;
{$IFNDEF OPENGL}
    flats[result].flat32 := nil;
{$ENDIF}
    // JVAL: 9 December 2007, Added terrain types
    flats[result].terraintype := R_FlatTerrainType(flats[result].name);
    flats[result].size := 0;
  end
end;

//==============================================================================
//
{$ENDIF}
// R_FindTextureNum
// The search of IdTech1\Renderer on textures[]; the hash of the names stays here
//
//==============================================================================
function R_FindTextureNum(const AName: string): TRendererTextureName;
begin
  // the name is the first field of texture_t: the library reads it through textures[]
  Result := TRendererTextureNameSearch.Find(AName, PRendererTextureNameList(textures), numtextures, R_NameHash);
  if Result.Kind = tnkTooLong then
    I_Error('stringtochar8(): length of %s is > 8', [Result.Upper]);
end;

//==============================================================================
//
// R_CheckTextureNumForName
// Check whether texture is available.
// Filter out NoTexture indicator.
//
//==============================================================================
function R_CheckTextureNumForName(const AName: string): integer;
var
  LName: TRendererTextureName;
begin
  LName := R_FindTextureNum(AName);
  // "NoTexture" marker.
  if LName.Kind = tnkNoTexture then
    result := 0
  else
    result := LName.Index;
end;

//==============================================================================
//
// R_SafeTextureNumForName
//
//==============================================================================
function R_SafeTextureNumForName(const AName: string): integer;
var
  LName: TRendererTextureName;
begin
  LName := R_FindTextureNum(AName);
  case LName.Kind of
    tnkEmpty:
      begin
        I_Warning('R_SafeTextureNumForName(): Texture name is null.'#13#10);
        result := R_RendererProfile.MissingTexture;
      end;
    // "NoTexture" marker.
    tnkNoTexture:
      result := R_RendererProfile.MissingTexture;
    tnkFound:
      result := LName.Index;
  else
    begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
      I_Warning('R_SafeTextureNumForName(): %s not found.'#13#10, [AName]);
{$ELSE}
      // the name of a custom colormap is not missing
      if R_CustomColorMapForName(AName) < 0 then
        I_Warning('R_SafeTextureNumForName(): %s not found.'#13#10, [AName]);
{$ENDIF}
      result := renderer_profile.MissingTexture;
    end;
  end;
end;

//==============================================================================
//
// R_TextureNumForName
// Calls R_CheckTextureNumForName,
//  aborts with error message.
//
//==============================================================================
function R_TextureNumForName(const AName: string): integer;
begin
  result := R_CheckTextureNumForName(AName);

  if result = -1 then
    I_Error('R_TextureNumForName(): %s not found!', [AName]);
end;

//==============================================================================
//
// R_NameForSideTexture
//
//==============================================================================
function R_NameForSideTexture(const ASide: SmallInt): char8_t;
begin
  ZeroMemory(@result, SizeOf(Result));
  Result[0] := '-';

  if TRendererProfiles.IsNoSideTexture(R_RendererProfile, ASide) then
    exit;

  if ASide >= numtextures then
    exit;

  if (ASide > 0) or not renderer_profile.CustomColormapsOnSides then
  begin
    Result := textures[ASide].name;
    Exit;
  end;

{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  // the games that have custom colormaps on the sides (the profile says which)
  if ASide < -numcustomcolormaps then
    exit;
  Result := TWadRoutines.stringtochar8(customcolormaps[- ASide - 1].name);
{$ENDIF}
end;

//==============================================================================
//
// R_PrecacheLevel
// Preloads all relevant graphics for the level.
//
//==============================================================================
procedure R_PrecacheLevel;
var
  LPlan: TRendererPrecachePlan;
  LPlaninput: TRendererPrecacheInput;
  LNextra: integer;
  LIndex: integer;
  LSecond: integer;
  LThird: integer;
  LLump: integer;
  LTexture: Ptexture_t;
  LThinker: Pthinker_t;
  LFrame: Pspriteframe_t;
  LFlatmemory: integer;
  LTexturememory: integer;
  LSpritememory: integer;
  LAllocmemory: integer;
{$IFNDEF OPENGL}
  LFlat: pointer;
{$ENDIF}
begin
  printf('R_PrecacheLevel()'#13#10);

  if not Assigned(precache_planner) then
    I_Error('R_PrecacheLevel(): R_ConfigurePrecache() was not called');

  // What the level uses is decided by TRendererPrecachePlanner; here the numbers are collected.
  LPlaninput.FlatCount := numflats;
  LPlaninput.TextureCount := numtextures;
  LPlaninput.SpriteCount := numspritespresent;

  SetLength(LPlaninput.SectorFlats, numsectors * 2);
  for LIndex := 0 to numsectors - 1 do
  begin
    LPlaninput.SectorFlats[LIndex * 2] := sectors[LIndex].floorpic;
    LPlaninput.SectorFlats[LIndex * 2 + 1] := sectors[LIndex].ceilingpic;
  end;
{$IFDEF HEXEN}
  // JVAL: Precaching animated flats
  SetLength(LPlaninput.ExtraFlats, animatedflatslist.Count);
  for LIndex := 0 to animatedflatslist.Count - 1 do
    LPlaninput.ExtraFlats[LIndex] := animatedflatslist[LIndex];
{$ENDIF}

  SetLength(LPlaninput.SideTextures, numsides * 3);
  for LIndex := 0 to numsides - 1 do
  begin
    LPlaninput.SideTextures[LIndex * 3] := sides[LIndex].toptexture;
    LPlaninput.SideTextures[LIndex * 3 + 1] := sides[LIndex].midtexture;
    LPlaninput.SideTextures[LIndex * 3 + 2] := sides[LIndex].bottomtexture;
  end;
{$IFDEF HEXEN}
  // JVAL: Precaching animated textures
  LNextra := animatedtextureslist.Count;
{$ENDIF}
  // Sky texture is always present.
  // Note that F_SKY1 is the name used to
  //  indicate a sky floor/ceiling as a flat,
  //  while the sky texture is stored like
  //  a wall texture, with an episode dependend
  //  name.
{$IFDEF HEXEN}
  SetLength(LPlaninput.ExtraTextures, LNextra + 2);
  for LIndex := 0 to LNextra - 1 do
    LPlaninput.ExtraTextures[LIndex] := animatedtextureslist[LIndex];
  LPlaninput.ExtraTextures[LNextra] := SkyTexture;
  LPlaninput.ExtraTextures[LNextra + 1] := Sky2Texture;
{$ELSE}
  SetLength(LPlaninput.ExtraTextures, 1);
  LPlaninput.ExtraTextures[0] := skytexture;
{$ENDIF}

  LNextra := 0;
  LThinker := TTickState.ThinkerCap.next;
  while LThinker <> @TTickState.ThinkerCap do
  begin
    if @LThinker._function.acp1 = @P_MobjThinker then
      inc(LNextra);
    LThinker := LThinker.next;
  end;
  SetLength(LPlaninput.ObjectSprites, LNextra);
  LNextra := 0;
  LThinker := TTickState.ThinkerCap.next;
  while LThinker <> @TTickState.ThinkerCap do
  begin
    if @LThinker._function.acp1 = @P_MobjThinker then
    begin
      LPlaninput.ObjectSprites[LNextra] := Pmobj_t(LThinker).sprite;
      inc(LNextra);
    end;
    LThinker := LThinker.next;
  end;

  LPlan := precache_planner.Plan(LPlaninput);

  // Precache flats.
  LFlatmemory := 0;
  LAllocmemory := GetAllocMemSize;

  printf(' Precaching flats'#13#10);
  for LIndex := 0 to numflats - 1 do
  begin
    if LPlan.FlatPresent[LIndex] then
    begin
      LLump := R_GetLumpForFlat(LIndex);
{$IFDEF OPENGL}
      TWadRoutines.W_CacheLumpNum(LLump, PU_CACHE);
{$ELSE}
      LFlat := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
      TRendererCacheFlats.R_ReadDS32Cache(LIndex);
      Z_ChangeTag(LFlat, PU_CACHE);
{$ENDIF}
      LFlatmemory := LFlatmemory + TWadRoutines.W_LumpLength(LLump);
    end;
  end;

  LAllocmemory := GetAllocMemSize - LAllocmemory;
  printf('%6d KB memory usage for flats'#13#10, [(LFlatmemory + LAllocmemory) div 1024]);

  // Precache textures.
  LTexturememory := 0;
  LAllocmemory := GetAllocMemSize;

  printf(' Precaching textures'#13#10);
{$IFNDEF OPENGL}
  dc_mod := 0;
  dc_texturemod := 0;
{$ENDIF}
  for LIndex := 0 to numtextures - 1 do
  begin
    if not LPlan.TexturePresent[LIndex] then
      continue;

    LTexture := textures[LIndex];

    for LSecond := 0 to LTexture.patchcount - 1 do
    begin
      LLump := LTexture.patches[LSecond].patch;
      LTexturememory := LTexturememory + TWadRoutines.W_LumpLength(LLump);
      TWadRoutines.W_CacheLumpNum(LLump, PU_CACHE);
    end;
{$IFNDEF OPENGL}
    TRendererCacheWalls.R_Precache32bittexture(LIndex);
{$ENDIF}
  end;
  LAllocmemory := GetAllocMemSize - LAllocmemory;
  printf('%6d KB memory usage for textures'#13#10, [(LTexturememory + LAllocmemory) div 1024]);

  // Precache sprites.
  LSpritememory := 0;
  LAllocmemory := GetAllocMemSize;

  printf(' Precaching sprites'#13#10);
  for LIndex := 0 to numspritespresent - 1 do
  begin
    if LPlan.SpritePresent[LIndex] then
    begin
      for LSecond := 0 to sprites[LIndex].numframes - 1 do
      begin
        LFrame := @sprites[LIndex].spriteframes[LSecond];
        for LThird := 0 to 7 do
        begin
          LLump := firstspritelump + LFrame.lump[LThird];
          LSpritememory := LSpritememory + TWadRoutines.W_LumpLength(LLump);
          TWadRoutines.W_CacheLumpNum(LLump, PU_CACHE);
        end;
      end;
    end;
  end;
  LAllocmemory := GetAllocMemSize - LAllocmemory;
  printf('%6d KB memory usage for sprites'#13#10, [(LSpritememory + LAllocmemory) div 1024]);
end;

//==============================================================================
//
// R_SetupLevel
//
//==============================================================================
procedure R_SetupLevel;
begin
  maxvisplane := -1;
{$IFNDEF OPENGL}
  R_InitFixedColumn;
  maxvisplane3d := -1;  // JVAL: 3d Floors
  maxvisslope := -1;  // JVAL: Slopes
{$ENDIF}
  max_ds_p := -1;
  maxvissprite := -1;
end;

end.


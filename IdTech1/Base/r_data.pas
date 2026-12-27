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
  DelphiDoom.Imaging.ImagingColumnRebuilder.Intf, DelphiDoom.Imaging.ImagingColumnPainter.Intf,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Engine.Palette.Intf,
  DelphiDoom.Engine.Voxel.Intf,
  DelphiDoom.MathCore.Intf,
  DelphiDoom.MathCore.StringHashTable.Intf,
  DelphiDoom.Pak.Intf,
  DelphiDoom.Renderer.Types,
  DelphiDoom.Renderer.Intf,
  DelphiDoom.Engine.Renderer.Rules.Intf,
  DelphiDoom.Engine.Renderer.Resources.Intf;

// Retrieve column data for span blitting.

//==============================================================================
//
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
//==============================================================================
//
{$ENDIF}
// R_CacheFlat
//
//==============================================================================

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // issue #277: the former unit variables first, in their order
{$IF DEFINED(HERETIC)}
      aprox_black: byte = 254;
      aprox_red: byte = 160;
{$ELSEIF DEFINED(HEXEN)}
      aprox_black: byte = 186;
      aprox_red: byte = 181;
      fogmaplump: integer = -1;
      colormaplump: integer = -1;
{$ELSEIF DEFINED(STRIFE)}
      aprox_black: byte = 239;
      aprox_red: byte = 234;
{$ELSE}
      aprox_black: byte = 247;
      aprox_red: byte = 176;
{$ENDIF}
      maxvisplane: integer = -1;
    class var
{$IFDEF HEXEN}
      enableflatscrolling: boolean;
{$ENDIF}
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
      inversecolormap32: array[0..255] of Cardinal;
{$ENDIF}
      firstflat: integer;
      lastflat: integer;
      numflats: integer;
      numtextures: integer;
      textures: Ptexture_tPArray;
      flats: PflatPArray;
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
      LevelUseFog: boolean;
{$ENDIF}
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
{$IFNDEF OPENGL}
    //==============================================================================
    // R_GetDSs
    //
    // Retrieve ds_sources
    //
    //==============================================================================
    /// <summary>Sets the span source of a flat</summary>
    class procedure R_GetDSs(const AFlat: integer); static;
{$ENDIF}
    //==============================================================================
    //
    // R_GetLumpForFlat
    //
    //==============================================================================
    /// <summary>Lump of the current frame of a flat</summary>
    class function R_GetLumpForFlat(const AFlat: integer): integer; static;
{$IFNDEF OPENGL}
    //==============================================================================
    // R_GetDCs
    //
    // Retrieve dc_sources
    //
    //==============================================================================
    /// <summary>Sets the column source of a texture column</summary>
    class procedure R_GetDCs(const ATexture: integer; const AColumn: integer); static;
{$ENDIF}
    /// <summary>Loads the textures, the flats, the sprites and the colormaps</summary>
    class procedure R_InitData; static;
    /// <summary>Takes the loaders of the texture definitions</summary>
    class procedure R_ConfigureTextureDefs(const ALoader: ITextureDefsLoader; const ATeaserLoader: ITextureDefsLoader = nil); static;
    /// <summary>Takes the FLATINFO parser, the flat catalog and the PAK file system</summary>
    class procedure R_ConfigureFlatInfo(const AParser: ITextureDefsFlatInfoParser; const ACatalog: ITextureDefsFlatCatalog;
      const APakFiles: IPakFileSystem); static;
    /// <summary>Takes the colour matcher, the colormap preparer and the default palette</summary>
    class procedure R_ConfigureColormaps(const AMatcher: IColorMatcher; const APreparer: IColormapPreparer;
      const APalette: IEngineDefaultPalette); static;
    /// <summary>Takes the painter and the rebuilder of the texture columns</summary>
    class procedure R_ConfigureComposite(const APainter: IImagingColumnPainter;
      const ARebuilder: IImagingColumnRebuilder); static;
    /// <summary>Takes the maker of the sprites of the voxels without a patch</summary>
    class procedure R_ConfigureVoxelSprites(const ASprites: IEngineVoxelSprites); static;
    /// <summary>Takes the hash table of the names of flats and textures</summary>
    class procedure R_ConfigureNameHash(const ATable: IStringHashTable); static;
    /// <summary>Takes the builder of the column tables of the textures</summary>
    class procedure R_ConfigureTextureLookup(const ALookup: IRendererTextureLookup); static;
    /// <summary>Takes the finder of the flat and sprite ranges and the sprite table builder</summary>
    class procedure R_ConfigureLumpRanges(const ARanges: IRendererLumpRanges;
      const ASpriteTable: IRendererSpriteTableBuilder); static;
    /// <summary>Takes the precache planner and the profile of the game</summary>
    class procedure R_ConfigurePrecache(const APlanner: IRendererPrecachePlanner;
      const AProfile: TRendererProfile); static;
    /// <summary>Frees the memory allocated outside the zone</summary>
    class procedure R_FreeMemory; static;
    /// <summary>Loads in advance the graphics used by the level</summary>
    class procedure R_PrecacheLevel; static;
    /// <summary>Number of the flat named AName</summary>
    class function R_FlatNumForName(const AName: string): integer; static;
    /// <summary>As R_FlatNumForName without stopping on a missing flat</summary>
    class function R_SafeFlatNumForName(const AName: string): integer; static;
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
    /// <summary>Number of the flat of a lump outside the flat markers</summary>
    class function R_NewFlatNumForLump(const ALump: integer): integer; static;
{$ENDIF}
    /// <summary>Number of the texture named AName, -1 when missing</summary>
    class function R_CheckTextureNumForName(const AName: string): integer; static;
    /// <summary>As R_CheckTextureNumForName returning the missing texture of the game</summary>
    class function R_SafeTextureNumForName(const AName: string): integer; static;
    /// <summary>Name of the texture of a side from its number</summary>
    class function R_NameForSideTexture(const ASide: SmallInt): char8_t; static;
    /// <summary>As R_CheckTextureNumForName stopping with an error when missing</summary>
    class function R_TextureNumForName(const AName: string): integer; static;
    /// <summary>Resets the data that change with the level</summary>
    class procedure R_SetupLevel; static;
{$IF DEFINED(HERETIC)}
{$ELSEIF DEFINED(HEXEN)}
    /// <summary>Replaces the colormap of the level with the lump ALumpName</summary>
    class procedure R_ChangeColormap(const ALumpName: string); static;
{$ELSEIF DEFINED(STRIFE)}
{$ELSE}
{$ENDIF}
    /// <summary>Takes what the game has of its own in the renderer (composition root only)</summary>
    class procedure R_ConfigureGameRules(const ARules: IRendererGameRules); static;
    /// <summary>The rules given by R_ConfigureGameRules; I_Error without them</summary>
    class function R_GameRules: IRendererGameRules; static;
    /// <summary>Takes the caches and tables of the renderer of the program (composition root only)</summary>
    class procedure R_ConfigureRendererResources(const AResources: IEngineRendererResources); static;
    /// <summary>The resources given by R_ConfigureRendererResources; I_Error without them</summary>
    class function R_RendererResources: IEngineRendererResources; static;
    /// <summary>The rules of the renderer for the game, given by R_ConfigurePrecache</summary>
    class function R_RendererProfile: TRendererProfile; static;
  private
    class function R_NameHash: IStringHashTable; static;
{$IFNDEF OPENGL}
    class procedure R_GenerateCompositeInto(const ATextureNumber: integer; ABlock: PByteArray); static;
    class procedure R_GenerateComposite(const ATextureNumber: integer); static;
{$ENDIF}
    class procedure R_GenerateLookup(const ATextureNumber: integer); static;
    class procedure R_InitTextures(const ALoader: ITextureDefsLoader); static;
    class function R_FlatTerrainType(const AFlatname: string): integer; static;
    class procedure R_RetrieveFlatInfo(const AText: string); static;
    class procedure R_ParseFlatInfoLumps; static;
    class procedure R_InitFlats; static;
    class procedure R_InitSpriteLumps; static;
    class procedure R_SafeFreeMemory; static;
    class procedure R_InitColormaps; static;
    class function R_AppendFlat(const ALump: integer): integer; static;
    class function R_FindOrAppendFlat(const AName: string; const ALump: integer): integer; static;
    class function R_FindTextureNum(const AName: string): TRendererTextureName; static;
  end;

implementation

uses
  DelphiDoom.Renderer.Profiles,
  DelphiDoom.Renderer.FlatNameSearch,
  DelphiDoom.Renderer.FlatRecord,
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
  i_system,
  p_setup,
  p_tick,
  p_mobj_h,
  p_mobj,
  p_local,
  r_sky,
  r_things,
  r_bsp,
  r_hires,
  r_pk3textures,
{$IFNDEF OPENGL}
  r_column,
  r_tallcolumn,
  r_span,
  r_cache_walls,
  r_cache_flats,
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

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererDataState = class sealed
  public
    class var
      texturedefs_loader: ITextureDefsLoader;
      fl_text: string;
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      voxel_sprites: IEngineVoxelSprites = nil;
      color_matcher: IColorMatcher = nil;
      colormap_preparer: IColormapPreparer = nil;
      default_palette: IEngineDefaultPalette = nil;
      texturedefs_teaserloader: ITextureDefsLoader = nil;
      flatinfo_parser: ITextureDefsFlatInfoParser = nil;
      flatinfo_catalog: ITextureDefsFlatCatalog = nil;
      flatinfo_pakfiles: IPakFileSystem = nil;
      composite_painter: IImagingColumnPainter = nil;
      composite_rebuilder: IImagingColumnRebuilder = nil;
      texture_lookup: IRendererTextureLookup = nil;
      lump_ranges: IRendererLumpRanges = nil;
      sprite_table_builder: IRendererSpriteTableBuilder = nil;
      precache_planner: IRendererPrecachePlanner = nil;
      game_rules: IRendererGameRules = nil;
      // the last index found for a name of a flat or of a texture (one table for both, as the
      // old global hash of m_hash): every answer is checked against flats[] or textures[]
      name_hash: IStringHashTable = nil;
    class var
      renderer_profile: TRendererProfile;
      // given by the composition root (R_ConfigureRendererResources)
      renderer_resources: IEngineRendererResources;
  end;

//==============================================================================
//
// R_ConfigureNameHash
// The hash table of the names of Framework\Matematica\MathCore, given by the composition root
//
//==============================================================================
class procedure TRendererData.R_ConfigureNameHash(const ATable: IStringHashTable);
begin
  TRendererDataState.name_hash := ATable;
end;

//==============================================================================
//
// R_ConfigureTextureLookup
// The builder of the column tables of IdTech1\Renderer, given by the composition root
//
//==============================================================================
class procedure TRendererData.R_ConfigureTextureLookup(const ALookup: IRendererTextureLookup);
begin
  TRendererDataState.texture_lookup := ALookup;
end;

//==============================================================================
//
// R_ConfigureLumpRanges
// The finder of the ranges of the flats and of the sprites and the reader of the
// sprite headers, given by the composition root
//
//==============================================================================
class procedure TRendererData.R_ConfigureLumpRanges(const ARanges: IRendererLumpRanges;
  const ASpriteTable: IRendererSpriteTableBuilder);
begin
  TRendererDataState.lump_ranges := ARanges;
  TRendererDataState.sprite_table_builder := ASpriteTable;
end;

//==============================================================================
//
// R_ConfigurePrecache
// The planner of what a level uses and the rules of the game, given by the composition root
//
//==============================================================================
class procedure TRendererData.R_ConfigurePrecache(const APlanner: IRendererPrecachePlanner;
  const AProfile: TRendererProfile);
begin
  TRendererDataState.precache_planner := APlanner;
  TRendererDataState.renderer_profile := AProfile;
end;

//==============================================================================
//
// R_RendererProfile
//
//==============================================================================
class function TRendererData.R_RendererProfile: TRendererProfile;
begin
  if not Assigned(TRendererDataState.precache_planner) then
    I_Error('R_RendererProfile(): R_ConfigurePrecache() was not called');
  Result := TRendererDataState.renderer_profile;
end;

//==============================================================================
//
// R_ConfigureGameRules
//
//==============================================================================
class procedure TRendererData.R_ConfigureGameRules(const ARules: IRendererGameRules);
begin
  TRendererDataState.game_rules := ARules;
end;

//==============================================================================
//
// R_GameRules
//
//==============================================================================
class function TRendererData.R_GameRules: IRendererGameRules;
begin
  if not Assigned(TRendererDataState.game_rules) then
    I_Error('R_GameRules(): R_ConfigureGameRules() was not called');
  Result := TRendererDataState.game_rules;
end;

//==============================================================================
//
// R_ConfigureRendererResources
//
//==============================================================================
class procedure TRendererData.R_ConfigureRendererResources(const AResources: IEngineRendererResources);
begin
  TRendererDataState.renderer_resources := AResources;
end;

//==============================================================================
//
// R_RendererResources
//
//==============================================================================
class function TRendererData.R_RendererResources: IEngineRendererResources;
begin
  if not Assigned(TRendererDataState.renderer_resources) then
    I_Error('R_RendererResources(): R_ConfigureRendererResources() was not called');
  Result := TRendererDataState.renderer_resources;
end;

//==============================================================================
//
// R_NameHash
//
//==============================================================================
class function TRendererData.R_NameHash: IStringHashTable;
begin
  if not Assigned(TRendererDataState.name_hash) then
    I_Error('R_NameHash(): R_ConfigureNameHash() was not called');
  result := TRendererDataState.name_hash;
end;

//==============================================================================
//
// R_ConfigureColormaps
// The color matcher and the colormap preparer of Framework\Formati\Palette, given by the
// composition root
//
//==============================================================================
class procedure TRendererData.R_ConfigureColormaps(const AMatcher: IColorMatcher; const APreparer: IColormapPreparer;
  const APalette: IEngineDefaultPalette);
begin
  TRendererDataState.color_matcher := AMatcher;
  TRendererDataState.colormap_preparer := APreparer;
  TRendererDataState.default_palette := APalette;
end;

//==============================================================================
//
// R_ConfigureComposite
// The painter and the rebuilder of columns of Framework\Formati\Imaging, given by the
// composition root
//
//==============================================================================
class procedure TRendererData.R_ConfigureComposite(const APainter: IImagingColumnPainter;
  const ARebuilder: IImagingColumnRebuilder);
begin
  TRendererDataState.composite_painter := APainter;
  TRendererDataState.composite_rebuilder := ARebuilder;
end;

{$IFNDEF OPENGL}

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
class procedure TRendererData.R_GenerateCompositeInto(const ATextureNumber: integer; ABlock: PByteArray);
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
  LSkipNonPatches: Boolean;
begin
  if (not Assigned(TRendererDataState.composite_painter)) or (not Assigned(TRendererDataState.composite_rebuilder)) then
    I_Error('R_GenerateComposite(): the composite builders are not configured (ComposeEngine was not called)');

  LSkipNonPatches := R_RendererProfile.CompositeSkipsNonPatches;

  LTexture := textures[ATextureNumber];
  LTextureWidth := LTexture.width;
  LTextureHeight := LTexture.height;

  SetLength(LComposite, texturecompositesize[ATextureNumber]);
  if LTexture.patchcount > 1 then
    SetLength(LMarks, LTextureWidth * LTextureHeight);

  LCollump := TRendererDefsState.texturecolumnlump[ATextureNumber];
  LColofs := TRendererDefsState.texturecolumnofs[ATextureNumber];

  LPatch := @(LTexture.patches[0]);

  try
    // Composite the columns together.
    for LIndex := 0 to LTexture.patchcount - 1 do
    begin
      // in Doom the same patches that R_GenerateLookup counted: it ignores what is not a patch
      if LSkipNonPatches and
        ((LPatch.patch < 0) or (TWadRoutines.W_LumpFlags(LPatch.patch) and (TYPE_PATCH or TYPE_SPRITE) = 0)) then
      begin
        inc(LPatch);
        Continue;
      end;
      LRealpatch := TWadRoutines.W_CacheLumpNum(LPatch.patch, PU_STATIC);
      LLumpSize := TWadRoutines.W_LumpLength(LPatch.patch);
      SetLength(LPatchbytes, LLumpSize);
      if LLumpSize > 0 then
        TDelphiRoutines.memcpy(@LPatchbytes[0], LRealpatch, LLumpSize);
      TZoneRoutines.Z_ChangeTag(LRealpatch, PU_CACHE);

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
          TRendererDataState.composite_painter.Paint(LPatchbytes, LCofs[LX1], LComposite, LColofs[LX1], LPatch.originy,
            LTextureHeight, LMarks, LX1 * LTextureHeight);
        inc(LX1);
      end;
      inc(LPatch);
    end;

    if LTexture.patchcount > 1 then
      for LIndex := 0 to LTextureWidth - 1 do
        if LCollump[LIndex] < 0 then // process only multipatched columns
          TRendererDataState.composite_rebuilder.Rebuild(LComposite, LColofs[LIndex] - 3, LMarks, LIndex * LTextureHeight, LTextureHeight);
  except
    on E: EImagingException do
      I_Error('R_GenerateComposite(): %s (texture %s, %dx%d, %d patches)', [E.Message, TWadRoutines.char8tostring(LTexture.name), LTextureWidth, LTextureHeight, LTexture.patchcount]);
  end;

  if Length(LComposite) > 0 then
    TDelphiRoutines.memcpy(ABlock, @LComposite[0], Length(LComposite));
end;

//==============================================================================
//
// R_GenerateComposite
// Using the texture definition,
//  the composite texture is created from the patches,
//  and each column is cached.
//
//==============================================================================
class procedure TRendererData.R_GenerateComposite(const ATextureNumber: integer);
var
  LBlock: PByteArray;
begin
  LBlock := TZoneRoutines.Z_Malloc(texturecompositesize[ATextureNumber], PU_STATIC, @TRendererDefsState.texturecomposite[ATextureNumber]);

  R_GenerateCompositeInto(ATextureNumber, LBlock);

  // Now that the texture has been built in column cache,
  //  it is purgable from zone memory.
  TZoneRoutines.Z_ChangeTag(LBlock, PU_CACHE);
end;
{$ENDIF}

//==============================================================================
//
// R_GenerateLookup
//
//==============================================================================
class procedure TRendererData.R_GenerateLookup(const ATextureNumber: integer);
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
  if not Assigned(TRendererDataState.texture_lookup) then
    I_Error('R_GenerateLookup(): the texture lookup is not configured (ComposeEngine was not called)');

  LTexture := textures[ATextureNumber];

  // Composited texture not created yet.
  TRendererDefsState.texturecomposite[ATextureNumber] := nil;

  texturecompositesize[ATextureNumber] := 0;
  LCollump := TRendererDefsState.texturecolumnlump[ATextureNumber];
  LColofs := TRendererDefsState.texturecolumnofs[ATextureNumber];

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
  texturecompositesize[ATextureNumber] := TRendererDataState.texture_lookup.Build(LInfo, LLookuplump, LLookupofs);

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
  AColumn := AColumn mod TRendererDefsState.texturewidth[ATexture];
  if AColumn < 0 then
    AColumn := AColumn + TRendererDefsState.texturewidth[ATexture];
  LLump := TRendererDefsState.texturecolumnlump[ATexture][AColumn];
  LOffset := TRendererDefsState.texturecolumnofs[ATexture][AColumn];

// JVAL: 20200112 - For tall textures
  TRendererTallColumnDrawers.dc_height := texturecolumnheight[ATexture];

  if LLump = -2 then
  begin
    result := @blancpost.data;
    exit;
  end;

  if LLump > 0 then
  begin
    result := TRendererFixedColumns.R_GetFixedColumn(PByteArray(NativeInt(TWadRoutines.W_CacheLumpNum(LLump, PU_LEVEL)) + LOffset), ATexture, AColumn, false);
    exit;
  end;

  if not Assigned(TRendererDefsState.texturecomposite[ATexture]) then
    R_GenerateComposite(ATexture);

  result := TRendererFixedColumns.R_GetFixedColumn(PByteArray(NativeInt(TRendererDefsState.texturecomposite[ATexture]) + LOffset), ATexture, AColumn, true);
end;
{$ENDIF}

{$IFNDEF OPENGL}

//==============================================================================
//
// R_GetDSs
//
//==============================================================================
class procedure TRendererData.R_GetDSs(const AFlat: integer);
var
  LLump: integer;
begin
  if TRendererHires.videomode = vm8bit then
  begin
    LLump := R_GetLumpForFlat(AFlat);
    TRendererSpanDrawers.ds_source := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
    TRendererFlatInfo.ds_scale := TRendererCacheFlats.R_FlatScaleFromSize(AFlat, TWadRoutines.W_LumpLength(LLump));
    TRendererSpanRegisters.ds_size := flats[flats[AFlat].translation].size;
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
class function TRendererData.R_GetLumpForFlat(const AFlat: integer): integer;
begin
  result := flats[flats[AFlat].translation].lump;
end;

{$IFNDEF OPENGL}

//==============================================================================
//
// R_GetDCs
//
//==============================================================================
class procedure TRendererData.R_GetDCs(const ATexture: integer; const AColumn: integer);
begin
  if TRendererHires.videomode = vm8bit then
    TRendererColumnDrawers.dc_source := TRendererData.R_GetColumn(ATexture, AColumn)
  else
    TRendererCacheWalls.R_ReadDC32Cache(ATexture, AColumn);
end;
{$ENDIF}

//==============================================================================
//
// R_InitTextures
// Initializes the texture list
//  with the textures from the world map. ALoader reads PNAMES and the
//  definitions: the one of the game, or the one of the old TEXTURE1 of the
//  Strife teaser
//
//==============================================================================
class procedure TRendererData.R_InitTextures(const ALoader: ITextureDefsLoader);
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
    TRendererDefsState.texturecolumnlump[AIndex] := TDelphiRoutines.malloc(AWidth * SizeOf(TRendererDefsState.texturecolumnlump[0][0]));
    TRendererDefsState.texturecolumnofs[AIndex] := TDelphiRoutines.malloc(AWidth * SizeOf(TRendererDefsState.texturecolumnofs[0][0]));

    TRendererDefsState.texturewidth[AIndex] := AWidth;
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
      ATexture.name[LThird] := TDelphiRoutines.toupper(AnsiChar(AName[LThird + 1]));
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
      result := ALoader.Load(AWithPk3);
    except
      on E: ETextureDefsException do
        if E.Code = TTextureDefsError.BadDirectory then
          I_Error('R_InitTextures(): bad texture directory')
        else
          I_Error('R_InitTextures(): %s', [E.Message]);
    end;
  end;

begin
  if not Assigned(ALoader) then
    I_Error('R_InitTextures(): the texture definitions are not configured (ComposeEngine was not called)');

  R_RendererResources.InitColumnTables;

  // The patch names from PNAMES and the definitions from TEXTURE1, TEXTURE2 and TEXTURE3
  LTexdefs := _Load(false);

  LNumpatchnames := Length(LTexdefs.PatchNames);
  LPatchlookup := TDelphiRoutines.malloc(LNumpatchnames * SizeOf(integer));

  for LIndex := 0 to LNumpatchnames - 1 do
  begin
    LPname := LTexdefs.PatchNames[LIndex];
    LPatchlookup[LIndex] := TWadRoutines.W_CheckNumForName(LPname, TYPE_PATCH or TYPE_SPRITE);
    if LPatchlookup[LIndex] = -1 then
    begin
      I_DevWarning('R_InitTextures(): Can not find patch "%s" inside patch or sprite markers, retrying...'#13#10, [LPname]);
      LPatchlookup[LIndex] := TWadRoutines.W_CheckNumForName(LPname);
      if LPatchlookup[LIndex] = -1 then
        R_GameRules.ReportMissingPatch(LPname, LPatchlookup[LIndex]);
    end;
  end;

  numtextures := Length(LTexdefs.Textures);

  textures := TDelphiRoutines.mallocz(numtextures * SizeOf(Ptexture_t));
  TRendererDefsState.texturecolumnlump := TDelphiRoutines.mallocz(numtextures * SizeOf(PSmallIntArray));
  TRendererDefsState.texturecolumnofs := TDelphiRoutines.mallocz(numtextures * SizeOf(PIntegerArray));
  TRendererDefsState.texturecomposite := TDelphiRoutines.mallocz(numtextures * SizeOf(PByteArray));
  texturecompositesize := TDelphiRoutines.mallocz(numtextures * SizeOf(integer));
  TRendererDefsState.texturewidth := TDelphiRoutines.mallocz(numtextures * SizeOf(integer));
  textureheight := TDelphiRoutines.mallocz(numtextures * SizeOf(fixed_t));
// JVAL: 20200112 - For tall textures
  texturecolumnheight := TDelphiRoutines.mallocz(numtextures * SizeOf(integer));
  texturecolumnheightfrac := TDelphiRoutines.mallocz(numtextures * SizeOf(integer));

  for LIndex := 0 to numtextures - 1 do
  begin
    LTexdef := LTexdefs.Textures[LIndex];

    textures[LIndex] := TDelphiRoutines.malloc(SizeOf(texture_t) + SizeOf(texpatch_t) * (Length(LTexdef.Patches) - 1));
    LTexture := textures[LIndex];

    LTexture.width := LTexdef.Width;
    LTexture.height := LTexdef.Height;
    LTexture.patchcount := Length(LTexdef.Patches);
    LTexture.texture32 := nil;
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

  TDelphiRoutines.memfree(pointer(LPatchlookup), LNumpatchnames * SizeOf(integer));

  if TRendererPk3Textures.R_InitPK3Textures then
  begin
    // Load the map textures directly from PK3
    LFirstpk3 := numtextures;
    LTexdefs := _Load(true);
    LNumtextures0 := Length(LTexdefs.Textures) - LFirstpk3;

    TDelphiRoutines.realloc(pointer(textures), numtextures * SizeOf(Ptexture_t), (LNumtextures0 + numtextures) * SizeOf(Ptexture_t));
    TDelphiRoutines.realloc(pointer(TRendererDefsState.texturecolumnlump), numtextures * SizeOf(PSmallIntArray), (LNumtextures0 + numtextures) * SizeOf(PSmallIntArray));
    TDelphiRoutines.realloc(pointer(TRendererDefsState.texturecolumnofs), numtextures * SizeOf(PIntegerArray), (LNumtextures0 + numtextures) * SizeOf(PIntegerArray));
    TDelphiRoutines.realloc(pointer(TRendererDefsState.texturecomposite), numtextures * SizeOf(PByteArray), (LNumtextures0 + numtextures) * SizeOf(PByteArray));
    TDelphiRoutines.realloc(pointer(texturecompositesize), numtextures * SizeOf(integer), (LNumtextures0 + numtextures) * SizeOf(integer));
    TDelphiRoutines.realloc(pointer(TRendererDefsState.texturewidth), numtextures * SizeOf(integer), (LNumtextures0 + numtextures) * SizeOf(integer));
    TDelphiRoutines.realloc(pointer(textureheight), numtextures * SizeOf(fixed_t), (LNumtextures0 + numtextures) * SizeOf(fixed_t));
    // JVAL: 20200112 - For tall textures
    TDelphiRoutines.realloc(pointer(texturecolumnheight), numtextures * SizeOf(integer), (LNumtextures0 + numtextures) * SizeOf(integer));
    TDelphiRoutines.realloc(pointer(texturecolumnheightfrac), numtextures * SizeOf(integer), (LNumtextures0 + numtextures) * SizeOf(integer));

    for LIndex := numtextures to LNumtextures0 + numtextures - 1 do
    begin
      LTexdef := LTexdefs.Textures[LIndex];

      textures[LIndex] := TDelphiRoutines.malloc(SizeOf(texture_t) + SizeOf(texpatch_t));
      LTexture := textures[LIndex];

      LTexture.width := LTexdef.Width;
      LTexture.height := LTexdef.Height;
      LTexture.patchcount := 1;
      LTexture.texture32 := nil;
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
  texturetranslation := TDelphiRoutines.malloc((numtextures + 1) * SizeOf(integer));

  for LIndex := 0 to numtextures - 1 do
    texturetranslation[LIndex] := LIndex;
end;

//==============================================================================
//
// R_ConfigureTextureDefs
//
//==============================================================================
class procedure TRendererData.R_ConfigureTextureDefs(const ALoader: ITextureDefsLoader; const ATeaserLoader: ITextureDefsLoader);
begin
  TRendererDataState.texturedefs_loader := ALoader;
  TRendererDataState.texturedefs_teaserloader := ATeaserLoader;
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
class function TRendererData.R_FlatTerrainType(const AFlatname: string): integer;
begin
  result := TERRAIN_FLOORS[TTerrainTables.KindForName(TERRAIN_GAME, TDelphiRoutines.strupper(AFlatname))];
end;

//==============================================================================
//
// R_ConfigureVoxelSprites
//
//==============================================================================
class procedure TRendererData.R_ConfigureVoxelSprites(const ASprites: IEngineVoxelSprites);
begin
  TRendererDataState.voxel_sprites := ASprites;
end;

//==============================================================================
//
// R_ConfigureFlatInfo
// The parser of FLATINFO of IdTech1\TextureDefs and the catalog of the flats of
// the engine, given by the composition root
//
//==============================================================================
class procedure TRendererData.R_ConfigureFlatInfo(const AParser: ITextureDefsFlatInfoParser; const ACatalog: ITextureDefsFlatCatalog;
  const APakFiles: IPakFileSystem);
begin
  TRendererDataState.flatinfo_parser := AParser;
  TRendererDataState.flatinfo_catalog := ACatalog;
  TRendererDataState.flatinfo_pakfiles := APakFiles;
end;

const
  FLATINFOLUMPNAME = 'FLATINFO';

//==============================================================================
//
// R_RetrieveFlatInfo
//
//==============================================================================
class procedure TRendererData.R_RetrieveFlatInfo(const AText: string);
begin
  if TRendererDataState.fl_text = '' then
    TRendererDataState.fl_text := AText
  else
    TRendererDataState.fl_text := TRendererDataState.fl_text + #13#10 + AText;
end;

//==============================================================================
//
// R_ParseFlatInfoLumps
// The FLATINFO lumps of the WADs and the PAKs give their sizes to the flats
// (it was in r_flatinfo.pas)
//
//==============================================================================
class procedure TRendererData.R_ParseFlatInfoLumps;
var
  LIndex: integer;
  LSizes: TArray<TTextureDefsFlatSize>;
  LText: string;
begin
  if not Assigned(TRendererDataState.flatinfo_parser) then
    I_Error('R_ParseFlatInfoLumps(): FLATINFO is not configured (ComposeEngine was not called)');

  TRendererDataState.fl_text := '';
  for LIndex := 0 to TWadRoutines.W_NumLumps - 1 do
    if TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(LIndex)) = FLATINFOLUMPNAME then
      R_RetrieveFlatInfo(TWadRoutines.W_TextLumpNum(LIndex));

  for LText in TRendererDataState.flatinfo_pakfiles.Texts(FLATINFOLUMPNAME) do
    R_RetrieveFlatInfo(LText);
  for LText in TRendererDataState.flatinfo_pakfiles.Texts(FLATINFOLUMPNAME + '.txt') do
    R_RetrieveFlatInfo(LText);

  LSizes := TRendererDataState.flatinfo_parser.Parse(TRendererDataState.fl_text, TRendererDataState.flatinfo_catalog);
  for LIndex := 0 to Length(LSizes) - 1 do
    flats[LSizes[LIndex].FlatIndex].size := LSizes[LIndex].SizeCode;
  TRendererDataState.fl_text := '';
end;

//==============================================================================
//
// R_InitFlats
//
//==============================================================================
class procedure TRendererData.R_InitFlats;
var
  LIndex: integer;
  LFlat: Pflat_t;
  LRange: TRendererLumpRange;
begin
  if not Assigned(TRendererDataState.lump_ranges) then
    I_Error('R_InitFlats(): R_ConfigureLumpRanges() was not called');
  try
    LRange := TRendererDataState.lump_ranges.FlatRange;
  except
    on E: ERendererException do
      I_Error('%s', [E.Message]);
  end;
  firstflat := LRange.First;
  lastflat := LRange.Last;
  numflats := lastflat - firstflat + 1;

  // Create translation table for global animation.
  flats := TDelphiRoutines.mallocz(numflats * SizeOf(pointer));

  for LIndex := 0 to numflats - 1 do
  begin
    LFlat := TDelphiRoutines.malloc(SizeOf(flat_t));
    TRendererFlatRecord.Clear(LFlat, SizeOf(flat_t));
    LFlat.name := TWadRoutines.W_GetNameForNum(firstflat + LIndex);
    LFlat.translation := LIndex;
    LFlat.lump := TWadRoutines.W_GetNumForName(string(LFlat.name));
    // JVAL: 9 December 2007, Added terrain types
    LFlat.terraintype := R_FlatTerrainType(LFlat.name);
    flats[LIndex] := LFlat;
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
class procedure TRendererData.R_InitSpriteLumps;
var
  LIndex: integer;
  LRange: TRendererLumpRange;
  LTable: TRendererSpriteTable;
begin
  if not Assigned(TRendererDataState.voxel_sprites) then
    I_Error('R_InitSpriteLumps(): the voxel sprites are not configured (call ComposeEngine first)');
  TRendererDataState.voxel_sprites.Generate;

  if (not Assigned(TRendererDataState.lump_ranges)) or (not Assigned(TRendererDataState.sprite_table_builder)) then
    I_Error('R_InitSpriteLumps(): R_ConfigureLumpRanges() was not called');

  try
    LRange := TRendererDataState.lump_ranges.SpriteRange;
  except
    on E: ERendererException do
      I_Error('%s', [E.Message]);
  end;
  firstspritelump := LRange.First;
  lastspritelump := LRange.Last;

  TSpriteTextureRoutines.W_InitSprites; // JVAL: Images as sprites
  TRendererDefsState.numspritelumps := lastspritelump - firstspritelump + 1;
  spritewidth := TDelphiRoutines.malloc(TRendererDefsState.numspritelumps * SizeOf(fixed_t));
  spriteoffset := TDelphiRoutines.malloc(TRendererDefsState.numspritelumps * SizeOf(fixed_t));
  spritetopoffset := TDelphiRoutines.malloc(TRendererDefsState.numspritelumps * SizeOf(fixed_t));
  spritepresent := TDelphiRoutines.malloc(TRendererDefsState.numspritelumps * SizeOf(boolean));

  LTable := TRendererDataState.sprite_table_builder.Build(LRange);
  for LIndex := 0 to TRendererDefsState.numspritelumps - 1 do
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
class procedure TRendererData.R_SafeFreeMemory;
var
  LIndex: integer;
begin
// textures
  for LIndex := 0 to numtextures - 1 do
    if Assigned(textures[LIndex]) then
    begin
      TDelphiRoutines.memfree(pointer(TRendererDefsState.texturecolumnlump[LIndex]), textures[LIndex].width * SizeOf(TRendererDefsState.texturecolumnlump[0][0]));
      TDelphiRoutines.memfree(pointer(TRendererDefsState.texturecolumnofs[LIndex]), textures[LIndex].width * SizeOf(TRendererDefsState.texturecolumnofs[0][0]));
      TDelphiRoutines.memfree(pointer(textures[LIndex]), SizeOf(texture_t) + SizeOf(texpatch_t) * (textures[LIndex].patchcount - 1));
    end;

  TDelphiRoutines.memfree(pointer(textures), numtextures * SizeOf(Ptexture_t));
  TDelphiRoutines.memfree(pointer(TRendererDefsState.texturecolumnlump), numtextures * SizeOf(PSmallIntArray));
  TDelphiRoutines.memfree(pointer(TRendererDefsState.texturecolumnofs), numtextures * SizeOf(PIntegerArray));
  TDelphiRoutines.memfree(pointer(TRendererDefsState.texturecomposite), numtextures * SizeOf(PByteArray));
  TDelphiRoutines.memfree(pointer(texturecompositesize), numtextures * SizeOf(integer));
  TDelphiRoutines.memfree(pointer(TRendererDefsState.texturewidth), numtextures * SizeOf(integer));
  TDelphiRoutines.memfree(pointer(textureheight), numtextures * SizeOf(fixed_t));
// JVAL: 20200112 - For tall textures
  TDelphiRoutines.memfree(pointer(texturecolumnheight), numtextures * SizeOf(integer));
  TDelphiRoutines.memfree(pointer(texturecolumnheightfrac), numtextures * SizeOf(integer));
  TDelphiRoutines.memfree(pointer(texturetranslation), (numtextures + 1) * SizeOf(integer));

// flats
  if Assigned(flats) then
    for LIndex := 0 to numflats - 1 do
      TDelphiRoutines.memfree(pointer(flats[LIndex]), SizeOf(flat_t));
  TDelphiRoutines.memfree(pointer(flats), numflats * SizeOf(pointer));

// sprites
  TDelphiRoutines.memfree(pointer(spritewidth), TRendererDefsState.numspritelumps * SizeOf(fixed_t));
  TDelphiRoutines.memfree(pointer(spriteoffset), TRendererDefsState.numspritelumps * SizeOf(fixed_t));
  TDelphiRoutines.memfree(pointer(spritetopoffset), TRendererDefsState.numspritelumps * SizeOf(fixed_t));
  TDelphiRoutines.memfree(pointer(spritepresent), TRendererDefsState.numspritelumps * SizeOf(boolean));

end;

//==============================================================================
//
// R_FreeMemory
//
//==============================================================================
class procedure TRendererData.R_FreeMemory;
var
  LIndex: integer;
begin
  if TSystemRoutines.in_i_error then
  begin
    R_SafeFreeMemory;
    exit;
  end;
// textures
  for LIndex := 0 to numtextures - 1 do
  begin
    TDelphiRoutines.memfree(pointer(TRendererDefsState.texturecolumnlump[LIndex]), textures[LIndex].width * SizeOf(TRendererDefsState.texturecolumnlump[0][0]));
    TDelphiRoutines.memfree(pointer(TRendererDefsState.texturecolumnofs[LIndex]), textures[LIndex].width * SizeOf(TRendererDefsState.texturecolumnofs[0][0]));
    TDelphiRoutines.memfree(pointer(textures[LIndex]), SizeOf(texture_t) + SizeOf(texpatch_t) * (textures[LIndex].patchcount - 1));
  end;

  TDelphiRoutines.memfree(pointer(textures), numtextures * SizeOf(Ptexture_t));
  TDelphiRoutines.memfree(pointer(TRendererDefsState.texturecolumnlump), numtextures * SizeOf(PSmallIntArray));
  TDelphiRoutines.memfree(pointer(TRendererDefsState.texturecolumnofs), numtextures * SizeOf(PIntegerArray));
  TDelphiRoutines.memfree(pointer(TRendererDefsState.texturecomposite), numtextures * SizeOf(PByteArray));
  TDelphiRoutines.memfree(pointer(texturecompositesize), numtextures * SizeOf(integer));
  TDelphiRoutines.memfree(pointer(TRendererDefsState.texturewidth), numtextures * SizeOf(integer));
  TDelphiRoutines.memfree(pointer(textureheight), numtextures * SizeOf(fixed_t));
// JVAL: 20200112 - For tall textures
  TDelphiRoutines.memfree(pointer(texturecolumnheight), numtextures * SizeOf(integer));
  TDelphiRoutines.memfree(pointer(texturecolumnheightfrac), numtextures * SizeOf(integer));
  TDelphiRoutines.memfree(pointer(texturetranslation), (numtextures + 1) * SizeOf(integer));

// flats
  for LIndex := 0 to numflats - 1 do
    TDelphiRoutines.memfree(pointer(flats[LIndex]), SizeOf(flat_t));
  TDelphiRoutines.memfree(pointer(flats), numflats * SizeOf(pointer));

// sprites
  TDelphiRoutines.memfree(pointer(spritewidth), TRendererDefsState.numspritelumps * SizeOf(fixed_t));
  TDelphiRoutines.memfree(pointer(spriteoffset), TRendererDefsState.numspritelumps * SizeOf(fixed_t));
  TDelphiRoutines.memfree(pointer(spritetopoffset), TRendererDefsState.numspritelumps * SizeOf(fixed_t));
  TDelphiRoutines.memfree(pointer(spritepresent), TRendererDefsState.numspritelumps * SizeOf(boolean));

  TSpriteTextureRoutines.W_ShutDownSprites; // JVAL: Images as sprites
end;

//==============================================================================
//
// R_InitColormaps
//
//==============================================================================
class procedure TRendererData.R_InitColormaps;
var
  LLump: integer;
  LLength: integer;
  LIndex: integer;
  LCpal: array[0..255] of Cardinal;
  LColors: TArray<Cardinal>;
  LColormapbytes: TArray<Byte>;
  LFogbytes: TArray<Byte>;
  LFogdata: TFogMapData;
  LRules: IRendererGameRules;
begin
  if (not Assigned(TRendererDataState.color_matcher)) or (not Assigned(TRendererDataState.colormap_preparer)) or (not Assigned(TRendererDataState.default_palette)) then
    I_Error('R_InitColormaps(): the colormap services are not configured (ComposeEngine was not called)');

  Move(TRendererDataState.default_palette.Colors^, LCpal, SizeOf(LCpal));
  SetLength(LColors, 256);
  for LIndex := 0 to 255 do
    LColors[LIndex] := LCpal[LIndex];

  TRendererData.aprox_black := TRendererDataState.color_matcher.FindApproximateIndex(LColors, $0, 1, 255);
  TRendererData.aprox_red := TRendererDataState.color_matcher.FindApproximateIndex(LColors, $FF0000, 1, 255);

  // Load in the light tables,
  //  256 byte align tables.
  LRules := R_GameRules;
  LLump := TWadRoutines.W_GetNumForName('COLORMAP');
  LRules.ColormapLoaded(LLump);
  LLength := TWadRoutines.W_LumpLength(LLump);
  SetLength(LColormapbytes, LLength);
  TWadRoutines.W_ReadLump(LLump, @LColormapbytes[0]);
  // where the colormap is 0 the color is the nearest to black
  LColormapbytes := TRendererDataState.colormap_preparer.ReplaceZeros(LColormapbytes, TRendererData.aprox_black);
  LRules.StoreBaseColormaps(@LColormapbytes[0], LLength);
  colormaps32 := TZoneRoutines.Z_Malloc(LLength * SizeOf(Cardinal), PU_STATIC, nil);
  LRules.BuildInverseColormap(TRendererDataState.colormap_preparer, LColormapbytes, LColors);

  // JVAL: Mars fog sectors
  LLump := LRules.FindFogMapLump;
  LLength := TWadRoutines.W_LumpLength(LLump);
  fog_colormaps := TZoneRoutines.Z_Malloc(LLength, PU_STATIC, nil);
  fog_colormaps32 := TZoneRoutines.Z_Malloc(LLength * SizeOf(Cardinal), PU_STATIC, nil);
  SetLength(LFogbytes, LLength);
  TWadRoutines.W_ReadLump(LLump, @LFogbytes[0]);
  LFogdata := TRendererDataState.colormap_preparer.PrepareFog(LFogbytes, LColormapbytes, TRendererData.aprox_black, LColors);
  TDelphiRoutines.memcpy(fog_colormaps, @LFogdata.Indexes[0], LLength);
  for LIndex := 0 to LLength - 1 do
    fog_colormaps32[LIndex] := LFogdata.Colors[LIndex]; // JVAL: Mars fog sectors
end;

{$IFDEF HEXEN}

//==============================================================================
//
// R_ChangeColormap
//
//==============================================================================
class procedure TRendererData.R_ChangeColormap(const ALumpName: string);
var
  LLump: integer;
  LLength: integer;
  LBytes: TArray<Byte>;
begin
  // Load in the light tables,
  //  256 byte align tables.
  LLump := TWadRoutines.W_GetNumForName(ALumpName);
  LevelUseFog := LLump = TRendererData.fogmaplump;
  LLength := TWadRoutines.W_LumpLength(LLump);
  SetLength(LBytes, LLength);
  TWadRoutines.W_ReadLump(LLump, @LBytes[0]);
  LBytes := TRendererDataState.colormap_preparer.ReplaceZeros(LBytes, TRendererData.aprox_black);
  TDelphiRoutines.memcpy(colormaps, @LBytes[0], LLength);
  TVideoRoutines.v_translation := colormaps;
  R_RendererResources.ColormapChanged;
end;
{$ENDIF}

//==============================================================================
//
// R_InitData
// Locates all the lumps
//  that will be used by all views
// Must be called after W_Init.
//
//==============================================================================
class procedure TRendererData.R_InitData;
begin
  TRendererHires.R_InitHiRes;
  R_InitTextures(R_GameRules.SelectTextureLoader(TRendererDataState.texturedefs_loader, TRendererDataState.texturedefs_teaserloader));
  R_InitFlats;
  R_InitSpriteLumps;
  R_InitColormaps;
  // nothing in OpenGL and in Strife: the renderer rules ask the spectre effect of the program (issue #252)
  R_GameRules.InitFuzzTable;
end;

//==============================================================================
//
// R_AppendFlat
// A flat of a lump outside F_START, F_END: the new number is the last one.
// The fields that are not written here are zero: size 0 means no FLATINFO size
//
//==============================================================================
class function TRendererData.R_AppendFlat(const ALump: integer): integer;
begin
  result := numflats;
  TDelphiRoutines.realloc(pointer(flats), numflats * SizeOf(pointer), (numflats + 1) * SizeOf(pointer));
  inc(numflats);

  flats[result] := TDelphiRoutines.malloc(SizeOf(flat_t));
  TRendererFlatRecord.Clear(flats[result], SizeOf(flat_t));
  flats[result].name := TWadRoutines.W_GetNameForNum(ALump);
  flats[result].translation := result;
  flats[result].lump := ALump;
  // JVAL: 9 December 2007, Added terrain types
  flats[result].terraintype := R_FlatTerrainType(flats[result].name);
end;

//==============================================================================
//
// R_FindOrAppendFlat
// AName is not a flat between F_START and F_END and ALump is the lump found for
// it: the search of IdTech1\Renderer on flats[], the hash of the names stays here
//
//==============================================================================
class function TRendererData.R_FindOrAppendFlat(const AName: string; const ALump: integer): integer;
var
  LText: string;
begin
  LText := TDelphiRoutines.strupper(AName);
  result := TRendererFlatNameSearch.Find(LText, ALump, PRendererFlatList(flats), numflats,
    NativeInt(@Pflat_t(nil)^.lump), R_NameHash);
  if result < 0 then
  begin
    result := R_AppendFlat(ALump);
    R_NameHash.Update(LText, result);
  end;
end;

//==============================================================================
//
// R_FlatNumForName
// Retrieval, get a flat number for a flat name.
//
//==============================================================================
class function TRendererData.R_FlatNumForName(const AName: string): integer;
var
  LIndex: integer;
begin
  if R_RendererProfile.FlatsByFloorMarker then
    LIndex := TWadRoutines.W_CheckNumForName(AName, TYPE_FLOOR)
  else
    LIndex := TWadRoutines.W_CheckNumForName2(AName, firstflat, lastflat);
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

    result := R_FindOrAppendFlat(AName, LIndex);
  end;
end;

//==============================================================================
//
// R_SafeFlatNumForName
//
//==============================================================================
class function TRendererData.R_SafeFlatNumForName(const AName: string): integer;
var
  LIndex: integer;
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

    result := R_FindOrAppendFlat(AName, LIndex);
  end;
end;

//==============================================================================
//
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
// R_NewFlatNumForLump
//
//==============================================================================
class function TRendererData.R_NewFlatNumForLump(const ALump: integer): integer;
begin
  if (ALump >= firstflat) and (ALump <= lastflat) then
    result := ALump - firstflat
  else
  begin
    if (ALump < 0) or (ALump >= TWadRoutines.W_NumLumps) then
      I_Error('R_NewFlatNumForLump(): Invalid lump = %d', [ALump]);

    // JVAL: Found a flat outside F_START, F_END
    result := R_AppendFlat(ALump);
  end
end;

//==============================================================================
//
{$ENDIF}
// R_FindTextureNum
// The search of IdTech1\Renderer on textures[]; the hash of the names stays here
//
//==============================================================================
class function TRendererData.R_FindTextureNum(const AName: string): TRendererTextureName;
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
class function TRendererData.R_CheckTextureNumForName(const AName: string): integer;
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
class function TRendererData.R_SafeTextureNumForName(const AName: string): integer;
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
      // the name of a custom colormap is not missing
      if not R_GameRules.IsColormapName(AName) then
        I_Warning('R_SafeTextureNumForName(): %s not found.'#13#10, [AName]);
      result := TRendererDataState.renderer_profile.MissingTexture;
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
class function TRendererData.R_TextureNumForName(const AName: string): integer;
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
class function TRendererData.R_NameForSideTexture(const ASide: SmallInt): char8_t;
begin
  TDelphiRoutines.ZeroMemory(@result, SizeOf(Result));
  Result[0] := '-';

  if TRendererProfiles.IsNoSideTexture(R_RendererProfile, ASide) then
    exit;

  if ASide >= numtextures then
    exit;

  if (ASide > 0) or not TRendererDataState.renderer_profile.CustomColormapsOnSides then
  begin
    Result := textures[ASide].name;
    Exit;
  end;

  // the games that have custom colormaps on the sides (the profile says which)
  R_GameRules.ColormapSideName(ASide, Result);
end;

//==============================================================================
//
// R_PrecacheLevel
// Preloads all relevant graphics for the level.
//
//==============================================================================
class procedure TRendererData.R_PrecacheLevel;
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
  TConsolePrinter.Printf('R_PrecacheLevel()'#13#10);

  if not Assigned(TRendererDataState.precache_planner) then
    I_Error('R_PrecacheLevel(): R_ConfigurePrecache() was not called');

  // What the level uses is decided by TRendererPrecachePlanner; here the numbers are collected.
  LPlaninput.FlatCount := numflats;
  LPlaninput.TextureCount := numtextures;
  LPlaninput.SpriteCount := TRendererThings.numspritespresent;

  SetLength(LPlaninput.SectorFlats, TSetupBaseRoutines.numsectors * 2);
  for LIndex := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    LPlaninput.SectorFlats[LIndex * 2] := TSetupBaseRoutines.sectors[LIndex].floorpic;
    LPlaninput.SectorFlats[LIndex * 2 + 1] := TSetupBaseRoutines.sectors[LIndex].ceilingpic;
  end;
  // JVAL: Precaching animated flats
  LPlaninput.ExtraFlats := R_GameRules.AnimatedFlats;

  SetLength(LPlaninput.SideTextures, TSetupBaseRoutines.numsides * 3);
  for LIndex := 0 to TSetupBaseRoutines.numsides - 1 do
  begin
    LPlaninput.SideTextures[LIndex * 3] := TSetupBaseRoutines.sides[LIndex].toptexture;
    LPlaninput.SideTextures[LIndex * 3 + 1] := TSetupBaseRoutines.sides[LIndex].midtexture;
    LPlaninput.SideTextures[LIndex * 3 + 2] := TSetupBaseRoutines.sides[LIndex].bottomtexture;
  end;
  // Sky texture is always present.
  // Note that F_SKY1 is the name used to
  //  indicate a sky floor/ceiling as a flat,
  //  while the sky texture is stored like
  //  a wall texture, with an episode dependend
  //  name.
  LPlaninput.ExtraTextures := R_GameRules.ExtraTextures;

  LNextra := 0;
  LThinker := TTickState.ThinkerCap.next;
  while LThinker <> @TTickState.ThinkerCap do
  begin
    if @LThinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
      inc(LNextra);
    LThinker := LThinker.next;
  end;
  SetLength(LPlaninput.ObjectSprites, LNextra);
  LNextra := 0;
  LThinker := TTickState.ThinkerCap.next;
  while LThinker <> @TTickState.ThinkerCap do
  begin
    if @LThinker._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LPlaninput.ObjectSprites[LNextra] := Pmobj_t(LThinker).sprite;
      inc(LNextra);
    end;
    LThinker := LThinker.next;
  end;

  LPlan := TRendererDataState.precache_planner.Plan(LPlaninput);

  // Precache flats.
  LFlatmemory := 0;
  LAllocmemory := TDelphiRoutines.GetAllocMemSize;

  TConsolePrinter.Printf(' Precaching flats'#13#10);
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
      TZoneRoutines.Z_ChangeTag(LFlat, PU_CACHE);
{$ENDIF}
      LFlatmemory := LFlatmemory + TWadRoutines.W_LumpLength(LLump);
    end;
  end;

  LAllocmemory := TDelphiRoutines.GetAllocMemSize - LAllocmemory;
  TConsolePrinter.Printf('%6d KB memory usage for flats'#13#10, [(LFlatmemory + LAllocmemory) div 1024]);

  // Precache textures.
  LTexturememory := 0;
  LAllocmemory := TDelphiRoutines.GetAllocMemSize;

  TConsolePrinter.Printf(' Precaching textures'#13#10);
{$IFNDEF OPENGL}
  TRendererColumnDrawers.dc_mod := 0;
  TRendererColumnDrawers.dc_texturemod := 0;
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
  LAllocmemory := TDelphiRoutines.GetAllocMemSize - LAllocmemory;
  TConsolePrinter.Printf('%6d KB memory usage for textures'#13#10, [(LTexturememory + LAllocmemory) div 1024]);

  // Precache sprites.
  LSpritememory := 0;
  LAllocmemory := TDelphiRoutines.GetAllocMemSize;

  TConsolePrinter.Printf(' Precaching sprites'#13#10);
  for LIndex := 0 to TRendererThings.numspritespresent - 1 do
  begin
    if LPlan.SpritePresent[LIndex] then
    begin
      for LSecond := 0 to TRendererThings.sprites[LIndex].numframes - 1 do
      begin
        LFrame := @TRendererThings.sprites[LIndex].spriteframes[LSecond];
        for LThird := 0 to 7 do
        begin
          LLump := firstspritelump + LFrame.lump[LThird];
          LSpritememory := LSpritememory + TWadRoutines.W_LumpLength(LLump);
          TWadRoutines.W_CacheLumpNum(LLump, PU_CACHE);
        end;
      end;
    end;
  end;
  LAllocmemory := TDelphiRoutines.GetAllocMemSize - LAllocmemory;
  TConsolePrinter.Printf('%6d KB memory usage for sprites'#13#10, [(LSpritememory + LAllocmemory) div 1024]);
end;

//==============================================================================
//
// R_SetupLevel
//
//==============================================================================
class procedure TRendererData.R_SetupLevel;
begin
  maxvisplane := -1;
{$IFNDEF OPENGL}
  TRendererFixedColumns.R_InitFixedColumn;
  TRenderer3dFloors.maxvisplane3d := -1;  // JVAL: 3d Floors
  TRendererSlopes.maxvisslope := -1;  // JVAL: Slopes
{$ENDIF}
  TRendererBsp.max_ds_p := -1;
  TRendererThings.maxvissprite := -1;
end;

end.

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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit gl_tex;

{$I Doom32.inc}

interface

uses
  d_delphi,
  dglOpenGL,
  r_defs,
  DelphiDoom.Engine.Texture.Item,
  DelphiDoom.Engine.Texture.Intf,
  DelphiDoom.GlTexture.Types,
  gl_defs,
  w_wad,
  z_zone;

//==============================================================================
//
// gld_ConfigureTextureFiles
// The external textures, given by the composition root
//
//==============================================================================
procedure gld_ConfigureTextureFiles(const AFiles: IEngineTextureFiles);

//==============================================================================
//
// gld_LoadExternalTextureAlpha
//
//==============================================================================

//==============================================================================
//
// gld_LoadExternalTextureAlpha
//
//==============================================================================

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TGlTextureRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const

      last_cm: integer = -1;
      last_ripple: integer = -1;
    class var
      // TEXTURES
      gld_GLTextures: PGLTexturePArray;
      // PATCHES FLATS SPRITES
      gld_GLPatchTextures: PGLTexturePArray;
      use_mipmapping: boolean;
      gld_max_texturesize: integer;
      gld_max_texturesize3d: integer;
      last_gltexture: PGLTexture;
      transparent_pal_index: integer;
      gld_palmap: array[0..255] of byte;
  strict private
    class function gld_MakeTextureTarget(const AGltexture: PGLTexture; const ABuffer: PByteArray): TGlTextureTarget; static;
    class procedure gld_RippleTransform(const ABuffer: pointer; const AW, AH: integer; const ABytepp: integer; const ARipple: integer); static;
    class function gld_CheckTextureTransparency(AGltexture: PGLTexture): boolean; static;
    class function gld_LoadHiresTexture(AGltexture: PGLTexture; const ATexname: string; const ARipple: integer): boolean; static;
  public
    /// <summary>Builds the colour map of the paletted textures</summary>
    class procedure gld_InitPalettedTextures; static;
    /// <summary>Size of the texture that holds a picture of the given size</summary>
    class function gld_GetTexDimension(AValue: integer): integer; static;
    /// <summary>Gets the record of a wall texture, creating it the first time</summary>
    class function gld_AddNewGLTexture(ATexture_num: integer): PGLTexture; static;
    /// <summary>Gets the record of a patch or flat texture, creating it the first time</summary>
    class function gld_AddNewGLPatchTexture(ALump: integer): PGLTexture; static;
    /// <summary>Loads the palette of a paletted texture</summary>
    class procedure gld_SetTexturePalette(ATarget: TGLenum); static;
    /// <summary>Paints a patch into the buffer of a texture without colour translation</summary>
    class procedure gld_AddPatchToTexture_UnTranslated(AGltexture: PGLTexture; ABuffer: PByteArray;
      const APatch: Ppatch_t; AOriginx, AOriginy: integer; APaletted: boolean); static;
    /// <summary>Paints a patch into the buffer of a texture with a colour translation</summary>
    class procedure gld_AddPatchToTexture(AGltexture: PGLTexture; ABuffer: PByteArray;
      const APatch: Ppatch_t; AOriginx, AOriginy: integer; ACm: integer; APaletted: boolean); static;
    /// <summary>Paints a flat into the buffer of a texture</summary>
    class procedure gld_AddFlatToTexture(AGltexture: PGLTexture; ABuffer: PByteArray; const AFlat: PByteArray;
      APaletted: boolean; const ARipple: integer); static;
    /// <summary>Gets the OpenGL record of a wall texture</summary>
    class function gld_RegisterTexture(ATexture_num: integer; AMipmap: boolean): PGLTexture; static;
    /// <summary>Binds a wall texture, building it the first time</summary>
    class procedure gld_BindTexture(AGltexture: PGLTexture); static;
    /// <summary>Gets the OpenGL record of a patch</summary>
    class function gld_RegisterPatch(ALump: integer; ACm: integer; const AUnload: boolean = true): PGLTexture; static;
    /// <summary>Binds a patch texture, building it the first time</summary>
    class procedure gld_BindPatch(AGltexture: PGLTexture; ACm: integer); static;
    /// <summary>Gets the OpenGL record of a flat</summary>
    class function gld_RegisterFlat(ALump: integer; AMipmap: boolean; AFlat: integer): PGLTexture; static;
    /// <summary>Binds a flat texture, building it the first time</summary>
    class procedure gld_BindFlat(AGltexture: PGLTexture; const ARipple: integer); static;
    /// <summary>Deletes the wall textures from the driver</summary>
    class procedure gld_CleanTextures; static;
    /// <summary>Deletes the patch and flat textures from the driver</summary>
    class procedure gld_CleanPatchTextures; static;
    /// <summary>Releases every texture and the arrays that hold them</summary>
    class procedure gld_ShutDownTextures; static;
    /// <summary>Loads the textures of the level before it starts</summary>
    class procedure gld_Precache; static;
    /// <summary>Forgets the last bound texture</summary>
    class procedure gld_ResetLastTexture; static;
    /// <summary>Creates the OpenGL texture of an external image file</summary>
    class function gld_LoadExternalTexture(const ATexname: string; const ATransparent: boolean; const ATexmode: GLUint): GLUint; overload; static;
    /// <summary>Creates the OpenGL texture of an external image file</summary>
    class function gld_LoadExternalTexture(const ATexture: PTexture; const ATransparent: boolean; const ATexmode: GLUint): GLUint; overload; static;
    /// <summary>Releases all the textures, so that they are built again</summary>
    class procedure gld_ClearTextureMemory; static;
    /// <summary>Texture filtering in use</summary>
    class function gld_GetCurrTexFiltering: gl_filter_t; static;
    /// <summary>Sets the texture filtering</summary>
    class procedure gld_SetCurrTexFiltering(const AFlt: gl_filter_t); static;
  end;


implementation

uses
{$IFDEF HEXEN}
  g_demo,
{$ENDIF}
  doomdef,
  d_think,
  g_game,
  gl_misc,
  mt_utils,
  info,
  p_mobj,
  p_mobj_h,
  p_setup,
  p_tick,
  r_data,
  r_draw,
  r_flatinfo,
  r_ripple,
  r_sky,
  r_things,
  r_hires,
  v_data,
  DelphiDoom.GlTexture.Palette,
  DelphiDoom.GlTexture.PatchPainter,
  DelphiDoom.GlTexture.FlatPainter,
  DelphiDoom.GlTexture.Ripple,
  DelphiDoom.GlTexture.Transparency,
  w_sprite;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TGlTextureData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // the external textures, given by the composition root (gld_ConfigureTextureFiles)
      gld_texturefiles: IEngineTextureFiles = nil;
  end;

//==============================================================================
//
// gld_ConfigureTextureFiles
//
//==============================================================================
procedure gld_ConfigureTextureFiles(const AFiles: IEngineTextureFiles);
begin
  TGlTextureData.gld_texturefiles := AFiles;
end;

//==============================================================================
//
// gld_InitPalettedTextures
//
//==============================================================================
class procedure TGlTextureRoutines.gld_InitPalettedTextures;
var
  LPlaypal: PByteArray;
begin
  LPlaypal := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
  TGlTextureRoutines.transparent_pal_index := TGlTexturePalette.BuildColorMap(System.PByte(LPlaypal), TGlTextureRoutines.gld_palmap);
//  Z_ChangeTag(playpal, PU_CACHE);
end;

//==============================================================================
//
// gld_GetTexDimension
//
//==============================================================================
class function TGlTextureRoutines.gld_GetTexDimension(AValue: integer): integer;
begin
  result := 1;
  while result < AValue do
    result := result * 2;
  if result > TGlTextureRoutines.gld_max_texturesize then
    result := TGlTextureRoutines.gld_max_texturesize;
end;

//==============================================================================
//
// gld_AddNewGLTexture
//
//==============================================================================
class function TGlTextureRoutines.gld_AddNewGLTexture(ATexture_num: integer): PGLTexture;
begin
  if (ATexture_num < 0) or (ATexture_num >= TRendererData.numtextures) then
  begin
    result := nil;
    exit;
  end;
  if not Assigned(TGlTextureRoutines.gld_GLTextures) then
    TGlTextureRoutines.gld_GLTextures := TDelphiRoutines.mallocz(TRendererData.numtextures * SizeOf(PGLTexture));
  if not Assigned(TGlTextureRoutines.gld_GLTextures[ATexture_num]) then
  begin
    TGlTextureRoutines.gld_GLTextures[ATexture_num] := TDelphiRoutines.mallocz(SizeOf(GLTexture));
    TGlTextureRoutines.gld_GLTextures[ATexture_num].textype := GLDT_UNREGISTERED;
    TGlTextureRoutines.gld_GLTextures[ATexture_num].texturescale := 1.0;
  end;
  result := TGlTextureRoutines.gld_GLTextures[ATexture_num];
end;

//==============================================================================
//
// gld_AddNewGLPatchTexture
//
//==============================================================================
class function TGlTextureRoutines.gld_AddNewGLPatchTexture(ALump: integer): PGLTexture;
var
  LNumlumps: integer;
begin
  LNumlumps := TWadRoutines.W_NumLumps;
  if (ALump < 0) or (ALump >= LNumlumps) then
  begin
    result := nil;
    exit;
  end;
  if not Assigned(TGlTextureRoutines.gld_GLPatchTextures) then
    TGlTextureRoutines.gld_GLPatchTextures := TDelphiRoutines.mallocz(LNumlumps * SizeOf(PGLTexture));
  if not Assigned(TGlTextureRoutines.gld_GLPatchTextures[ALump]) then
  begin
    TGlTextureRoutines.gld_GLPatchTextures[ALump] := TDelphiRoutines.mallocz(SizeOf(GLTexture));
    TGlTextureRoutines.gld_GLPatchTextures[ALump].textype := GLDT_UNREGISTERED;
    TGlTextureRoutines.gld_GLPatchTextures[ALump].texturescale := 1.0;
  end;
  result := TGlTextureRoutines.gld_GLPatchTextures[ALump];
end;

//==============================================================================
//
// gld_SetTexturePalette
//
//==============================================================================
class procedure TGlTextureRoutines.gld_SetTexturePalette(ATarget: TGLenum);
var
  LPlaypal: PByteArray;
  LPal: TGlTextureRgbaPalette;
begin
  // JVAL: 28/9/2009 - General routine optimization
  LPlaypal := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
  TGlTexturePalette.BuildRgba(System.PByte(LPlaypal), TGlTextureRoutines.transparent_pal_index, LPal);
  TZoneRoutines.Z_ChangeTag(LPlaypal, PU_CACHE);
  TGlDefsState.gld_ColorTableEXT(ATarget, GL_RGBA, 256, GL_RGBA, GL_UNSIGNED_BYTE, @LPal);
end;

//==============================================================================
//
// gld_MakeTextureTarget
//
// The buffer of a texture as the classes of IdTech1\GlTexture see it (issue #177)
//
//==============================================================================
class function TGlTextureRoutines.gld_MakeTextureTarget(const AGltexture: PGLTexture; const ABuffer: PByteArray): TGlTextureTarget;
begin
  result.Pixels := System.PByte(ABuffer);
  result.BufferWidth := AGltexture.buffer_width;
  result.RealWidth := AGltexture.realtexwidth;
  result.RealHeight := AGltexture.realtexheight;
end;

//==============================================================================
//
// gld_AddPatchToTexture_UnTranslated
//
//==============================================================================
class procedure TGlTextureRoutines.gld_AddPatchToTexture_UnTranslated(AGltexture: PGLTexture; ABuffer: PByteArray;
  const APatch: Ppatch_t; AOriginx, AOriginy: integer; APaletted: boolean);
var
  LPlaypal: PByteArray;
  LPalette: TGlTexturePaletteData;
begin
  if (not Assigned(AGltexture)) or (not Assigned(APatch)) then
    exit;

  LPlaypal := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
  LPalette.Colors := System.PByte(LPlaypal);
  LPalette.ColorMap := @TGlTextureRoutines.gld_palmap[0];
  TGlTexturePatchPainter.Paint(TGlTextureRoutines.gld_MakeTextureTarget(AGltexture, ABuffer), System.PByte(APatch),
    AOriginx, AOriginy, LPalette, nil, APaletted);
  TZoneRoutines.Z_ChangeTag(LPlaypal, PU_CACHE);
end;

//==============================================================================
//
// gld_AddPatchToTexture
//
//==============================================================================
class procedure TGlTextureRoutines.gld_AddPatchToTexture(AGltexture: PGLTexture; ABuffer: PByteArray;
  const APatch: Ppatch_t; AOriginx, AOriginy: integer; ACm: integer; APaletted: boolean);
var
  LPlaypal: PByteArray;
  LTrans: PByteArray;
  LPalette: TGlTexturePaletteData;
begin
  if ACm = Ord(CR_LIMIT) then
  begin
    gld_AddPatchToTexture_Untranslated(AGltexture, ABuffer, APatch, AOriginx, AOriginy, APaletted);
    exit;
  end;

  if (not Assigned(AGltexture)) or (not Assigned(APatch)) then
    exit;

  LPlaypal := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
  if ACm < Ord(CR_LIMIT) then
    LTrans := TRendererDraw.colorregions[ACm]
  else
    LTrans := @TRendererDraw.translationtables[256 * (ACm - Ord(CR_LIMIT) - 1)];
  LPalette.Colors := System.PByte(LPlaypal);
  LPalette.ColorMap := @TGlTextureRoutines.gld_palmap[0];
  TGlTexturePatchPainter.Paint(TGlTextureRoutines.gld_MakeTextureTarget(AGltexture, ABuffer), System.PByte(APatch),
    AOriginx, AOriginy, LPalette, System.PByte(LTrans), APaletted);
  TZoneRoutines.Z_ChangeTag(LPlaypal, PU_CACHE);
end;

//==============================================================================
//
// gld_RippleTransform
//
//==============================================================================
class procedure TGlTextureRoutines.gld_RippleTransform(const ABuffer: pointer; const AW, AH: integer; const ABytepp: integer; const ARipple: integer);
begin
  if ARipple < 0 then
    exit;
  TGlTextureRipple.Transform(ABuffer, AW, AH, ABytepp, PGlRippleRow(@TRendererRipple.r_defripple[ARipple]));
end;

//==============================================================================
//
// gld_AddFlatToTexture
//
//==============================================================================
class procedure TGlTextureRoutines.gld_AddFlatToTexture(AGltexture: PGLTexture; ABuffer: PByteArray; const AFlat: PByteArray;
  APaletted: boolean; const ARipple: integer);
var
  LPlaypal: PByteArray;
  LPalette: TGlTexturePaletteData;
begin
  if (not Assigned(AGltexture)) or (not Assigned(AFlat)) then
    exit;

  LPalette.ColorMap := @TGlTextureRoutines.gld_palmap[0];
  if APaletted then
  begin
    LPalette.Colors := nil;
    TGlTextureFlatPainter.Paint(TGlTextureRoutines.gld_MakeTextureTarget(AGltexture, ABuffer), System.PByte(AFlat), LPalette, true);
    if ARipple >= 0 then
      TGlTextureRoutines.gld_RippleTransform(ABuffer, AGltexture.buffer_width, AGltexture.buffer_height, 1, ARipple);
  end
  else
  begin
    LPlaypal := TVideoDataRoutines.V_ReadPalette(PU_STATIC);
    LPalette.Colors := System.PByte(LPlaypal);
    TGlTextureFlatPainter.Paint(TGlTextureRoutines.gld_MakeTextureTarget(AGltexture, ABuffer), System.PByte(AFlat), LPalette, false);
    TZoneRoutines.Z_ChangeTag(LPlaypal, PU_CACHE);
    if ARipple >= 0 then
      TGlTextureRoutines.gld_RippleTransform(ABuffer, AGltexture.buffer_width, AGltexture.buffer_height, 4, ARipple);
  end;
end;

//==============================================================================
//
// gld_CheckTextureTransparency
//
//==============================================================================
class function TGlTextureRoutines.gld_CheckTextureTransparency(AGltexture: PGLTexture): boolean;
var
  LBuffer: PByteArray;
  LBufsize: integer;
  LI: integer;
  LPatch: Ppatch_t;
  LTexpatch: Ptexpatch_t;
begin
  // JVAL: GLDT_LIGHT unused, light texture has default handling
  // Patches are always transparent
  if AGltexture.textype in [GLDT_LIGHT, GLDT_PATCH] then
  begin
    result := true;
    exit;
  end;

  // JVAL: Flats are never transparent
  if AGltexture.textype in [GLDT_FLAT, GLDT_SKY] then
  begin
    result := false;
    exit;
  end;

  // JVAL SKY is never transparent
  if AGltexture.index = TRendererSky.skytexture then
  begin
    result := false;
    exit;
  end;

  LBufsize := AGltexture.realtexwidth * AGltexture.realtexheight;
  LBuffer := TDelphiRoutines.mallocz(LBufsize);

  for LI := 0 to TRendererData.textures[AGltexture.index].patchcount - 1 do
  begin
    LTexpatch := @TRendererData.textures[AGltexture.index].patches[LI];
    LPatch := TWadRoutines.W_CacheLumpNum(LTexpatch.patch, PU_STATIC);
    TGlTextureTransparency.MarkPatch(System.PByte(LBuffer), AGltexture.realtexwidth, AGltexture.realtexheight,
      System.PByte(LPatch), LTexpatch.originx, LTexpatch.originy);
    TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);
  end;

  result := TGlTextureTransparency.HasHoles(System.PByte(LBuffer), LBufsize);

  TDelphiRoutines.memfree(pointer(LBuffer), LBufsize);
end;

//==============================================================================
//
// gld_LoadExternalTexture
//
//==============================================================================
class function TGlTextureRoutines.gld_LoadExternalTexture(const ATexname: string; const ATransparent: boolean; const ATexmode: GLUint): GLUint;
var
  LT: PTexture;
  LTwidth: integer;
  LTheight: integer;
begin
  LT := TGlTextureData.gld_texturefiles.LoadTexture(ATexname);
  if not Assigned(LT) then
  begin
    result := 0;
    exit;
  end;

  LT.ConvertTo32bit;
  LT.SwapRGB;
  if not LT.ExternalAlphaPresent then
  begin
    if ATransparent then
      LT.SetDefaultAlphaChannel
    else
    begin
      LT.Adjust32bitTransparency;
      LT.SetAlphaChannel($FF);
    end;
  end;

  LTwidth := gld_GetTexDimension(LT.GetWidth);
  LTheight := gld_GetTexDimension(LT.GetHeight);
  LT.ScaleTo(LTwidth, LTheight);

  glGenTextures(1, @result);
  glBindTexture(GL_TEXTURE_2D, result);

  if TGlTextureRoutines.use_mipmapping then
  begin
    gluBuild2DMipmaps(GL_TEXTURE_2D, TGlDefsState.gl_tex_format,
                      LTwidth, LTheight,
                      GL_RGBA, GL_UNSIGNED_BYTE, LT.GetImage);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, ATexmode);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, ATexmode);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_mipmap_filter);
    if TGlDefsState.gl_texture_filter_anisotropic then
      glTexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MAX_ANISOTROPY_EXT, 2.0);
  end
  else
  begin
    glTexImage2D(GL_TEXTURE_2D, 0, TGlDefsState.gl_tex_format,
                 LTwidth, LTheight,
                 0, GL_RGBA, GL_UNSIGNED_BYTE, LT.GetImage);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, ATexmode);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, ATexmode);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_tex_filter);
  end;
  dispose(LT, destroy);
end;

//==============================================================================
//
// gld_LoadExternalTexture
//
//==============================================================================
class function TGlTextureRoutines.gld_LoadExternalTexture(const ATexture: PTexture; const ATransparent: boolean; const ATexmode: GLUint): GLUint;
var
  LTwidth: integer;
  LTheight: integer;
begin
  if not Assigned(ATexture) then
  begin
    result := 0;
    exit;
  end;

  ATexture.ConvertTo32bit;
  ATexture.SwapRGB;
  if not ATexture.ExternalAlphaPresent then
  begin
    if ATransparent then
      ATexture.SetDefaultAlphaChannel
    else
    begin
      ATexture.Adjust32bitTransparency;
      ATexture.SetAlphaChannel($FF);
    end;
  end;
  LTwidth := gld_GetTexDimension(ATexture.GetWidth);
  LTheight := gld_GetTexDimension(ATexture.GetHeight);
  ATexture.ScaleTo(LTwidth, LTheight);

  glGenTextures(1, @result);
  glBindTexture(GL_TEXTURE_2D, result);

  if TGlTextureRoutines.use_mipmapping then
  begin
    gluBuild2DMipmaps(GL_TEXTURE_2D, TGlDefsState.gl_tex_format,
                      LTwidth, LTheight,
                      GL_RGBA, GL_UNSIGNED_BYTE, ATexture.GetImage);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, ATexmode);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, ATexmode);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_mipmap_filter);
    if TGlDefsState.gl_texture_filter_anisotropic then
      glTexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MAX_ANISOTROPY_EXT, 2.0);
  end
  else
  begin
    glTexImage2D(GL_TEXTURE_2D, 0, TGlDefsState.gl_tex_format,
                 LTwidth, LTheight,
                 0, GL_RGBA, GL_UNSIGNED_BYTE, ATexture.GetImage);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, ATexmode);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, ATexmode);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_tex_filter);
  end;
end;

//==============================================================================
//
// gld_LoadHiresTexture
//
//==============================================================================
class function TGlTextureRoutines.gld_LoadHiresTexture(AGltexture: PGLTexture; const ATexname: string; const ARipple: integer): boolean;
var
  LT: PTexture;
  LBuffer: PByteArray;
  LTwidth: integer;
  LTheight: integer;
  LTfactor: integer;
  LI: integer;
  LGltexture_width: integer;
  LGltexture_height: integer;
  LGltexture_realtexwidth: integer;
  LGltexture_realtexheight: integer;
  LGltexture_tex_width: integer;
  LGltexture_tex_height: integer;
  LGltexture_buffer_width: integer;
  LGltexture_buffer_height: integer;
  LGltexture_buffer_size: integer;
begin
  if not TRendererHires.useexternaltextures then
  begin
    result := false;
    exit;
  end;

  LT := TGlTextureData.gld_texturefiles.LoadTexture(ATexname);
  if not Assigned(LT) then
  begin
    result := false;
    exit;
  end;

  LT.ConvertTo32bit;
  LT.SwapRGB;
  if AGltexture.textype in [GLDT_FLAT, GLDT_SKY] then
  begin
    LT.RemoveTransparency;
  end
  else if not LT.ExternalAlphaPresent then
  begin
    if gld_CheckTextureTransparency(AGltexture) then
      LT.SetDefaultAlphaChannel
    else
    begin
      LT.Adjust32bitTransparency;
      // JVAL:
      //  Set non transparent texture, setting Alpha Value to a lower value
      //  makes the texture transparent
      LT.SetAlphaChannel($FF);
    end;
  end;

  if ARipple >= 0 then
    gld_RippleTransform(LT.GetImage, LT.GetWidth, LT.GetHeight, 4, ARipple);

  LTheight := LT.GetHeight;
  LTfactor := LTheight div AGltexture.height; // Scaling
  LI := 0;
  while 1 shl LI < TGlTextureRoutines.gld_max_texturesize do
  begin
    if LTfactor <= 1 shl LI then
      break;
    inc(LI);
  end;
  // JVAL Final adjustment of hi resolution textures
  LTwidth := (1 shl LI) * AGltexture.width;
  LTheight := (1 shl LI) * AGltexture.height;
  while (LTwidth > TGlTextureRoutines.gld_max_texturesize) or (LTheight > TGlTextureRoutines.gld_max_texturesize) do
  begin
    dec(LI);
    LTwidth := (1 shl LI) * AGltexture.width;
    LTheight := (1 shl LI) * AGltexture.height;
  end;
  LT.ScaleTo(LTwidth, LTheight); // JVAL Scale the texture if needed

  LGltexture_width := LT.GetWidth;
  LGltexture_height := LT.GetHeight;
  LGltexture_realtexwidth := LGltexture_width;
  LGltexture_realtexheight := LGltexture_height;
  LGltexture_tex_width := TGlTextureRoutines.gld_GetTexDimension(LGltexture_realtexwidth);
  LGltexture_tex_height := TGlTextureRoutines.gld_GetTexDimension(LGltexture_realtexheight);
  if AGltexture.mipmap and TGlTextureRoutines.use_mipmapping then
  begin
    LGltexture_width := LGltexture_tex_width;
    LGltexture_height := LGltexture_tex_height;
    LGltexture_buffer_width := LGltexture_realtexwidth;
    LGltexture_buffer_height := LGltexture_realtexheight;
  end
  else
  begin
    LGltexture_width := TGlMathRoutines.gl_i_min(LGltexture_realtexwidth, LGltexture_tex_width);
    LGltexture_height := TGlMathRoutines.gl_i_min(LGltexture_realtexheight, LGltexture_tex_height);
    LGltexture_buffer_width := LGltexture_tex_width;
    LGltexture_buffer_height := LGltexture_tex_height;
  end;
  LGltexture_buffer_size := LGltexture_buffer_width * LGltexture_buffer_height * 4;

  if ARipple < 0 then
  begin
    if AGltexture.glTexID[Ord(CR_DEFAULT)] = 0 then
      glGenTextures(1, @AGltexture.glTexID[Ord(CR_DEFAULT)]);
    glBindTexture(GL_TEXTURE_2D, AGltexture.glTexID[Ord(CR_DEFAULT)]);
  end
  else
  begin
    if AGltexture.glRippleTexID[ARipple] = 0 then
      glGenTextures(1, @AGltexture.glRippleTexID[ARipple]);
    glBindTexture(GL_TEXTURE_2D, AGltexture.glRippleTexID[ARipple]);
  end;

  if (LGltexture_tex_width = LGltexture_width) and (LGltexture_tex_height = LGltexture_height) then
  begin
    if AGltexture.mipmap and TGlTextureRoutines.use_mipmapping then
    begin
      gluBuild2DMipmaps(GL_TEXTURE_2D, TGlDefsState.gl_tex_format,
                        LGltexture_buffer_width, LGltexture_buffer_height,
                        GL_RGBA, GL_UNSIGNED_BYTE, LT.GetImage);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_mipmap_filter);
      if TGlDefsState.gl_texture_filter_anisotropic then
        glTexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MAX_ANISOTROPY_EXT, 2.0);
    end
    else
    begin
      glTexImage2D(GL_TEXTURE_2D, 0, TGlDefsState.gl_tex_format,
                   LGltexture_buffer_width, LGltexture_buffer_height,
                   0, GL_RGBA, GL_UNSIGNED_BYTE, LT.GetImage);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_tex_filter);
    end;
  end
  else
  begin
    if LGltexture_buffer_width = LGltexture_width then
    begin
      LBuffer := TDelphiRoutines.malloc(LGltexture_buffer_size);
      TDelphiRoutines.memcpy(LBuffer, LT.GetImage, LGltexture_width * LGltexture_height * 4);
    end
    else
    begin
      LBuffer := TDelphiRoutines.mallocz(LGltexture_buffer_size);
      LTheight := LT.GetHeight;
      LTwidth := LT.GetWidth;
      for LI := 0 to LTheight - 1 do
        LT.GetRow32(LI, LTwidth, @LBuffer[LI * LGltexture_buffer_width * 4]);
    end;

    if AGltexture.mipmap and TGlTextureRoutines.use_mipmapping then
    begin
      gluBuild2DMipmaps(GL_TEXTURE_2D, TGlDefsState.gl_tex_format,
                        LGltexture_buffer_width, LGltexture_buffer_height,
                        GL_RGBA, GL_UNSIGNED_BYTE, LBuffer);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_mipmap_filter);
      if TGlDefsState.gl_texture_filter_anisotropic then
        glTexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MAX_ANISOTROPY_EXT, 2.0);
    end
    else
    begin
      glTexImage2D(GL_TEXTURE_2D, 0, TGlDefsState.gl_tex_format,
                   LGltexture_buffer_width, LGltexture_buffer_height,
                   0, GL_RGBA, GL_UNSIGNED_BYTE, LBuffer);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_tex_filter);
    end;

    TDelphiRoutines.memfree(pointer(LBuffer), LGltexture_buffer_size);
  end;
  dispose(LT, destroy);

  result := true;
end;

//==============================================================================
//
// gld_RegisterTexture
//
//==============================================================================
class function TGlTextureRoutines.gld_RegisterTexture(ATexture_num: integer; AMipmap:  boolean): PGLTexture;
var
  LTexture: Ptexture_t;
begin
  result := gld_AddNewGLTexture(ATexture_num);
  if not Assigned(result) then
    exit;

  if result.textype = GLDT_UNREGISTERED then
  begin
    if (ATexture_num >= 0) or (ATexture_num < TRendererData.numtextures) then
      LTexture := TRendererData.textures[ATexture_num]
    else
      exit;
    result.textype := GLDT_BROKEN;
    result.index := ATexture_num;
    result.mipmap := AMipmap;
    result.realtexwidth := LTexture.width;
    result.realtexheight := LTexture.height;
    result.leftoffset := 0;
    result.topoffset := 0;
    result.tex_width := gld_GetTexDimension(result.realtexwidth);
    result.tex_height := gld_GetTexDimension(result.realtexheight);
    if result.mipmap and TGlTextureRoutines.use_mipmapping then
    begin
      result.width := result.tex_width;
      result.height := result.tex_height;
      result.buffer_width := result.realtexwidth;
      result.buffer_height := result.realtexheight;
    end
    else
    begin
      result.width := TGlMathRoutines.gl_i_min(result.realtexwidth, result.tex_width);
      result.height := TGlMathRoutines.gl_i_min(result.realtexheight, result.tex_height);
      result.buffer_width := result.tex_width;
      result.buffer_height := result.tex_height;
    end;
    if result.buffer_width <> 0 then
      result.inv_buffer_width := 1.0 / result.buffer_width
    else
      result.inv_buffer_width := 0.0;
    if result.buffer_height <> 0 then
      result.inv_buffer_height := 1.0 / result.buffer_height
    else
      result.inv_buffer_height := 0.0;
    result.buffer_size := result.buffer_width * result.buffer_height * 4;
    result.heightscale := result.height / result.tex_height;
    if result.realtexwidth > result.buffer_width then
      exit;
    if result.realtexheight > result.buffer_height then
      exit;
    result.textype := GLDT_TEXTURE;
  end;
end;

//==============================================================================
//
// gld_BindTexture
//
//==============================================================================
class procedure TGlTextureRoutines.gld_BindTexture(AGltexture: PGLTexture);
var
  LPatch: Ppatch_t;
  LTexpatch: Ptexpatch_t;
  LI: integer;
  LBuffer: PByteArray;
  LSkyhack: boolean;
begin
  if (AGltexture = TGlTextureRoutines.last_gltexture) and (last_cm = -1) and (last_ripple = -1)  then
    exit;
  TGlTextureRoutines.last_gltexture := AGltexture;
  last_cm := -1;
  last_ripple := -1;
  if not Assigned(AGltexture) then
  begin
    glBindTexture(GL_TEXTURE_2D, 0);
{$IFDEF DEBUG}
    glColor4f(1.0, 0.0, 0.0, 1.0);
{$ENDIF}
    last_cm := -1;
    exit;
  end;
  if AGltexture.textype <> GLDT_TEXTURE then
    if AGltexture.textype <> GLDT_SKY then
    begin
      glBindTexture(GL_TEXTURE_2D, 0);
      TGlTextureRoutines.last_gltexture := nil;
      last_cm := -1;
      exit;
    end;
  if AGltexture.glTexID[Ord(CR_DEFAULT)] <> 0 then
  begin
    glBindTexture(GL_TEXTURE_2D, AGltexture.glTexID[Ord(CR_DEFAULT)]);
    glGetTexParameteriv(GL_TEXTURE_2D, GL_TEXTURE_RESIDENT, @LI);
{    if i = GL_TRUE then    }
      exit;
  end;

  if TGlTextureRoutines.gld_LoadHiresTexture(AGltexture, string(TRendererData.textures[AGltexture.index].name), -1) then
    exit;

  LBuffer := TDelphiRoutines.malloc(AGltexture.buffer_size);
  if (not (AGltexture.mipmap and TGlTextureRoutines.use_mipmapping)) and TGlDefsState.gl_paletted_texture then
    TDelphiRoutines.memset(LBuffer, TGlTextureRoutines.transparent_pal_index, AGltexture.buffer_size)
  else
    TWorkerRoutines.MT_ZeroMemory(LBuffer, AGltexture.buffer_size);

  // JVAL: This fixes originx <> 0 or originy <> 0 for sky textures.
  LSkyhack := false;
  if (AGltexture.index = TRendererSky.skytexture) and (TRendererData.textures[TRendererSky.skytexture].patchcount = 1) then
    if (TRendererData.textures[TRendererSky.skytexture].patches[0].originx <> 0) or (TRendererData.textures[TRendererSky.skytexture].patches[0].originy <> 0) then
    begin
      LPatch := TWadRoutines.W_CacheLumpNum(TRendererData.textures[TRendererSky.skytexture].patches[0].patch, PU_STATIC);
      gld_AddPatchToTexture_Untranslated(AGltexture, LBuffer, LPatch, 0, 0,
                                         not (AGltexture.mipmap and TGlTextureRoutines.use_mipmapping) and TGlDefsState.gl_paletted_texture);
      TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);
      LSkyhack := true;
    end;

  if not LSkyhack then
    for LI := 0 to TRendererData.textures[AGltexture.index].patchcount - 1 do
    begin
      LTexpatch := @TRendererData.textures[AGltexture.index].patches[LI];
      LPatch := TWadRoutines.W_CacheLumpNum(LTexpatch.patch, PU_STATIC);
      gld_AddPatchToTexture_Untranslated(AGltexture, LBuffer, LPatch, LTexpatch.originx, LTexpatch.originy, {13,}
                                         not (AGltexture.mipmap and TGlTextureRoutines.use_mipmapping) and TGlDefsState.gl_paletted_texture);
      TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);
    end;

  if AGltexture.glTexID[Ord(CR_DEFAULT)] = 0 then
    glGenTextures(1, @AGltexture.glTexID[Ord(CR_DEFAULT)]);
  glBindTexture(GL_TEXTURE_2D, AGltexture.glTexID[Ord(CR_DEFAULT)]);
  if AGltexture.mipmap and TGlTextureRoutines.use_mipmapping then
  begin
    gluBuild2DMipmaps(GL_TEXTURE_2D, TGlDefsState.gl_tex_format,
                      AGltexture.buffer_width, AGltexture.buffer_height,
                      GL_RGBA, GL_UNSIGNED_BYTE, LBuffer);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_mipmap_filter);
    if TGlDefsState.gl_texture_filter_anisotropic then
      glTexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MAX_ANISOTROPY_EXT, 2.0);
  end
  else
  begin
    if TGlDefsState.gl_paletted_texture then
    begin
      gld_SetTexturePalette(GL_TEXTURE_2D);
      glTexImage2D(GL_TEXTURE_2D, 0, GL_COLOR_INDEX8_EXT,
                   AGltexture.buffer_width, AGltexture.buffer_height,
                   0, GL_COLOR_INDEX, GL_UNSIGNED_BYTE, LBuffer);
    end
    else
      glTexImage2D(GL_TEXTURE_2D, 0, TGlDefsState.gl_tex_format,
                   AGltexture.buffer_width, AGltexture.buffer_height,
                   0, GL_RGBA, GL_UNSIGNED_BYTE, LBuffer);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_tex_filter);
  end;
  TDelphiRoutines.memfree(pointer(LBuffer), AGltexture.buffer_size);
end;

//==============================================================================
//
// gld_RegisterPatch
//
//==============================================================================
class function TGlTextureRoutines.gld_RegisterPatch(ALump: integer; ACm: integer; const AUnload: boolean = true): PGLTexture;
var
  LPatch: Ppatch_t;
begin
  result := gld_AddNewGLPatchTexture(ALump);
  if not Assigned(result) then
    exit;
  if result.textype = GLDT_UNREGISTERED then
  begin
    LPatch := TSpriteTextureRoutines.W_CacheSpriteNum(ALump, nil, PU_STATIC);
    if not Assigned(LPatch) then
    begin
      result := nil;
      exit;
    end;
    result.textype := GLDT_BROKEN;
    result.index := ALump;
    result.mipmap := false;
    result.realtexwidth := LPatch.width;
    result.realtexheight := LPatch.height;
    result.leftoffset := LPatch.leftoffset;
    result.topoffset := LPatch.topoffset;
    result.tex_width := gld_GetTexDimension(result.realtexwidth);
    result.tex_height := gld_GetTexDimension(result.realtexheight);
    result.width := TGlMathRoutines.gl_i_min(result.realtexwidth, result.tex_width);
    result.height := TGlMathRoutines.gl_i_min(result.realtexheight, result.tex_height);
    result.buffer_width := result.tex_width;
    result.buffer_height := result.tex_height;
    if result.buffer_width <> 0 then
      result.inv_buffer_width := 1.0 / result.buffer_width
    else
      result.inv_buffer_width := 0.0;
    if result.buffer_height <> 0 then
      result.inv_buffer_height := 1.0 / result.buffer_height
    else
      result.inv_buffer_height := 0.0;
    result.buffer_size := result.buffer_width * result.buffer_height * 4;
    result.heightscale := result.height / result.tex_height;
    if AUnload then
      TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);
    if result.realtexwidth > result.buffer_width then
      exit;
    if result.realtexheight > result.buffer_height then
      exit;
    result.textype := GLDT_PATCH;
  end;
end;

//==============================================================================
//
// gld_BindPatch
//
//==============================================================================
class procedure TGlTextureRoutines.gld_BindPatch(AGltexture: PGLTexture; ACm: integer);
var
  LPatch: Ppatch_t;
  LI: integer;
  LBuffer: PByteArray;
  LTrans: PByteArray;

  function _fix_sprite_name(const ASname: string): string;
  var
    LX: integer;
  begin
    result := ASname;
    for LX := 1 to Length(result) do
      if result[LX] = '\' then
        result[LX] := '^';
  end;

begin
  if (AGltexture = TGlTextureRoutines.last_gltexture) and (ACm = last_cm) and (last_ripple = -1) then
    exit;
  TGlTextureRoutines.last_gltexture := AGltexture;
  last_cm := ACm;
  last_ripple := -1;
  if not Assigned(AGltexture) then
    exit;
  if AGltexture.textype <> GLDT_PATCH then
  begin
    glBindTexture(GL_TEXTURE_2D, 0);
    TGlTextureRoutines.last_gltexture := nil;
    last_cm := -1;
    exit;
  end;
  if AGltexture.glTexID[ACm] <> 0 then
  begin
    glBindTexture(GL_TEXTURE_2D, AGltexture.glTexID[ACm]);
    glGetTexParameteriv(GL_TEXTURE_2D, GL_TEXTURE_RESIDENT, @LI);
{    if i = GL_TRUE then   }
      exit;
  end;

  if ACm = Ord(CR_DEFAULT) then
  begin
    if TGlTextureRoutines.gld_LoadHiresTexture(AGltexture, _fix_sprite_name(string(TWadRoutines.W_GetNameForNum(AGltexture.index))), -1) then
      exit;
    LTrans := nil;
  end
  else
  begin
    if ACm < Ord(CR_LIMIT) then
      LTrans := TRendererDraw.colorregions[ACm]
    else
      LTrans := @TRendererDraw.translationtables[256 * (ACm - Ord(CR_LIMIT) - 1)];
  end;

  LPatch := TSpriteTextureRoutines.W_CacheSpriteNum(AGltexture.index, LTrans, PU_STATIC);
  LBuffer := TDelphiRoutines.malloc(AGltexture.buffer_size);
  if TGlDefsState.gl_paletted_texture then
    TDelphiRoutines.memset(LBuffer, TGlTextureRoutines.transparent_pal_index, AGltexture.buffer_size)
  else
    TWorkerRoutines.MT_ZeroMemory(LBuffer, AGltexture.buffer_size);
  gld_AddPatchToTexture(AGltexture, LBuffer, LPatch, 0, 0, ACm, TGlDefsState.gl_paletted_texture); // JVAL SOS
  if AGltexture.glTexID[ACm] = 0 then
    glGenTextures(1, @AGltexture.glTexID[ACm]);
  glBindTexture(GL_TEXTURE_2D, AGltexture.glTexID[ACm]);

  if TGlDefsState.gl_paletted_texture then
  begin
    gld_SetTexturePalette(GL_TEXTURE_2D);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_COLOR_INDEX8_EXT,
                 AGltexture.buffer_width, AGltexture.buffer_height,
                 0, GL_COLOR_INDEX, GL_UNSIGNED_BYTE, LBuffer);
  end
  else
    glTexImage2D(GL_TEXTURE_2D, 0, TGlDefsState.gl_tex_format,
                 AGltexture.buffer_width, AGltexture.buffer_height,
                 0, GL_RGBA, GL_UNSIGNED_BYTE, LBuffer);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_tex_filter);
  TDelphiRoutines.memfree(pointer(LBuffer), AGltexture.buffer_size);
  TZoneRoutines.Z_ChangeTag(LPatch, PU_CACHE);
end;

//==============================================================================
//
// gld_RegisterFlat
//
//==============================================================================
class function TGlTextureRoutines.gld_RegisterFlat(ALump: integer; AMipmap: boolean; AFlat: integer): PGLTexture;
var
  LLumplen: integer;
begin
  result := gld_AddNewGLPatchTexture(ALump);
  if not Assigned(result) then
    exit;
  if result.textype = GLDT_UNREGISTERED then
  begin
    result.textype := GLDT_BROKEN;
    result.index := ALump;
    result.mipmap := AMipmap;
    LLumplen := TWadRoutines.W_LumpLength(ALump);
    // JVAL
    // Use 8192 to preserve Heretic and Hexen scrolling flats :)
    if LLumplen <= 8192 then
    begin
      result.realtexwidth := 64;
      result.realtexheight := 64;
    end
    else
    begin
      result.realtexwidth := round(sqrt(LLumplen));
      result.realtexheight := result.realtexwidth;
    end;
    result.leftoffset := 0;
    result.topoffset := 0;
    result.tex_width := gld_GetTexDimension(result.realtexwidth);
    result.tex_height := gld_GetTexDimension(result.realtexheight);
    if AFlat < 0 then
      result.texturescale := 1.0
    else
    begin
      if TRendererData.flats[TRendererData.flats[AFlat].translation].size = 0 then
        result.texturescale := 1.0
      else
        result.texturescale := 64 / dsscalesize[TRendererData.flats[TRendererData.flats[AFlat].translation].size].flatsize;
    end;
    if result.mipmap and TGlTextureRoutines.use_mipmapping then
    begin
      result.width := result.tex_width;
      result.height := result.tex_height;
      result.buffer_width := result.realtexwidth;
      result.buffer_height := result.realtexheight;
    end
    else
    begin
      result.width := TGlMathRoutines.gl_i_min(result.realtexwidth, result.tex_width);
      result.height := TGlMathRoutines.gl_i_min(result.realtexheight, result.tex_height);
      result.buffer_width := result.tex_width;
      result.buffer_height := result.tex_height;
    end;
    if result.buffer_width <> 0 then
      result.inv_buffer_width := 1.0 / result.buffer_width
    else
      result.inv_buffer_width := 0.0;
    if result.buffer_height <> 0 then
      result.inv_buffer_height := 1.0 / result.buffer_height
    else
      result.inv_buffer_height := 0.0;
    result.buffer_size := result.buffer_width * result.buffer_height * 4;
    result.heightscale := result.height / result.tex_height;
    if result.realtexwidth > result.buffer_width then
      exit;
    if result.realtexheight > result.buffer_height then
      exit;
    result.textype := GLDT_FLAT;
  end;
end;

//==============================================================================
//
// gld_BindFlat
//
//==============================================================================
class procedure TGlTextureRoutines.gld_BindFlat(AGltexture: PGLTexture; const ARipple: integer);
var
  LFlat: PByteArray;
  LI: integer;
  LBuffer: PByteArray;
begin
  if (AGltexture = TGlTextureRoutines.last_gltexture) and (last_cm = -1) and (last_ripple = ARipple) then
    exit;
  TGlTextureRoutines.last_gltexture := AGltexture;
  last_cm := -1;
  last_ripple := ARipple;
  if not Assigned(AGltexture) then
    exit;
  if AGltexture.textype <> GLDT_FLAT then
  begin
    glBindTexture(GL_TEXTURE_2D, 0);
    TGlTextureRoutines.last_gltexture := nil;
    exit;
  end;
  if ARipple = -1 then
  begin
    if AGltexture.glTexID[Ord(CR_DEFAULT)] <> 0 then
    begin
      glBindTexture(GL_TEXTURE_2D, AGltexture.glTexID[Ord(CR_DEFAULT)]);
      glGetTexParameteriv(GL_TEXTURE_2D, GL_TEXTURE_RESIDENT, @LI);
      exit;
    end;
  end
  else
  begin
    if AGltexture.glRippleTexID[ARipple] <> 0 then
    begin
      glBindTexture(GL_TEXTURE_2D, AGltexture.glRippleTexID[ARipple]);
      glGetTexParameteriv(GL_TEXTURE_2D, GL_TEXTURE_RESIDENT, @LI);
      exit;
    end;
  end;

  if TGlTextureRoutines.gld_LoadHiresTexture(AGltexture, string(TWadRoutines.W_GetNameForNum(AGltexture.index)), ARipple) then
    exit;

  LFlat := TWadRoutines.W_CacheLumpNum(AGltexture.index, PU_STATIC);
  LBuffer := TDelphiRoutines.malloc(AGltexture.buffer_size);
  if (not (AGltexture.mipmap and TGlTextureRoutines.use_mipmapping)) and TGlDefsState.gl_paletted_texture then
    TDelphiRoutines.memset(LBuffer, TGlTextureRoutines.transparent_pal_index, AGltexture.buffer_size)
  else
    TWorkerRoutines.MT_ZeroMemory(LBuffer, AGltexture.buffer_size);
  gld_AddFlatToTexture(AGltexture, LBuffer, LFlat, not (AGltexture.mipmap and TGlTextureRoutines.use_mipmapping) and TGlDefsState.gl_paletted_texture, ARipple);

  if ARipple = -1 then
  begin
    if AGltexture.glTexID[Ord(CR_DEFAULT)] = 0 then
      glGenTextures(1, @AGltexture.glTexID[Ord(CR_DEFAULT)]);
    glBindTexture(GL_TEXTURE_2D, AGltexture.glTexID[Ord(CR_DEFAULT)]);
  end
  else
  begin
    if AGltexture.glRippleTexID[ARipple] = 0 then
      glGenTextures(1, @AGltexture.glRippleTexID[ARipple]);
    glBindTexture(GL_TEXTURE_2D, AGltexture.glRippleTexID[ARipple]);
  end;

  if AGltexture.mipmap and TGlTextureRoutines.use_mipmapping then
  begin
    gluBuild2DMipmaps(GL_TEXTURE_2D, TGlDefsState.gl_tex_format,
                      AGltexture.buffer_width, AGltexture.buffer_height,
                      GL_RGBA, GL_UNSIGNED_BYTE, LBuffer);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_mipmap_filter);
    if TGlDefsState.gl_texture_filter_anisotropic then
      glTexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MAX_ANISOTROPY_EXT, 2.0);
  end
  else
  begin
    if TGlDefsState.gl_paletted_texture then
    begin
      gld_SetTexturePalette(GL_TEXTURE_2D);
      glTexImage2D(GL_TEXTURE_2D, 0, GL_COLOR_INDEX8_EXT,
                   AGltexture.buffer_width, AGltexture.buffer_height,
                   0, GL_COLOR_INDEX, GL_UNSIGNED_BYTE, LBuffer);
    end
    else
      glTexImage2D(GL_TEXTURE_2D, 0, TGlDefsState.gl_tex_format,
                   AGltexture.buffer_width, AGltexture.buffer_height,
                   0, GL_RGBA, GL_UNSIGNED_BYTE, LBuffer);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, TGlDefsState.gl_tex_filter);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, TGlDefsState.gl_tex_filter);
  end;
  TDelphiRoutines.memfree(pointer(LBuffer), AGltexture.buffer_size);
  TZoneRoutines.Z_ChangeTag(LFlat, PU_CACHE);
end;

//==============================================================================
//
// gld_CleanTextures
//
//==============================================================================
class procedure TGlTextureRoutines.gld_CleanTextures;
var
  LI, LJ: integer;
begin
  if not Assigned(TGlTextureRoutines.gld_GLTextures) then
    exit;
  for LI := 0 to TRendererData.numtextures - 1 do
  begin
    if Assigned(TGlTextureRoutines.gld_GLTextures[LI]) then
    begin
      for LJ := 0 to Ord(CR_LIMIT) + MAXPLAYERS - 1 do
        glDeleteTextures(1, @TGlTextureRoutines.gld_GLTextures[LI].glTexID[LJ]);
      TDelphiRoutines.memfree(pointer(TGlTextureRoutines.gld_GLTextures[LI]), SizeOf(GLTexture));
    end;
  end;
  ZeroMemory(TGlTextureRoutines.gld_GLTextures, TRendererData.numtextures * SizeOf(PGLTexture));
end;

//==============================================================================
//
// gld_CleanPatchTextures
//
//==============================================================================
class procedure TGlTextureRoutines.gld_CleanPatchTextures;
var
  LI, LJ: integer;
  LNumlumps: integer;
begin
  if not Assigned(TGlTextureRoutines.gld_GLPatchTextures) then
    exit;
  LNumlumps := TWadRoutines.W_NumLumps;
  for LI := 0 to LNumlumps - 1 do
  begin
    if Assigned(TGlTextureRoutines.gld_GLPatchTextures[LI]) then
    begin
      for LJ := 0 to Ord(CR_LIMIT) + MAXPLAYERS - 1 do
        glDeleteTextures(1, @TGlTextureRoutines.gld_GLPatchTextures[LI].glTexID[LJ]);
      TDelphiRoutines.memfree(pointer(TGlTextureRoutines.gld_GLPatchTextures[LI]), SizeOf(GLTexture));
    end;
  end;
  ZeroMemory(TGlTextureRoutines.gld_GLPatchTextures, LNumlumps * SizeOf(PGLTexture));
end;

//==============================================================================
//
// gld_ShutDownTextures
//
//==============================================================================
class procedure TGlTextureRoutines.gld_ShutDownTextures;
var
  LI, LJ: integer;
  LNumlumps: integer;
begin

  if Assigned(TGlTextureRoutines.gld_GLTextures) then
  begin
    for LI := 0 to TRendererData.numtextures - 1 do
    begin
      if Assigned(TGlTextureRoutines.gld_GLTextures[LI]) then
      begin
        for LJ := 0 to Ord(CR_LIMIT) + MAXPLAYERS - 1 do
          glDeleteTextures(1, @TGlTextureRoutines.gld_GLTextures[LI].glTexID[LJ]);
        TDelphiRoutines.memfree(pointer(TGlTextureRoutines.gld_GLTextures[LI]), SizeOf(GLTexture));
      end;
    end;
    TDelphiRoutines.memfree(pointer(TGlTextureRoutines.gld_GLTextures), TRendererData.numtextures * SizeOf(PGLTexture));
  end;

  if Assigned(TGlTextureRoutines.gld_GLPatchTextures) then
  begin
    LNumlumps := TWadRoutines.W_NumLumps;
    for LI := 0 to LNumlumps - 1 do
    begin
      if Assigned(TGlTextureRoutines.gld_GLPatchTextures[LI]) then
      begin
        for LJ := 0 to Ord(CR_LIMIT) + MAXPLAYERS - 1 do
          glDeleteTextures(1, @TGlTextureRoutines.gld_GLPatchTextures[LI].glTexID[LJ]);
        TDelphiRoutines.memfree(pointer(TGlTextureRoutines.gld_GLPatchTextures[LI]), SizeOf(GLTexture));
      end;
    end;
    TDelphiRoutines.memfree(pointer(TGlTextureRoutines.gld_GLPatchTextures), LNumlumps * SizeOf(PGLTexture));
  end;
end;

//==============================================================================
//
// gld_Precache
//
//==============================================================================
class procedure TGlTextureRoutines.gld_Precache;
var
  LI, LJ, LK: integer;
  LHitlist: PBooleanArray;
  LSize: integer;
  LTh: Pthinker_t;
  LSflump: PIntegerArray;
  LPsd: Pside_t;
  LPsec: Psector_t;
begin
  if TGameSession.DemoPlayback then
    exit;

  if TRendererData.numflats > TInfoRoutines.numsprites then
    LSize := TRendererData.numflats
  else
    LSize := TInfoRoutines.numsprites;
  if TRendererData.numtextures > LSize then
    LSize := TRendererData.numtextures;

  LHitlist := TDelphiRoutines.malloc(LSize);

  // Precache flats.

  ZeroMemory(LHitlist, TRendererData.numflats);

  LPsec := @TSetupBaseRoutines.sectors[TSetupBaseRoutines.numsectors];
  while NativeInt(LPsec) <> NativeInt(TSetupBaseRoutines.sectors) do
  begin
    dec(LPsec);
    LHitlist[LPsec.floorpic] := true;
    LHitlist[LPsec.ceilingpic] := true;
  end;

  for LI := TRendererData.numflats - 1 downto 0 do
    if LHitlist[LI] then
      gld_BindFlat(gld_RegisterFlat(TRendererData.flats[LI].lump, true, LI), -1);

  // Precache textures.

  ZeroMemory(LHitlist, TRendererData.numtextures);

  LPsd := @TSetupBaseRoutines.sides[TSetupBaseRoutines.numsides];
  while NativeInt(LPsd) <> NativeInt(TSetupBaseRoutines.sides) do
  begin
    dec(LPsd);
    LHitlist[LPsd.bottomtexture] := true;
    LHitlist[LPsd.toptexture] := true;
    LHitlist[LPsd.midtexture] := true;
  end;

  // Sky texture is always present.
  // Note that F_SKY1 is the name used to
  //  indicate a sky floor/ceiling as a flat,
  //  while the sky texture is stored like
  //  a wall texture, with an episode dependend
  //  name.

  LHitlist[TRendererSky.skytexture] := true;

  for LI := TRendererData.numtextures - 1 downto 0 do
    if LHitlist[LI] then
      gld_BindTexture(gld_RegisterTexture(LI, true));

  // Precache sprites.
  ZeroMemory(LHitlist, TInfoRoutines.numsprites);

  LTh := TTickState.ThinkerCap.next;
  while LTh <> @TTickState.ThinkerCap do
  begin
    if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
      LHitlist[Ord(Pmobj_t(LTh).sprite)] := true;
    LTh := LTh.next;
  end;

  for LI := TInfoRoutines.numsprites - 1 downto 0 do
    if LHitlist[LI] then
    begin
      for LJ := TRendererThings.sprites[LI].numframes - 1 downto 0 do
      begin
        if TRendererThings.sprites[LI].spriteframes[LJ].rotate >= 0 then
        begin
          LSflump := @TRendererThings.sprites[LI].spriteframes[LJ].lump;
          for LK := 7 downto 0 do
            gld_BindPatch(gld_RegisterPatch(TRendererData.firstspritelump + LSflump[LK], Ord(CR_DEFAULT)), Ord(CR_DEFAULT));
        end;
      end;
    end;

  TDelphiRoutines.memfree(pointer(LHitlist), LSize);
end;

//==============================================================================
//
// gld_ResetLastTexture
//
//==============================================================================
class procedure TGlTextureRoutines.gld_ResetLastTexture;
begin
  TGlTextureRoutines.last_gltexture := nil;
end;

//==============================================================================
//
// gld_ClearTextureMemory
//
//==============================================================================
class procedure TGlTextureRoutines.gld_ClearTextureMemory;
begin
  gld_CleanTextures;
  gld_CleanPatchTextures;
end;

//==============================================================================
//
// gld_GetCurrTexFiltering
//
//==============================================================================
class function TGlTextureRoutines.gld_GetCurrTexFiltering: gl_filter_t;
begin
  TGlDefsState.gl_tex_filter_string := TDelphiRoutines.strupper(TGlDefsState.gl_tex_filter_string);
  if TGlDefsState.gl_tex_filter_string = gl_tex_filters[Ord(FLT_NEAREST_MIPMAP_NEAREST)] then
    result := FLT_NEAREST_MIPMAP_NEAREST
  else if TGlDefsState.gl_tex_filter_string = gl_tex_filters[Ord(FLT_LINEAR_MIPMAP_NEAREST)] then
    result := FLT_LINEAR_MIPMAP_NEAREST
  else if TGlDefsState.gl_tex_filter_string = gl_tex_filters[Ord(FLT_NEAREST_MIPMAP_LINEAR)] then
    result := FLT_NEAREST_MIPMAP_LINEAR
  else if TGlDefsState.gl_tex_filter_string = gl_tex_filters[Ord(FLT_LINEAR_MIPMAP_LINEAR)] then
    result := FLT_LINEAR_MIPMAP_LINEAR
  else if TGlDefsState.gl_tex_filter_string = gl_tex_filters[Ord(FLT_NEAREST)] then
    result := FLT_NEAREST
  else
    result := FLT_LINEAR;
end;

//==============================================================================
//
// gld_SetCurrTexFiltering
//
//==============================================================================
class procedure TGlTextureRoutines.gld_SetCurrTexFiltering(const AFlt: gl_filter_t);
begin
  if AFlt = FLT_NEAREST_MIPMAP_NEAREST then
  begin
    TGlTextureRoutines.use_mipmapping := true;
    TGlDefsState.gl_shared_texture_palette := false;
    TConsolePrinter.Printf('Using GL_NEAREST for normal textures.'#13#10);
    TConsolePrinter.Printf('Using GL_NEAREST_MIPMAP_NEAREST for mipmap textures.'#13#10);
    TGlDefsState.gl_tex_filter := GL_NEAREST;
    TGlDefsState.gl_mipmap_filter := GL_NEAREST_MIPMAP_NEAREST;
    TGlDefsState.gl_tex_filter_string := gl_tex_filters[Ord(FLT_NEAREST_MIPMAP_NEAREST)];
  end
  else if AFlt = FLT_LINEAR_MIPMAP_NEAREST then
  begin
    TGlTextureRoutines.use_mipmapping := true;
    TGlDefsState.gl_shared_texture_palette := false;
    TConsolePrinter.Printf('Using GL_LINEAR for normal textures.'#13#10);
    TConsolePrinter.Printf('Using GL_LINEAR_MIPMAP_NEAREST for mipmap textures.'#13#10);
    TGlDefsState.gl_tex_filter := GL_LINEAR;
    TGlDefsState.gl_mipmap_filter := GL_LINEAR_MIPMAP_NEAREST;
    TGlDefsState.gl_tex_filter_string := gl_tex_filters[Ord(FLT_LINEAR_MIPMAP_NEAREST)];
  end
  else if AFlt = FLT_NEAREST_MIPMAP_LINEAR then
  begin
    TGlTextureRoutines.use_mipmapping := true;
    TGlDefsState.gl_shared_texture_palette := false;
    TConsolePrinter.Printf('Using GL_NEAREST for normal textures.'#13#10);
    TConsolePrinter.Printf('Using GL_NEAREST_MIPMAP_LINEAR for mipmap textures.'#13#10);
    TGlDefsState.gl_tex_filter := GL_NEAREST;
    TGlDefsState.gl_mipmap_filter := GL_NEAREST_MIPMAP_LINEAR;
    TGlDefsState.gl_tex_filter_string := gl_tex_filters[Ord(FLT_NEAREST_MIPMAP_LINEAR)];
  end
  else if AFlt = FLT_LINEAR_MIPMAP_LINEAR then
  begin
    TGlTextureRoutines.use_mipmapping := true;
    TGlDefsState.gl_shared_texture_palette := false;
    TConsolePrinter.Printf('Using GL_LINEAR for normal textures.'#13#10);
    TConsolePrinter.Printf('Using GL_LINEAR_MIPMAP_LINEAR for mipmap textures.'#13#10);
    TGlDefsState.gl_tex_filter := GL_LINEAR;
    TGlDefsState.gl_mipmap_filter := GL_LINEAR_MIPMAP_LINEAR;
    TGlDefsState.gl_tex_filter_string := gl_tex_filters[Ord(FLT_LINEAR_MIPMAP_LINEAR)];
  end
  else if AFlt = FLT_NEAREST then
  begin
    TGlTextureRoutines.use_mipmapping := false;
    TConsolePrinter.Printf('Using GL_NEAREST for textures.'#13#10);
    TGlDefsState.gl_tex_filter := GL_NEAREST;
    TGlDefsState.gl_mipmap_filter := GL_NEAREST;
    TGlDefsState.gl_tex_filter_string := gl_tex_filters[Ord(FLT_NEAREST)];
  end
  else // Default
  begin
    TGlTextureRoutines.use_mipmapping := false;
    TConsolePrinter.Printf('Using GL_LINEAR for textures.'#13#10);
    TGlDefsState.gl_tex_filter := GL_LINEAR;
    TGlDefsState.gl_mipmap_filter := GL_LINEAR;
    TGlDefsState.gl_tex_filter_string := gl_tex_filters[Ord(FLT_LINEAR)];
  end;
end;

end.


//------------------------------------------------------------------------------
//
//  DelphiDoom: Engine - the start of the OpenGL renderer (driver, extensions, state, tables)
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit DelphiDoom.Engine.GlInitializer;

interface

uses
  System.SysUtils,
  d_delphi,
  DelphiDoom.DynLights.Intf,
  DelphiDoom.GlScene.Types,
  DelphiDoom.Engine.GlVSync;

type
  /// <summary>
  ///   What the OpenGL renderer does once, when the context exists: prints the driver, reads its extensions,
  ///   sets the OpenGL state of the game (blending, alpha test, fog, texture filtering and format), the vertical
  ///   sync, the light table of the GLGAMMA lump and starts the sky, the dynamic lights and shadows, the models,
  ///   the voxels, the lightmap and the ambient (it was gld_Init, gld_InitExtensions and gld_InitLightTable of
  ///   gl_render.pas)
  /// </summary>
  /// <remarks>
  ///   A plain class, no interface and no virtual method, called once. It owns the vertical sync object
  /// </remarks>
  TEngineGlInitializer = class(TObject)
  strict private
    FVSync: TEngineGlVSync;
    FLightTable: PGlSceneLightTable;
    FLightTableInitialized: Boolean;
    procedure InitExtensions(const AExtensions: TDStringList);
    procedure InitLightTable;
  public
    /// <summary>The light table is the one of gl_render (what gld_LightTable returns), filled from GLGAMMA</summary>
    constructor Create(const AVSync: TEngineGlVSync; const ALightTable: PGlSceneLightTable);
    destructor Destroy; override;
    /// <summary>Initializes the renderer for the screen size (it was gld_Init)</summary>
    procedure Initialize(const AWidth, AHeight: Integer; const ADynamicLights: IDynLightRenderCache);
    /// <summary>The vertical sync the initializer started; the scene follows it at every frame</summary>
    property VSync: TEngineGlVSync read FVSync;
  end;

implementation

uses
  dglOpenGL,
  doomstat,
  doomdef,
  d_main,
  v_video,
  i_system,
  w_wad,
  gl_defs,
  gl_tex,
  gl_sky,
  gl_lights,
  gl_shadows,
  gl_models,
  gl_voxels,
  gl_lightmaps,
  gl_automap,
  gl_ambient,
  r_dynlights,
  DelphiDoom.Scanner.Scanner,
  DelphiDoom.Engine.Scanner.Log,
  DelphiDoom.GlContext.ExtensionList,
  DelphiDoom.Engine.GlLightmap.Types;

{ TEngineGlInitializer }

constructor TEngineGlInitializer.Create(const AVSync: TEngineGlVSync; const ALightTable: PGlSceneLightTable);
begin
  inherited Create;
  if not Assigned(AVSync) then
    raise EArgumentNilException.Create('AVSync');
  if not Assigned(ALightTable) then
    raise EArgumentNilException.Create('ALightTable');
  FVSync := AVSync;
  FLightTable := ALightTable;
end;

destructor TEngineGlInitializer.Destroy;
begin
  FVSync.Free;
  inherited Destroy;
end;

procedure TEngineGlInitializer.InitExtensions(const AExtensions: TDStringList);
begin
  TGlDefsState.gl_texture_filter_anisotropic := AExtensions.IndexOf('GL_EXT_TEXTURE_FILTER_ANISOTROPIC') > -1;
  if TGlDefsState.gl_texture_filter_anisotropic then
    TDelphiRoutines.printf('enabled anisotropic texture filtering'#13#10);
  if TGlDefsState.gl_use_paletted_texture <> 0 then
  begin
    TGlDefsState.gl_paletted_texture := AExtensions.IndexOf('GL_EXT_PALETTED_TEXTURE') > -1;
    TGlDefsState.gld_ColorTableEXT := lp3DFXFUNC(wglGetProcAddress('glColorTableEXT'));
    if not Assigned(TGlDefsState.gld_ColorTableEXT) then
      TGlDefsState.gl_paletted_texture := false
    else
      TDelphiRoutines.printf('using GL_EXT_paletted_texture'#13#10);
  end;
  if TGlDefsState.gl_use_shared_texture_palette <> 0 then
  begin
    TGlDefsState.gl_shared_texture_palette := AExtensions.IndexOf('GL_EXT_SHARED_TEXTURE_PALETTE') > -1;
    TGlDefsState.gld_ColorTableEXT := lp3DFXFUNC(wglGetProcAddress('glColorTableEXT'));
    if not Assigned(TGlDefsState.gld_ColorTableEXT) then
      TGlDefsState.gl_shared_texture_palette := false
    else
      TDelphiRoutines.printf('using GL_EXT_shared_texture_palette'#13#10);
  end;

  TGlLightmapRoutines.canuselightmaps := AExtensions.IndexOf('GL_ARB_MULTITEXTURE') > -1;
  if not TGlLightmapRoutines.canuselightmaps then
  begin
    I_Warning('gld_InitExtensions(): GL_ARB_MULTITEXTURE extension not supported, lightmap will be disabled'#13#10);
    TGlLightmapRoutines.gl_uselightmaps := false;
  end
  else
  begin
    TGlLightmapRoutines.canuselightmaps := AExtensions.IndexOf('GL_EXT_TEXTURE3D') > -1;
    if not TGlLightmapRoutines.canuselightmaps then
    begin
      I_Warning('gld_InitExtensions(): GL_EXT_TEXTURE3D extension not supported, lightmap will be disabled'#13#10);
      TGlLightmapRoutines.gl_uselightmaps := false;
    end;
  end;
  TGlAutomapRoutines.gld_InitAutomap;
end;

procedure TEngineGlInitializer.InitLightTable;
var
  LSc: TScriptScanner;
  LLump: integer;
  LI, LJ: integer;
begin
  if FLightTableInitialized then
    Exit;

  LLump := TWadRoutines.W_CheckNumForName('GLGAMMA');
  if LLump > 0 then
  begin

    LSc := TScriptScanner.Create(TWadRoutines.W_TextLumpNum(LLump), TEngineScannerLog.Create);
    for LI := 0 to GAMMASIZE - 1 do
      for LJ := 0 to 255 do
      begin
        LSc.MustGetFloat;
        FLightTable^[LI, LJ] := LSc.AsFloat;
      end;
    LSc.Free;
  end;

  for LI := 0 to GAMMASIZE - 1 do
    for LJ := 0 to 255 do
      FLightTable^[LI, LJ] := Sqrt(FLightTable^[LI, LJ]);

  FLightTableInitialized := true;
end;

procedure TEngineGlInitializer.Initialize(const AWidth, AHeight: Integer; const ADynamicLights: IDynLightRenderCache);
var
  LParams: array[0..3] of TGLfloat;
  LBlackFogColor: array[0..3] of TGLfloat;
  LExt_lst: TDStringList;
  LI, LTf_id: integer;
  LExtensions,
  LExtensions_l: string;
begin
  LParams[0] := 0.0;
  LParams[1] := 0.0;
  LParams[2] := 1.0;
  LParams[3] := 0.0;
  LBlackFogColor[0] := 0.0;
  LBlackFogColor[1] := 0.0;
  LBlackFogColor[2] := 0.0;
  LBlackFogColor[3] := 0.0;

  TDelphiRoutines.printf('GL_VENDOR: %s'#13#10 , [glGetString(GL_VENDOR)]);
  TDelphiRoutines.printf('GL_RENDERER: %s'#13#10, [glGetString(GL_RENDERER)]);
  TDelphiRoutines.printf('GL_VERSION: %s'#13#10, [glGetString(GL_VERSION)]);

  if TMainRoutines.devparm then
    TDelphiRoutines.printf('GL_EXTENSIONS:'#13#10);

  LExtensions := TDelphiRoutines.StringVal(glGetString(GL_EXTENSIONS));
  LExtensions_l := TGlExtensionList.Normalize(LExtensions);

  LExt_lst := TDStringList.Create;
  try
    LExt_lst.Text := LExtensions_l;
    if TMainRoutines.devparm then
      for LI := 0 to LExt_lst.count - 1 do
        TDelphiRoutines.printf('  %s'#13#10, [LExt_lst.strings[LI]]);
    InitExtensions(LExt_lst);
  finally
    LExt_lst.Free;
  end;

  TGlTextureRoutines.gld_InitPalettedTextures;

  glViewport(0, 0, TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT);

{$IFDEF DEBUG}
  glClearColor(0.0, 0.5, 0.5, 1.0);
  glClearDepth(1.0);
{$ELSE}
  glClearColor(0.0, 0.0, 0.0, 0.0);
  glClearDepth(1.0);
{$ENDIF}

  glGetIntegerv(GL_MAX_TEXTURE_SIZE, @TGlTextureRoutines.gld_max_texturesize);
  TDelphiRoutines.printf('GL_MAX_TEXTURE_SIZE=%d'#13#10, [TGlTextureRoutines.gld_max_texturesize]);
  glGetIntegerv(GL_MAX_3D_TEXTURE_SIZE, @TGlTextureRoutines.gld_max_texturesize3d);
  TDelphiRoutines.printf('GL_MAX_3D_TEXTURE_SIZE=%d'#13#10, [TGlTextureRoutines.gld_max_texturesize3d]);

  if TGlLightmapRoutines.canuselightmaps then
    TGlLightmapRoutines.canuselightmaps := (TGlTextureRoutines.gld_max_texturesize3d >= LIGHTMAPSIZEX) and
                       (TGlTextureRoutines.gld_max_texturesize3d >= LIGHTMAPSIZEY) and
                       (TGlTextureRoutines.gld_max_texturesize3d >= LIGHTMAPSIZEZ);

  glEnable(GL_BLEND);
  glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
  glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
  glHint(GL_PERSPECTIVE_CORRECTION_HINT, GL_NICEST);
  glShadeModel(GL_FLAT);
  glEnable(GL_TEXTURE_2D);
  glDepthFunc(GL_LEQUAL);
  glEnable(GL_ALPHA_TEST);
  glAlphaFunc(GL_GEQUAL, 0.5);
  glDisable(GL_CULL_FACE);
  glTexEnvf(GL_TEXTURE_ENV, GL_TEXTURE_ENV_MODE, GL_MODULATE);

  glTexGenfv(GL_Q, GL_EYE_PLANE, @LParams);
  glTexGenf(GL_S,GL_TEXTURE_GEN_MODE, GL_EYE_LINEAR);
  glTexGenf(GL_T,GL_TEXTURE_GEN_MODE, GL_EYE_LINEAR);
  glTexGenf(GL_Q,GL_TEXTURE_GEN_MODE, GL_EYE_LINEAR);
  glFogi(GL_FOG_MODE, GL_EXP);
  glFogfv(GL_FOG_COLOR, @LBlackFogColor);
  glFogf(GL_FOG_DENSITY, TGlDefsState.fog_density / 1000.0);
  glHint(GL_FOG_HINT, GL_NICEST);
  glFogf(GL_FOG_START, 0.0);
  glFogf(GL_FOG_END, 1.0);

  glHint(GL_POINT_SMOOTH_HINT, GL_NICEST);
  glHint(GL_LINE_SMOOTH_HINT, GL_NICEST);
  glHint(GL_POLYGON_SMOOTH_HINT, GL_NICEST);

// Texture filtering and mipmaping
  TGlTextureRoutines.gld_SetCurrTexFiltering(TGlTextureRoutines.gld_GetCurrTexFiltering);

// Texture format
  TGlDefsState.gl_tex_format := DEF_TEX_FORMAT;
  TGlDefsState.gl_tex_format_string := TDelphiRoutines.strupper(TGlDefsState.gl_tex_format_string);
  LTf_id := -1;
  for LI := 0 to NUM_GL_TEX_FORMATS - 1 do
    if TGlDefsState.gl_tex_format_string = gl_tex_formats[LI].desc then
    begin
      TGlDefsState.gl_tex_format := gl_tex_formats[LI].tex_format;
      LTf_id := LI;
      break;
    end;

  if LTf_id < 0 then
    TDelphiRoutines.printf('Using default texture format.'#13#10)
  else
    TDelphiRoutines.printf('Using texture format %s.'#13#10, [TGlDefsState.gl_tex_format_string]);

  FVSync.Start;

  InitLightTable;
  TGlSkyRoutines.gld_CalculateSky(100000.0);
  if not Assigned(ADynamicLights) then
    I_Error('R_InitDynamicLights(): the dynamic lights are not configured (ComposeEngine was not called)');
  TDelphiRoutines.printf('SC_ParceDynamicLights: Parsing LIGHTDEF lumps.'#13#10);
  if ADynamicLights.Load(TRendererDynLights.gldefs_as_lightdef) then
    TRendererDynLights.lightdeflumppresent := true;
  TGlShadowRoutines.gld_InitDynamicShadows;
  TGlModelRoutines.gld_InitModels;
  TGlVoxelRoutines.gld_InitVoxels;
  TGlLightmapRoutines.gld_InitLightmap;
  TGlAmbientRoutines.gld_InitAmbient;
end;

end.

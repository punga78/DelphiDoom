{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the display menus of the OpenGL renderer               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererMenuPages;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.MenuPages.Intf,
  DelphiDoom.Engine.Renderer.MenuPages.Types;

type
  /// <summary>
  ///   IEngineRendererMenuPages of the OpenGL renderer: the branches with OPENGL of the four m_menu.pas, which were
  ///   the same in every game. Its main page takes the place of the one of the detail and opens the pages of the
  ///   models, the voxels, the filter of the textures and the fog; nothing in the advanced options
  /// </summary>
  TEngineGlRendererMenuPages = class(TInterfacedObject, IEngineRendererMenuPages)
  private
    FProfile: TRendererMenuProfile;
    FDebugItems: Boolean;
    function MainPage: TRendererMenuPage;
    function ModelsPage: TRendererMenuPage;
    function VoxelsPage: TRendererMenuPage;
    function FilterPage: TRendererMenuPage;
    function FogPage: TRendererMenuPage;
    class function NewPage(const AOwner: TRendererMenuOwner): TRendererMenuPage; static;
    class procedure ChangeFogDensity(const AChoice: Integer; var ADensity: Integer); static;
    class function FogSlider(const ADensity: Integer): TRendererMenuSlider; static;
    procedure ChangeVoxelOptimization;
    procedure ChangeFilter;
    function VoxelOptimizationText: string;
  public
    /// <summary>
    ///   AProfile: the texts of the game; ADebugItems: the two items that only a debug build shows (the sky, the
    ///   sprites from the voxels)
    /// </summary>
    constructor Create(const AProfile: TRendererMenuProfile; const ADebugItems: Boolean);
    /// <summary>The item of the OpenGL options</summary>
    function MainItemName: string;
    /// <summary>o</summary>
    function MainItemKey: Char;
    /// <summary>menu_optionsdisplayopengl and its other names</summary>
    function MainPageCommands: string;
    /// <summary>The OpenGL options, the models, the voxels, the filter and the fog</summary>
    function Pages: TRendererMenuPages;
    /// <summary>None</summary>
    function AdvancedItems(const AGroup: TRendererMenuGroup): TRendererMenuItems;
    /// <summary>soft_fixstallhack of gl_main</summary>
    function FixStallHack: PBoolean;
    /// <summary>The optimization of the voxels, the filter, the densities of the fog</summary>
    procedure Change(const AId, AChoice: Integer);
    /// <summary>The optimization of the voxels and the filter</summary>
    function ValueText(const AId: Integer): string;
    /// <summary>The densities of the fog</summary>
    function Slider(const AId: Integer): TRendererMenuSlider;
  end;

implementation

uses
  System.Math,
  d_main,
  gl_defs,
  gl_lightmaps,
  gl_main,
  gl_models,
  gl_shadows,
  gl_tex,
  gl_voxels,
  p_setup;

const
  PAGE_MAIN = 0;
  PAGE_MODELS = 1;
  PAGE_VOXELS = 2;
  PAGE_FILTER = 3;
  PAGE_FOG = 4;

  ID_VOXEL_OPTIMIZATION = 1;
  ID_FILTER = 2;
  ID_FOG_DENSITY = 3;
  ID_WHITE_FOG_DENSITY = 4;

  // the densities of the fog go from FOG_STEP to FOG_STEP * FOG_COUNT
  FOG_STEP = 25;
  FOG_COUNT = 20;
  FOG_SLIDER_WIDTH = 25;

{ TEngineGlRendererMenuPages }

constructor TEngineGlRendererMenuPages.Create(const AProfile: TRendererMenuProfile; const ADebugItems: Boolean);
begin
  inherited Create;
  FProfile := AProfile;
  FDebugItems := ADebugItems;
end;

function TEngineGlRendererMenuPages.MainItemName: string;
begin
  Result := FProfile.OpenGlItemName;
end;

function TEngineGlRendererMenuPages.MainItemKey: Char;
begin
  Result := 'o';
end;

function TEngineGlRendererMenuPages.MainPageCommands: string;
begin
  Result := 'menu_optionsdisplayopengl, menu_optionsopengl, menu_opengl';
end;

class function TEngineGlRendererMenuPages.NewPage(const AOwner: TRendererMenuOwner): TRendererMenuPage;
begin
  Result := Default(TRendererMenuPage);
  Result.Owner := AOwner;
  Result.X := 30;
  Result.Y := 40;
end;

function TEngineGlRendererMenuPages.MainPage: TRendererMenuPage;
begin
  Result := NewPage(rmoDisplay);
  Result.Items := [
    TRendererMenuItem.VideoMode('!Set video mode...', 's'),
    TRendererMenuItem.PageOf('!Models...', 'm', PAGE_MODELS),
    TRendererMenuItem.PageOf('!Voxels...', 'm', PAGE_VOXELS),
    TRendererMenuItem.PageOf('!Texture filtering...', 'f', PAGE_FILTER),
    TRendererMenuItem.PageOf('!Fog...', 'f', PAGE_FOG)];
  if FDebugItems then
    Result.Items := Result.Items + [
      TRendererMenuItem.Switch('!Draw Sky', 'gl_drawsky', @TGlDefsState.gl_drawsky, 's')];
  Result.Items := Result.Items + [
    TRendererMenuItem.Switch('!Use stencil buffer for sky', 'gl_stencilsky', @TGlDefsState.gl_stencilsky, 's'),
    TRendererMenuItem.Switch('!Render wireframe', 'gl_renderwireframe', @TGlDefsState.gl_renderwireframe, 'w'),
    TRendererMenuItem.Switch('!Use lightmaps', 'gl_uselightmaps', @TGlLightmapRoutines.gl_uselightmaps, 'l'),
    TRendererMenuItem.Switch('!Draw shadows', 'gl_drawshadows', @TGlShadowRoutines.gl_drawshadows, 's'),
    TRendererMenuItem.Switch('!Draw all linedefs', 'gl_add_all_lines', @TGlDefsState.gl_add_all_lines, 'l'),
    TRendererMenuItem.Switch('!Use GL_NODES if available', 'useglnodesifavailable',
      @TSetupBaseRoutines.useglnodesifavailable, 'u'),
    TRendererMenuItem.Switch('!Automatically load GWA files', 'autoloadgwafiles',
      @TMainRoutines.autoloadgwafiles, 'g'),
    TRendererMenuItem.Switch('!Limit framerate to screen sync', 'gl_screensync', @TGlDefsState.gl_screensync, 'y')];
end;

function TEngineGlRendererMenuPages.ModelsPage: TRendererMenuPage;
begin
  Result := NewPage(rmoMainPage);
  Result.Items := [
    TRendererMenuItem.Switch('!Draw models instead of sprites', 'gl_drawmodels',
      @TGlModelRoutines.gl_drawmodels, 'd'),
    TRendererMenuItem.Switch('!Smooth md2 model movement', 'gl_smoothmodelmovement',
      @TGlModelRoutines.gl_smoothmodelmovement, 's'),
    TRendererMenuItem.Switch('!Precache model textures', 'gl_precachemodeltextures',
      @TGlModelRoutines.gl_precachemodeltextures, 'p')];
end;

function TEngineGlRendererMenuPages.VoxelsPage: TRendererMenuPage;
begin
  Result := NewPage(rmoMainPage);
  Result.Items := [
    TRendererMenuItem.Switch('!Draw voxels instead of sprites', 'gl_drawvoxels',
      @TGlVoxelRoutines.gl_drawvoxels, 'd'),
    TRendererMenuItem.Change('!Voxel mesh optimization', 'v', ID_VOXEL_OPTIMIZATION, True)];
  if FDebugItems then
    Result.Items := Result.Items + [
      TRendererMenuItem.Switch('!Generate sprites from voxels', 'r_generatespritesfromvoxels',
        @TGlVoxelRoutines.gl_generatespritesfromvoxels, 'g')];
end;

function TEngineGlRendererMenuPages.FilterPage: TRendererMenuPage;
begin
  Result := NewPage(rmoMainPage);
  Result.Items := [
    TRendererMenuItem.Change('!Filter', 't', ID_FILTER, True),
    TRendererMenuItem.Switch('!Anisotropic texture filtering', 'gl_texture_filter_anisotropic',
      @TGlDefsState.gl_texture_filter_anisotropic, 'a'),
    TRendererMenuItem.Switch('!Linear HUD filtering', 'gl_linear_hud', @TGlDefsState.gl_linear_hud, 'l')];
end;

function TEngineGlRendererMenuPages.FogPage: TRendererMenuPage;
begin
  Result := NewPage(rmoMainPage);
  Result.Items := [
    TRendererMenuItem.Switch('!Normal fog', 'use_fog', @TGlDefsState.use_fog, 'n'),
    TRendererMenuItem.SliderOf('!Normal fog density', 'n', ID_FOG_DENSITY, False),
    TRendererMenuItem.Gap,
    TRendererMenuItem.Gap,
    TRendererMenuItem.Switch('!White sector fog', 'use_white_fog', @TGlDefsState.use_white_fog, 'w'),
    TRendererMenuItem.SliderOf('!White fog density', 'w', ID_WHITE_FOG_DENSITY, False),
    TRendererMenuItem.Gap,
    TRendererMenuItem.Gap];
end;

function TEngineGlRendererMenuPages.Pages: TRendererMenuPages;
begin
  SetLength(Result, PAGE_FOG + 1);
  Result[PAGE_MAIN] := MainPage;
  Result[PAGE_MODELS] := ModelsPage;
  Result[PAGE_VOXELS] := VoxelsPage;
  Result[PAGE_FILTER] := FilterPage;
  Result[PAGE_FOG] := FogPage;
end;

function TEngineGlRendererMenuPages.AdvancedItems(const AGroup: TRendererMenuGroup): TRendererMenuItems;
begin
  Result := nil;
end;

function TEngineGlRendererMenuPages.FixStallHack: PBoolean;
begin
  Result := @TGlMainRoutines.soft_fixstallhack;
end;

procedure TEngineGlRendererMenuPages.ChangeVoxelOptimization;
begin
  TGlVoxelRoutines.vx_maxoptimizerpasscount :=
    EnsureRange(TGlVoxelRoutines.vx_maxoptimizerpasscount, 0, MAX_VX_OPTIMIZE);
  if TGlVoxelRoutines.vx_maxoptimizerpasscount = MAX_VX_OPTIMIZE then
    TGlVoxelRoutines.vx_maxoptimizerpasscount := 0
  else
    TGlVoxelRoutines.vx_maxoptimizerpasscount := TGlVoxelRoutines.vx_maxoptimizerpasscount + 1;
end;

procedure TEngineGlRendererMenuPages.ChangeFilter;
begin
  TGlTextureRoutines.gld_SetCurrTexFiltering(
    gl_filter_t((Ord(TGlTextureRoutines.gld_GetCurrTexFiltering) + 1) mod Ord(NUM_GL_FILTERS)));
  TGlTextureRoutines.gld_ClearTextureMemory;
end;

class procedure TEngineGlRendererMenuPages.ChangeFogDensity(const AChoice: Integer; var ADensity: Integer);
begin
  ADensity := EnsureRange(ADensity, FOG_STEP, FOG_STEP * FOG_COUNT);
  if AChoice = 0 then
    ADensity := ADensity - FOG_STEP
  else
    ADensity := ADensity + FOG_STEP;
  ADensity := EnsureRange(ADensity, FOG_STEP, FOG_STEP * FOG_COUNT);
end;

procedure TEngineGlRendererMenuPages.Change(const AId, AChoice: Integer);
begin
  case AId of
    ID_VOXEL_OPTIMIZATION:
      ChangeVoxelOptimization;
    ID_FILTER:
      ChangeFilter;
    ID_FOG_DENSITY:
      ChangeFogDensity(AChoice, TGlDefsState.fog_density);
    ID_WHITE_FOG_DENSITY:
      ChangeFogDensity(AChoice, TGlDefsState.white_fog_density);
  end;
end;

function TEngineGlRendererMenuPages.VoxelOptimizationText: string;
const
  OPTIMIZATION_NAMES: array[0..MAX_VX_OPTIMIZE] of string = ('FAST', 'GOOD', 'BETTER', 'BEST');
begin
  TGlVoxelRoutines.vx_maxoptimizerpasscount :=
    EnsureRange(TGlVoxelRoutines.vx_maxoptimizerpasscount, 0, MAX_VX_OPTIMIZE);
  Result := OPTIMIZATION_NAMES[TGlVoxelRoutines.vx_maxoptimizerpasscount];
end;

function TEngineGlRendererMenuPages.ValueText(const AId: Integer): string;
begin
  Result := '';
  case AId of
    ID_VOXEL_OPTIMIZATION:
      Result := VoxelOptimizationText;
    ID_FILTER:
      Result := TGlDefsState.gl_tex_filter_string;
  end;
end;

class function TEngineGlRendererMenuPages.FogSlider(const ADensity: Integer): TRendererMenuSlider;
var
  LIndex: Integer;
  LDistance: Integer;
  LNearest: Integer;
begin
  Result.Width := FOG_SLIDER_WIDTH;
  Result.Count := FOG_COUNT;
  Result.Position := 0;
  // the first of the nearest densities, as the console may set any value
  LNearest := MaxInt;
  for LIndex := 0 to FOG_COUNT - 1 do
  begin
    LDistance := Abs(ADensity - FOG_STEP * (LIndex + 1));
    if LDistance < LNearest then
    begin
      Result.Position := LIndex;
      LNearest := LDistance;
    end;
  end;
end;

function TEngineGlRendererMenuPages.Slider(const AId: Integer): TRendererMenuSlider;
begin
  if AId = ID_FOG_DENSITY then
    Result := FogSlider(TGlDefsState.fog_density)
  else
    Result := FogSlider(TGlDefsState.white_fog_density);
end;

end.

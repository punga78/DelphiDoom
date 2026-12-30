{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the display menus of the software renderer             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.MenuPages;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.MenuPages.Intf,
  DelphiDoom.Engine.Renderer.MenuPages.Types;

type
  /// <summary>
  ///   IEngineRendererMenuPages of the software renderer: the branches without OPENGL of the four m_menu.pas. Its main
  ///   page is the one of the detail (of the menu); it adds the page of the light effects and the switches of the
  ///   software renderer to the advanced options
  /// </summary>
  TEngineRendererMenuPages = class(TInterfacedObject, IEngineRendererMenuPages)
  private
    FProfile: TRendererMenuProfile;
    FColorIntensityIndex: Integer;
    procedure ChangeColorIntensity(const AChoice: Integer);
    procedure ChangeLightWidth(const AChoice: Integer);
    procedure ChangeVoxelAccuracy;
    procedure ResetLightmap;
    function VoxelAccuracyText: string;
    function FadeoutText: string;
  public
    /// <summary>AProfile: the texts and the items of the game</summary>
    constructor Create(const AProfile: TRendererMenuProfile);
    /// <summary>The item of the detail</summary>
    function MainItemName: string;
    /// <summary>d</summary>
    function MainItemKey: Char;
    /// <summary>menu_optionsdisplaydetail and its other name</summary>
    function MainPageCommands: string;
    /// <summary>The page of the light effects</summary>
    function Pages: TRendererMenuPages;
    /// <summary>The light effects after the camera, then the switches of the software renderer</summary>
    function AdvancedItems(const AGroup: TRendererMenuGroup): TRendererMenuItems;
    /// <summary>fixstallhack of i_video</summary>
    function FixStallHack: PBoolean;
    /// <summary>The changes of the page of the light effects</summary>
    procedure Change(const AId, AChoice: Integer);
    /// <summary>The values of the page of the light effects</summary>
    function ValueText(const AId: Integer): string;
    /// <summary>The sliders of the color intensity and of the distance from the source</summary>
    function Slider(const AId: Integer): TRendererMenuSlider;
  end;

implementation

uses
  System.Math,
  System.SysUtils,
  i_video,
  r_batchcolumn,
  r_fake3d,
  r_hires,
  r_main,
  r_scale,
  r_segs,
  r_slopes,
  r_softlights,
  r_voxels;

const
  PAGE_LIGHTMAP = 0;

  ID_VOXEL_ACCURACY = 1;
  ID_FADEOUT = 2;
  ID_COLOR_INTENSITY = 3;
  ID_LIGHT_WIDTH = 4;
  ID_RESET = 5;

  // the steps of the color intensity
  COLOR_STEP = 8;
  SLIDER_WIDTH = 21;
  MAX_VOXEL_ACCURACY = 2;

{ TEngineRendererMenuPages }

constructor TEngineRendererMenuPages.Create(const AProfile: TRendererMenuProfile);
begin
  inherited Create;
  FProfile := AProfile;
  FColorIntensityIndex := DEFLMCOLORSENSITIVITY div COLOR_STEP;
end;

function TEngineRendererMenuPages.MainItemName: string;
begin
  Result := FProfile.SoftwareItemName;
end;

function TEngineRendererMenuPages.MainItemKey: Char;
begin
  Result := 'd';
end;

function TEngineRendererMenuPages.MainPageCommands: string;
begin
  Result := 'menu_optionsdisplaydetail, menu_displaydetailoptions';
end;

function TEngineRendererMenuPages.Pages: TRendererMenuPages;
var
  LPage: TRendererMenuPage;
begin
  LPage := Default(TRendererMenuPage);
  LPage.Owner := rmoAdvanced;
  LPage.X := 32;
  LPage.Y := 68;
  LPage.TitlePatch := FProfile.LightmapTitlePatch;
  LPage.Items := [
    TRendererMenuItem.Switch('!Light effects', 'r_uselightmaps', @TRendererSoftLights.r_uselightmaps, 'l'),
    TRendererMenuItem.Switch('!Lightmap on masked', 'r_lightmaponmasked',
      @TRendererSoftLights.r_lightmaponmasked, 'm'),
    TRendererMenuItem.Switch('!Always cast light to its emitter', 'r_lightmaponemitters',
      @TRendererSoftLights.r_lightmaponemitters, 'e'),
    TRendererMenuItem.Change('!Voxel illumination accuracy', 'v', ID_VOXEL_ACCURACY, True),
    TRendererMenuItem.Change('!Fadeout function', 'f', ID_FADEOUT, True),
    TRendererMenuItem.SliderOf('!Color intensity', 'c', ID_COLOR_INTENSITY, True),
    TRendererMenuItem.Gap,
    TRendererMenuItem.Gap,
    TRendererMenuItem.SliderOf('!Distance from source', 'd', ID_LIGHT_WIDTH, True),
    TRendererMenuItem.Gap,
    TRendererMenuItem.Gap,
    TRendererMenuItem.Change('!Reset to default...', 'r', ID_RESET, False)];
  Result := [LPage];
end;

function TEngineRendererMenuPages.AdvancedItems(const AGroup: TRendererMenuGroup): TRendererMenuItems;
begin
  Result := nil;
  case AGroup of
    rmgAfterCamera:
      Result := [TRendererMenuItem.PageOf('!Lightmap...', 'l', PAGE_LIGHTMAP)];
    rmgBeforeCommon:
      begin
        if FProfile.HasDither then
          Result := [TRendererMenuItem.Switch('!Diher 8 bit transparency', 'diher8bittransparency',
            @TRendererMain.diher8bittransparency, 'd')];
        Result := Result + [TRendererMenuItem.Switch('!True 3d emulation', 'usefake3d',
          @TRendererFake3D.usefake3d, 'f')];
      end;
    rmgLast:
      begin
        Result := [
          TRendererMenuItem.Switch('!Optimized column rendering', 'optimizedcolumnrendering',
            @TRendererHires.optimizedcolumnrendering, 'c'),
          TRendererMenuItem.Switch('!Optimized things rendering', 'optimizedthingsrendering',
            @TRendererBatchColumnDrawers.optimizedthingsrendering, 't'),
          TRendererMenuItem.Switch(FProfile.PreciseScaleName, 'precisescalefromglobalangle',
            @TRendererScales.precisescalefromglobalangle, 'p'),
          TRendererMenuItem.Switch('!Precise but slow slope drawing', 'preciseslopedrawing',
            @TRendererSlopes.preciseslopedrawing, 's')];
        if FProfile.HasFakeContrast then
          Result := Result + [TRendererMenuItem.Switch('!Add Contrast on perpendicular lines', 'r_fakecontrast',
            @TRendererSegs.r_fakecontrast, 'f')];
      end;
  end;
end;

function TEngineRendererMenuPages.FixStallHack: PBoolean;
begin
  Result := @TVideoOutputRoutines.fixstallhack;
end;

procedure TEngineRendererMenuPages.ChangeColorIntensity(const AChoice: Integer);
begin
  case AChoice of
    0:
      if FColorIntensityIndex > 0 then
        Dec(FColorIntensityIndex);
    1:
      if FColorIntensityIndex < (MAXLMCOLORSENSITIVITY - MINLMCOLORSENSITIVITY) div COLOR_STEP then
        Inc(FColorIntensityIndex);
  end;
  TRendererSoftLights.lightmapcolorintensity := MINLMCOLORSENSITIVITY + FColorIntensityIndex * COLOR_STEP;
end;

procedure TEngineRendererMenuPages.ChangeLightWidth(const AChoice: Integer);
begin
  case AChoice of
    0:
      if TRendererSoftLights.lightwidthfactor > MINLIGHTWIDTHFACTOR then
        Dec(TRendererSoftLights.lightwidthfactor);
    1:
      if TRendererSoftLights.lightwidthfactor < MAXLIGHTWIDTHFACTOR then
        Inc(TRendererSoftLights.lightwidthfactor);
  end;
end;

procedure TEngineRendererMenuPages.ChangeVoxelAccuracy;
begin
  TRendererVoxels.r_voxellightmapaccuracy := TRendererVoxels.r_voxellightmapaccuracy + 1;
  if TRendererVoxels.r_voxellightmapaccuracy < 0 then
    TRendererVoxels.r_voxellightmapaccuracy := MAX_VOXEL_ACCURACY
  else if TRendererVoxels.r_voxellightmapaccuracy > MAX_VOXEL_ACCURACY then
    TRendererVoxels.r_voxellightmapaccuracy := 0;
end;

procedure TEngineRendererMenuPages.ResetLightmap;
begin
  TRendererSoftLights.lightmapcolorintensity := DEFLMCOLORSENSITIVITY;
  TRendererSoftLights.lightwidthfactor := DEFLIGHTWIDTHFACTOR;
  TRendererSoftLights.r_lightmaponmasked := True;
  TRendererVoxels.r_voxellightmapaccuracy := 1;
  TRendererSoftLights.r_lightmaponemitters := False;
  TRendererSoftLights.r_lightmapfadeoutfunc := 0;
end;

procedure TEngineRendererMenuPages.Change(const AId, AChoice: Integer);
begin
  case AId of
    ID_VOXEL_ACCURACY:
      ChangeVoxelAccuracy;
    ID_FADEOUT:
      TRendererSoftLights.r_lightmapfadeoutfunc :=
        (TRendererSoftLights.r_lightmapfadeoutfunc + 1) mod NUMLIGHTMAPFADEOUTFUNCS;
    ID_COLOR_INTENSITY:
      ChangeColorIntensity(AChoice);
    ID_LIGHT_WIDTH:
      ChangeLightWidth(AChoice);
    ID_RESET:
      ResetLightmap;
  end;
end;

function TEngineRendererMenuPages.VoxelAccuracyText: string;
begin
  TRendererVoxels.r_voxellightmapaccuracy :=
    EnsureRange(TRendererVoxels.r_voxellightmapaccuracy, 0, MAX_VOXEL_ACCURACY);
  case TRendererVoxels.r_voxellightmapaccuracy of
    0:
      Result := 'LOW';
    1:
      Result := 'NORMAL';
  else
    Result := 'HIGH';
  end;
end;

function TEngineRendererMenuPages.FadeoutText: string;
begin
  TRendererSoftLights.r_lightmapfadeoutfunc :=
    EnsureRange(TRendererSoftLights.r_lightmapfadeoutfunc, 0, NUMLIGHTMAPFADEOUTFUNCS - 1);
  case TRendererSoftLights.r_lightmapfadeoutfunc of
    0:
      Result := 'LINEAR';
    1:
      Result := 'CURVED';
    2:
      Result := 'PERSIST';
    3:
      Result := 'COSINE';
  else
    Result := 'SIGMOID';
  end;
end;

function TEngineRendererMenuPages.ValueText(const AId: Integer): string;
begin
  Result := '';
  case AId of
    ID_VOXEL_ACCURACY:
      Result := VoxelAccuracyText;
    ID_FADEOUT:
      Result := FadeoutText;
    ID_COLOR_INTENSITY:
      Result := IntToStr((TRendererSoftLights.lightmapcolorintensity * 100) div DEFLMCOLORSENSITIVITY) + '%';
    ID_LIGHT_WIDTH:
      Result := IntToStr((TRendererSoftLights.lightwidthfactor * 100) div DEFLIGHTWIDTHFACTOR) + '%';
  end;
end;

function TEngineRendererMenuPages.Slider(const AId: Integer): TRendererMenuSlider;
begin
  Result := Default(TRendererMenuSlider);
  Result.Width := SLIDER_WIDTH;
  case AId of
    ID_COLOR_INTENSITY:
      begin
        // the console may have changed the intensity: the arrows start from what the page shows
        FColorIntensityIndex := (TRendererSoftLights.lightmapcolorintensity - MINLMCOLORSENSITIVITY) div COLOR_STEP;
        Result.Position := FColorIntensityIndex;
        Result.Count := (MAXLMCOLORSENSITIVITY - MINLMCOLORSENSITIVITY) div COLOR_STEP + 1;
      end;
    ID_LIGHT_WIDTH:
      begin
        Result.Position := TRendererSoftLights.lightwidthfactor;
        Result.Count := MAXLIGHTWIDTHFACTOR + 1;
      end;
  end;
end;

end.

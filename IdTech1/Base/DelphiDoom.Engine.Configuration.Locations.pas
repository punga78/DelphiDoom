{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rows of the options that depend on the renderer    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Configuration.Locations;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Configuration.Defs.Types,
  DelphiDoom.Engine.Configuration.Locations.Intf,
  DelphiDoom.Engine.Configuration.Locations.Types;

type
  /// <summary>
  ///   The one table of the rows of m_defs with a nil location, common to the software and the OpenGL programs
  ///   (issue #252): the names are here, the variables come from the two renderers. The composition root gives
  ///   the variables of the renderer of the program and those that keep, for the file, the other one
  /// </summary>
  TEngineConfigurationLocations = class sealed(TInterfacedObject, IEngineConfigurationLocations)
  strict private
    FLocations: TArray<TEngineConfigurationLocation>;
    procedure AddLocation(const AName: string; ALocation: Pointer; AKind: ttype_t);
    // the type of the field of the renderer gives the kind of the row (issue #273)
    procedure Add(const AName: string; ALocation: PInteger); overload;
    procedure Add(const AName: string; ALocation: PBoolean); overload;
    procedure Add(const AName: string; ALocation: PString); overload;
  public
    /// <summary>Builds the rows from the variables of the two renderers</summary>
    /// <param name="ASoftware">The variables of the rows of the software renderer</param>
    /// <param name="AOpenGl">The variables of the rows of the OpenGL renderer</param>
    /// <param name="AShared">The variables of the renderer of the program for the rows that both renderers read</param>
    /// <remarks>Raises EEngineConfigurationException if a variable is nil</remarks>
    constructor Create(const ASoftware: TEngineSoftwareOptionLocations; const AOpenGl: TEngineGlOptionLocations;
      const AShared: TEngineSharedOptionLocations);
    /// <summary>One entry for each row of m_defs that depends on the renderer, in the order of the table</summary>
    function Locations: TArray<TEngineConfigurationLocation>;
  end;

implementation

uses
  System.SysUtils;

const
  SLocationIsNil = 'TEngineConfigurationLocations: the row "%s" has a nil variable';

{ TEngineConfigurationLocations }

constructor TEngineConfigurationLocations.Create(const ASoftware: TEngineSoftwareOptionLocations;
  const AOpenGl: TEngineGlOptionLocations; const AShared: TEngineSharedOptionLocations);
begin
  inherited Create;
  Add('soft_screenwidth', ASoftware.ScreenWidth);
  Add('soft_screenheight', ASoftware.ScreenHeight);
  Add('soft_fullscreen', ASoftware.FullScreen);
  Add('soft_windowxpos', ASoftware.WindowXPos);
  Add('soft_windowypos', ASoftware.WindowYPos);
  Add('gl_screenwidth', AOpenGl.ScreenWidth);
  Add('gl_screenheight', AOpenGl.ScreenHeight);
  Add('gl_fullscreen', AOpenGl.FullScreen);
  Add('gl_windowxpos', AOpenGl.WindowXPos);
  Add('gl_windowypos', AOpenGl.WindowYPos);
  Add('fixstallhack', ASoftware.FixStallHack);
  Add('usefake3d', ASoftware.UseFake3d);
  Add('optimizedthingsrendering', ASoftware.OptimizedThingsRendering);
  Add('precisescalefromglobalangle', ASoftware.PreciseScaleFromGlobalAngle);
  Add('r_uselightmaps', ASoftware.UseLightmaps);
  Add('r_lightmaponmasked', ASoftware.LightmapOnMasked);
  Add('r_lightmapfadeoutfunc', ASoftware.LightmapFadeoutFunction);
  Add('r_lightmaponemitters', ASoftware.LightmapOnEmitters);
  Add('lightmapcolorintensity', ASoftware.LightmapColorIntensity);
  Add('lightwidthfactor', ASoftware.LightWidthFactor);
  Add('r_blitmultiplier', ASoftware.BlitMultiplier);
  Add('preciseslopedrawing', ASoftware.PreciseSlopeDrawing);
  Add('r_fakecontrast', AShared.FakeContrast);
  Add('default_transparent_filter_percent', AOpenGl.TransparentFilterPercent);
  Add('use_fog', AOpenGl.UseFog);
  Add('fog_density', AOpenGl.FogDensity);
  Add('use_white_fog', AOpenGl.UseWhiteFog);
  // white_fog_density reads and writes the variable of fog_density: a defect of the old table, kept
  Add('white_fog_density', AOpenGl.FogDensity);
  Add('gl_nearclip', AOpenGl.NearClip);
  Add('gl_tex_filter', AOpenGl.TextureFilter);
  Add('gl_texture_filter_anisotropic', AOpenGl.TextureFilterAnisotropic);
  Add('gl_renderwireframe', AOpenGl.RenderWireframe);
  Add('gl_no_glfinish_hack', AOpenGl.NoGlFinishHack);
  Add('gl_old_ripple_effect', AOpenGl.OldRippleEffect);
  Add('gl_drawsky', AOpenGl.DrawSky);
  Add('gl_stencilsky', AOpenGl.StencilSky);
  Add('gl_drawmodels', AOpenGl.DrawModels);
  Add('gl_smoothmodelmovement', AOpenGl.SmoothModelMovement);
  Add('gl_precachemodeltextures', AOpenGl.PrecacheModelTextures);
  Add('gl_uselightmaps', AOpenGl.UseLightmaps);
  Add('gl_drawshadows', AOpenGl.DrawShadows);
  Add('gl_screensync', AOpenGl.ScreenSync);
  Add('gl_linear_hud', AOpenGl.LinearHud);
  Add('gl_add_all_lines', AOpenGl.AddAllLines);
  Add('gl_drawvoxels', AOpenGl.DrawVoxels);
  Add('r_drawvoxels', ASoftware.DrawVoxels);
  Add('r_voxellightmapaccuracy', ASoftware.VoxelLightmapAccuracy);
  Add('vx_maxoptimizerpasscount', AOpenGl.VoxelMaxOptimizerPassCount);
  Add('r_generatespritesfromvoxels', AShared.GenerateSpritesFromVoxels);
  Add('showfullhdlogo', ASoftware.ShowFullHdLogo);
  Add('force_numwallrenderingthreads_8bit', ASoftware.ForceWallRenderingThreads8Bit);
  Add('force_numwallrenderingthreads_32bit', ASoftware.ForceWallRenderingThreads32Bit);
end;

procedure TEngineConfigurationLocations.Add(const AName: string; ALocation: PInteger);
begin
  AddLocation(AName, ALocation, tInteger);
end;

procedure TEngineConfigurationLocations.Add(const AName: string; ALocation: PBoolean);
begin
  AddLocation(AName, ALocation, tBoolean);
end;

procedure TEngineConfigurationLocations.Add(const AName: string; ALocation: PString);
begin
  AddLocation(AName, ALocation, tString);
end;

procedure TEngineConfigurationLocations.AddLocation(const AName: string; ALocation: Pointer; AKind: ttype_t);
var
  LLocation: TEngineConfigurationLocation;
begin
  if not Assigned(ALocation) then
    raise EEngineConfigurationException.CreateFmt(SLocationIsNil, [AName]);
  LLocation.Name := AName;
  LLocation.Location := ALocation;
  LLocation.Kind := AKind;
  FLocations := FLocations + [LLocation];
end;

function TEngineConfigurationLocations.Locations: TArray<TEngineConfigurationLocation>;
begin
  Result := Copy(FLocations);
end;

end.

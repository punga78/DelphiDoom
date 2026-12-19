{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the variables of the options of the software renderer  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Configuration.SoftwareOptions;

{$I Doom32.inc}
// typed addresses (issue #273): the variable of each field must have the type of the field
{$TYPEDADDRESS ON}

interface

uses
  DelphiDoom.Engine.Configuration.Locations.Types;

type
  /// <summary>
  ///   The variables of the options of the software renderer, in the software programs (issue #252): the
  ///   composition root gives them to TEngineConfigurationLocations
  /// </summary>
  TEngineSoftwareOptions = class sealed
  public
    /// <summary>The variables of the rows of the software renderer</summary>
    class function Locations: TEngineSoftwareOptionLocations; static;
    /// <summary>The variables of the software renderer for the rows that both renderers read</summary>
    class function SharedLocations: TEngineSharedOptionLocations; static;
    /// <summary>After the configuration file is read (TEngineDefaults.Load): nothing in software</summary>
    class procedure AfterLoad; static;
  end;

implementation

uses
  doomdef,
  d_main,
  i_mainwindow,
  i_video,
  r_batchcolumn,
  r_fake3d,
  r_scale,
  r_segs,
  r_slopes,
  r_softlights,
  r_voxels,
  r_wall8,
  r_wall32;

{ TEngineSoftwareOptions }

class function TEngineSoftwareOptions.Locations: TEngineSoftwareOptionLocations;
begin
  // a field left out stays nil: TEngineConfigurationLocations refuses it
  Result := Default(TEngineSoftwareOptionLocations);
  Result.ScreenWidth := @TGameDefState.SCREENWIDTH;
  Result.ScreenHeight := @TGameDefState.SCREENHEIGHT;
  Result.FullScreen := @TGameDefState.soft_fullscreen;
  Result.WindowXPos := @i_mainwindow.TGameWindowRoutines.windowxpos;
  Result.WindowYPos := @i_mainwindow.TGameWindowRoutines.windowypos;
  Result.FixStallHack := @i_video.TVideoOutputRoutines.fixstallhack;
  Result.UseFake3d := @r_fake3d.TRendererFake3D.usefake3d;
  Result.OptimizedThingsRendering := @r_batchcolumn.TRendererBatchColumnDrawers.optimizedthingsrendering;
  Result.PreciseScaleFromGlobalAngle := @r_scale.TRendererScales.precisescalefromglobalangle;
  Result.UseLightmaps := @r_softlights.TRendererSoftLights.r_uselightmaps;
  Result.LightmapOnMasked := @r_softlights.TRendererSoftLights.r_lightmaponmasked;
  Result.LightmapFadeoutFunction := @r_softlights.TRendererSoftLights.r_lightmapfadeoutfunc;
  Result.LightmapOnEmitters := @r_softlights.TRendererSoftLights.r_lightmaponemitters;
  Result.LightmapColorIntensity := @r_softlights.TRendererSoftLights.lightmapcolorintensity;
  Result.LightWidthFactor := @r_softlights.TRendererSoftLights.lightwidthfactor;
  Result.BlitMultiplier := @i_video.TVideoOutputRoutines.r_blitmultiplier;
  Result.PreciseSlopeDrawing := @r_slopes.TRendererSlopes.preciseslopedrawing;
  Result.DrawVoxels := @r_voxels.TRendererVoxels.r_drawvoxels;
  Result.VoxelLightmapAccuracy := @r_voxels.TRendererVoxels.r_voxellightmapaccuracy;
  Result.ShowFullHdLogo := @TMainRoutines.showfullhdlogo;
  Result.ForceWallRenderingThreads8Bit := @r_wall8.TRendererWall8.force_numwallrenderingthreads_8bit;
  Result.ForceWallRenderingThreads32Bit := @r_wall32.TRendererWall32.force_numwallrenderingthreads_32bit;
end;

class function TEngineSoftwareOptions.SharedLocations: TEngineSharedOptionLocations;
begin
  // a field left out stays nil: TEngineConfigurationLocations refuses it
  Result := Default(TEngineSharedOptionLocations);
  Result.FakeContrast := @r_segs.TRendererSegs.r_fakecontrast;
  Result.GenerateSpritesFromVoxels := @r_voxels.TRendererVoxels.r_generatespritesfromvoxels;
end;

class procedure TEngineSoftwareOptions.AfterLoad;
begin
  // nothing: the software renderer does not change an option after the load
end;

end.

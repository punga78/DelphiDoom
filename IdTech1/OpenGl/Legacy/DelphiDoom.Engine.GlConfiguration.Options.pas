{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the variables of the options of the OpenGL renderer    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlConfiguration.Options;

{$I Doom32.inc}
// typed addresses (issue #273): the variable of each field must have the type of the field
{$TYPEDADDRESS ON}

interface

uses
  DelphiDoom.Engine.Configuration.Locations.Types;

type
  /// <summary>
  ///   The variables of the options of the OpenGL renderer, in the OpenGL programs (issue #252): the
  ///   composition root gives them to TEngineConfigurationLocations
  /// </summary>
  TEngineGlOptions = class sealed
  public
    /// <summary>The variables of the rows of the OpenGL renderer</summary>
    class function Locations: TEngineGlOptionLocations; static;
    /// <summary>The variables of the OpenGL renderer for the rows that both renderers read</summary>
    class function SharedLocations: TEngineSharedOptionLocations; static;
    /// <summary>
    ///   After the configuration file is read (TEngineDefaults.Load): out of the debug builds the sky
    ///   is always drawn (gl_drawsky)
    /// </summary>
    class procedure AfterLoad; static;
  end;

implementation

uses
  doomdef,
  i_mainwindow,
  gl_defs,
  gl_models,
  gl_voxels,
  gl_lightmaps,
  gl_shadows;

{ TEngineGlOptions }

class function TEngineGlOptions.Locations: TEngineGlOptionLocations;
begin
  // a field left out stays nil: TEngineConfigurationLocations refuses it
  Result := Default(TEngineGlOptionLocations);
  Result.ScreenWidth := @TGameDefState.SCREENWIDTH;
  Result.ScreenHeight := @TGameDefState.SCREENHEIGHT;
  Result.FullScreen := @TGameDefState.gl_fullscreen;
  Result.WindowXPos := @i_mainwindow.TGameWindowRoutines.windowxpos;
  Result.WindowYPos := @i_mainwindow.TGameWindowRoutines.windowypos;
  Result.TransparentFilterPercent := @gl_defs.TGlDefsState.tran_filter_pct;
  Result.UseFog := @gl_defs.TGlDefsState.use_fog;
  Result.FogDensity := @gl_defs.TGlDefsState.fog_density;
  Result.UseWhiteFog := @gl_defs.TGlDefsState.use_white_fog;
  Result.NearClip := @gl_defs.TGlDefsState.gl_nearclip;
  Result.TextureFilter := @gl_defs.TGlDefsState.gl_tex_filter_string;
  Result.TextureFilterAnisotropic := @gl_defs.TGlDefsState.gl_texture_filter_anisotropic;
  Result.RenderWireframe := @gl_defs.TGlDefsState.gl_renderwireframe;
  Result.NoGlFinishHack := @gl_defs.TGlDefsState.gl_no_glfinish_hack;
  Result.OldRippleEffect := @gl_defs.TGlDefsState.gl_old_ripple_effect;
  Result.DrawSky := @gl_defs.TGlDefsState.gl_drawsky;
  Result.StencilSky := @gl_defs.TGlDefsState.gl_stencilsky;
  Result.DrawModels := @gl_models.TGlModelRoutines.gl_drawmodels;
  Result.SmoothModelMovement := @gl_models.TGlModelRoutines.gl_smoothmodelmovement;
  Result.PrecacheModelTextures := @gl_models.TGlModelRoutines.gl_precachemodeltextures;
  Result.UseLightmaps := @gl_lightmaps.TGlLightmapRoutines.gl_uselightmaps;
  Result.DrawShadows := @gl_shadows.TGlShadowRoutines.gl_drawshadows;
  Result.ScreenSync := @gl_defs.TGlDefsState.gl_screensync;
  Result.LinearHud := @gl_defs.TGlDefsState.gl_linear_hud;
  Result.AddAllLines := @gl_defs.TGlDefsState.gl_add_all_lines;
  Result.DrawVoxels := @gl_voxels.TGlVoxelRoutines.gl_drawvoxels;
  Result.VoxelMaxOptimizerPassCount := @gl_voxels.TGlVoxelRoutines.vx_maxoptimizerpasscount;
end;

class function TEngineGlOptions.SharedLocations: TEngineSharedOptionLocations;
begin
  // a field left out stays nil: TEngineConfigurationLocations refuses it
  Result := Default(TEngineSharedOptionLocations);
  Result.FakeContrast := @gl_defs.TGlDefsState.gl_fakecontrast;
  Result.GenerateSpritesFromVoxels := @gl_voxels.TGlVoxelRoutines.gl_generatespritesfromvoxels;
end;

class procedure TEngineGlOptions.AfterLoad;
begin
{$IFNDEF DEBUG}
  gl_defs.TGlDefsState.gl_drawsky := True;
{$ENDIF}
end;

end.

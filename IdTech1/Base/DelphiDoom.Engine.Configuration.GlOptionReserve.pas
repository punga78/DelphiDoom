{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the options of the OpenGL renderer kept for the file   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Configuration.GlOptionReserve;

{$I Doom32.inc}
// typed addresses (issue #273): the variable of each field must have the type of the field
{$TYPEDADDRESS ON}

interface

uses
  DelphiDoom.Engine.Configuration.Locations.Types;

type
  /// <summary>
  ///   The options of the OpenGL renderer in the software programs (issue #252): they have no user, their
  ///   values are kept in variables of this unit so that the file does not lose them
  /// </summary>
  TEngineGlOptionReserve = class sealed
  public
    /// <summary>The variables that keep the rows of the OpenGL renderer</summary>
    class function Locations: TEngineGlOptionLocations; static;
  end;

implementation

uses
  doomdef;

// the options of the OpenGL renderer, kept for the file (they were globals of m_defs)
// every one has an initial value: without it the compiler reports H2164, as it does not count as a use
// the address that Locations takes
type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TEngineGlOptionReserveData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      gl_SCREENWIDTH: Integer = 0;
      gl_SCREENHEIGHT: Integer = 0;
      gl_windowxpos: Integer = 0;
      gl_windowypos: Integer = 0;
      tran_filter_pct: Integer = 0;
      use_fog: Boolean = False;
      fog_density: Integer = 0;
      use_white_fog: Boolean = False;
      gl_nearclip: Integer = 0;
      gl_tex_filter_string: string = '';
      gl_texture_filter_anisotropic: Boolean = False;
      gl_renderwireframe: Boolean = False;
      gl_no_glfinish_hack: Boolean = True;
      gl_old_ripple_effect: Boolean = False;
      gl_drawsky: Boolean = False;
      gl_stencilsky: Boolean = False;
      gl_drawmodels: Boolean = False;
      gl_smoothmodelmovement: Boolean = False;
      gl_precachemodeltextures: Boolean = False;
      gl_uselightmaps: Boolean = False;
      gl_drawshadows: Boolean = False;
      gl_screensync: Boolean = False;
      gl_linear_hud: Boolean = False;
      gl_add_all_lines: Boolean = False;
      gl_drawvoxels: Boolean = False;
      vx_maxoptimizerpasscount: Integer = 0;
  end;

{ TEngineGlOptionReserve }

class function TEngineGlOptionReserve.Locations: TEngineGlOptionLocations;
begin
  // a field left out stays nil: TEngineConfigurationLocations refuses it
  Result := Default(TEngineGlOptionLocations);
  Result.ScreenWidth := @TEngineGlOptionReserveData.gl_SCREENWIDTH;
  Result.ScreenHeight := @TEngineGlOptionReserveData.gl_SCREENHEIGHT;
  // the full screen of the OpenGL renderer is a variable of doomdef in both programs
  Result.FullScreen := @TGameDefState.gl_fullscreen;
  Result.WindowXPos := @TEngineGlOptionReserveData.gl_windowxpos;
  Result.WindowYPos := @TEngineGlOptionReserveData.gl_windowypos;
  Result.TransparentFilterPercent := @TEngineGlOptionReserveData.tran_filter_pct;
  Result.UseFog := @TEngineGlOptionReserveData.use_fog;
  Result.FogDensity := @TEngineGlOptionReserveData.fog_density;
  Result.UseWhiteFog := @TEngineGlOptionReserveData.use_white_fog;
  Result.NearClip := @TEngineGlOptionReserveData.gl_nearclip;
  Result.TextureFilter := @TEngineGlOptionReserveData.gl_tex_filter_string;
  Result.TextureFilterAnisotropic := @TEngineGlOptionReserveData.gl_texture_filter_anisotropic;
  Result.RenderWireframe := @TEngineGlOptionReserveData.gl_renderwireframe;
  Result.NoGlFinishHack := @TEngineGlOptionReserveData.gl_no_glfinish_hack;
  Result.OldRippleEffect := @TEngineGlOptionReserveData.gl_old_ripple_effect;
  Result.DrawSky := @TEngineGlOptionReserveData.gl_drawsky;
  Result.StencilSky := @TEngineGlOptionReserveData.gl_stencilsky;
  Result.DrawModels := @TEngineGlOptionReserveData.gl_drawmodels;
  Result.SmoothModelMovement := @TEngineGlOptionReserveData.gl_smoothmodelmovement;
  Result.PrecacheModelTextures := @TEngineGlOptionReserveData.gl_precachemodeltextures;
  Result.UseLightmaps := @TEngineGlOptionReserveData.gl_uselightmaps;
  Result.DrawShadows := @TEngineGlOptionReserveData.gl_drawshadows;
  Result.ScreenSync := @TEngineGlOptionReserveData.gl_screensync;
  Result.LinearHud := @TEngineGlOptionReserveData.gl_linear_hud;
  Result.AddAllLines := @TEngineGlOptionReserveData.gl_add_all_lines;
  Result.DrawVoxels := @TEngineGlOptionReserveData.gl_drawvoxels;
  Result.VoxelMaxOptimizerPassCount := @TEngineGlOptionReserveData.vx_maxoptimizerpasscount;
end;

end.

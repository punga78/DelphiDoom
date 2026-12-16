{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the options of the software renderer kept for the file }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlConfiguration.SoftwareOptionReserve;

{$I Doom32.inc}
// typed addresses (issue #273): the variable of each field must have the type of the field
{$TYPEDADDRESS ON}

interface

uses
  DelphiDoom.Engine.Configuration.Locations.Types;

type
  /// <summary>
  ///   The options of the software renderer in the OpenGL programs (issue #252): they have no user, their
  ///   values are kept in variables of this unit so that the file does not lose them
  /// </summary>
  TEngineSoftwareOptionReserve = class sealed
  public
    /// <summary>The variables that keep the rows of the software renderer</summary>
    class function Locations: TEngineSoftwareOptionLocations; static;
  end;

implementation

uses
  doomdef,
  gl_main;

// the options of the software renderer, kept for the file (they were globals of m_defs)
// every one has an initial value: without it the compiler reports H2164, as it does not count as a use
// the address that Locations takes
var
  soft_SCREENWIDTH: Integer = 0;
  soft_SCREENHEIGHT: Integer = 0;
  soft_windowxpos: Integer = 0;
  soft_windowypos: Integer = 0;
  usefake3d: Boolean = False;
  optimizedthingsrendering: Boolean = False;
  precisescalefromglobalangle: Boolean = False;
  r_uselightmaps: Boolean = True;
  r_lightmaponmasked: Boolean = True;
  r_lightmapfadeoutfunc: Integer = 0;
  r_lightmaponemitters: Boolean = False;
  lightmapcolorintensity: Integer = 128;
  lightwidthfactor: Integer = 5;
  r_blitmultiplier: Integer = 1;
  preciseslopedrawing: Boolean = False;
  r_drawvoxels: Boolean = False;
  r_voxellightmapaccuracy: Integer = 0;
  showfullhdlogo: Boolean = False;
  force_numwallrenderingthreads_8bit: Integer = 0;
  force_numwallrenderingthreads_32bit: Integer = 0;

{ TEngineSoftwareOptionReserve }

class function TEngineSoftwareOptionReserve.Locations: TEngineSoftwareOptionLocations;
begin
  // a field left out stays nil: TEngineConfigurationLocations refuses it
  Result := Default(TEngineSoftwareOptionLocations);
  Result.ScreenWidth := @soft_SCREENWIDTH;
  Result.ScreenHeight := @soft_SCREENHEIGHT;
  // the full screen of the software renderer is a variable of doomdef in both programs
  Result.FullScreen := @TGameDefState.soft_fullscreen;
  Result.WindowXPos := @soft_windowxpos;
  Result.WindowYPos := @soft_windowypos;
  // gl_main keeps it: the menu of the OpenGL programs shows it
  Result.FixStallHack := @gl_main.soft_fixstallhack;
  Result.UseFake3d := @usefake3d;
  Result.OptimizedThingsRendering := @optimizedthingsrendering;
  Result.PreciseScaleFromGlobalAngle := @precisescalefromglobalangle;
  Result.UseLightmaps := @r_uselightmaps;
  Result.LightmapOnMasked := @r_lightmaponmasked;
  Result.LightmapFadeoutFunction := @r_lightmapfadeoutfunc;
  Result.LightmapOnEmitters := @r_lightmaponemitters;
  Result.LightmapColorIntensity := @lightmapcolorintensity;
  Result.LightWidthFactor := @lightwidthfactor;
  Result.BlitMultiplier := @r_blitmultiplier;
  Result.PreciseSlopeDrawing := @preciseslopedrawing;
  Result.DrawVoxels := @r_drawvoxels;
  Result.VoxelLightmapAccuracy := @r_voxellightmapaccuracy;
  Result.ShowFullHdLogo := @showfullhdlogo;
  Result.ForceWallRenderingThreads8Bit := @force_numwallrenderingthreads_8bit;
  Result.ForceWallRenderingThreads32Bit := @force_numwallrenderingthreads_32bit;
end;

end.

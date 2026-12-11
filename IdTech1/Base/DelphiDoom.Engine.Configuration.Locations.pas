{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the variables of the options of the software renderer  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Configuration.Locations;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Configuration.Locations.Intf,
  DelphiDoom.Engine.Configuration.Locations.Types;

type
  /// <summary>
  ///   The variables of the options in the software programs. The options of the OpenGL renderer have no
  ///   user here: their values are kept in variables of this unit, so that the file does not lose them
  /// </summary>
  TEngineConfigurationLocations = class sealed(TInterfacedObject, IEngineConfigurationLocations)
  public
    /// <summary>One entry for each row of m_defs that depends on the renderer, in the order of the table</summary>
    function Locations: TArray<TEngineConfigurationLocation>;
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

// the options of the OpenGL renderer, kept for the file (they were globals of m_defs)
// every one has an initial value: without it the compiler reports H2164, as it does not count as a use
// the address that LOCATION_TABLE takes
var
  gl_SCREENWIDTH: Integer = 0;
  gl_SCREENHEIGHT: Integer = 0;
  gl_fullscreen: Boolean = True;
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

const
  // white_fog_density reads and writes the variable of fog_density: a defect of the old table, kept
  LOCATION_TABLE: array[0..51] of TEngineConfigurationLocation = (
    (Name: 'soft_screenwidth'; Location: @doomdef.SCREENWIDTH),
    (Name: 'soft_screenheight'; Location: @doomdef.SCREENHEIGHT),
    (Name: 'soft_fullscreen'; Location: @doomdef.fullscreen),
    (Name: 'soft_windowxpos'; Location: @i_mainwindow.windowxpos),
    (Name: 'soft_windowypos'; Location: @i_mainwindow.windowypos),
    (Name: 'gl_screenwidth'; Location: @gl_SCREENWIDTH),
    (Name: 'gl_screenheight'; Location: @gl_SCREENHEIGHT),
    (Name: 'gl_fullscreen'; Location: @gl_fullscreen),
    (Name: 'gl_windowxpos'; Location: @gl_windowxpos),
    (Name: 'gl_windowypos'; Location: @gl_windowypos),
    (Name: 'fixstallhack'; Location: @i_video.fixstallhack),
    (Name: 'usefake3d'; Location: @r_fake3d.usefake3d),
    (Name: 'optimizedthingsrendering'; Location: @r_batchcolumn.optimizedthingsrendering),
    (Name: 'precisescalefromglobalangle'; Location: @r_scale.precisescalefromglobalangle),
    (Name: 'r_uselightmaps'; Location: @r_softlights.r_uselightmaps),
    (Name: 'r_lightmaponmasked'; Location: @r_softlights.r_lightmaponmasked),
    (Name: 'r_lightmapfadeoutfunc'; Location: @r_softlights.r_lightmapfadeoutfunc),
    (Name: 'r_lightmaponemitters'; Location: @r_softlights.r_lightmaponemitters),
    (Name: 'lightmapcolorintensity'; Location: @r_softlights.lightmapcolorintensity),
    (Name: 'lightwidthfactor'; Location: @r_softlights.lightwidthfactor),
    (Name: 'r_blitmultiplier'; Location: @i_video.r_blitmultiplier),
    (Name: 'preciseslopedrawing'; Location: @r_slopes.preciseslopedrawing),
    (Name: 'r_fakecontrast'; Location: @r_segs.r_fakecontrast),
    (Name: 'default_transparent_filter_percent'; Location: @tran_filter_pct),
    (Name: 'use_fog'; Location: @use_fog),
    (Name: 'fog_density'; Location: @fog_density),
    (Name: 'use_white_fog'; Location: @use_white_fog),
    (Name: 'white_fog_density'; Location: @fog_density),
    (Name: 'gl_nearclip'; Location: @gl_nearclip),
    (Name: 'gl_tex_filter'; Location: @gl_tex_filter_string),
    (Name: 'gl_texture_filter_anisotropic'; Location: @gl_texture_filter_anisotropic),
    (Name: 'gl_renderwireframe'; Location: @gl_renderwireframe),
    (Name: 'gl_no_glfinish_hack'; Location: @gl_no_glfinish_hack),
    (Name: 'gl_old_ripple_effect'; Location: @gl_old_ripple_effect),
    (Name: 'gl_drawsky'; Location: @gl_drawsky),
    (Name: 'gl_stencilsky'; Location: @gl_stencilsky),
    (Name: 'gl_drawmodels'; Location: @gl_drawmodels),
    (Name: 'gl_smoothmodelmovement'; Location: @gl_smoothmodelmovement),
    (Name: 'gl_precachemodeltextures'; Location: @gl_precachemodeltextures),
    (Name: 'gl_uselightmaps'; Location: @gl_uselightmaps),
    (Name: 'gl_drawshadows'; Location: @gl_drawshadows),
    (Name: 'gl_screensync'; Location: @gl_screensync),
    (Name: 'gl_linear_hud'; Location: @gl_linear_hud),
    (Name: 'gl_add_all_lines'; Location: @gl_add_all_lines),
    (Name: 'gl_drawvoxels'; Location: @gl_drawvoxels),
    (Name: 'r_drawvoxels'; Location: @r_voxels.r_drawvoxels),
    (Name: 'r_voxellightmapaccuracy'; Location: @r_voxels.r_voxellightmapaccuracy),
    (Name: 'vx_maxoptimizerpasscount'; Location: @vx_maxoptimizerpasscount),
    (Name: 'r_generatespritesfromvoxels'; Location: @r_voxels.r_generatespritesfromvoxels),
    (Name: 'showfullhdlogo'; Location: @d_main.showfullhdlogo),
    (Name: 'force_numwallrenderingthreads_8bit'; Location: @r_wall8.force_numwallrenderingthreads_8bit),
    (Name: 'force_numwallrenderingthreads_32bit'; Location: @r_wall32.force_numwallrenderingthreads_32bit));

{ TEngineConfigurationLocations }

function TEngineConfigurationLocations.Locations: TArray<TEngineConfigurationLocation>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(LOCATION_TABLE));
  for LIndex := Low(LOCATION_TABLE) to High(LOCATION_TABLE) do
    Result[LIndex] := LOCATION_TABLE[LIndex];
end;

end.

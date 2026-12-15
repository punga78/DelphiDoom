{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the variables of the options of the OpenGL renderer    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlConfiguration.Locations;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Configuration.Locations.Intf,
  DelphiDoom.Engine.Configuration.Locations.Types;

type
  /// <summary>
  ///   The variables of the options in the OpenGL programs. The options of the software renderer have no
  ///   user here: their values are kept in variables of this unit, so that the file does not lose them
  /// </summary>
  TEngineGlConfigurationLocations = class sealed(TInterfacedObject, IEngineConfigurationLocations)
  public
    /// <summary>One entry for each row of m_defs that depends on the renderer, in the order of the table</summary>
    function Locations: TArray<TEngineConfigurationLocation>;
  end;

implementation

uses
  doomdef,
  i_mainwindow,
  gl_main,
  gl_defs,
  gl_models,
  gl_voxels,
  gl_lightmaps,
  gl_shadows;

// the options of the software renderer, kept for the file (they were globals of m_defs)
// every one has an initial value: without it the compiler reports H2164, as it does not count as a use
// the address that LOCATION_TABLE takes
var
  soft_SCREENWIDTH: Integer = 0;
  soft_SCREENHEIGHT: Integer = 0;
  soft_fullscreen: Integer = 1;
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

const
  // white_fog_density reads and writes the variable of fog_density: a defect of the old table, kept
  LOCATION_TABLE: array[0..51] of TEngineConfigurationLocation = (
    (Name: 'soft_screenwidth'; Location: @soft_SCREENWIDTH),
    (Name: 'soft_screenheight'; Location: @soft_SCREENHEIGHT),
    (Name: 'soft_fullscreen'; Location: @soft_fullscreen),
    (Name: 'soft_windowxpos'; Location: @soft_windowxpos),
    (Name: 'soft_windowypos'; Location: @soft_windowypos),
    (Name: 'gl_screenwidth'; Location: @doomdef.SCREENWIDTH),
    (Name: 'gl_screenheight'; Location: @doomdef.SCREENHEIGHT),
    (Name: 'gl_fullscreen'; Location: @doomdef.fullscreen),
    (Name: 'gl_windowxpos'; Location: @i_mainwindow.windowxpos),
    (Name: 'gl_windowypos'; Location: @i_mainwindow.windowypos),
    (Name: 'fixstallhack'; Location: @gl_main.soft_fixstallhack),
    (Name: 'usefake3d'; Location: @usefake3d),
    (Name: 'optimizedthingsrendering'; Location: @optimizedthingsrendering),
    (Name: 'precisescalefromglobalangle'; Location: @precisescalefromglobalangle),
    (Name: 'r_uselightmaps'; Location: @r_uselightmaps),
    (Name: 'r_lightmaponmasked'; Location: @r_lightmaponmasked),
    (Name: 'r_lightmapfadeoutfunc'; Location: @r_lightmapfadeoutfunc),
    (Name: 'r_lightmaponemitters'; Location: @r_lightmaponemitters),
    (Name: 'lightmapcolorintensity'; Location: @lightmapcolorintensity),
    (Name: 'lightwidthfactor'; Location: @lightwidthfactor),
    (Name: 'r_blitmultiplier'; Location: @r_blitmultiplier),
    (Name: 'preciseslopedrawing'; Location: @preciseslopedrawing),
    (Name: 'r_fakecontrast'; Location: @gl_defs.gl_fakecontrast),
    (Name: 'default_transparent_filter_percent'; Location: @gl_defs.tran_filter_pct),
    (Name: 'use_fog'; Location: @gl_defs.use_fog),
    (Name: 'fog_density'; Location: @gl_defs.fog_density),
    (Name: 'use_white_fog'; Location: @gl_defs.use_white_fog),
    (Name: 'white_fog_density'; Location: @gl_defs.fog_density),
    (Name: 'gl_nearclip'; Location: @gl_defs.gl_nearclip),
    (Name: 'gl_tex_filter'; Location: @gl_defs.gl_tex_filter_string),
    (Name: 'gl_texture_filter_anisotropic'; Location: @gl_defs.gl_texture_filter_anisotropic),
    (Name: 'gl_renderwireframe'; Location: @gl_defs.gl_renderwireframe),
    (Name: 'gl_no_glfinish_hack'; Location: @gl_defs.gl_no_glfinish_hack),
    (Name: 'gl_old_ripple_effect'; Location: @gl_defs.gl_old_ripple_effect),
    (Name: 'gl_drawsky'; Location: @gl_defs.gl_drawsky),
    (Name: 'gl_stencilsky'; Location: @gl_defs.gl_stencilsky),
    (Name: 'gl_drawmodels'; Location: @gl_models.gl_drawmodels),
    (Name: 'gl_smoothmodelmovement'; Location: @gl_models.gl_smoothmodelmovement),
    (Name: 'gl_precachemodeltextures'; Location: @gl_models.gl_precachemodeltextures),
    (Name: 'gl_uselightmaps'; Location: @gl_lightmaps.gl_uselightmaps),
    (Name: 'gl_drawshadows'; Location: @gl_shadows.gl_drawshadows),
    (Name: 'gl_screensync'; Location: @gl_defs.gl_screensync),
    (Name: 'gl_linear_hud'; Location: @gl_defs.gl_linear_hud),
    (Name: 'gl_add_all_lines'; Location: @gl_defs.gl_add_all_lines),
    (Name: 'gl_drawvoxels'; Location: @gl_voxels.gl_drawvoxels),
    (Name: 'r_drawvoxels'; Location: @r_drawvoxels),
    (Name: 'r_voxellightmapaccuracy'; Location: @r_voxellightmapaccuracy),
    (Name: 'vx_maxoptimizerpasscount'; Location: @gl_voxels.vx_maxoptimizerpasscount),
    (Name: 'r_generatespritesfromvoxels'; Location: @gl_voxels.gl_generatespritesfromvoxels),
    (Name: 'showfullhdlogo'; Location: @showfullhdlogo),
    (Name: 'force_numwallrenderingthreads_8bit'; Location: @force_numwallrenderingthreads_8bit),
    (Name: 'force_numwallrenderingthreads_32bit'; Location: @force_numwallrenderingthreads_32bit));

{ TEngineGlConfigurationLocations }

function TEngineGlConfigurationLocations.Locations: TArray<TEngineConfigurationLocation>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(LOCATION_TABLE));
  for LIndex := Low(LOCATION_TABLE) to High(LOCATION_TABLE) do
    Result[LIndex] := LOCATION_TABLE[LIndex];
end;

end.

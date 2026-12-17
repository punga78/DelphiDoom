{******************************************************************************}
{                                                                              }
{  DelphiDoom is a source port of the game Doom and it is                      }
{  based on original Linux Doom as published by "id Software"                  }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis                                    }
{                                                                              }
{  This program is free software; you can redistribute it and/or               }
{  modify it under the terms of the GNU General Public License                 }
{  as published by the Free Software Foundation; either version 2              }
{  of the License, or (at your option) any later version.                      }
{                                                                              }
{  This program is distributed in the hope that it will be useful,             }
{  but WITHOUT ANY WARRANTY; without even the implied warranty of              }
{  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the               }
{  GNU General Public License for more details.                                }
{                                                                              }
{  You should have received a copy of the GNU General Public License           }
{  along with this program; if not, write to the Free Software                 }
{  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA                   }
{  02111-1307, USA.                                                            }
{                                                                              }
{  Site  : https://sourceforge.net/projects/delphidoom/                        }
{******************************************************************************}
unit m_defs;

{$I Doom32.inc}

interface

uses
  am_map,
  c_con,
  doomdef,
{$IF DEFINED(HERETIC)}
  h_strings,
{$ELSEIF DEFINED(HEXEN)}
  xn_strings,
{$ELSEIF DEFINED(STRIFE)}
  d_englsh,
{$ELSE}
  dstrings,
  d_englsh,
{$ENDIF}
  d_main,
  g_game,
  hu_stuff,
  p_mobj_h,
{$IF DEFINED(DOOM)}
  p_local,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  p_map,
  DelphiDoom.Engine.World.MapRules,
{$ELSEIF DEFINED(STRIFE)}
  p_local,
{$ENDIF}
  p_setup,
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  DelphiDoom.Engine.World.PlayerExtras,
{$ENDIF}
  p_adjust,
{$IFDEF STRIFE}
  p_dialog,
{$ENDIF}
  p_obituaries,
  i_system,
  i_mainwindow,
  i_midi,
  i_threads,
  m_menu,
  m_misc,
  r_aspect,
  r_defs,
  r_main,
  r_hires,
  r_lights,
  r_intrpl,
  r_camera,
{$IFDEF HEXEN}
  r_data,
{$ENDIF}
  r_draw,
  r_dynlights,
  r_pk3textures,
  s_sound,
  sc_states,
  DelphiDoom.Engine.Configuration.Defs.Types,
  DelphiDoom.Engine.Texture.Settings,
  v_video;

const
{$IF DEFINED(HERETIC)}
  NUMDEFAULTS = 223;
{$ELSEIF DEFINED(HEXEN)}
  NUMDEFAULTS = 219;
{$ELSEIF DEFINED(STRIFE)}
  NUMDEFAULTS = 234;
{$ELSE}
{$IFDEF FPC}
  NUMDEFAULTS = 230;
{$ELSE}
  NUMDEFAULTS = 232;
{$ENDIF}
{$ENDIF}

// The declaration of the options of the game (issue #185): name, global, who can change it,
// values it starts with and kind, in the order of the file. Nobody reads or writes the array
// after the start: TEngineConfigurationTable (DelphiDoom.Engine.Configuration.Table) builds
// the rows of Framework\Base\Configuration from it, and they are what the file, the console and the
// scripts use.
// A row that is not a group and has no variable has one that depends on the renderer:
// IEngineConfigurationLocations gives it (software or OpenGL), by the name of the row (issue #252).
// The variable is in the field of the kind of the row (integerlocation or cardinallocation, booleanlocation,
// stringlocation)
// and the table is compiled with typed addresses (issue #273): a variable of another type does not compile
// (a byte read and written as an integer was the defect of usegamma, issue #266).
// JVAL
// Note: All setable defaults must be in lowercase, don't ask why. Just do it. :)
{$TYPEDADDRESS ON}
  defaults: array[0..NUMDEFAULTS - 1] of default_t = (
    (name: 'Display';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'soft_screenwidth';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: -1;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'soft_screenheight';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: -1;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'soft_fullscreen';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'soft_windowxpos';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'soft_windowypos';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'gl_screenwidth';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: -1;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'gl_screenheight';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: -1;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'gl_fullscreen';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'gl_windowxpos';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'gl_windowypos';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'interpolate';
     booleanlocation: @interpolate;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'interpolateprecise';
     booleanlocation: @interpolateprecise;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'interpolateoncapped';
     booleanlocation: @interpolateoncapped;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'interpolatepolyobjs';
     booleanlocation: @interpolatepolyobjs;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'interpolatereducelag';
     booleanlocation: @interpolatereducelag;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'fixstallhack';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: '32bittexturepaletteeffects';
     booleanlocation: @dc_32bittexturepaletteeffects;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'zaxisshift';
     booleanlocation: @zaxisshift;
     setable: DFS_NEVER;
     defaultsvalue: '';
{$IFDEF DOOM}
     defaultivalue: 0;
     defaultbvalue: false;
{$ELSE}
     defaultivalue: 1;
     defaultbvalue: true;
{$ENDIF}
     _type: tBoolean),

    (name: 'usefake3d';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'chasecamera';
     booleanlocation: @chasecamera;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'chasecamera_viewxy';
     integerlocation: @chasecamera_viewxy;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 64;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'chasecamera_viewz';
     integerlocation: @chasecamera_viewz;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 16;
     defaultbvalue: false;
     _type: tInteger),
{$IFDEF DOOM}

    (name: 'p_confcoloredblood';
     booleanlocation: @p_confcoloredblood;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),
{$ENDIF}

    (name: 'drawfps';
     booleanlocation: @drawfps;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'drawcrosshair';
     booleanlocation: @drawcrosshair;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'shademenubackground';
     integerlocation: @shademenubackground;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'menubackgroundflat';
     stringlocation: @menubackgroundflat;
     setable: DFS_ALWAYS;
     defaultsvalue: DEFMENUBACKGROUNDFLAT;
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'displaydiskbusyicon';
     booleanlocation: @displaydiskbusyicon;
{$IF DEFINED(HERETIC)}
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'displayendscreen';
     booleanlocation: @displayendscreen;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
{$ELSEIF DEFINED(HEXEN)}
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
{$ELSE}
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'displayendscreen';
     booleanlocation: @displayendscreen;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'showdemoplaybackprogress';
     booleanlocation: @showdemoplaybackprogress;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
{$ENDIF}
     _type: tBoolean),

    (name: 'screenblocks';
     integerlocation: @screenblocks;
     setable: DFS_NEVER;
     defaultsvalue: '';
{$IFDEF STRIFE}
     defaultivalue: 10;
{$ELSE}
     defaultivalue: 9;
{$ENDIF}
     defaultbvalue: false;
     _type: tInteger),

    (name: 'detaillevel';
     integerlocation: @detailLevel;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: DL_NORMAL;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'allowlowdetails';
     booleanlocation: @allowlowdetails;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'allowhidetails';
     booleanlocation: @allowhidetails;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'optimizedcolumnrendering';
     booleanlocation: @optimizedcolumnrendering;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'optimizedthingsrendering';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'uselightboost';
     booleanlocation: @uselightboost;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

{$IFDEF DOOM}
    (name: 'uselightboostgodmode';
     booleanlocation: @uselightboostgodmode;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

{$ENDIF}
    (name: 'lightboostfactor';
     cardinallocation: @lightboostfactor;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 192;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'usegamma';
     integerlocation: @usegamma;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'forcecolormaps';
     booleanlocation: @forcecolormaps;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

{$IF DEFINED(HEXEN)}
    (name: 'useclassicfuzzeffect';
     booleanlocation: @useclassicfuzzeffect;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

{$ELSEIF DEFINED(STRIFE)}
{$ELSE}
    (name: 'use32bitfuzzeffect';
     booleanlocation: @use32bitfuzzeffect;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

{$ENDIF}
    (name: 'usetransparentsprites';
     booleanlocation: @usetransparentsprites;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'diher8bittransparency';
     booleanlocation: @diher8bittransparency;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
{$IF DEFINED(DOOM)}
     _type: tBoolean),

    (name: 'hidedoublicatedbarrels';
     booleanlocation: @hidedoublicatedbarrels;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

{$ELSEIF DEFINED(HEXEN)}
     _type: tBoolean),

    (name: 'enableflatscrolling';
     booleanlocation: @enableflatscrolling;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

{$ELSE}
     _type: tBoolean),

{$ENDIF}
    (name: 'autoadjustmissingtextures';
     booleanlocation: @autoadjustmissingtextures;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'widescreensupport';
     booleanlocation: @widescreensupport;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'intermissionstretch';
     booleanlocation: @intermissionstretch;
{$IFDEF DOOM}
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'statusbarstretch';
     booleanlocation: @statusbarstretch;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

{$ELSE}
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

{$ENDIF}
    (name: 'excludewidescreenplayersprites';
     booleanlocation: @excludewidescreenplayersprites;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
{$IFDEF HEXEN}
     defaultbvalue: true;
{$ELSE}
     defaultbvalue: false;
{$ENDIF}
     _type: tBoolean),

    (name: 'forcedaspect';
     stringlocation: @forcedaspectstr;
     setable: DFS_NEVER;
     defaultsvalue: '0.00';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'precisescalefromglobalangle';
     setable: DFS_ALWAYS;
     defaultsvalue: '0.00';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'r_uselightmaps';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'r_lightmaponmasked';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'r_lightmapfadeoutfunc';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'r_lightmaponemitters';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'lightmapcolorintensity';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 128;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'lightwidthfactor';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 5;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'gldefs_as_lightdef';
     booleanlocation: @gldefs_as_lightdef;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'r_blitmultiplier';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tInteger),

     // JVAL: Slopes
    (name: 'preciseslopedrawing';
     setable: DFS_ALWAYS;
     defaultsvalue: '0.00';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'r_fakecontrast';
     setable: DFS_ALWAYS;
     defaultsvalue: '0.00';
     defaultivalue: 0;
{$IFDEF HEXEN}
     defaultbvalue: false;
{$ELSE}
     defaultbvalue: true;
{$ENDIF}
     _type: tBoolean),

    (name: 'OpenGL';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'default_transparent_filter_percent';
     setable: DFS_ALWAYS;
     defaultsvalue: '66';
     defaultivalue: 66;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'use_fog';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'fog_density';
     setable: DFS_ALWAYS;
     defaultsvalue: '100';
     defaultivalue: 100;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'use_white_fog';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'white_fog_density';
     setable: DFS_ALWAYS;
     defaultsvalue: '200';
     defaultivalue: 200;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'gl_nearclip';
     setable: DFS_ALWAYS;
     defaultsvalue: '5';
     defaultivalue: 5;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'gl_tex_filter';
     setable: DFS_ALWAYS;
     defaultsvalue: 'GL_LINEAR';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tString),

    (name: 'gl_texture_filter_anisotropic';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'gl_renderwireframe';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'gl_no_glfinish_hack';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'gl_old_ripple_effect';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'gl_drawsky';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'gl_stencilsky';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'gl_drawmodels';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'gl_smoothmodelmovement';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'gl_precachemodeltextures';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'gl_uselightmaps';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'gl_drawshadows';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'gl_screensync';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'gl_linear_hud';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'gl_add_all_lines';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'useglnodesifavailable';
     booleanlocation: @useglnodesifavailable;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'autoloadgwafiles';
     booleanlocation: @autoloadgwafiles;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'Voxels';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'gl_drawvoxels';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'r_drawvoxels';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'r_voxellightmapaccuracy';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'vx_maxoptimizerpasscount';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'r_generatespritesfromvoxels';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'Automap';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'allowautomapoverlay';
     booleanlocation: @allowautomapoverlay;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'allowautomaprotate';
     booleanlocation: @allowautomaprotate;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'texturedautomap';
     booleanlocation: @texturedautomap;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'automapgrid';
     booleanlocation: @automapgrid;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'automaptraceplayer';
     integerlocation: @automaptraceplayer;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

{$IFDEF DOOM}
    (name: 'amdrawstats';
     booleanlocation: @amdrawstats;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

{$ENDIF}
     // Textures
    (name: 'Textures';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'useexternaltextures';
     booleanlocation: @useexternaltextures;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'preferetexturesnamesingamedirectory';
     booleanlocation: @TEngineTextureSettings.PreferGameDirectory;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'extremeflatfiltering';
     booleanlocation: @extremeflatfiltering;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'usepk3textures';
     booleanlocation: @usepk3textures;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    (name: 'pngtransparentcolor';
     integerlocation: @TEngineTextureSettings.PngTransparentColor;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: $0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'pngtransparentcolor2';
     integerlocation: @TEngineTextureSettings.PngTransparentColor2;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: $0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'assumecommontranspantcolors';
     booleanlocation: @TEngineTextureSettings.AssumeCommonTransparentColors;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

{$ELSE}
{$IFNDEF FPC}
    (name: 'pngtransparentcolor';
     integerlocation: @TEngineTextureSettings.PngTransparentColor;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: $0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'pngtransparentcolor2';
     integerlocation: @TEngineTextureSettings.PngTransparentColor2;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: $0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'assumecommontranspantcolors';
     booleanlocation: @TEngineTextureSettings.AssumeCommonTransparentColors;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),
{$ENDIF}
{$ENDIF}
     // Compatibility
    (name: 'Compatibility';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'compatibilitymode';
     booleanlocation: @TGameSession.CompatibilityMode;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'keepcheatsinplayerreborn';
     booleanlocation: @keepcheatsinplayerreborn;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'allowplayerjumps';
     booleanlocation: @allowplayerjumps;
     setable: DFS_SINGLEPLAYER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

     // JVAL: 20211101 - Crouch
    (name: 'allowplayercrouch';
     booleanlocation: @allowplayercrouch;
     setable: DFS_SINGLEPLAYER;
{$IF DEFINED(DOOM)}
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'allowplayerbreath';
     booleanlocation: @allowplayerbreath;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'majorbossdeathendsdoom1level';
     booleanlocation: @majorbossdeathendsdoom1level;
     setable: DFS_SINGLEPLAYER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'allowterrainsplashes';
     booleanlocation: @allowterrainsplashes;
     setable: DFS_SINGLEPLAYER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'continueafterplayerdeath';
     booleanlocation: @continueafterplayerdeath;
     setable: DFS_SINGLEPLAYER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'dogs';
     integerlocation: @dogs;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'dog_jumping';
     integerlocation: @dog_jumping;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tInteger),

    (name: 'allowvanillademos';
     booleanlocation: @allowvanillademos;
     setable: DFS_ALWAYS;
{$ELSEIF DEFINED(STRIFE)}
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'allowplayerbreath';
     booleanlocation: @allowplayerbreath;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'allowterrainsplashes';
     booleanlocation: @allowterrainsplashes;
     setable: DFS_SINGLEPLAYER;
{$ENDIF}
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'decorate_as_actordef';
     booleanlocation: @decorate_as_actordef;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'defaultskill';
     integerlocation: @defaultskill;
     setable: DFS_NEVER;
     defaultsvalue: '';
{$IFDEF STRIFE}
     defaultivalue: 1;
{$ELSE}
     defaultivalue: 2;
{$ENDIF}
     defaultbvalue: true;
     _type: tInteger),

    (name: 'UserInterface';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'showmessageboxonmodified';
     booleanlocation: @showmessageboxonmodified;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'showfullhdlogo';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

     // Navigation
    (name: 'Controls';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'autorunmode';
     integerlocation: @autorunmode;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'Keyboard';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'key_right';
     integerlocation: @key_right;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_RIGHTARROW;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_left';
     integerlocation: @key_left;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_LEFTARROW;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_up';
     integerlocation: @key_up;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_UPARROW;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_down';
     integerlocation: @key_down;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_DOWNARROW;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_strafeleft';
     integerlocation: @key_strafeleft;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord(',');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_straferight';
     integerlocation: @key_straferight;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('.');
     defaultbvalue: false;
     _type: tInteger),

     // JVAL Jump
    (name: 'key_jump';
     integerlocation: @key_jump;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('a');
     defaultbvalue: false;
     _type: tInteger),

     // JVAL: 20211101 - Crouch
    (name: 'key_crouch';
     integerlocation: @key_crouch;
     setable: DFS_NEVER;
     defaultsvalue: '';
{$IFDEF STRIFE}
     defaultivalue: Ord('s');
{$ELSE}
     defaultivalue: Ord('z');
{$ENDIF}
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_fire';
     integerlocation: @key_fire;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_RCTRL;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_use';
     integerlocation: @key_use;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord(' ');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_strafe';
     integerlocation: @key_strafe;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_RALT;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_speed';
     integerlocation: @key_speed;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_RSHIFT;
     defaultbvalue: false;
     _type: tInteger),

     // JVAL Look UP and DOWN using z-axis shift
    (name: 'key_lookup';
     integerlocation: @key_lookup;
     setable: DFS_NEVER;
     defaultsvalue: '';
{$IFDEF STRIFE}
     defaultivalue: KEY_PAGEUP;
{$ELSE}
     defaultivalue: KEY_PAGEDOWN;
{$ENDIF}
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_lookdown';
     integerlocation: @key_lookdown;
     setable: DFS_NEVER;
     defaultsvalue: '';
{$IFDEF STRIFE}
     defaultivalue: KEY_PAGEDOWN;
{$ELSE}
     defaultivalue: KEY_DELETE;
{$ENDIF}
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_lookcenter';
     integerlocation: @key_lookcenter;
     setable: DFS_NEVER;
     defaultsvalue: '';
{$IF DEFINED(HERETIC)}
     defaultivalue: KEY_INS;
     defaultbvalue: false;

     _type: tInteger),

     // Fly movement
    (name: 'key_flyup';
     integerlocation: @key_flyup;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_PAGEUP;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_flydown';
     integerlocation: @key_flydown;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_HOME;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_flycenter';
     integerlocation: @key_flycenter;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_END;
     defaultbvalue: false;
     _type: tInteger),

     // JVAL Look LEFT/RIGHT
    (name: 'key_lookright';
     integerlocation: @key_lookright;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('*');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_lookleft';
     integerlocation: @key_lookleft;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('/');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_lookforward';
     integerlocation: @key_lookforward;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_ENTER;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_invleft';
     integerlocation: @key_invleft;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('[');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_invright';
     integerlocation: @key_invright;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord(']');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_useartifact';
     integerlocation: @key_useartifact;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_ENTER;
     defaultbvalue: false;
     _type: tInteger),

{$ELSEIF DEFINED(HEXEN)}
     defaultivalue: KEY_INS;
     defaultbvalue: false;
     _type: tInteger),

{$ELSEIF DEFINED(STRIFE)}
     defaultivalue: Ord('*');
     defaultbvalue: false;
     _type: tInteger),

{$ELSE}
     defaultivalue: KEY_INS;
     defaultbvalue: false;
     _type: tInteger),

     // JVAL Look LEFT/RIGHT
    (name: 'key_lookright';
     integerlocation: @key_lookright;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_PAGEUP;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_lookleft';
     integerlocation: @key_lookleft;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_HOME;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_lookforward';
     integerlocation: @key_lookforward;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_ENTER;
     defaultbvalue: false;
     _type: tInteger),

{$ENDIF}
    (name: 'key_weapon0';
     integerlocation: @key_weapon0;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('1');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_weapon1';
     integerlocation: @key_weapon1;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('2');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_weapon2';
     integerlocation: @key_weapon2;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('3');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_weapon3';
     integerlocation: @key_weapon3;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('4');
     defaultbvalue: false;
     _type: tInteger),

{$IFDEF HEXEN}
     // Fly movement
    (name: 'key_flyup';
     integerlocation: @key_flyup;
{$ELSE}
    (name: 'key_weapon4';
     integerlocation: @key_weapon4;
{$ENDIF}
     setable: DFS_NEVER;
     defaultsvalue: '';
{$IFDEF HEXEN}
     defaultivalue: KEY_PAGEUP;
{$ELSE}
     defaultivalue: Ord('5');
{$ENDIF}
     defaultbvalue: false;
     _type: tInteger),

{$IFDEF HEXEN}
    (name: 'key_flydown';
     integerlocation: @key_flydown;
{$ELSE}
    (name: 'key_weapon5';
     integerlocation: @key_weapon5;
{$ENDIF}
     setable: DFS_NEVER;
     defaultsvalue: '';
{$IFDEF HEXEN}
     defaultivalue: KEY_HOME;
{$ELSE}
     defaultivalue: Ord('6');
{$ENDIF}
     defaultbvalue: false;
     _type: tInteger),

{$IFDEF HEXEN}
    (name: 'key_flycenter';
     integerlocation: @key_flycenter;
{$ELSE}
    (name: 'key_weapon6';
     integerlocation: @key_weapon6;
{$ENDIF}
     setable: DFS_NEVER;
     defaultsvalue: '';
{$IFDEF HEXEN}
     defaultivalue: KEY_END;
{$ELSE}
     defaultivalue: Ord('7');
{$ENDIF}
     defaultbvalue: false;
     _type: tInteger),

{$IFDEF HEXEN}
     // JVAL Look LEFT/RIGHT
    (name: 'key_lookright';
     integerlocation: @key_lookright;
{$ELSE}
    (name: 'key_weapon7';
     integerlocation: @key_weapon7;
{$ENDIF}
     setable: DFS_NEVER;
     defaultsvalue: '';
{$IF DEFINED(HEXEN)}
     defaultivalue: Ord('*');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_lookleft';
     integerlocation: @key_lookleft;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('/');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_lookforward';
     integerlocation: @key_lookforward;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_ENTER;
     defaultbvalue: false;

     _type: tInteger),

    (name: 'key_invleft';
     integerlocation: @key_invleft;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('[');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_invright';
     integerlocation: @key_invright;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord(']');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_useartifact';
     integerlocation: @key_useartifact;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_ENTER;
{$ELSEIF DEFINED(STRIFE)}
     defaultivalue: Ord('8');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_weapon8';
     integerlocation: @TGameSession.key_weapon8;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('9');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_weapon9';
     integerlocation: @TGameSession.key_weapon9;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('0');
     defaultbvalue: false;
     _type: tInteger),

     // JVAL Look LEFT/RIGHT
    (name: 'key_lookright';
     integerlocation: @key_lookright;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord(']');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_lookleft';
     integerlocation: @key_lookleft;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('[');
     defaultbvalue: false;
     _type: tInteger),

     // JVAL Inventory
    (name: 'key_invuse';
     integerlocation: @TGameSession.key_invuse;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_ENTER;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_invdrop';
     integerlocation: @TGameSession.key_invdrop;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_BACKSPACE;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_usehealth';
     integerlocation: @TGameSession.key_usehealth;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('h');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_mission';       // 1
     integerlocation: @TGameSession.key_mission;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('w');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_invpop';       // 2
     integerlocation: @TGameSession.key_invpop;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('z');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_invkey';       // 3
     integerlocation: @TGameSession.key_invkey;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('k');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_invhome';       // 4
     integerlocation: @TGameSession.key_invhome;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_HOME;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_invend';       // 5
     integerlocation: @TGameSession.key_invend;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_END;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_invleft';       // 6
     integerlocation: @TGameSession.key_invleft;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_INS;//Ord('h');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_invright';       // 7
     integerlocation: @TGameSession.key_invright;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: KEY_DELETE;//Ord('h');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_invquery';       // 8
     integerlocation: @TGameSession.key_invquery;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('q');
{$ELSE}
     defaultivalue: Ord('8');
{$ENDIF}
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_am_gobigkey';
     integerlocation: @AM_GOBIGKEY;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('0');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_am_followkey';
     integerlocation: @AM_FOLLOWKEY;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('f');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_am_gridkey';
     integerlocation: @AM_GRIDKEY;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('g');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_am_rotatekey';
     integerlocation: @AM_ROTATEKEY;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('r');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_am_texturedautomap';
     integerlocation: @AM_TEXTUREDAUTOMAP;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('t');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_am_markkey';
     integerlocation: @AM_MARKKEY;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('m');
     defaultbvalue: false;
     _type: tInteger),

    (name: 'key_am_clearmarkkey';
     integerlocation: @AM_CLEARMARKKEY;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: Ord('c');
     defaultbvalue: false;
     _type: tInteger),

     // Mouse
    (name: 'Mouse';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'use_mouse';
     booleanlocation: @usemouse;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
{$IFDEF DOOM}
     _type: tBoolean),

    (name: 'mousemove';
     booleanlocation: @mousemove;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
{$ENDIF}
     _type: tBoolean),

    (name: 'mouse_sensitivity';
     integerlocation: @mouseSensitivity;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 5;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'mouse_sensitivityx';
     integerlocation: @mouseSensitivityX;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 5;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'mouse_sensitivityy';
     integerlocation: @mouseSensitivityY;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 5;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'invertmouselook';
     booleanlocation: @invertmouselook;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'invertmouseturn';
     booleanlocation: @invertmouseturn;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'mouseb_fire';
     integerlocation: @mousebfire;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'mouseb_strafe';
     integerlocation: @mousebstrafe;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'mouseb_forward';
     integerlocation: @mousebforward;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger),

     // Joystick
    (name: 'Joystick';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'use_joystick';
     booleanlocation: @usejoystick;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'joyb_fire';
     integerlocation: @joybfire;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'joyb_strafe';
     integerlocation: @joybstrafe;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'joyb_use';
     integerlocation: @joybuse;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 3;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'joyb_speed';
     integerlocation: @joybspeed;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'joyb_jump';
     integerlocation: @joybjump;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 4;
     defaultbvalue: false;
     _type: tInteger),

     // JVAL: 20211101 - Crouch
    (name: 'joyb_crouch';
     integerlocation: @joybcrouch;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 5;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'joyb_lookleft';
     integerlocation: @joyblleft;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 6;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'joyb_lookright';
     integerlocation: @joyblright;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 7;
     defaultbvalue: false;
     _type: tInteger),

     // Sound
    (name: 'Sound';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'snd_channels';
     integerlocation: @numChannels;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 32;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'sfx_volume';
     integerlocation: @snd_SfxVolume;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 15;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'music_volume';
     integerlocation: @snd_MusicVolume;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
{$IFDEF STRIFE}
     defaultivalue: 13;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'voice_volume';
     integerlocation: @snd_VoiceVolume;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 15;
{$ELSE}
     defaultivalue: 8;
{$ENDIF}
     defaultbvalue: false;
     _type: tInteger),

    (name: 'miditempo';
     integerlocation: @miditempo;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 160;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'snd_uselegacymidiplayer';
     integerlocation: @snd_uselegacymidiplayer;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 2;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'usemp3';
     booleanlocation: @usemp3;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'preferemp3namesingamedirectory';
     booleanlocation: @preferemp3namesingamedirectory;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'useexternalwav';
     booleanlocation: @useexternalwav;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'preferewavnamesingamedirectory';
     booleanlocation: @preferewavnamesingamedirectory;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'full_sounds';
     booleanlocation: @full_sounds;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

     // Console
    (name: 'Console';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'console_colormap';
     integerlocation: @ConsoleColormap;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: NUMCOLORMAPS div 2;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'mirror_stdout';
     booleanlocation: @mirror_stdout;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'mirrorjpgsshot';
     booleanlocation: @mirrorjpgsshot;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'screenshotformat';
     stringlocation: @screenshotformat;
     setable: DFS_ALWAYS;
     defaultsvalue: 'PNG';
     defaultivalue: 1;
     defaultbvalue: false;
     _type: tString),

    (name: 'keepsavegamename';
     booleanlocation: @keepsavegamename;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

     // Messages
    (name: 'show_messages';
     integerlocation: @showMessages;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tInteger),

{$IFDEF DOOM}
    (name: 'vulgarquitmessages';
     booleanlocation: @vulgarquitmessages;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: false;
     _type: tBoolean),

{$ENDIF}
    (name: 'show_obituaries';
     booleanlocation: @show_obituaries;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
{$IFDEF STRIFE}
     _type: tBoolean),

    (name: 'Dialogs';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'show_talk';
     booleanlocation: @TDialogRoutines.dialogshowtext;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
{$ENDIF}
     _type: tBoolean),

    (name: 'Chat strings';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'chatmacro0';
     stringlocation: @chat_macros[0];
     setable: DFS_ALWAYS;
     defaultsvalue: HUSTR_CHATMACRO0;
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'chatmacro1';
     stringlocation: @chat_macros[1];
     setable: DFS_ALWAYS;
     defaultsvalue: HUSTR_CHATMACRO1;
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'chatmacro2';
     stringlocation: @chat_macros[2];
     setable: DFS_ALWAYS;
     defaultsvalue: HUSTR_CHATMACRO2;
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'chatmacro3';
     stringlocation: @chat_macros[3];
     setable: DFS_ALWAYS;
     defaultsvalue: HUSTR_CHATMACRO3;
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'chatmacro4';
     stringlocation: @chat_macros[4];
     setable: DFS_ALWAYS;
     defaultsvalue: HUSTR_CHATMACRO4;
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'chatmacro5';
     stringlocation: @chat_macros[5];
     setable: DFS_ALWAYS;
     defaultsvalue: HUSTR_CHATMACRO5;
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'chatmacro6';
     stringlocation: @chat_macros[6];
     setable: DFS_ALWAYS;
     defaultsvalue: HUSTR_CHATMACRO6;
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'chatmacro7';
     stringlocation: @chat_macros[7];
     setable: DFS_ALWAYS;
     defaultsvalue: HUSTR_CHATMACRO7;
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'chatmacro8';
     stringlocation: @chat_macros[8];
     setable: DFS_ALWAYS;
     defaultsvalue: HUSTR_CHATMACRO8;
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'chatmacro9';
     stringlocation: @chat_macros[9];
     setable: DFS_ALWAYS;
     defaultsvalue: HUSTR_CHATMACRO9;
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'Randomizer';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'spawnrandommonsters';
     booleanlocation: @spawnrandommonsters;
     setable: DFS_SINGLEPLAYER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'Advanced';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'safemode';
     booleanlocation: @safemode;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'usemmx';
     booleanlocation: @usemmx;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'usemultithread';
     booleanlocation: @usemultithread;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'dotestactivethreads';
     booleanlocation: @dotestactivethreads;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'force_numwallrenderingthreads_8bit';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'force_numwallrenderingthreads_32bit';
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'criticalcpupriority';
     booleanlocation: @criticalcpupriority;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tBoolean),

    (name: 'zonesize';
     integerlocation: @zonesize;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 32;
     defaultbvalue: false;
     _type: tInteger),

    (name: 'Paths';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'searchdoomwaddir';
     booleanlocation: @searchdoomwaddir;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'searchdoomwadpath';
     booleanlocation: @searchdoomwadpath;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'searchsteampaths';
     booleanlocation: @searchsteampaths;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 1;
     defaultbvalue: true;
     _type: tBoolean),

    (name: 'additionalwadpaths';
     stringlocation: @additionalwadpaths;
     setable: DFS_ALWAYS;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'Autoload';
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tGroup),

    (name: 'wads_autoload';
     stringlocation: @wads_autoload;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString),

    (name: 'paks_autoload';
     stringlocation: @paks_autoload;
     setable: DFS_NEVER;
     defaultsvalue: '';
     defaultivalue: 0;
     defaultbvalue: false;
     _type: tString)
  );
{$TYPEDADDRESS OFF}

implementation

end.


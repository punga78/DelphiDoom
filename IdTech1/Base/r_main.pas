//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  System specific interface stuff.
//  Rendering main loop and setup functions,
//  utility functions (BSP, geometry, trigonometry).
//  See tables.c, too.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_main;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Net.Intf,
  d_delphi,
  doomdef,
  d_player,
  m_fixed,
  tables,
  r_data,
{$IFNDEF OPENGL}
  r_sprite,
{$ENDIF}
  r_defs,
  DelphiDoom.DynLights.Intf,
  DelphiDoom.Imaging.Intf,
  DelphiDoom.Imaging.ImagingThumbnailBuilder.Intf,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Palette.Types,
  DelphiDoom.Renderer.Intf;

const
//
// Lighting LUT.
// Used for z-depth cuing per column/row,
//  and other lighting effects (sector ambient, flash).
//

// Lighting constants.
// Now why not 32 levels here?
  LIGHTSEGSHIFT = 4;
  LIGHTLEVELS = (256 div (1 shl LIGHTSEGSHIFT));

  MAXLIGHTSCALE = 48;
  LIGHTSCALESHIFT = 12;
  LIGHTSCALEUNIT = 1 shl LIGHTSCALESHIFT;
  HLL_MAXLIGHTSCALE = MAXLIGHTSCALE * 64;

  MAXLIGHTZ = 128;
  LIGHTZSHIFT = 20;

  HLL_MAXLIGHTZ = MAXLIGHTZ * 64; // Hi resolution light level for z depth
  HLL_LIGHTSCALESHIFT = 3;
  HLL_ZDISTANCESHIFT = 14;

// Colormap constants
// Number of diminishing brightness levels.
// There a 0-31, i.e. 32 LUT in the COLORMAP lump.
// Index of the special effects (INVUL inverse) map.
  INVERSECOLORMAP = 32;

  DISTMAP = 2;

//==============================================================================
//
// R_AddPointToBox
//
//==============================================================================

type
  scalelight_t = array[0..LIGHTLEVELS - 1, 0..MAXLIGHTSCALE - 1] of PByteArray;
  Pscalelight_t = ^scalelight_t;

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
{$ELSE}
{$ENDIF}

type
  zlight_t = array[0..LIGHTLEVELS - 1, 0..MAXLIGHTZ - 1] of PByteArray;
  Pzlight_t = ^zlight_t;

{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
{$ELSE}
{$ENDIF}

// UNUSED.
// The finetangentgent[angle+FINEANGLES/4] table
// holds the fixed_t tangent values for view angles,
// ranging from MININT to 0 to MAXINT.
// fixed_t    finetangent[FINEANGLES/2];

// fixed_t    finesine[5*FINEANGLES/4];
// fixed_t*    finecosine = &finesine[FINEANGLES/4]; // JVAL -> moved to tables.pas

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererMain = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // issue #277: the former unit variable first (same address)
      // increment every time a check is made
      validcount: integer = 1;
      monitor_relative_aspect: Double = 1.0;
    class var
      // issue #277: the former unit variables first, in their order (same addresses)
      forcecolormaps: boolean;
{$IF DEFINED(HEXEN)}
      useclassicfuzzeffect: boolean;
{$ELSEIF DEFINED(STRIFE)}
{$ELSE}
      use32bitfuzzeffect: boolean;
{$ENDIF}
      diher8bittransparency: boolean;
      // Blocky mode, has default, 0 = high, 1 = normal
      screenblocks: integer;  // has default
{$IFNDEF OPENGL}
      basebatchcolfunc: PProcedure;
      batchcolfunc: PProcedure;
{$ENDIF}
{$IFNDEF OPENGL}
{$IF DEFINED(HEXEN)}
{$ELSEIF DEFINED(STRIFE)}
      batchfuzzcolfunc1: PProcedure;
      batchfuzzcolfunc2: PProcedure;
{$ENDIF}
{$ENDIF}
{$IFNDEF OPENGL}
{$IF DEFINED(HEXEN)}
{$ELSEIF DEFINED(STRIFE)}
{$ELSE}
      batchfuzzcolfunc: PProcedure;
{$ENDIF}
{$ENDIF}
{$IFNDEF OPENGL}
      batchlightcolfunc: PProcedure;
      batchwhitelightcolfunc: PProcedure;
      batchredlightcolfunc: PProcedure;
      batchgreenlightcolfunc: PProcedure;
      batchbluelightcolfunc: PProcedure;
      batchyellowlightcolfunc: PProcedure;
      batchtranscolfunc: PProcedure;
{$ENDIF}
{$IFNDEF OPENGL}
{$IFDEF STRIFE}
      batchfuzztranscolfunc: PProcedure;
{$ENDIF}
{$ENDIF}
{$IFNDEF OPENGL}
      batchtaveragecolfunc: PProcedure;
      batchtalphacolfunc: PProcedure;
      batchaddcolfunc: PProcedure;
      batchsubtractcolfunc: PProcedure;
      // JVAL: Multithreading sprite funcs
      basebatchcolfunc_mt: spritefunc_t;
      batchcolfunc_mt: spritefunc_t;
      batchtaveragecolfunc_mt: spritefunc_t;
      batchtalphacolfunc_mt: spritefunc_t;
      batchaddcolfunc_mt: spritefunc_t;
      batchsubtractcolfunc_mt: spritefunc_t;
      maskedcolfunc_mt: spritefunc_t;
      colfunc_mt: spritefunc_t;
      averagecolfunc_mt: spritefunc_t;
      alphacolfunc_mt: spritefunc_t;
      addcolfunc_mt: spritefunc_t;
      addcolfunc_smallstep_mt: spritefunc_t;
      subtractcolfunc_mt: spritefunc_t;
      colfunc: PProcedure;
      wallcolfunc: PProcedure;
      basewallcolfunc: PProcedure;
      tallwallcolfunc: PProcedure;
      skycolfunc: PProcedure;
      transcolfunc: PProcedure;
{$ENDIF}
{$IFNDEF OPENGL}
{$IFDEF STRIFE}
      fuzztranscolfunc: PProcedure;
{$ENDIF}
{$ENDIF}
{$IFNDEF OPENGL}
      averagecolfunc: PProcedure;
      alphacolfunc: PProcedure;
      addcolfunc: PProcedure;
      addcolfunc_smallstep: PProcedure;
      subtractcolfunc: PProcedure;
      maskedcolfunc: PProcedure;
      maskedcolfunc2: PProcedure; // For hi res textures
{$ENDIF}
{$IFNDEF OPENGL}
{$IFDEF STRIFE}
      fuzzcolfunc1: PProcedure;
      fuzzcolfunc2: PProcedure;
{$ENDIF}
{$ENDIF}
{$IFNDEF OPENGL}
{$IFDEF STRIFE}
{$ELSE}
      fuzzcolfunc: PProcedure;
{$ENDIF}
{$ENDIF}
{$IFNDEF OPENGL}
      lightcolfunc: PProcedure;
      whitelightcolfunc: PProcedure;
      redlightcolfunc: PProcedure;
      greenlightcolfunc: PProcedure;
      bluelightcolfunc: PProcedure;
      yellowlightcolfunc: PProcedure;
      spanfunc: PProcedure;
      basespanfunc: PProcedure;
      ripplespanfunc: PProcedure;
      // JVAL: Slopes
      slopefunc: PProcedure;
      baseslopefunc: PProcedure;
      rippleslopefunc: PProcedure;
      // JVAL: Multithreading flats
      spanfuncMT: PPointerParmProcedure;
      basespanfuncMT: PPointerParmProcedure;
      ripplespanfuncMT: PPointerParmProcedure;
      slopefuncMT: PPointerParmProcedure;
      baseslopefuncMT: PPointerParmProcedure;
      rippleslopefuncMT: PPointerParmProcedure;
{$ENDIF}
      centerxfrac: fixed_t;
      centeryfrac: fixed_t;
      centerxshift: fixed_t;
      viewx: fixed_t;
      viewy: fixed_t;
      viewz: fixed_t;
      viewangle: angle_t;
      shiftangle: byte;
      viewcos: fixed_t;
      viewsin: fixed_t;
{$IFNDEF OPENGL}
      // for precise plane drawing in hi-res
      dviewsin, dviewcos: Double;
      planerelativeaspect: Double;
{$ENDIF}
      projection: fixed_t;
      projectiony: fixed_t; // JVAL For correct aspect
      centerx: integer;
      centery: integer;
{$IFDEF HEXEN}
      skytopy: integer;
{$ENDIF}
      fixedcolormap: PByteArray;
      fixedcolormapnum: integer;
      // bumped light from gun blasts
      extralight: integer;
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
      def_scalelight: scalelight_t;
{$ENDIF}
      fog_scalelight: scalelight_t; // JVAL: Mars fog sectors
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
      scalelight: scalelight_t;
{$ENDIF}
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
{$ELSE}
      scalelight: Pscalelight_t;
{$ENDIF}
      scalelightlevels: array[0..LIGHTLEVELS - 1, 0..HLL_MAXLIGHTSCALE - 1] of fixed_t;
      scalelightfixed: array[0..MAXLIGHTSCALE - 1] of PByteArray;
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
      def_zlight: zlight_t;
{$ENDIF}
      fog_zlight: zlight_t;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
      zlight: zlight_t;
{$ENDIF}
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
{$ELSE}
      zlight: Pzlight_t;
{$ENDIF}
      renderlightscale: integer;
      zlightlevels: array[0..LIGHTLEVELS - 1, 0..HLL_MAXLIGHTZ - 1] of fixed_t;
      viewplayer: Pplayer_t;
      // The viewangletox[viewangle + FINEANGLES/4] lookup
      // maps the visible view angles to screen X coordinates,
      // flattening the arc to a flat projection plane.
      // There will be many angles mapped to the same X.
      viewangletox: array[0..FINEANGLES div 2 - 1] of integer;
      // The xtoviewangleangle[] table maps a screen pixel
      // to the lowest viewangle that maps back to x ranges
      // from clipangle to -clipangle.
      xtoviewangle: array[0..MAXWIDTH] of angle_t;
      //
      // precalculated math tables
      //
      clipangle: angle_t;
      linecount: integer;
      loopcount: integer;
      viewangleoffset: angle_t; // Net drone angle
      setsizeneeded: boolean;
      fov: fixed_t; // JVAL: 3d Floors (Made global - moved from R_InitTextureMapping)
{$IFNDEF OPENGL}
      xfocallen: float; // JVAL: Slopes
{$ENDIF}
      rendervalidcount: integer; // Don't bother reseting this // version 205
      // the pitch of the OpenGL view, declared in both programs (issue #252): last, so that the layout of the
      // variables before it is the one of the software program
      viewpitch: integer;
      absviewpitch: integer;
  public
    //==============================================================================
    // R_ApplyColormap
    //
    // Utility functions.
    //
    //==============================================================================
    /// <summary>Maps ACount pixels of a screen with a row of the colormap</summary>
    class procedure R_ApplyColormap(const AOfs, ACount: integer; const AScrn: integer; const ACmap: integer); static;
    //==============================================================================
    //
    // R_PointOnSide
    //
    //==============================================================================
    /// <summary>True when the point is on the back side of the partition of the node</summary>
    class function R_PointOnSide(const AX: fixed_t; const AY: fixed_t; const ANode: Pnode_t): boolean; static;
{$IFDEF DOOM}
    //==============================================================================
    //
    // R_PointOnSideVanilla
    //
    //==============================================================================
    /// <summary>As R_PointOnSide on the nodes of the old engine (old demos)</summary>
    class function R_PointOnSideVanilla(const AX: fixed_t; const AY: fixed_t; const ANode: Pvanillanode_t): boolean; static;
{$ENDIF}
    //==============================================================================
    //
    // R_PointOnSegSide
    //
    //==============================================================================
    /// <summary>True when the point is on the back side of the seg</summary>
    class function R_PointOnSegSide(AX: fixed_t; AY: fixed_t; ALine: Pseg_t): boolean; static;
    //==============================================================================
    //
    // R_PointOnLineSide
    //
    //==============================================================================
    /// <summary>True when the point is on the back side of the line</summary>
    class function R_PointOnLineSide(AX: fixed_t; AY: fixed_t; ALine: Pline_t): boolean; static;
    //==============================================================================
    //
    // R_PointToAngle
    //
    //==============================================================================
    /// <summary>Angle of a point seen from the view point</summary>
    class function R_PointToAngle(AX: fixed_t; AY: fixed_t): angle_t; static;
    //==============================================================================
    //
    // R_PointToAngleEx
    //
    //==============================================================================
    /// <summary>As R_PointToAngle, more precise</summary>
    class function R_PointToAngleEx(AX: fixed_t; AY: fixed_t): angle_t; static;
    //==============================================================================
    //
    // R_PointToAngle2
    //
    //==============================================================================
    /// <summary>Angle of the second point seen from the first</summary>
    class function R_PointToAngle2(const AX1: fixed_t; const AY1: fixed_t; const AX2: fixed_t; const AY2: fixed_t): angle_t; static;
    //==============================================================================
    //
    // R_PointToDist
    //
    //==============================================================================
    /// <summary>Distance of a point from the view point</summary>
    class function R_PointToDist(const AX: fixed_t; const AY: fixed_t): fixed_t; static;
    //==============================================================================
    //
    // R_PointInSubsectorClassic
    //
    //==============================================================================
    /// <summary>Subsector of a point, walking the BSP</summary>
    class function R_PointInSubsectorClassic(const AX: fixed_t; const AY: fixed_t): Psubsector_t; static;
    //==============================================================================
    //
    // R_PointInSubsector
    //
    //==============================================================================
    /// <summary>Subsector of a point, with the precalculated grid when it answers</summary>
    class function R_PointInSubsector(const AX: fixed_t; const AY: fixed_t): Psubsector_t; static;
    //==============================================================================
    // R_RenderPlayerView
    //
    // REFRESH - the actual rendering functions.
    //
    // Called by G_Drawer.
    //
    //==============================================================================
    /// <summary>Draws the view of a player</summary>
    class procedure R_RenderPlayerView(APlayer: Pplayer_t); static;
    //==============================================================================
    //
    // R_ConfigureLightTables
    //
    //==============================================================================
    /// <summary>Takes the calculator of the light tables</summary>
    class procedure R_ConfigureLightTables(const ACalculator: ILightTableCalculator); static;
    //==============================================================================
    //
    // R_ConfigureTextureMapping
    //
    //==============================================================================
    /// <summary>Takes the builder of the column to angle tables</summary>
    class procedure R_ConfigureTextureMapping(const ABuilder: IRendererTextureMappingBuilder); static;
    //==============================================================================
    //
    // R_ConfigureViewTables
    //
    //==============================================================================
    /// <summary>Takes the calculator of the tables of the view size</summary>
    class procedure R_ConfigureViewTables(const ATables: IRendererViewTables); static;
    //==============================================================================
    //
    // R_ConfigureMenuThumbnail
    //
    //==============================================================================
    /// <summary>Takes the builder of the thumbnail of the savegames</summary>
    class procedure R_ConfigureMenuThumbnail(const ABuilder: IImagingThumbnailBuilder); static;
    //==============================================================================
    // R_Init
    //
    // Called by startup code.
    //
    //==============================================================================
    /// <summary>Initializes the renderer</summary>
    class procedure R_Init; static;
    //==============================================================================
    //
    // R_ShutDown
    //
    //==============================================================================
    /// <summary>Frees what the renderer allocated</summary>
    class procedure R_ShutDown; static;
{$IFNDEF OPENGL}
    //==============================================================================
    //
    // R_ConfigureDynamicLights
    //
    // The lights of the level (IdTech1\DynLights): R_Init reads the lumps, R_ShutDown forgets them.
    // The composition root calls it; without it R_Init stops with I_Error
    //
    //==============================================================================
    /// <summary>Takes the cache of the dynamic lights</summary>
    class procedure R_ConfigureDynamicLights(const ACache: IDynLightRenderCache); static;
{$ENDIF}
    //==============================================================================
    // R_SetViewSize
    //
    // Called by M_Responder.
    //
    //==============================================================================
    /// <summary>Marks the view size to be recalculated at the next frame</summary>
    class procedure R_SetViewSize; static;
    //==============================================================================
    //
    // R_ExecuteSetViewSize
    //
    //==============================================================================
    /// <summary>Recalculates the view and its tables</summary>
    class procedure R_ExecuteSetViewSize; static;
    //==============================================================================
    //
    // R_SetViewAngleOffset
    //
    //==============================================================================
    /// <summary>Angle of the drone view of a net game</summary>
    class procedure R_SetViewAngleOffset(const AAngle: angle_t); static;
    //==============================================================================
    //
    // R_FullStOn
    //
    //==============================================================================
    /// <summary>True with the full status bar</summary>
    class function R_FullStOn: boolean; static;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    //==============================================================================
    //
    // R_StOff
    //
    //==============================================================================
    /// <summary>True with no status bar</summary>
    class function R_StOff: boolean; static;
{$ENDIF}
    //==============================================================================
    //
    // R_GetColormapLightLevel
    //
    //==============================================================================
    /// <summary>Light of a colormap row as a fixed point number, -1 without one</summary>
    class function R_GetColormapLightLevel(const ACmap: PByteArray): fixed_t; static;
    //==============================================================================
    //
    // R_GetColormap32
    //
    //==============================================================================
    /// <summary>The 32 bit colours of a colormap row</summary>
    class function R_GetColormap32(const ACmap: PByteArray): PLongWordArray; static;
{$IFNDEF OPENGL}
    //==============================================================================
    //
    // R_SetPalette64
    //
    //==============================================================================
    /// <summary>Uses the 64 bit palette in the low detail modes</summary>
    class procedure R_SetPalette64; static;
{$ENDIF}
    //==============================================================================
    //
    // R_Ticker
    //
    //==============================================================================
    /// <summary>Per tic update of the renderer</summary>
    class procedure R_Ticker; static;
{$IFNDEF OPENGL}
    //==============================================================================
    //
    // R_SetRenderingFunctions
    //
    //==============================================================================
    /// <summary>Chooses the drawing routines for the detail level</summary>
    class procedure R_SetRenderingFunctions; static;
{$ENDIF}
    //==============================================================================
    //
    // R_ConfigureNetGame
    // The network, given by the composition root
    //
    //==============================================================================
    /// <summary>Takes the network</summary>
    class procedure R_ConfigureNetGame(const ANetGame: IEngineNetGame); static;
  end;

implementation

uses
  DelphiDoom.Console.Numbers,
  Math,
  doomdata,
  c_cmds,
  d_net,
  mt_utils,
  mn_screenshot,
  DelphiDoom.Imaging.Types,
  DelphiDoom.Imaging.SaveThumbnail,
{$IFDEF OPENGL}
  gl_main,
  v_video,
{$ENDIF}
{$IFDEF HEXEN}
  g_game,
{$ENDIF}
  DelphiDoom.MathCore.Types,
  DelphiDoom.Renderer.Types,
  DelphiDoom.Engine.Renderer.Rules.Intf,
{$IFNDEF OPENGL}
  DelphiDoom.Engine.Renderer.FunctionTable,
{$ENDIF}
{$IFNDEF CPUX86}
  DelphiDoom.MathCore.X87Double,
  DelphiDoom.Renderer.X87,
{$ENDIF}
  m_misc,
{$IFDEF HEXEN}
  m_rnd,
  a_action,
{$ENDIF}
  p_setup,
{$IFDEF HEXEN}
  p_user,
  DelphiDoom.Engine.World.UserRules,
  DelphiDoom.Engine.World.PlayerArtifacts,
{$ENDIF}
   // JVAL: 3d floors
{$IFNDEF OPENGL}
  i_threads,
  i_video,
  i_system,
  DelphiDoom.Engine.Renderer.Parallel,
{$ELSE}
  i_system,
{$ENDIF}
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  r_colormaps,
{$ENDIF}
  r_aspect,
  r_draw,
  r_bsp,
  r_earthquake,
  r_things,
{$IFNDEF OPENGL}
  r_things_sortvissprites,
  r_dynlights,
  r_softlights,
{$ENDIF}
  r_plane,
  r_sky,
{$IFNDEF OPENGL}
  r_segs,
{$ENDIF}
  r_hires,
  r_camera,
  r_precalc,
  r_ripple,
{$IFNDEF OPENGL}
  r_cache_main,
  r_fake3d,
  r_trans8,
  r_voxels,
  r_3dfloors, // JVAL: 3d Floors
  r_slopes, // JVAL: Slopes
{$ENDIF}
  r_lights,
  r_intrpl,
{$IFDEF OPENGL}
  gl_render, // JVAL OPENGL
  gl_clipper,
  gl_tex,
{$ELSE}
  r_segs2,
  r_wall8,
  r_wall32,
  r_flat8,
  r_flat32,
  r_flat32_ripple,
  r_span,
  r_span32,
  r_span32_ripple,
{$IFDEF HEXEN}
  r_span32_fog,
  r_span32_fog_ripple,
{$ENDIF}
  r_column,
  r_tallcolumn,
  r_batchcolumn,
  r_col_l,
  r_col_ms,
  r_col_sk,
  r_col_fz,
  r_draw_average,
  r_draw_alpha,
  r_col_tr,
{$IFDEF HEXEN}
  r_col_fog,
  r_col_ms_fog,
{$ENDIF}
  r_draw_additive,
  r_draw_subtractive,
  r_depthbuffer,  // JVAL: 3d Floors
  r_zbuffer, // JVAL: version 205
  v_video,
{$ENDIF}
  r_subsectors,
  r_translations,
  v_data,
{$IF DEFINED(HERETIC)}
  sb_bar,
{$ELSEIF DEFINED(HEXEN)}
  sb_bar,
  w_sprite,
{$ELSE}
  st_stuff,
{$ENDIF}
  z_zone;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #247, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererMainLocal = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // given by the composition root
      r_netgame_ref: IEngineNetGame = nil;
      oldfocallength: fixed_t = -1;
      texture_mapping: IRendererTextureMappingBuilder = nil;
      view_tables: IRendererViewTables = nil;
      light_tables: ILightTableCalculator = nil;
      menu_thumbnails: IImagingThumbnailBuilder = nil;
      setblocks: integer = -1;
      olddetail: integer = -1;
      // given by the composition root (R_ConfigureDynamicLights)
      main_dynlights: IDynLightRenderCache = nil;
      oldlookdir16: integer = MAXINT;
      task_clearplanes: integer = -1;
      task_8bitlights: integer = -1;
      task_maskedstuff: integer = -1;
    class var
      // just for profiling purposes
      framecount: integer;
      pta_x, pta_y: fixed_t;
      pta_ret: angle_t;
  public
    class function R_NetGame: IEngineNetGame; static;
    class function R_PointOnSide32(const AX: fixed_t; const AY: fixed_t; const ANode: Pnode_t): boolean; static;
    class function R_PointOnSide64(const AX: fixed_t; const AY: fixed_t; const ANode: Pnode_t): boolean; static;
    class function R_PointOnSegSide32(AX: fixed_t; AY: fixed_t; ALine: Pseg_t): boolean; static;
    class function R_PointOnSegSide64(AX: fixed_t; AY: fixed_t; ALine: Pseg_t): boolean; static;
    class function R_PointOnLineSide32(AX: fixed_t; AY: fixed_t; ALine: Pline_t): boolean; static;
    class function R_PointOnLineSide64(AX: fixed_t; AY: fixed_t; ALine: Pline_t): boolean; static;
    class function R_PointToAngleEx1(AX: fixed_t; AY: fixed_t): angle_t; static;
    class procedure R_InitPointToAngle; static;
    class procedure R_InitTables; static;
    class procedure R_InitTextureMapping; static;
    class procedure R_MakeMenuThumbnail; static;
    class procedure R_InitLightTables; static;
    class procedure R_CmdZAxisShift(const AParm1: string = ''); static;
{$IFNDEF OPENGL}
    class procedure R_CmdUseFake3D(const AParm1: string = ''); static;
{$ENDIF}
    class procedure R_CmdDiher8bitTransparency(const AParm1: string = ''); static;
    class procedure R_CmdScreenWidth; static;
    class procedure R_CmdScreenHeight; static;
    class procedure R_CmdClearCache; static;
    class procedure R_CmdResetCache; static;
    class procedure R_SetupFrame(APlayer: Pplayer_t); static;
{$IFNDEF OPENGL}
    class procedure R_Fake3DPrepare(APlayer: Pplayer_t); static;
    class procedure R_MaskedStuffMT; static;
    class procedure R_DoRenderPlayerView8_MultiThread(APlayer: Pplayer_t); static;
    class procedure R_DoRenderPlayerView32_MultiThread(APlayer: Pplayer_t); static;
    class procedure R_DoRenderPlayerView_Parallel(APlayer: Pplayer_t); static;
{$ENDIF}
    class procedure R_DoRenderPlayerView_SingleThread(APlayer: Pplayer_t); static;
  end;

//==============================================================================
//
// R_ConfigureNetGame
//
//==============================================================================
class procedure TRendererMain.R_ConfigureNetGame(const ANetGame: IEngineNetGame);
begin
  TRendererMainLocal.r_netgame_ref := ANetGame;
end;

//==============================================================================
//
// R_NetGame
//
//==============================================================================
class function TRendererMainLocal.R_NetGame: IEngineNetGame;
begin
  if not Assigned(r_netgame_ref) then
    I_Error('R_ConfigureNetGame() was not called: the network is missing');
  result := r_netgame_ref;
end;

//==============================================================================
//
// R_ApplyColormap
//
//==============================================================================
class procedure TRendererMain.R_ApplyColormap(const AOfs, ACount: integer; const AScrn: integer; const ACmap: integer);
var
  LSrc: PByte;
  LCnt: integer;
  LColormap: PByteArray;
begin
  LSrc := PByte(TVideoDataRoutines.screens[AScrn]);
  inc(LSrc, AOfs);
  LCnt := ACount;
  LColormap := TRendererData.R_GameRules.BaseColormaps;
  LColormap := @LColormap[ACmap * 256];

  while LCnt > 0 do
  begin
    LSrc^ := LColormap[LSrc^];
    inc(LSrc);
    dec(LCnt);
  end;
end;

//==============================================================================
// R_PointOnSide32
//
// R_PointOnSide
// Traverse BSP (sub) tree,
//  check point against partition plane.
// Returns side 0 (front) or 1 (back).
//
//==============================================================================
class function TRendererMainLocal.R_PointOnSide32(const AX: fixed_t; const AY: fixed_t; const ANode: Pnode_t): boolean;
var
  LDx: fixed_t;
  LDy: fixed_t;
  LLeft: fixed_t;
  LRight: fixed_t;
begin
  if ANode.dx = 0 then
  begin
    if AX <= ANode.x then
      result := ANode.dy > 0
    else
      result := ANode.dy < 0;
    exit;
  end;

  if ANode.dy = 0 then
  begin
    if AY <= ANode.y then
      result := ANode.dx < 0
    else
      result := ANode.dx > 0;
    exit;
  end;

  LDx := AX - ANode.x;
  LDy := AY - ANode.y;

  // Try to quickly decide by looking at sign bits.
  if ((ANode.dy xor ANode.dx xor LDx xor LDy) and $80000000) <> 0 then
  begin
    result := ((ANode.dy xor LDx) and $80000000) <> 0;
    exit;
  end;

  LLeft := TEngineFixedRoutines.IntFixedMul(ANode.dy, LDx);
  LRight := TEngineFixedRoutines.FixedIntMul(LDy, ANode.dx);

  result := LRight >= LLeft;
end;

//==============================================================================
//
// R_PointOnSide64
//
//==============================================================================
class function TRendererMainLocal.R_PointOnSide64(const AX: fixed_t; const AY: fixed_t; const ANode: Pnode_t): boolean;
var
  LDx64: int64;
  LDy64: int64;
  LLeft64: int64;
  LRight64: int64;
begin
  if ANode.dx = 0 then
  begin
    if AX <= ANode.x then
      result := ANode.dy > 0
    else
      result := ANode.dy < 0;
    exit;
  end;

  if ANode.dy = 0 then
  begin
    if AY <= ANode.y then
      result := ANode.dx < 0
    else
      result := ANode.dx > 0;
    exit;
  end;

  LDx64 := int64(AX) - int64(ANode.x);
  LDy64 := int64(AY) - int64(ANode.y);

  LLeft64 := int64(ANode.dy div 256) * (LDx64 div 256);
  LRight64 := (LDy64 div 256) * int64(ANode.dx div 256);

  result := LRight64 >= LLeft64;
end;

//==============================================================================
//
// R_PointOnSide
//
//==============================================================================
class function TRendererMain.R_PointOnSide(const AX: fixed_t; const AY: fixed_t; const ANode: Pnode_t): boolean;
begin
  if TSetupBaseRoutines.largemap then
    result := TRendererMainLocal.R_PointOnSide64(AX, AY, ANode)
  else
    result := TRendererMainLocal.R_PointOnSide32(AX, AY, ANode);
end;

{$IFDEF DOOM}

//==============================================================================
//
// R_PointOnSideVanilla
//
//==============================================================================
class function TRendererMain.R_PointOnSideVanilla(const AX: fixed_t; const AY: fixed_t; const ANode: Pvanillanode_t): boolean;
var
  LDx: fixed_t;
  LDy: fixed_t;
  LLeft: fixed_t;
  LRight: fixed_t;
begin
  if ANode.dx = 0 then
  begin
    if AX <= ANode.x then
      result := ANode.dy > 0
    else
      result := ANode.dy < 0;
    exit;
  end;

  if ANode.dy = 0 then
  begin
    if AY <= ANode.y then
      result := ANode.dx < 0
    else
      result := ANode.dx > 0;
    exit;
  end;

  LDx := AX - ANode.x;
  LDy := AY - ANode.y;

  // Try to quickly decide by looking at sign bits.
  if ((ANode.dy xor ANode.dx xor LDx xor LDy) and $80000000) <> 0 then
  begin
    result := ((ANode.dy xor LDx) and $80000000) <> 0;
    exit;
  end;

  LLeft := TEngineFixedRoutines.IntFixedMul(ANode.dy, LDx);
  LRight := TEngineFixedRoutines.FixedIntMul(LDy, ANode.dx);

  result := LRight >= LLeft;
end;
{$ENDIF}

//==============================================================================
//
// R_PointOnSegSide32
//
//==============================================================================
class function TRendererMainLocal.R_PointOnSegSide32(AX: fixed_t; AY: fixed_t; ALine: Pseg_t): boolean;
var
  LLx: fixed_t;
  LLy: fixed_t;
  LLdx: fixed_t;
  LLdy: fixed_t;
  LDx: fixed_t;
  LDy: fixed_t;
  LLeft: fixed_t;
  LRight: fixed_t;
begin
  LLx := ALine.v1.x;
  LLy := ALine.v1.y;

  LLdx := ALine.v2.x - LLx;
  LLdy := ALine.v2.y - LLy;

  if LLdx = 0 then
  begin
    if AX <= LLx then
      result := LLdy > 0
    else
      result := LLdy < 0;
    exit;
  end;

  if LLdy = 0 then
  begin
    if AY <= LLy then
      result := LLdx < 0
    else
      result := LLdx > 0;
    exit;
  end;

  LDx := AX - LLx;
  LDy := AY - LLy;

  // Try to quickly decide by looking at sign bits.
  if ((LLdy xor LLdx xor LDx xor LDy) and $80000000) <> 0 then
  begin
    result := ((LLdy xor LDx) and $80000000) <> 0;
    exit;
  end;

  LLeft := TEngineFixedRoutines.IntFixedMul(LLdy, LDx);
  LRight := TEngineFixedRoutines.FixedIntMul(LDy, LLdx);

  result := LLeft <= LRight;
end;

//==============================================================================
//
// R_PointOnSegSide64
//
//==============================================================================
class function TRendererMainLocal.R_PointOnSegSide64(AX: fixed_t; AY: fixed_t; ALine: Pseg_t): boolean;
var
  LLx: fixed_t;
  LLy: fixed_t;
  LLdx: fixed_t;
  LLdy: fixed_t;
  LDx64: int64;
  LDy64: int64;
  LLeft64: int64;
  LRight64: int64;
begin
  LLx := ALine.v1.x;
  LLy := ALine.v1.y;

  LLdx := ALine.v2.x - LLx;
  LLdy := ALine.v2.y - LLy;

  if LLdx = 0 then
  begin
    if AX <= LLx then
      result := LLdy > 0
    else
      result := LLdy < 0;
    exit;
  end;

  if LLdy = 0 then
  begin
    if AY <= LLy then
      result := LLdx < 0
    else
      result := LLdx > 0;
    exit;
  end;

  LDx64 := int64(AX) - int64(LLx);
  LDy64 := int64(AY) - int64(LLy);

  LLeft64 := int64(LLdy div 256) * (LDx64 div 256);
  LRight64 := (LDy64 div 256) * int64(LLdx div 256);

  result := LLeft64 <= LRight64;
end;

//==============================================================================
//
// R_PointOnSegSide
//
//==============================================================================
class function TRendererMain.R_PointOnSegSide(AX: fixed_t; AY: fixed_t; ALine: Pseg_t): boolean;
begin
  if TSetupBaseRoutines.largemap then
    result := TRendererMainLocal.R_PointOnSegSide64(AX, AY, ALine)
  else
    result := TRendererMainLocal.R_PointOnSegSide32(AX, AY, ALine);
end;

//==============================================================================
//
// R_PointOnLineSide32
//
//==============================================================================
class function TRendererMainLocal.R_PointOnLineSide32(AX: fixed_t; AY: fixed_t; ALine: Pline_t): boolean;
var
  LLx: fixed_t;
  LLy: fixed_t;
  LLdx: fixed_t;
  LLdy: fixed_t;
  LDx: fixed_t;
  LDy: fixed_t;
  LLeft: fixed_t;
  LRight: fixed_t;
begin
  LLx := ALine.v1.x;
  LLy := ALine.v1.y;

  LLdx := ALine.v2.x - LLx;
  LLdy := ALine.v2.y - LLy;

  if LLdx = 0 then
  begin
    if AX <= LLx then
      result := LLdy > 0
    else
      result := LLdy < 0;
    exit;
  end;

  if LLdy = 0 then
  begin
    if AY <= LLy then
      result := LLdx < 0
    else
      result := LLdx > 0;
    exit;
  end;

  LDx := AX - LLx;
  LDy := AY - LLy;

  LLeft := TEngineFixedRoutines.IntFixedMul(LLdy, LDx);
  LRight := TEngineFixedRoutines.FixedIntMul(LDy, LLdx);

  result := LLeft <= LRight;
end;

//==============================================================================
//
// R_PointOnLineSide64
//
//==============================================================================
class function TRendererMainLocal.R_PointOnLineSide64(AX: fixed_t; AY: fixed_t; ALine: Pline_t): boolean;
var
  LLx: fixed_t;
  LLy: fixed_t;
  LLdx: fixed_t;
  LLdy: fixed_t;
  LDx64: int64;
  LDy64: int64;
  LLeft64: int64;
  LRight64: int64;
begin
  LLx := ALine.v1.x;
  LLy := ALine.v1.y;

  LLdx := ALine.v2.x - LLx;
  LLdy := ALine.v2.y - LLy;

  if LLdx = 0 then
  begin
    if AX <= LLx then
      result := LLdy > 0
    else
      result := LLdy < 0;
    exit;
  end;

  if LLdy = 0 then
  begin
    if AY <= LLy then
      result := LLdx < 0
    else
      result := LLdx > 0;
    exit;
  end;

  LDx64 := int64(AX) - int64(LLx);
  LDy64 := int64(AY) - int64(LLy);

  LLeft64 := int64(LLdy div 256) * (LDx64 div 256);
  LRight64 := (LDy64 div 256) * int64(LLdx div 256);

  result := LLeft64 <= LRight64;
end;

//==============================================================================
//
// R_PointOnLineSide
//
//==============================================================================
class function TRendererMain.R_PointOnLineSide(AX: fixed_t; AY: fixed_t; ALine: Pline_t): boolean;
begin
  if TSetupBaseRoutines.largemap then
    result := TRendererMainLocal.R_PointOnLineSide64(AX, AY, ALine)
  else
    result := TRendererMainLocal.R_PointOnLineSide32(AX, AY, ALine)
end;

//==============================================================================
//
// R_PointToAngle
// To get a global angle from cartesian coordinates,
//  the coordinates are flipped until they are in
//  the first octant of the coordinate system, then
//  the y (<=x) is scaled and divided by x to get a
//  tangent (slope) value which is looked up in the
//  tantoangle[] table.
//
// JVAL  -> Calculates: result := round(683565275 * (arctan2(y, x)));
//
//==============================================================================
class function TRendererMain.R_PointToAngle(AX: fixed_t; AY: fixed_t): angle_t;
begin
  AX := AX - viewx;
  AY := AY - viewy;

  if (AX = 0) and (AY = 0) then
  begin
    result := 0;
    exit;
  end;

  if AX >= 0 then
  begin
    // x >=0
    if AY >= 0 then
    begin
      // y>= 0
      if AX > AY then
      begin
        // octant 0
        result := TEngineTableRoutines.tantoangle[TEngineTableRoutines.SlopeDiv(AY, AX)];
        exit;
      end
      else
      begin
        // octant 1
        result := ANG90 - 1 - TEngineTableRoutines.tantoangle[TEngineTableRoutines.SlopeDiv(AX, AY)];
        exit;
      end;
    end
    else
    begin
      // y<0
      AY := -AY;
      if AX > AY then
      begin
        // octant 8
        result := -TEngineTableRoutines.tantoangle[TEngineTableRoutines.SlopeDiv(AY, AX)];
        exit;
      end
      else
      begin
        // octant 7
        result := ANG270 + TEngineTableRoutines.tantoangle[TEngineTableRoutines.SlopeDiv(AX, AY)];
        exit;
      end;
    end;
  end
  else
  begin
    // x<0
    AX := -AX;
    if AY >= 0 then
    begin
      // y>= 0
      if AX > AY then
      begin
        // octant 3
        result := ANG180 - 1 - TEngineTableRoutines.tantoangle[TEngineTableRoutines.SlopeDiv(AY, AX)];
        exit;
      end
      else
      begin
        // octant 2
        result := ANG90 + TEngineTableRoutines.tantoangle[TEngineTableRoutines.SlopeDiv(AX, AY)];
        exit;
      end;
    end
    else
    begin
      // y<0
      AY := -AY;
      if AX > AY then
      begin
        // octant 4
        result := ANG180 + TEngineTableRoutines.tantoangle[TEngineTableRoutines.SlopeDiv(AY, AX)];
        exit;
      end
      else
      begin
        // octant 5
        result := ANG270 - 1 - TEngineTableRoutines.tantoangle[TEngineTableRoutines.SlopeDiv(AX, AY)];
        exit;
      end;
    end;
  end;

  result := 0;
end;

//==============================================================================
//
// R_PointToAngleEx1
//
//==============================================================================
class function TRendererMainLocal.R_PointToAngleEx1(AX: fixed_t; AY: fixed_t): angle_t;
begin
  if (AX = 0) and (AY = 0) then
  begin
    result := 0;
    exit;
  end;

  if AX >= 0 then
  begin
    // x >=0
    if AY >= 0 then
    begin
      // y>= 0
      if AX > AY then
      begin
        // octant 0
        result := TEngineTableRoutines.tantoangle_ex[TEngineTableRoutines.SlopeDivEx(AY, AX)];
        exit;
      end
      else
      begin
        // octant 1
        result := ANG90 - 1 - TEngineTableRoutines.tantoangle_ex[TEngineTableRoutines.SlopeDivEx(AX, AY)];
        exit;
      end;
    end
    else
    begin
      // y<0
      AY := -AY;
      if AX > AY then
      begin
        // octant 8
        result := -TEngineTableRoutines.tantoangle_ex[TEngineTableRoutines.SlopeDivEx(AY, AX)];
        exit;
      end
      else
      begin
        // octant 7
        result := ANG270 + TEngineTableRoutines.tantoangle_ex[TEngineTableRoutines.SlopeDivEx(AX, AY)];
        exit;
      end;
    end;
  end
  else
  begin
    // x<0
    AX := -AX;
    if AY >= 0 then
    begin
      // y>= 0
      if AX > AY then
      begin
        // octant 3
        result := ANG180 - 1 - TEngineTableRoutines.tantoangle_ex[TEngineTableRoutines.SlopeDivEx(AY, AX)];
        exit;
      end
      else
      begin
        // octant 2
        result := ANG90 + TEngineTableRoutines.tantoangle_ex[TEngineTableRoutines.SlopeDivEx(AX, AY)];
        exit;
      end;
    end
    else
    begin
      // y<0
      AY := -AY;
      if AX > AY then
      begin
        // octant 4
        result := ANG180 + TEngineTableRoutines.tantoangle_ex[TEngineTableRoutines.SlopeDivEx(AY, AX)];
        exit;
      end
      else
      begin
        // octant 5
        result := ANG270 - 1 - TEngineTableRoutines.tantoangle_ex[TEngineTableRoutines.SlopeDivEx(AX, AY)];
        exit;
      end;
    end;
  end;

  result := 0;
end;

//==============================================================================
//
// R_PointToAngleEx
//
//==============================================================================
class function TRendererMain.R_PointToAngleEx(AX: fixed_t; AY: fixed_t): angle_t;
begin
  AX := AX - viewx;
  AY := AY - viewy;

  if AX = TRendererMainLocal.pta_x then
    if AY = TRendererMainLocal.pta_y then
    begin
      Result := TRendererMainLocal.pta_ret;
      Exit;
    end;

  result := TRendererMainLocal.R_PointToAngleEx1(AX, AY);
  TRendererMainLocal.pta_x := AX;
  TRendererMainLocal.pta_y := AY;
  TRendererMainLocal.pta_ret := Result;
end;

//==============================================================================
//
// R_PointToAngle2
//
//==============================================================================
class function TRendererMain.R_PointToAngle2(const AX1: fixed_t; const AY1: fixed_t; const AX2: fixed_t; const AY2: fixed_t): angle_t;
begin
  result := R_PointToAngle(AX2 - AX1 + viewx, AY2 - AY1 + viewy);
end;

//==============================================================================
//
// R_PointToDist
//
//==============================================================================
class function TRendererMain.R_PointToDist(const AX: fixed_t; const AY: fixed_t): fixed_t;
var
  LAngle: integer;
  LDx: fixed_t;
  LDy: fixed_t;
  LTemp: fixed_t;
begin
  LDx := abs(AX - viewx);
  LDy := abs(AY - viewy);
  if LDx = 0 then
  begin
    result := LDy;
    exit;
  end;
  if LDy = 0 then
  begin
    result := LDx;
    exit;
  end;

  if LDy > LDx then
  begin
    LTemp := LDx;
    LDx := LDy;
    LDy := LTemp;
  end;

{$IFDEF FPC}
  LAngle := TDelphiRoutines._SHRW(TEngineTableRoutines.tantoangle[TEngineFixedRoutines.FixedDiv(LDy, LDx) shr DBITS], ANGLETOFINESHIFT);
{$ELSE}
  LAngle := TEngineTableRoutines.tantoangle[TEngineFixedRoutines.FixedDiv(LDy, LDx) shr DBITS] shr ANGLETOFINESHIFT;
{$ENDIF}

  result := TEngineFixedRoutines.FixedDiv(LDx, TEngineTableRoutines.finecosine[LAngle]);
end;

//==============================================================================
//
// R_InitPointToAngle
//
//==============================================================================
class procedure TRendererMainLocal.R_InitPointToAngle;
{var
  i: integer;
  t: angle_t;
  f: extended;}
begin
//
// slope (tangent) to angle lookup
//
{  for i := 0 to SLOPERANGE do
  begin
    f := arctan(i / SLOPERANGE) / (D_PI * 2);
    t := round(LongWord($ffffffff) * f);
    tantoangle[i] := t;
  end;}
end;

//==============================================================================
//
// R_InitTables
//
//==============================================================================
class procedure TRendererMainLocal.R_InitTables;
// JVAL: Caclulate tables constants
{var
  i: integer;
  a: extended;
  fv: extended;
  t: integer;}
begin              {
// viewangle tangent table
  for i := 0 to FINEANGLES div 2 - 1 do
  begin
    a := (i - FINEANGLES / 4 + 0.5) * D_PI * 2 / FINEANGLES;
    fv := FRACUNIT * tan(a);
    t := round(fv);
    finetangent[i] := t;
  end;

  // finesine table
  for i := 0 to 5 * FINEANGLES div 4 - 1 do
  begin
    // OPTIMIZE: mirror...
    a := (i + 0.5) * D_PI * 2 / FINEANGLES;
    t := round(FRACUNIT * sin(a));
    finesine[i] := t;
  end;              }

  TEngineTableRoutines.finecosine := Pfixed_tArray(@TEngineTableRoutines.finesine[FINEANGLES div 4]);
  TEngineTableRoutines.fixedcosine := Pfixed_tArray(@TEngineTableRoutines.fixedsine[FIXEDANGLES div 4]);
end;

//==============================================================================
//
// R_ConfigureViewTables
// The tables of the size of the view of IdTech1\Renderer, given by the composition root
//
//==============================================================================
class procedure TRendererMain.R_ConfigureViewTables(const ATables: IRendererViewTables);
begin
  TRendererMainLocal.view_tables := ATables;
end;

//==============================================================================
//
// R_ConfigureTextureMapping
// The builder of the tables of the view angles of IdTech1\Renderer, given by the composition root
//
//==============================================================================
class procedure TRendererMain.R_ConfigureTextureMapping(const ABuilder: IRendererTextureMappingBuilder);
begin
  TRendererMainLocal.texture_mapping := ABuilder;
end;

//==============================================================================
//
// R_InitTextureMapping
//
//==============================================================================
class procedure TRendererMainLocal.R_InitTextureMapping;
var
  LIndex: integer;
  LX: integer;
  LFocallength: fixed_t;
  LTangents: TArray<Integer>;
  LTables: TRendererTextureMapping;
begin
  // Use tangent table to generate viewangletox:
  //  viewangletox will give the next greatest x
  //  after the view angle.
  //
  // Calc focallength

// JVAL: Widescreen support
  if TRendererMain.monitor_relative_aspect = 1.0 then
    TRendererMain.fov := ANG90 shr ANGLETOFINESHIFT
  else
{$IFDEF CPUX86}
    TRendererMain.fov := round(arctan(TRendererMain.monitor_relative_aspect) * FINEANGLES / D_PI);
{$ELSE}
    // issue #40: the arc tangent, the product and the quotient have the 64 bits of mantissa of the 32 bit FPU
    TRendererMain.fov := TRendererX87.FieldOfView(TRendererMain.monitor_relative_aspect, FINEANGLES);
{$ENDIF}
  LFocallength := TEngineFixedRoutines.FixedDiv(TRendererMain.centerxfrac, TEngineTableRoutines.finetangent[FINEANGLES div 4 + TRendererMain.fov div 2]);

  if LFocallength = oldfocallength then
    exit;
  oldfocallength := LFocallength;

  if not Assigned(texture_mapping) then
    I_Error('R_InitTextureMapping(): R_ConfigureTextureMapping() was not called');

  SetLength(LTangents, FINEANGLES div 2);
  for LIndex := 0 to FINEANGLES div 2 - 1 do
    LTangents[LIndex] := TEngineTableRoutines.finetangent[LIndex];

  // The tables are built by TRendererTextureMappingBuilder; here they are copied to the
  //  arrays that the renderer reads.
  try
    LTables := texture_mapping.Build(LFocallength, TRendererMain.centerxfrac, TRendererDraw.viewwidth, LTangents);
  except
    on E: ERendererException do
      I_Error('%s', [E.Message]);
  end;

  for LIndex := 0 to FINEANGLES div 2 - 1 do
    TRendererMain.viewangletox[LIndex] := LTables.ViewAngleToX[LIndex];
  for LX := 0 to TRendererDraw.viewwidth do
    TRendererMain.xtoviewangle[LX] := LTables.XToViewAngle[LX];
  TRendererMain.clipangle := LTables.ClipAngle;
end;

//==============================================================================
//
// R_ConfigureLightTables
// The calculator of the light tables of Framework\Formati\Palette, given by the composition root
//
//==============================================================================
class procedure TRendererMain.R_ConfigureLightTables(const ACalculator: ILightTableCalculator);
begin
  TRendererMainLocal.light_tables := ACalculator;
end;

//==============================================================================
//
// R_ConfigureMenuThumbnail
// The builder of the thumbnails of the saved games of Framework\Formati\Imaging, given by
// the composition root
//
//==============================================================================
class procedure TRendererMain.R_ConfigureMenuThumbnail(const ABuilder: IImagingThumbnailBuilder);
begin
  TRendererMainLocal.menu_thumbnails := ABuilder;
end;

//==============================================================================
//
// R_MakeMenuThumbnail
// The thumbnail of the view that the menu shows and the savegame keeps
// (it was MN_ScreenShotFromBlitBuffer of mn_screenshot.pas)
//
//==============================================================================
class procedure TRendererMainLocal.R_MakeMenuThumbnail;
var
  LSettings: TImagingThumbnailSettings;
  LBuf: TArray<Byte>;
  LPalette: TImagingPixels;
begin
  if not Assigned(menu_thumbnails) then
    I_Error('R_MakeMenuThumbnail(): the thumbnails are not configured (ComposeEngine was not called)');

{$IFNDEF OPENGL}
  TVideoOutputRoutines.I_BlitBuffer;
{$ENDIF}
  SetLength(LBuf, TGameDefState.SCREENWIDTH * TGameDefState.SCREENHEIGHT * 4);
{$IFDEF OPENGL}
  TGlMainRoutines.I_ReadScreen32(Pointer(LBuf));
{$ELSE}
  TVideoOutputRoutines.I_ReadScreen32(Pointer(LBuf));
{$ENDIF}

  LSettings.ScreenWidth := TGameDefState.SCREENWIDTH;
  LSettings.ScreenHeight := TGameDefState.SCREENHEIGHT;
  LSettings.ViewX := TRendererDraw.viewwindowx;
  LSettings.ViewY := TRendererDraw.viewwindowy;
  LSettings.ViewWidth := TRendererDraw.viewwidth;
  LSettings.ViewHeight := TRendererDraw.viewheight;
  LSettings.Width := MN_SCREENSHOTWIDTH;
  LSettings.Height := MN_SCREENSHOTHEIGHT;
  LSettings.BottomUp :=
{$IFDEF OPENGL}True
{$ELSE}False
{$ENDIF};

  SetLength(LPalette, IMAGING_PALETTE_SIZE);
  Move(videopal, LPalette[0], SizeOf(videopal));

  TImagingSaveThumbnailFormat.Fill(TScreenshotMenuState.mn_screenshotbuffer,
    menu_thumbnails.Build(LSettings, Pointer(LBuf), LPalette));
  TScreenshotMenuState.mn_makescreenshot := false;
end;

//==============================================================================
//
// R_InitLightTables
// Only inits the zlight table,
//  because the scalelight table changes with view size.
//
//==============================================================================

class procedure TRendererMainLocal.R_InitLightTables;
var
  LIndex: integer;
  LColumn: integer;
  LLevel: integer;
  LLevelhi: integer;
  LConfig: TLightTableConfig;
  LZlightindex: TArray<Integer>;
  LZlighthires: TArray<Integer>;
  LZlighttable: Pzlight_t;
  LBasemap: PByteArray;
begin
  if not Assigned(light_tables) then
    I_Error('R_InitLightTables(): the light tables are not configured (ComposeEngine was not called)');

  LZlighttable := Pzlight_t(TRendererData.R_GameRules.BaseZLight);
  LBasemap := TRendererData.R_GameRules.BaseColormaps;

  // Calculate the light levels to use
  //  for each level / distance combination.
  LConfig := TLightTableConfig.Default;
  LZlightindex := light_tables.ZLight(LConfig);
  LZlighthires := light_tables.HiResZLight(LConfig);
  for LIndex := 0 to LIGHTLEVELS - 1 do
  begin
    for LColumn := 0 to MAXLIGHTZ - 1 do
    begin
      LLevel := LZlightindex[LIndex * MAXLIGHTZ + LColumn];
      LZlighttable[LIndex][LColumn] := @LBasemap[LLevel * 256];
      TRendererMain.fog_zlight[LIndex][LColumn] := @TRendererData.fog_colormaps[LLevel * 256];
    end;

    for LColumn := 0 to HLL_MAXLIGHTZ - 1 do
    begin
      LLevelhi := LZlighthires[LIndex * HLL_MAXLIGHTZ + LColumn];
      TRendererMain.zlightlevels[LIndex][LColumn] := LLevelhi;
    end;
  end;
end;

//
// R_SetViewSize
// Do not really change anything here,
//  because it might be in the middle of a refresh.
// The change will take effect next refresh.
//

//==============================================================================
//
// R_SetViewSize
//
//==============================================================================
class procedure TRendererMain.R_SetViewSize;
begin
  if not TRendererHires.allowlowdetails then
    if TRendererHires.detailLevel < DL_MEDIUM then
      TRendererHires.detailLevel := DL_MEDIUM;
  if not TRendererHires.allowhidetails then
    if TRendererHires.detailLevel > DL_NORMAL then
    begin
      if TRendererHires.allowlowdetails then
        TRendererHires.detailLevel := DL_LOWEST
      else
        TRendererHires.detailLevel := DL_MEDIUM;
    end;

  if (TRendererMainLocal.setblocks <> TRendererMain.screenblocks) or (TRendererHires.setdetail <> TRendererHires.detailLevel) then
  begin
    if TRendererHires.setdetail <> TRendererHires.detailLevel then
    begin
      TRendererHires.recalctables32needed := true;
    end;
    setsizeneeded := true;
    TRendererMainLocal.setblocks := TRendererMain.screenblocks;
    TRendererHires.setdetail := TRendererHires.detailLevel;
  end;
end;

{$IFNDEF OPENGL}

//==============================================================================
//
// R_SetPalette64
//
//==============================================================================
class procedure TRendererMain.R_SetPalette64;
begin
  if TRendererHires.setdetail in [DL_LOWEST, DL_LOW, DL_MEDIUM] then
    TVideoOutputRoutines.I_SetPalette64;
end;

//==============================================================================
//
// R_SetRenderingFunctions
//
//==============================================================================
class procedure TRendererMain.R_SetRenderingFunctions;
begin
  TEngineRendererFunctionTable.Apply(TRendererHires.setdetail);
  // issue #269: the span functions of the parallel frame follow the detail level and the flags
  if TEngineRendererParallel.Enabled then
    TEngineRendererParallel.CaptureSpanFunctions(TRendererHires.setdetail);
end;
{$ENDIF}

//==============================================================================
//
// R_ExecuteSetViewSize
//
//==============================================================================
class procedure TRendererMain.R_ExecuteSetViewSize;
var
  LIndex: integer;
  LColumn: integer;
  LLevel: integer;
  LScalelightindex: TArray<Integer>;
  LDimensions: TRendererViewDimensions;
  LFullviewheight: integer;
  LBlockbase: integer;
  LBlockdivisor: integer;
{$IFNDEF OPENGL}
  LSlopes: TRendererSlopeTables;
  LColumncosines: TArray<Integer>;
  LDistscales: TArray<Integer>;
{$ENDIF}
  LHighlightscale: TArray<Integer>;
  LRules: IRendererGameRules;
  LScaletable: Pscalelight_t;
  LBasemap: PByteArray;
begin
  setsizeneeded := false;

  if not Assigned(TRendererMainLocal.view_tables) then
    I_Error('R_ExecuteSetViewSize(): R_ConfigureViewTables() was not called');

  // The status bar of each game says how high the view is: the numbers are given to
  // TRendererViewTables, that does the arithmetic
  LRules := TRendererData.R_GameRules;
  LRules.ViewHeights(LFullviewheight, LBlockbase, LBlockdivisor);
  LDimensions := TRendererMainLocal.view_tables.Dimensions(TRendererMainLocal.setblocks, TGameDefState.SCREENWIDTH, TGameDefState.SCREENHEIGHT, LFullviewheight,
    LBlockbase, LBlockdivisor);
  TRendererDraw.scaledviewwidth := LDimensions.ScaledViewWidth;
  TRendererDraw.viewheight := LDimensions.ViewHeight;

  TRendererDraw.viewwidth := TRendererDraw.scaledviewwidth;
  centery := TRendererDraw.viewheight div 2;
  centerx := TRendererDraw.viewwidth div 2;
{$IFNDEF OPENGL}
  xfocallen := centerx / tan(fov * ANGLE_T_TO_RAD / 2); // JVAL: Slopes
{$ENDIF}

  centerxfrac := centerx * FRACUNIT;
  centeryfrac := centery * FRACUNIT;

// JVAL: Widescreen support
{$IFDEF CPUX86}
  monitor_relative_aspect := TRendererAspect.R_GetRelativeAspect
{$IFNDEF OPENGL} * TRendererFake3D.R_Fake3DAspectCorrection(viewplayer)
{$ENDIF};
  projection := Round(centerx / monitor_relative_aspect * FRACUNIT);
{$ELSE}
  // the same numbers as the 32 bit FPU (issue #40)
  monitor_relative_aspect :=
{$IFDEF OPENGL}TRendererAspect.R_GetRelativeAspect
{$ELSE}TX87Double.Multiply(TRendererAspect.R_GetRelativeAspect, TRendererFake3D.R_Fake3DAspectCorrection(viewplayer))
{$ENDIF};
  projection := TX87Double.RoundScaledQuotient(centerx, monitor_relative_aspect, FRACUNIT);
{$ENDIF}
  projectiony := (((TGameDefState.SCREENHEIGHT * centerx * 320) div 200) div TGameDefState.SCREENWIDTH * FRACUNIT); // JVAL for correct aspect

  if TRendererMainLocal.olddetail <> TRendererHires.setdetail then
  begin
    TRendererMainLocal.olddetail := TRendererHires.setdetail;
{$IFDEF OPENGL}
    TRendererHires.videomode := vm32bit;
{$ELSE}
    R_SetRenderingFunctions;
    R_SetPalette64;
{$ENDIF}
  end;

  TRendererDraw.R_InitBuffer(TRendererDraw.scaledviewwidth, TRendererDraw.viewheight);

  TRendererMainLocal.R_InitTextureMapping;

// psprite scales
// JVAL: Widescreen support
{$IFDEF CPUX86}
  TRendererThings.pspritescale := Round((centerx / monitor_relative_aspect * FRACUNIT) / 160);
{$ELSE}
  TRendererThings.pspritescale := TX87Double.RoundScaledQuotient(centerx, monitor_relative_aspect, FRACUNIT, 160);
{$ENDIF}
  TRendererThings.pspriteyscale := Round((((TGameDefState.SCREENHEIGHT * TRendererDraw.viewwidth) / TGameDefState.SCREENWIDTH) * FRACUNIT) / 200);
  TRendererThings.pspriteiscale := TEngineFixedRoutines.FixedDiv(FRACUNIT, TRendererThings.pspritescale);

  if TRendererAspect.excludewidescreenplayersprites then
    TRendererThings.pspritescalep := Round((centerx * FRACUNIT) / 160)
  else
{$IFDEF CPUX86}
    TRendererThings.pspritescalep := Round((centerx / TRendererAspect.R_GetRelativeAspect * FRACUNIT) / 160);
{$ELSE}
    TRendererThings.pspritescalep := TX87Double.RoundScaledQuotient(centerx, TRendererAspect.R_GetRelativeAspect, FRACUNIT, 160);
{$ENDIF}
  TRendererThings.pspriteiscalep := TEngineFixedRoutines.FixedDiv(FRACUNIT, TRendererThings.pspritescalep);

  // thing clipping
  for LIndex := 0 to TRendererDraw.viewwidth - 1 do
    TRendererThings.screenheightarray[LIndex] := TRendererDraw.viewheight;

{$IFNDEF OPENGL}
  // planes: the tables are made by TRendererViewTables
  LSlopes := TRendererMainLocal.view_tables.Slopes(projectiony, centeryfrac, TRendererDraw.viewheight);
  for LIndex := 0 to TRendererDraw.viewheight - 1 do
  begin
    TRendererPlane.yslope[LIndex] := LSlopes.YSlope[LIndex]; // JVAL for correct aspect
    TRendererPlane.slyslope[LIndex] := LSlopes.LightYSlope[LIndex]; // JVAL: 20200430 - For slope lightmap
  end;

  SetLength(LColumncosines, TRendererDraw.viewwidth);
  for LIndex := 0 to TRendererDraw.viewwidth - 1 do
    LColumncosines[LIndex] := TEngineTableRoutines.fixedcosine[xtoviewangle[LIndex] div FRACUNIT];
  LDistscales := TRendererMainLocal.view_tables.DistanceScales(LColumncosines);
  for LIndex := 0 to TRendererDraw.viewwidth - 1 do
    TRendererPlane.distscale[LIndex] := LDistscales[LIndex];
{$ENDIF}

  // Calculate the light levels to use
  //  for each level / scale combination.
  LScalelightindex := TRendererMainLocal.light_tables.ScaleLight(TLightTableConfig.Default, TRendererDraw.viewwidth, TGameDefState.SCREENWIDTH);
  LScaletable := Pscalelight_t(LRules.BaseScaleLight);
  LBasemap := LRules.BaseColormaps;
  for LIndex := 0 to LIGHTLEVELS - 1 do
  begin
    for LColumn := 0 to MAXLIGHTSCALE - 1 do
    begin
      LLevel := LScalelightindex[LIndex * MAXLIGHTSCALE + LColumn];
      LScaletable[LIndex][LColumn] := @LBasemap[LLevel * 256];
      fog_scalelight[LIndex][LColumn] := @TRendererData.fog_colormaps[LLevel * 256];
    end;
  end;

  if TRendererHires.setdetail >= DL_NORMAL then
  begin
    LHighlightscale := TRendererMainLocal.view_tables.LightLevels(LIGHTLEVELS, HLL_MAXLIGHTSCALE, TRendererDraw.viewwidth, TGameDefState.SCREENWIDTH,
      TRendererData.R_RendererProfile.DoomLightLevelColumns);
    for LIndex := 0 to LIGHTLEVELS - 1 do
      for LColumn := 0 to HLL_MAXLIGHTSCALE - 1 do
        scalelightlevels[LIndex][LColumn] := LHighlightscale[LIndex * HLL_MAXLIGHTSCALE + LColumn];
  end;

  LRules.RecalcColormaps;
end;

//==============================================================================
//
// R_CmdZAxisShift
//
//==============================================================================
class procedure TRendererMainLocal.R_CmdZAxisShift(const AParm1: string = '');
var
  LNewz: boolean;
begin
  if AParm1 = '' then
  begin
    TDelphiRoutines.printf('Current setting: zaxisshift = %s.'#13#10, [TMiscState.truefalseStrings[TGameDefState.zaxisshift]]);
    exit;
  end;

  LNewz := TConsoleNumbers.EvaluateBoolean(AParm1, TGameDefState.zaxisshift);
  if LNewz <> TGameDefState.zaxisshift then
  begin
    TGameDefState.zaxisshift := LNewz;
    TRendererMain.setsizeneeded := true;
  end;
  R_CmdZAxisShift;
end;

{$IFNDEF OPENGL}

//==============================================================================
//
// R_CmdUseFake3D
//
//==============================================================================
class procedure TRendererMainLocal.R_CmdUseFake3D(const AParm1: string = '');
var
  LNewf: boolean;
begin
  if AParm1 = '' then
  begin
    TDelphiRoutines.printf('Current setting: usefake3d = %s.'#13#10, [TMiscState.truefalseStrings[TRendererFake3D.usefake3d]]);
    exit;
  end;

  LNewf := TConsoleNumbers.EvaluateBoolean(AParm1, TRendererFake3D.usefake3d);
  if LNewf <> TRendererFake3D.usefake3d then
  begin
    TRendererFake3D.usefake3d := LNewf;
    R_InitTextureMapping;
    TRendererMain.setsizeneeded := true;
  end;
  R_CmdUseFake3D;
end;
{$ENDIF}

//==============================================================================
//
// R_CmdDiher8bitTransparency
//
//==============================================================================
class procedure TRendererMainLocal.R_CmdDiher8bitTransparency(const AParm1: string = '');
var
  LNewdih: boolean;
begin
  if AParm1 = '' then
  begin
    TDelphiRoutines.printf('Current setting: diher8bittransparency = %s.'#13#10, [TMiscState.truefalseStrings[TRendererMain.diher8bittransparency]]);
    exit;
  end;

  LNewdih := TConsoleNumbers.EvaluateBoolean(AParm1, TRendererMain.diher8bittransparency);
  if LNewdih <> TRendererMain.diher8bittransparency then
  begin
    TRendererMain.diher8bittransparency := LNewdih;
{$IFNDEF OPENGL}
    TRendererMain.R_SetRenderingFunctions;
{$ENDIF}
  end;
  R_CmdDiher8bitTransparency;
end;

//==============================================================================
//
// R_CmdScreenWidth
//
//==============================================================================
class procedure TRendererMainLocal.R_CmdScreenWidth;
begin
{$IFDEF OPENGL}
  TDelphiRoutines.printf('ScreenWidth = %d.'#13#10, [TGameDefState.SCREENWIDTH]);
{$ELSE}
  TDelphiRoutines.printf('ScreenWidth = %d.'#13#10, [TGameDefState.WINDOWWIDTH]);
{$ENDIF}
end;

//==============================================================================
//
// R_CmdScreenHeight
//
//==============================================================================
class procedure TRendererMainLocal.R_CmdScreenHeight;
begin
{$IFDEF OPENGL}
  TDelphiRoutines.printf('ScreenHeight = %d.'#13#10, [TGameDefState.SCREENHEIGHT]);
{$ELSE}
  TDelphiRoutines.printf('ScreenHeight = %d.'#13#10, [TGameDefState.WINDOWHEIGHT]);
{$ENDIF}
end;

//==============================================================================
//
// R_CmdClearCache
//
//==============================================================================
class procedure TRendererMainLocal.R_CmdClearCache;
begin
{$IFDEF OPENGL}
  TGlTextureRoutines.gld_ClearTextureMemory;
{$ELSE}
  TRendererCacheMain.R_Clear32Cache;
{$ENDIF}
  TZoneRoutines.Z_FreeTags(PU_CACHE, PU_CACHE);
  TDelphiRoutines.printf('Texture cache clear'#13#10);
end;

//==============================================================================
//
// R_CmdResetCache
//
//==============================================================================
class procedure TRendererMainLocal.R_CmdResetCache;
begin
{$IFNDEF OPENGL}
  TRendererCacheMain.R_Reset32Cache;
{$ENDIF}
  TZoneRoutines.Z_FreeTags(PU_CACHE, PU_CACHE);
  TDelphiRoutines.printf('Texture cache reset'#13#10);
end;

{$IFNDEF OPENGL}

//==============================================================================
//
// R_ConfigureDynamicLights
//
//==============================================================================
class procedure TRendererMain.R_ConfigureDynamicLights(const ACache: IDynLightRenderCache);
begin
  TRendererMainLocal.main_dynlights := ACache;
end;
{$ENDIF}

//==============================================================================
//
// R_Init
//
//==============================================================================
class procedure TRendererMain.R_Init;
begin
{$IFNDEF OPENGL}
  TDelphiRoutines.printf('R_Init32Cache'#13#10);
  TRendererCacheMain.R_Init32Cache;
  TDelphiRoutines.printf('R_InitFake3D'#13#10);
  TRendererFake3D.R_InitFake3D;
{$ENDIF}
  TDelphiRoutines.printf('R_InitAspect'#13#10);
  TRendererAspect.R_InitAspect;
  TDelphiRoutines.printf('R_InitData'#13#10);
  TRendererData.R_InitData;
  TRendererData.R_GameRules.InitCustomColormaps;
  TDelphiRoutines.printf('R_InitRippleEffects'#13#10);
  TRendererRipple.R_InitRippleEffects;
  TDelphiRoutines.printf('R_InitInterpolations'#13#10);
  TRendererInterpolation.R_InitInterpolations;
  TDelphiRoutines.printf('R_InitPointToAngle'#13#10);
  TRendererMainLocal.R_InitPointToAngle;
  TDelphiRoutines.printf('R_InitTables'#13#10);
  TRendererMainLocal.R_InitTables;
  TDelphiRoutines.printf('R_SetViewSize'#13#10);
  // viewwidth / viewheight / detailLevel are set by the defaults
  R_SetViewSize;
  TDelphiRoutines.printf('R_InitPlanes'#13#10);
  TRendererPlane.R_InitPlanes;
  TDelphiRoutines.printf('R_InitLightTables'#13#10);
  TRendererMainLocal.R_InitLightTables;
  TDelphiRoutines.printf('R_InitSkyMap'#13#10);
  TRendererSky.R_InitSkyMap;
  TDelphiRoutines.printf('R_InitTranslationsTables'#13#10);
  TRendererDraw.R_InitTranslationTables;
  TDelphiRoutines.printf('R_InitTranslations'#13#10);
  TRendererTranslations.R_InitTranslations;
{$IFNDEF OPENGL}
  TDelphiRoutines.printf('R_InitTransparency8Tables'#13#10);
  TRendererTrans8.R_InitTransparency8Tables;
{$ENDIF}
  TDelphiRoutines.printf('R_InitPrecalc'#13#10);
  TRendererPrecalc.R_InitPrecalc;
{$IFNDEF OPENGL}
  TDelphiRoutines.printf('R_InitVoxels'#13#10);
  TRendererVoxels.R_InitVoxels;
  TDelphiRoutines.printf('R_InitWallsCache8'#13#10);
  TRendererWall8.R_InitWallsCache8;
  TDelphiRoutines.printf('R_InitWallsCache32'#13#10);
  TRendererWall32.R_InitWallsCache32;
  TDelphiRoutines.printf('R_InitFlatsCache8'#13#10);
  TRendererFlats8.R_InitFlatsCache8;
  TDelphiRoutines.printf('R_InitFlatsCache32'#13#10);
  TRendererFlats32.R_InitFlatsCache32;
  // issue #269: -renderparallel N, off without the option (no line on stdout then)
  TEngineRendererParallel.ConfigureFromCommandLine;
  TDelphiRoutines.printf('R_InitDepthBuffer'#13#10); // JVAL: 3d Floors
  TRendererDepthBuffer.R_InitDepthBuffer;
  TDelphiRoutines.printf('R_InitZBuffer'#13#10); // JVAL: version 205
  TRendererZBuffer.R_InitZBuffer;
  TDelphiRoutines.printf('R_InitDynamicLights'#13#10);
  if not Assigned(TRendererMainLocal.main_dynlights) then
    I_Error('R_InitDynamicLights(): the dynamic lights are not configured (ComposeEngine was not called)');
  if TRendererMainLocal.main_dynlights.Load(TRendererDynLights.gldefs_as_lightdef) then
    TRendererDynLights.lightdeflumppresent := true;
{$ENDIF}

  TRendererMainLocal.framecount := 0;

  TConsoleCommandRoutines.C_AddCmd('zaxisshift', @TRendererMainLocal.R_CmdZAxisShift);
{$IFNDEF OPENGL}
  TConsoleCommandRoutines.C_AddCmd('fake3d, usefake3d', @TRendererMainLocal.R_CmdUseFake3D);
{$ENDIF}
  TConsoleCommandRoutines.C_AddCmd('lowestres, lowestresolution', @TRendererHires.R_CmdLowestRes);
  TConsoleCommandRoutines.C_AddCmd('lowres, lowresolution', @TRendererHires.R_CmdLowRes);
  TConsoleCommandRoutines.C_AddCmd('mediumres, mediumresolution', @TRendererHires.R_CmdMediumRes);
  TConsoleCommandRoutines.C_AddCmd('normalres, normalresolution', @TRendererHires.R_CmdNormalRes);
  TConsoleCommandRoutines.C_AddCmd('hires, hiresolution', @TRendererHires.R_CmdHiRes);
  TConsoleCommandRoutines.C_AddCmd('ultrares, ultraresolution', @TRendererHires.R_CmdUltraRes);
  TConsoleCommandRoutines.C_AddCmd('detaillevel, displayresolution', @TRendererHires.R_CmdDetailLevel);
  TConsoleCommandRoutines.C_AddCmd('fullscreen', @TRendererHires.R_CmdFullScreen);
  TConsoleCommandRoutines.C_AddCmd('extremeflatfiltering', @TRendererHires.R_CmdExtremeflatfiltering);
  TConsoleCommandRoutines.C_AddCmd('32bittexturepaletteeffects, use32bittexturepaletteeffects', @TRendererHires.R_Cmd32bittexturepaletteeffects);
  TConsoleCommandRoutines.C_AddCmd('useexternaltextures', @TRendererHires.R_CmdUseExternalTextures);
  TRendererData.R_GameRules.AddFuzzCommand;
  TConsoleCommandRoutines.C_AddCmd('diher8bittransparency', @TRendererMainLocal.R_CmdDiher8bitTransparency);
  TConsoleCommandRoutines.C_AddCmd('lightboostfactor', @TRendererLights.R_CmdLightBoostFactor);
  TConsoleCommandRoutines.C_AddCmd('screenwidth', @TRendererMainLocal.R_CmdScreenWidth);
  TConsoleCommandRoutines.C_AddCmd('screenheight', @TRendererMainLocal.R_CmdScreenHeight);
  TConsoleCommandRoutines.C_AddCmd('clearcache, cleartexturecache', @TRendererMainLocal.R_CmdClearCache);
  TConsoleCommandRoutines.C_AddCmd('resetcache, resettexturecache', @TRendererMainLocal.R_CmdResetCache);
end;

//==============================================================================
//
// R_ShutDown
//
//==============================================================================
class procedure TRendererMain.R_ShutDown;
begin
  TDelphiRoutines.printf(#13#10 + 'R_ShutDownLightBoost');
  TRendererLights.R_ShutDownLightBoost;
{$IFNDEF OPENGL}
  TDelphiRoutines.printf(#13#10 + 'R_ShutDownLightTexture');
  TRendererSoftLights.R_ShutDownLightTexture;
  TDelphiRoutines.printf(#13#10 + 'R_ShutDownFake3D');
  TRendererFake3D.R_ShutDownFake3D;
  TDelphiRoutines.printf(#13#10 + 'R_ShutDown32Cache');
  TRendererCacheMain.R_ShutDown32Cache;
{$ENDIF}
  TDelphiRoutines.printf(#13#10 + 'R_ShutDownInterpolation');
  TRendererInterpolation.R_ResetInterpolationBuffer;
{$IFNDEF OPENGL}
  TDelphiRoutines.printf(#13#10 + 'R_FreeTransparency8Tables');
  TRendererTrans8.R_FreeTransparency8Tables;
{$ENDIF}
  TDelphiRoutines.printf('R_ShutDownTranslations'#13#10);
  TRendererTranslations.R_ShutDownTranslations;
  TDelphiRoutines.printf(#13#10 + 'R_ShutDownPrecalc');
  TRendererPrecalc.R_ShutDownPrecalc;
{$IFNDEF OPENGL}
  TDelphiRoutines.printf(#13#10 + 'R_ShutDownWallsCache8');
  TRendererWall8.R_ShutDownWallsCache8;
  TDelphiRoutines.printf(#13#10 + 'R_ShutDownWallsCache32');
  TRendererWall32.R_ShutDownWallsCache32;
  TDelphiRoutines.printf(#13#10 + 'R_ShutDownFlatsCache8');
  TRendererFlats8.R_ShutDownFlatsCache8;
  TDelphiRoutines.printf(#13#10 + 'R_ShutDownFlatsCache32');
  TRendererFlats32.R_ShutDownFlatsCache32;
{$ENDIF}
  TRendererData.R_GameRules.ShutDownCustomColormaps;
  TDelphiRoutines.printf(#13#10 + 'R_ShutDownSprites');
  TRendererThings.R_ShutDownSprites;
  TDelphiRoutines.printf(#13#10 + 'R_FreeMemory');
  TRendererData.R_FreeMemory;
{$IFNDEF OPENGL}
  TDelphiRoutines.printf(#13#10 + 'R_VoxelsDone');
  TRendererVoxels.R_VoxelsDone;
  TDelphiRoutines.printf(#13#10 + 'R_ShutDownDepthBuffer'); // JVAL: 3d Floors
  TRendererDepthBuffer.R_ShutDownDepthBuffer;
  TDelphiRoutines.printf(#13#10 + 'R_ShutDownZBuffer'); // JVAL: version 205
  TRendererZBuffer.R_ShutDownZBuffer;
  TDelphiRoutines.printf(#13#10 + 'R_DynamicLightsDone');
  if Assigned(TRendererMainLocal.main_dynlights) then
    TRendererMainLocal.main_dynlights.Clear;
  TRendererDynLights.R_FreeDynamicLightItems;
{$ENDIF}
{$IFDEF OPENGL}
  TDelphiRoutines.printf(#13#10 + 'R_ShutDownOpenGL');
  TGlRenderRoutines.R_ShutDownOpenGL;
{$ENDIF}
  TDelphiRoutines.printf(#13#10);
end;

//==============================================================================
// R_PointInSubsectorClassic
//
// R_PointInSubsector
//
//==============================================================================
class function TRendererMain.R_PointInSubsectorClassic(const AX: fixed_t; const AY: fixed_t): Psubsector_t;
var
  LNode: Pnode_t;
  LNodenum: Cardinal;
begin
  // single subsector is a special case
  if TSetupBaseRoutines.numnodes = 0 then
  begin
    result := @TSetupBaseRoutines.subsectors[0];
    exit;
  end;

  LNodenum := TSetupBaseRoutines.numnodes - 1;

  while LNodenum and NF_SUBSECTOR_V5 = 0 do
  begin
    LNode := @TSetupBaseRoutines.nodes[LNodenum];
    if R_PointOnSide(AX, AY, LNode) then
      LNodenum := LNode.children[1]
    else
      LNodenum := LNode.children[0]
  end;

  result := @TSetupBaseRoutines.subsectors[LNodenum and not NF_SUBSECTOR_V5]; // JVAL: glbsp
end;

//==============================================================================
//
// R_PointInSubsector
//
//==============================================================================
class function TRendererMain.R_PointInSubsector(const AX: fixed_t; const AY: fixed_t): Psubsector_t;
begin
  result := TRendererSubsectors.R_PointInSubsectorPrecalc(AX, AY);
  if not Assigned(result) then
    result := R_PointInSubSectorClassic(AX, AY);
end;

//==============================================================================
//
// R_SetupFrame
//
//==============================================================================
class procedure TRendererMainLocal.R_SetupFrame(APlayer: Pplayer_t);
var
  LIndex: integer;
  LCy: fixed_t;
{$IFNDEF OPENGL}
  LDy, LDy1: fixed_t;
{$ENDIF}
  LSblocks: integer;
  LVangle: angle_t;
  LRules: IRendererGameRules;
  LBasemap: PByteArray;
begin
  LRules := TRendererData.R_GameRules;
  TRendererMain.viewplayer := APlayer;

  TRendererMain.viewx := APlayer.mo.x;
  TRendererMain.viewy := APlayer.mo.y;
  LRules.ApplyQuake(APlayer);
  TRendererMain.shiftangle := APlayer.lookdir2;
  TRendererMain.viewangle := APlayer.mo.angle + TRendererMain.shiftangle * DIR256TOANGLEUNIT + TRendererMain.viewangleoffset;
  TRendererMain.extralight := APlayer.extralight;
  TRendererMain.renderlightscale := (TGameDefState.SCREENWIDTH * LIGHTSCALEUNIT) div 320;

  TRendererMain.viewz := APlayer.viewz;

  // JVAL: 20220309 - Reset R_PointToAngleEx
  pta_x := 0;
  pta_y := 0;
  pta_ret := 0;

  TRendererCameras.R_AdjustTeleportZoom(APlayer);
  TRendererCameras.R_AdjustChaseCamera;
  TRendererEarthquake.R_AdjustGlobalEarthQuake(APlayer);

{$IFNDEF OPENGL}
  TRenderer3dFloors.viewsubsector := TRendererMain.R_PointInSubSector(TRendererMain.viewx, TRendererMain.viewy); // JVAL: 3d Floors
  TRenderer3dFloors.hasExtraFloors := TRenderer3dFloors.viewsubsector.sector.midsec >= 0;  // JVAL: 3d Floors
{$ENDIF}

{$IFDEF OPENGL}
  TRendererMain.viewpitch := 0;
  TRendererMain.absviewpitch := 0;
{$ENDIF}
  LRules.SetupSkyTop(APlayer);
//******************************
// JVAL Enabled z axis shift
  if TGameDefState.zaxisshift and ((APlayer.lookdir16 <> 0) or TSetupBaseRoutines.p_justspawned) and (TRendererMain.viewangleoffset = 0) then
  begin
    LSblocks := TRendererMain.screenblocks;
    if LSblocks > 11 then
      LSblocks := 11;
    LCy := Round((TRendererDraw.viewheight + ((APlayer.lookdir16 * LSblocks) / 16) * TGameDefState.SCREENHEIGHT / 1000) / 2);   // JVAL Smooth Look Up/Down
    if TRendererMain.centery <> LCy then
    begin
      TRendererMain.centery := LCy;
      TRendererMain.centeryfrac := TRendererMain.centery * FRACUNIT;
{$IFNDEF OPENGL}
      // Per frame while the player looks up or down: not through TRendererViewTables (it makes
      //  arrays), the same rows as there
      LDy := -TRendererMain.centeryfrac - FRACUNIT div 2;
      for LIndex := 0 to TRendererDraw.viewheight - 1 do
      begin
        LDy := LDy + FRACUNIT;
        LDy1 := abs(LDy);
        TRendererPlane.yslope[LIndex] := TEngineFixedRoutines.FixedDiv(TRendererMain.projectiony, LDy1);

        // JVAL: 20200430 - For slope lightmap
        if LDy1 < 4 * FRACUNIT then
          TRendererPlane.slyslope[LIndex] := TEngineFixedRoutines.FixedDiv(TRendererMain.projectiony, 4 * FRACUNIT)
        else
          TRendererPlane.slyslope[LIndex] := TRendererPlane.yslope[LIndex];
      end;
{$ENDIF}

    end;

{$IFDEF OPENGL}
    TRendererMain.viewpitch := APlayer.lookdir;
    TRendererMain.absviewpitch := abs(TRendererMain.viewpitch);
{$ELSE}
    if TRendererFake3D.usefake3d then
      TRendererFake3D.R_Set3DLookup(APlayer);
{$ENDIF}
  end
  else
    TSetupBaseRoutines.p_justspawned := false;
//******************************

  LVangle := TRendererMain.viewangle div FRACUNIT;
  TRendererMain.viewsin := TEngineTableRoutines.fixedsine[LVangle];
  TRendererMain.viewcos := TEngineTableRoutines.fixedcosine[LVangle];
{$IFNDEF OPENGL}
{$IFDEF CPUX86}
  TRendererMain.dviewsin := Sin(TRendererMain.viewangle / $FFFFFFFF * 2 * pi);
  TRendererMain.dviewcos := Cos(TRendererMain.viewangle / $FFFFFFFF * 2 * pi);
// JVAL: Widescreen support
  TRendererMain.planerelativeaspect := 320 / 200 * TGameDefState.SCREENHEIGHT / TGameDefState.SCREENWIDTH * TRendererMain.monitor_relative_aspect;
{$ELSE}
  // the same numbers as the 32 bit FPU (issue #40)
  TRendererMain.dviewsin := TRendererX87.ViewSine(TRendererMain.viewangle);
  TRendererMain.dviewcos := TRendererX87.ViewCosine(TRendererMain.viewangle);
  TRendererMain.planerelativeaspect := TRendererX87.PlaneRelativeAspect(TGameDefState.SCREENHEIGHT, TGameDefState.SCREENWIDTH, TRendererMain.monitor_relative_aspect);
{$ENDIF}
{$ENDIF}

  LRules.SetupSectorColormap(APlayer);
  TRendererMain.fixedcolormapnum := APlayer.fixedcolormap;
  if TRendererMain.fixedcolormapnum <> 0 then
  begin
    LBasemap := LRules.FixedColormapBase;
    TRendererMain.fixedcolormap := PByteArray(
      NativeInt(LBasemap) + TRendererMain.fixedcolormapnum * 256);

{$IFNDEF OPENGL}
    TRendererSegs.walllights := @TRendererMain.scalelightfixed;
{$ENDIF}

    for LIndex := 0 to MAXLIGHTSCALE - 1 do
      TRendererMain.scalelightfixed[LIndex] := TRendererMain.fixedcolormap;
  end
  else
  begin
    TRendererMain.fixedcolormap := nil;
  end;

  inc(framecount);
  inc(TRendererMain.validcount);
end;

//==============================================================================
//
// R_SetViewAngleOffset
//
//==============================================================================
class procedure TRendererMain.R_SetViewAngleOffset(const AAngle: angle_t);
begin
  viewangleoffset := AAngle;
end;

//==============================================================================
//
// R_FullStOn
//
//==============================================================================
class function TRendererMain.R_FullStOn: boolean;
begin
  result := TRendererMainLocal.setblocks = 11;
end;

//==============================================================================
//
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
// R_StOff
//
//==============================================================================
class function TRendererMain.R_StOff: boolean;
begin
  result := TRendererMainLocal.setblocks = 12;
end;

//==============================================================================
//
{$ENDIF}
// R_GetColormapLightLevel
//
//==============================================================================
class function TRendererMain.R_GetColormapLightLevel(const ACmap: PByteArray): fixed_t;
var
  LOffset: integer;
begin
  if not Assigned(ACmap) then
    result := -1
  else
  begin
    // JVAL: Mars fog sectors
    LOffset := (NativeInt(ACmap) - NativeInt(TRendererData.colormaps));
    if (LOffset >= 0) and (LOffset <= NUMCOLORMAPS * 256) then
      result := FRACUNIT - (NativeInt(ACmap) - NativeInt(TRendererData.colormaps)) div 256 * FRACUNIT div NUMCOLORMAPS
    else
      result := FRACUNIT - (NativeInt(ACmap) - NativeInt(TRendererData.fog_colormaps)) div 256 * FRACUNIT div NUMCOLORMAPS;
  end;
end;

//==============================================================================
//
// R_GetColormap32
//
//==============================================================================
class function TRendererMain.R_GetColormap32(const ACmap: PByteArray): PLongWordArray;
var
  LOffset: integer;
begin
{$IFDEF DOOM}
  if fixedcolormapnum = INVERSECOLORMAP then
    result := @TRendererData.inversecolormap32
  else if not Assigned(ACmap) then
{$ELSE}
  if not Assigned(ACmap) then
{$ENDIF}
    result := @TRendererData.colormaps32[6 * 256] // FuzzLight
  else
  begin
    // JVAL: Mars fog sectors
    LOffset := (NativeInt(ACmap) - NativeInt(TRendererData.colormaps));
    if (LOffset >= 0) and (LOffset <= NUMCOLORMAPS * 256) then
      result := @TRendererData.colormaps32[LOffset]
    else
    begin
      LOffset := (NativeInt(ACmap) - NativeInt(TRendererData.fog_colormaps));
      result := @TRendererData.fog_colormaps32[LOffset];
    end;
  end;
end;

//
// R_RenderView
//

{$IFNDEF OPENGL}

//==============================================================================
//
// R_Fake3DPrepare
//
//==============================================================================
class procedure TRendererMainLocal.R_Fake3DPrepare(APlayer: Pplayer_t);
begin
  if oldlookdir16 = APlayer.lookdir16 then
    Exit;

  oldlookdir16 := APlayer.lookdir16;

  TRendererMain.viewplayer := APlayer;
  TRendererMain.R_ExecuteSetViewSize;
end;

class procedure TRendererMainLocal.R_MaskedStuffMT;
begin
  TRendererSpriteSort.R_SortVisSprites;
  TRendererSegs2.R_SetUpDrawSegLists;
  TRendererThings.R_PrepareMasked;
end;

//==============================================================================
//
// R_DoRenderPlayerView8_MultiThread
//
//==============================================================================
class procedure TRendererMainLocal.R_DoRenderPlayerView8_MultiThread(APlayer: Pplayer_t);
begin
  R_Fake3DPrepare(APlayer);
  R_SetupFrame(APlayer);
  task_8bitlights := TWorkerRoutines.MT_ScheduleTask(@TRendererTrans8.R_Calc8bitTables);
  TWorkerRoutines.MT_ExecutePendingTask(task_8bitlights);

  // Clear buffers.
  TRendererBsp.R_ClearClipSegs;
  TRendererBsp.R_ClearDrawSegs;
  TRendererPlane.R_ClearPlanes;
  TRendererFake3D.R_Wait3DLookup;
  TRendererFake3D.R_Fake3DAdjustPlanes(APlayer);
  TRendererThings.R_ClearSprites;

  // Check for completed thread tasks
  TThreadRoutines.TestActiveThreads;

  // check for new console commands.
  R_NetGame.Update;

  TRendererWall8.R_ClearWallsCache8;

  // The head node is the last node output.
  TRendererBsp.R_RenderBSPNode(TSetupBaseRoutines.numnodes - 1);

  // Check for completed thread tasks
  TThreadRoutines.TestActiveThreads;

  TRendererThings.R_ProjectAdditionalThings;

  TRendererSpriteSort.R_SortVisSpritesMT;

  task_maskedstuff := TWorkerRoutines.MT_ScheduleTask(@R_MaskedStuffMT);
  TWorkerRoutines.MT_ExecutePendingTask(task_maskedstuff);

  TRendererWall8.R_RenderMultiThreadWalls8;

  TRendererPlane.R_DrawPlanes;

  // Check for completed thread tasks
  TThreadRoutines.TestActiveThreads;

  TRendererFlats8.R_RenderMultiThreadFlats8;

  TRendererWall8.R_WaitWallsCache8;

  TRenderer3dFloors.R_DrawFFloorsMultiThread;  // JVAL: 3d Floors

  // Check for completed thread tasks
  TThreadRoutines.TestActiveThreads;

  TRendererFlats8.R_RenderMultiThreadFFloors8;

  TWorkerRoutines.MT_WaitTask(task_8bitlights);
  TRendererThings.R_SignalPrepareMasked;
  TWorkerRoutines.MT_WaitTask(task_maskedstuff);
  TRendererThings.R_DrawMasked_MultiThread;

  // Check for completed thread tasks
  TThreadRoutines.TestActiveThreads;

  // Check for new console commands.
  R_NetGame.Update;

  TRendererFake3D.R_Execute3DTransform;

  TRendererThings.R_DrawPlayer;

  // Check for new console commands.
  R_NetGame.Update;

  task_clearplanes := TWorkerRoutines.MT_ScheduleTask(@TRendererPlane.R_InitializeVisplanes);
  TWorkerRoutines.MT_ExecutePendingTask(task_clearplanes);
end;

//==============================================================================
//
// R_DoRenderPlayerView32_MultiThread
//
//==============================================================================
class procedure TRendererMainLocal.R_DoRenderPlayerView32_MultiThread(APlayer: Pplayer_t);
begin
  R_Fake3DPrepare(APlayer);
  R_SetupFrame(APlayer);
  TRendererHires.R_CalcHiResTables_MultiThread;

  // Clear buffers.
  TRendererBsp.R_ClearClipSegs;
  TRendererBsp.R_ClearDrawSegs;
  TRendererPlane.R_ClearPlanes;
  TRendererFake3D.R_Wait3DLookup;
  TRendererFake3D.R_Fake3DAdjustPlanes(APlayer);
  TRendererThings.R_ClearSprites;

  // Check for completed thread tasks
  TThreadRoutines.TestActiveThreads;

  // check for new console commands.
  R_NetGame.Update;

  TRendererWall32.R_ClearWallsCache32;

  // The head node is the last node output.
  TRendererBsp.R_RenderBSPNode(TSetupBaseRoutines.numnodes - 1);

  // Check for completed thread tasks
  TThreadRoutines.TestActiveThreads;

  TRendererThings.R_ProjectAdditionalThings;

  TRendererSpriteSort.R_SortVisSpritesMT;

  task_maskedstuff := TWorkerRoutines.MT_ScheduleTask(@R_MaskedStuffMT);
  TWorkerRoutines.MT_ExecutePendingTask(task_maskedstuff);

  TRendererWall32.R_RenderMultiThreadWalls32;

  TRendererPlane.R_DrawPlanes;

  // Check for completed thread tasks
  TThreadRoutines.TestActiveThreads;

  TRendererFlats32.R_RenderMultiThreadFlats32;

  TRendererWall32.R_WaitWallsCache32;

  TRenderer3dFloors.R_DrawFFloorsMultiThread;  // JVAL: 3d Floors

  // Check for completed thread tasks
  TThreadRoutines.TestActiveThreads;

  TRendererFlats32.R_RenderMultiThreadFFloors32;

  TRendererThings.R_SignalPrepareMasked;
  TWorkerRoutines.MT_WaitTask(task_maskedstuff);
  TRendererThings.R_DrawMasked_MultiThread;

  // Check for completed thread tasks
  TThreadRoutines.TestActiveThreads;

  // Check for new console commands.
  R_NetGame.Update;

  TRendererFake3D.R_Execute3DTransform;

  TRendererThings.R_DrawPlayer;

  // Check for new console commands.
  R_NetGame.Update;

  task_clearplanes := TWorkerRoutines.MT_ScheduleTask(@TRendererPlane.R_InitializeVisplanes);
  TWorkerRoutines.MT_ExecutePendingTask(task_clearplanes);
end;

//==============================================================================
//
// R_DoRenderPlayerView_Parallel
//
//==============================================================================
class procedure TRendererMainLocal.R_DoRenderPlayerView_Parallel(APlayer: Pplayer_t);
begin
  // issue #269: the steps of R_DoRenderPlayerView_SingleThread without OPENGL, in the same order; the spans of
  // R_DrawPlanes are drawn by the workers, and the stage waits for them
  R_Fake3DPrepare(APlayer);
  R_SetupFrame(APlayer);

  TRendererTrans8.R_Calc8bitTables;
  TRendererHires.R_CalcHiResTables_SingleThread;

  // Clear buffers.
  TRendererBsp.R_ClearClipSegs;
  TRendererBsp.R_ClearDrawSegs;
  TRendererPlane.R_ClearPlanes;
  TRendererFake3D.R_Fake3DAdjustPlanes(APlayer);
  TRendererThings.R_ClearSprites;

  // check for new console commands.
  R_NetGame.Update;

  // The head node is the last node output. The walls stay in the main thread: the queue of the multithread
  // renderer keeps the wall batches in the order they were opened, not in the one they were drawn, and two
  // batches can share a pixel (see TEngineRendererParallel)
  TRendererBsp.R_RenderBSPNode(TSetupBaseRoutines.numnodes - 1);

  TRendererThings.R_ProjectAdditionalThings;

  // Check for new console commands.
  R_NetGame.Update;

  TRendererSegs2.R_SetUpDrawSegLists;

  TEngineRendererParallel.DrawPlanes;

  // Check for new console commands.
  R_NetGame.Update;

  TRenderer3dFloors.R_DrawFFloors;  // JVAL: 3d Floors

  TRendererThings.R_DrawMasked_SingleThread;

  TRendererFake3D.R_Execute3DTransform;

  TRendererThings.R_DrawPlayer;

  // Check for new console commands.
  R_NetGame.Update;

  task_clearplanes := TWorkerRoutines.MT_ScheduleTask(@TRendererPlane.R_InitializeVisplanes);
  TWorkerRoutines.MT_ExecutePendingTask(task_clearplanes);
end;
{$ENDIF}

//==============================================================================
//
// R_DoRenderPlayerView_SingleThread
//
//==============================================================================
class procedure TRendererMainLocal.R_DoRenderPlayerView_SingleThread(APlayer: Pplayer_t);
begin
{$IFNDEF OPENGL}
  R_Fake3DPrepare(APlayer);
{$ENDIF}
  R_SetupFrame(APlayer);

{$IFNDEF OPENGL}
  TRendererTrans8.R_Calc8bitTables;
  TRendererHires.R_CalcHiResTables_SingleThread;
{$ENDIF}

  // Clear buffers.
{$IFNDEF OPENGL}
  TRendererBsp.R_ClearClipSegs;
  TRendererBsp.R_ClearDrawSegs;
{$ENDIF}
  TRendererPlane.R_ClearPlanes;
{$IFNDEF OPENGL}
  TRendererFake3D.R_Fake3DAdjustPlanes(APlayer);
{$ENDIF}
  TRendererThings.R_ClearSprites;

{$IFDEF OPENGL}
  TGlRenderRoutines.gld_StartDrawScene; // JVAL OPENGL
{$ENDIF}

  // check for new console commands.
  R_NetGame.Update;

{$IFDEF OPENGL}
  TGlClipperRoutines.gld_ClipperAddViewRange;
{$ENDIF}

  // The head node is the last node output.
  TRendererBsp.R_RenderBSPNode(TSetupBaseRoutines.numnodes - 1);

  TRendererThings.R_ProjectAdditionalThings;

  // Check for new console commands.
  R_NetGame.Update;

{$IFDEF OPENGL}
  TGlRenderRoutines.gld_DrawScene(APlayer);

  R_NetGame.Update;

  TGlRenderRoutines.gld_EndDrawScene;

{$ELSE}
  TRendererSegs2.R_SetUpDrawSegLists;

  TRendererPlane.R_DrawPlanes;

  // Check for new console commands.
  R_NetGame.Update;

  TRenderer3dFloors.R_DrawFFloors;  // JVAL: 3d Floors

  TRendererThings.R_DrawMasked_SingleThread;

  TRendererFake3D.R_Execute3DTransform;

  TRendererThings.R_DrawPlayer;
{$ENDIF}

  // Check for new console commands.
  R_NetGame.Update;

{$IFNDEF OPENGL}
  task_clearplanes := TWorkerRoutines.MT_ScheduleTask(@TRendererPlane.R_InitializeVisplanes);
  TWorkerRoutines.MT_ExecutePendingTask(task_clearplanes);
{$ENDIF}
end;

//==============================================================================
//
// R_RenderPlayerView
//
//==============================================================================
class procedure TRendererMain.R_RenderPlayerView(APlayer: Pplayer_t);
begin
  // new render validcount
  Inc(rendervalidcount);

{$IFNDEF OPENGL}
  TWorkerRoutines.MT_WaitTask(TRendererMainLocal.task_clearplanes);
  TRendererZBuffer.zbufferactive := TRendererSoftLights.r_uselightmaps;
  TRendererSegs2.R_SetDrawSegFunctions;  // version 205
  if TSystemRoutines.usemultithread then
  begin
    if TRendererHires.videomode = vm8bit then
      TRendererMainLocal.R_DoRenderPlayerView8_MultiThread(APlayer)
    else
      TRendererMainLocal.R_DoRenderPlayerView32_MultiThread(APlayer);
  end
  else if TEngineRendererParallel.Enabled then
    TRendererMainLocal.R_DoRenderPlayerView_Parallel(APlayer)
  else
{$ENDIF}
    TRendererMainLocal.R_DoRenderPlayerView_SingleThread(APlayer);
{$IFNDEF OPENGL}
  if TRendererZBuffer.zbufferactive then
    TRendererZBuffer.R_StopZBuffer;
{$ENDIF}
  if TScreenshotMenuState.mn_makescreenshot then
    TRendererMainLocal.R_MakeMenuThumbnail;
end;

//==============================================================================
//
// R_Ticker
//
//==============================================================================
class procedure TRendererMain.R_Ticker;
begin
  TRendererInterpolation.R_InterpolateTicker;
end;

end.

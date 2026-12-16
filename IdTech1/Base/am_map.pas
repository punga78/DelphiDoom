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
//  DESCRIPTION:
//   AutoMap module.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit am_map;

{$I Doom32.inc}

interface

uses
  d_delphi,
  z_zone,
  doomdef,
  doomdata,
  d_player,
  r_defs,
  d_event,
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  st_stuff,
{$ENDIF}
  p_local,
{$IFDEF STRIFE}
  tables,
{$ENDIF}
  w_wad,
  m_cheat,
  DelphiDoom.Automap.Types,
  DelphiDoom.Automap.Intf,
  DelphiDoom.Automap.KeyCommands,
{$IF DEFINED(HERETIC)}
  i_system,
  h_strings,
  tables,
{$ELSEIF DEFINED(HEXEN)}
  i_system,
  xn_strings,
  tables,
{$ELSEIF DEFINED(STRIFE)}
  i_system,
{$ELSE}
  tables,
{$ENDIF}
  m_fixed,
  DelphiDoom.Engine.Automap.Rules;

const
  AM_MSGHEADER = (Ord('a') shl 24) + (Ord('m') shl 16);
  AM_MSGENTERED = AM_MSGHEADER or (Ord('e') shl 8);
  AM_MSGEXITED = AM_MSGHEADER or (Ord('x') shl 8);

const
// The colors of the automap are in DelphiDoom.Engine.Automap.Rules (the unit of the game)

  AM_PANDOWNKEY = KEY_DOWNARROW;
  AM_PANUPKEY = KEY_UPARROW;
  AM_PANRIGHTKEY = KEY_RIGHTARROW;
  AM_PANLEFTKEY = KEY_LEFTARROW;
  AM_ZOOMINKEY = '=';
  AM_ZOOMINKEY2 = '+';
  AM_ZOOMOUTKEY = '-';
  AM_TONGLEKEY = KEY_TAB;

var
  AM_GOBIGKEY: integer = Ord('o');
  AM_FOLLOWKEY: integer = Ord('f');
  AM_GRIDKEY: integer = Ord('g');
  AM_ROTATEKEY: integer = Ord('r');
  AM_TEXTUREDAUTOMAP: integer = Ord('t');
  AM_MARKKEY: integer = Ord('m');
  AM_CLEARMARKKEY: integer = Ord('c');

const
  AM_NUMMARKPOINTS = AUTOMAP_MAX_MARKS;

// scale on entry

// how much the automap moves window per tic in frame-buffer coordinates }
// moves 140 pixels in 1 second }
  F_PANINC = 4;

const
  MAPUNIT = AUTOMAP_MAPUNIT;
  FRACTOMAPUNIT = AUTOMAP_FRACTOMAPUNIT;

{ the following is crap }

const
  LINE_NEVERSEE = ML_DONTDRAW;

type

  fline_t = TAutomapFrameLine;
  Pfline_t = PAutomapFrameLine;

  mline_t = TAutomapLine;
  Pmline_t = PAutomapLine;
  mline_tArray = packed array[0..$FFFF] of mline_t;
  Pmline_tArray = ^mline_tArray;

//
// The vector graphics for the automap.
//  A line drawing of the player pointing right,
//   starting from the middle.
//
const
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  NUMPLYRLINES = 10;
{$ELSE}
  NUMPLYRLINES = 7;
{$ENDIF}

var
  player_arrow: array[0..NUMPLYRLINES - 1] of mline_t;

const
  NUMCHEATPLYRLINES = 16;

var
  cheat_player_arrow: array[0..NUMCHEATPLYRLINES - 1] of mline_t;

const
  NUMTRIANGLEGUYLINES = 3;

var
  triangle_guy: array[0..NUMTRIANGLEGUYLINES - 1] of mline_t;

const
  NUMTHINTRIANGLEGUYLINES = 3;

var
  thintriangle_guy: array[0..NUMTHINTRIANGLEGUYLINES - 1] of mline_t;

const
  NUMTTRACEPLAYERLINES = 3;

var
  traceplayer_guy: array[0..NUMTTRACEPLAYERLINES - 1] of mline_t;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}

const
  NUMKEYSQUARELINES = 8;

var
  keysquare: array[0..NUMKEYSQUARELINES - 1] of mline_t;
{$ENDIF}

type
  automapstate_t = (am_inactive, am_only, am_overlay, AM_NUMSTATES);

var
  automapgrid: boolean = false;
  automaptraceplayer: integer = 0;

  leveljuststarted: integer = 1;   // kluge until AM_LevelInit() is called

// The window on the map (where it is, the scale, the limits of the level, the pan and the zoom)
// and the marks are in IdTech1\Automap: see AM_Configure().

const
{$IFDEF STRIFE}
  cheat_amap_seq: string = Chr($2e) + Chr($f6) + Chr($2a) + Chr($f6) + Chr($ff); // topo
{$ELSE}
  cheat_amap_seq: string = Chr($b2) + Chr($26) + Chr($26) + Chr($2e) + Chr($ff); // iddt
{$ENDIF}

var
  cheat_amap: cheatseq_t;

  stopped: boolean = true;

var
  allowautomapoverlay: boolean;
  allowautomaprotate: boolean;
  texturedautomap: boolean;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  TAutomapRoutines = class sealed
  public
    class var
      am_cheating: integer;
      amstate: automapstate_t; //boolean;
      // location of window on screen
      f_x: integer;
      f_y: integer;
      // size of window on screen
      f_w: integer;
      f_h: integer;
      lightlev: integer;      // used for funky strobing effect
      fb: PByteArray;         // pseudo-frame buffer
      fb32: PLongWordArray;   // pseudo-frame buffer
      amclock: integer;
      plr: Pplayer_t; // the player represented by an arrow
      marknums: array[0..9] of Ppatch_t;  // numbers used for marking by the automap
      marknumsid: array[0..9] of integer; // numbers used for marking by the automap
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
      maplump: PByteArray;
      maplumpsize: integer;
      maplumpheight: integer;
{$ENDIF}
  strict private
    class procedure CmdAllowautomapoverlay(const AParm: string); static;
    class procedure AM_CheckConfigured; static;
    class function AM_PlayerX: fixed_t; static;
    class function AM_PlayerY: fixed_t; static;
    class procedure AM_findMinMaxBoundaries; static;
    class procedure AM_addMark; static;
    class procedure AM_initVariables; static;
    class procedure AM_loadPics; static;
    class procedure AM_unloadPics; static;
    class procedure AM_clearMarks; static;
    class procedure AM_LevelInit; static;
    class procedure AM_minOutWindowScale; static;
    class procedure AM_GetKeyBindings(var ABindings: TAutomapKeyBindings); static;
{$IFNDEF OPENGL}
    class procedure AM_clearFB(AColor: integer); static;
{$ENDIF}
    class function AM_clipMline(AMl: Pmline_t; AFl: Pfline_t): boolean; static;
    class procedure AM_drawFline(AFl: Pfline_t; AColor: integer); static;
    class procedure AM_drawMline(AMl: Pmline_t; AColor: integer); static;
    class procedure AM_drawGrid(AColor: integer); static;
    class procedure AM_rotate_dbl(AX: Pfixed_t; AY: Pfixed_t; AA: angle_t; AXpos, AYpos: fixed_t); static;
    class procedure AM_drawWalls; static;
    class procedure AM_drawLineCharacter(ALineguy: Pmline_tArray; ALineguylines: integer;
      AScale: fixed_t; AAngle: angle_t; AColor: integer;
      AX: fixed_t; AY: fixed_t); static;
    class procedure AM_drawPlayerTrace(const AP: Pplayer_t; const AColor1: Integer); static;
    class procedure AM_drawPlayers; static;
    class procedure AM_drawThings; static;
    class procedure AM_drawMarks; static;
    class procedure AM_drawCrosshair(AColor: integer); static;
  public
    /// <summary>Handles the keys of the automap</summary>
    class function AM_Responder(AEv: Pevent_t): boolean; static;
    /// <summary>Advances the automap by one tic</summary>
    class procedure AM_Ticker; static;
    /// <summary>Draws the automap</summary>
    class procedure AM_Drawer; static;
    /// <summary>Fills the line drawings, the cheat and the console command</summary>
    class procedure AM_Init; static;
    /// <summary>Closes the automap</summary>
    class procedure AM_Stop; static;
    /// <summary>Opens the automap</summary>
    class procedure AM_Start; static;
    /// <summary>Frees the textured automap</summary>
    class procedure AM_ShutDown; static;
    /// <summary>Receives the window on the map and the marks from the composition root</summary>
    class procedure AM_Configure(const AView: IAutomapView; const ANavigator: IAutomapNavigator;
      const AMarks: IAutomapMarks); static;
  end;

implementation

uses
  DelphiDoom.Console.Numbers,
  am_textured,
  c_cmds,
{$IFDEF DOOM}
  i_system,
{$ENDIF}
  DelphiDoom.Automap.Rotation,
{$IFNDEF OPENGL}
  DelphiDoom.Automap.LineRasterizer,
{$ENDIF}
  DelphiDoom.Automap.Shapes,
{$IF NOT (DEFINED(HERETIC) OR DEFINED(HEXEN))}
  d_englsh,
{$ENDIF}
  g_game,
  mt_utils,
  p_mobj_h,
  p_setup,
  p_maputl,
  p_playertrace,
  p_tick,
{$IF DEFINED(HERETIC)}
  r_data,
  info_h,
{$ELSEIF DEFINED(HEXEN)}
  info_h,
{$ELSE}
  r_data,
{$ENDIF}
{$IFNDEF OPENGL}
  r_draw,
  r_hires,
{$ELSE}
  gl_automap,
{$ENDIF}
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  sb_bar,
{$ENDIF}
  v_data,
  v_video;

const
// player radius
  PLAYERRADIUS = AUTOMAP_PLAYERRADIUS;

var
  // The window on the map and the marks (IdTech1\Automap), given by AM_Configure()
  am_view: IAutomapView = nil;
  am_navigator: IAutomapNavigator = nil;
  am_marks: IAutomapMarks = nil;

const
  NUMLITELEVELS = 8;


//==============================================================================
//
// CmdAllowautomapoverlay
//
//==============================================================================
class procedure TAutomapRoutines.CmdAllowautomapoverlay(const AParm: string);
begin
  allowautomapoverlay := TConsoleNumbers.EvaluateBoolean(AParm, allowautomapoverlay);
  if not allowautomapoverlay and (TAutomapRoutines.amstate = am_overlay) then
    TAutomapRoutines.amstate := am_inactive;
end;

//==============================================================================
//
// AM_Configure
//
//==============================================================================
class procedure TAutomapRoutines.AM_Configure(const AView: IAutomapView; const ANavigator: IAutomapNavigator;
  const AMarks: IAutomapMarks);
begin
  am_view := AView;
  am_navigator := ANavigator;
  am_marks := AMarks;
end;

//==============================================================================
//
// AM_CheckConfigured
//
//==============================================================================
class procedure TAutomapRoutines.AM_CheckConfigured;
begin
  if not (Assigned(am_view) and Assigned(am_navigator) and Assigned(am_marks)) then
    I_Error('AM_CheckConfigured(): the automap was not configured (see ComposeEngine)');
end;

//==============================================================================
//
// AM_PlayerX, AM_PlayerY
//
// Where the player is, in the coordinates of the level
//
//==============================================================================
class function TAutomapRoutines.AM_PlayerX: fixed_t;
begin
  if Assigned(TAutomapRoutines.plr) and Assigned(TAutomapRoutines.plr.mo) then
    result := TAutomapRoutines.plr.mo.x
  else
    result := 0;
end;

class function TAutomapRoutines.AM_PlayerY: fixed_t;
begin
  if Assigned(TAutomapRoutines.plr) and Assigned(TAutomapRoutines.plr.mo) then
    result := TAutomapRoutines.plr.mo.y
  else
    result := 0;
end;

//==============================================================================
// AM_findMinMaxBoundaries
//
// Determines bounding box of all vertices,
// sets the limits of the zoom range.
//
//==============================================================================
class procedure TAutomapRoutines.AM_findMinMaxBoundaries;
begin
  am_navigator.FitToVertices(PAutomapPoint(@TSetupBaseRoutines.vertexes[0]), TSetupBaseRoutines.numvertexes, SizeOf(vertex_t));
end;

//==============================================================================
// AM_addMark
//
// adds a marker at the current location
//
//==============================================================================
class procedure TAutomapRoutines.AM_addMark;
var
  LWindow: TAutomapWindow;
begin
  LWindow := am_view.Window;
  am_marks.Add(LWindow.MapX + LWindow.MapWidth div 2, LWindow.MapY + LWindow.MapHeight div 2);
end;

//
//
//
type
  /// <summary>Global state of the unit (issue #266, wave 10)</summary>
  TAutomapData = class sealed
  public
    class var
      st_notify_AM_initVariables: event_t;
      st_notify_AM_Stop: event_t;
      bigstate: boolean;
      nexttic: integer;
      litelevelscnt: integer;
      fl: fline_t;
  end;

//==============================================================================
//
// AM_initVariables
//
//==============================================================================
class procedure TAutomapRoutines.AM_initVariables;
var
  LPnum: integer;
  LI: integer;
  LHasplayer: boolean;
  LPlayerx, LPlayery: fixed_t;
begin
  TAutomapRoutines.fb := screens[SCN_FG];
  TAutomapRoutines.fb32 := TVideoDataRoutines.screen32;

  TAutomapRoutines.amclock := 0;
  TAutomapRoutines.lightlev := 0;

  LHasplayer := false;
  LPlayerx := 0;
  LPlayery := 0;

  if TGameSession.GameState = GS_LEVEL then
  begin
    // find player to center on initially
    LPnum := TGameSession.ConsolePlayer;
    if not TGameSession.PlayerInGame[LPnum] then
    begin
      LPnum := -1;
      for LI := 0 to MAXPLAYERS - 1 do
        if TGameSession.PlayerInGame[LI] then
        begin
          LPnum := LI;
          break;
        end;
    end;

    if LPnum >= 0 then
    begin
      TAutomapRoutines.plr := @TGameSession.Players[LPnum];
      if Assigned(TAutomapRoutines.plr.mo) then
      begin
        LHasplayer := true;
        LPlayerx := TAutomapRoutines.plr.mo.x;
        LPlayery := TAutomapRoutines.plr.mo.y;
      end;
    end;
  end;

  // no pan, no zoom, the window on the player; the place and scale are kept for recovery
  am_navigator.StartWindow(LHasplayer, LPlayerx, LPlayery);

  // inform the status bar of the change
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  TStatusBarRoutines.SB_Responder(@TAutomapData.st_notify_AM_initVariables);
{$ELSE}
  TStatusBarRoutines.ST_Responder(@TAutomapData.st_notify_AM_initVariables);
{$ENDIF}
end;

//==============================================================================
// AM_loadPics
//
//==============================================================================
class procedure TAutomapRoutines.AM_loadPics;
var
  LI: integer;
  LNamebuf: string;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LLump: integer;
{$ENDIF}
begin
{$IFDEF STRIFE}
  if TWadRoutines.W_CheckNumForName('PLMNUM0') >= 0 then
{$ELSE}
  for LI := 0 to AM_NUMMARKPOINTS - 1 do
{$ENDIF}
  begin
{$IF DEFINED(DOOM)}
{$IFDEF RADIX}
    // the marks are the digits of the small font of Radix
    TDelphiRoutines.sprintf(LNamebuf, 'FNTA%.3d', [LI + Ord('0')]);
{$ELSE}
    TDelphiRoutines.sprintf(LNamebuf, 'AMMNUM%d', [LI]);
{$ENDIF}
    TAutomapRoutines.marknumsid[LI] := TWadRoutines.W_GetNumForName(LNamebuf);
    TAutomapRoutines.marknums[LI] := TWadRoutines.W_CacheLumpNum(TAutomapRoutines.marknumsid[LI], PU_STATIC);
  end;
{$ELSEIF DEFINED(STRIFE)}
    for LI := 0 to AM_NUMMARKPOINTS - 1 do
    begin
      TDelphiRoutines.sprintf(LNamebuf, 'PLMNUM%d', [LI]);
      TAutomapRoutines.marknumsid[LI] := TWadRoutines.W_GetNumForName(LNamebuf);
      TAutomapRoutines.marknums[LI] := TWadRoutines.W_CacheLumpNum(TAutomapRoutines.marknumsid[LI], PU_STATIC);
    end;
  end
  else  // JVAL: support for the old demo version
  begin
    for LI := 0 to AM_NUMMARKPOINTS - 1 do
    begin
      TDelphiRoutines.sprintf(LNamebuf, 'AMMNUM%d', [LI]);
      TAutomapRoutines.marknumsid[LI] := TWadRoutines.W_GetNumForName(LNamebuf);
      TAutomapRoutines.marknums[LI] := TWadRoutines.W_CacheLumpNum(TAutomapRoutines.marknumsid[LI], PU_STATIC);
    end;
  end
{$ELSE}
    TDelphiRoutines.sprintf(LNamebuf, 'SMALLIN%d', [LI]);
    TAutomapRoutines.marknumsid[LI] := TWadRoutines.W_GetNumForName(LNamebuf);
    TAutomapRoutines.marknums[LI] := TWadRoutines.W_CacheLumpNum(TAutomapRoutines.marknumsid[LI], PU_STATIC);
  end;
  LLump := TWadRoutines.W_CheckNumForName('AUTOPAGE');
  if LLump >= 0 then
  begin
    TAutomapRoutines.maplump := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
    TAutomapRoutines.maplumpsize := TWadRoutines.W_LumpLength(LLump);
    TAutomapRoutines.maplumpheight := TAutomapRoutines.maplumpsize div 320;
  end
  else
  begin
    TAutomapRoutines.maplump := nil;
    TAutomapRoutines.maplumpsize := 0;
    TAutomapRoutines.maplumpheight := 0;
    I_Warning('AM_loadPics(): "AUTOPAGE" lump not found, using background color'#13#10);
  end;
{$ENDIF}
end;

//==============================================================================
//
// AM_unloadPics
//
//==============================================================================
class procedure TAutomapRoutines.AM_unloadPics;
var
  LI: integer;
begin
  for LI := 0 to AM_NUMMARKPOINTS - 1 do
    TZoneRoutines.Z_ChangeTag(TAutomapRoutines.marknums[LI], PU_CACHE);
end;

//==============================================================================
//
// AM_clearMarks
//
//==============================================================================
class procedure TAutomapRoutines.AM_clearMarks;
begin
  am_marks.Clear;
end;

//==============================================================================
// AM_LevelInit
//
// should be called at the start of every level
// right now, i figure it out myself
//
//==============================================================================
class procedure TAutomapRoutines.AM_LevelInit;
begin
  leveljuststarted := 0;

  TAutomapRoutines.f_x := 0;
  TAutomapRoutines.f_y := 0;
  TAutomapRoutines.f_w := SCREENWIDTH;
{$IF DEFINED(DOOM)}
  TAutomapRoutines.f_h := ST_Y * SCREENHEIGHT div 200;
{$ELSEIF DEFINED(STRIFE)}
  TAutomapRoutines.f_h := ST_Y * SCREENHEIGHT div 200; //V_PreserveY(ST_Y);
{$ELSE}
  TAutomapRoutines.f_h := SB_Y * SCREENHEIGHT div 200;
{$ENDIF}

  am_view.SetFrame(TAutomapRoutines.f_x, TAutomapRoutines.f_y, TAutomapRoutines.f_w, TAutomapRoutines.f_h);

  AM_clearMarks;

  AM_findMinMaxBoundaries;
  am_navigator.InitializeScale;
end;

//
//
//

//==============================================================================
//
// AM_Stop
//
//==============================================================================
class procedure TAutomapRoutines.AM_Stop;
begin
  if not stopped then
  begin
    TAutomapRoutines.AM_unloadPics;
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
    TStatusBarRoutines.SB_Responder(@TAutomapData.st_notify_AM_Stop);
{$ELSE}
    TStatusBarRoutines.ST_Responder(@TAutomapData.st_notify_AM_Stop);
{$ENDIF}
    stopped := true;
  end;
end;

//
//
//
var
  lastlevel: integer = -1;
{$IFNDEF STRIFE}
  lastepisode: integer = -1;
{$ENDIF}
  lastscreenwidth: integer = -1;
  lastscreenheight: integer = -1;

//==============================================================================
//
// AM_Start
//
//==============================================================================
class procedure TAutomapRoutines.AM_Start;
begin
  TAutomapRoutines.AM_CheckConfigured;

  AM_Stop;

  stopped := false;

{$IFDEF STRIFE}
  if (lastlevel <> TGameSession.GameMap) or
{$ELSE}
  if (lastlevel <> TGameSession.GameMap) or (lastepisode <> TGameSession.GameEpisode) or
{$ENDIF}
     (lastscreenwidth <> SCREENWIDTH) or (lastscreenheight <> SCREENHEIGHT) then
  begin
    TAutomapRoutines.AM_LevelInit;
    lastlevel := TGameSession.GameMap;
{$IFNDEF STRIFE}
    lastepisode := TGameSession.GameEpisode;
{$ENDIF}
    lastscreenwidth := SCREENWIDTH;
    lastscreenheight := SCREENHEIGHT;
  end;
  TAutomapRoutines.AM_initVariables;
  TAutomapRoutines.AM_loadPics;
end;

//==============================================================================
// AM_minOutWindowScale
//
// set the window scale to the maximum size
//
//==============================================================================
class procedure TAutomapRoutines.AM_minOutWindowScale;
begin
  am_navigator.MinOutWindowScale;
end;

//
// Handle events (user inputs) in automap mode
//

//==============================================================================
//
// AM_GetKeyBindings
//
//==============================================================================
class procedure TAutomapRoutines.AM_GetKeyBindings(var ABindings: TAutomapKeyBindings);
begin
  ABindings.PanRight := AM_PANRIGHTKEY;
  ABindings.PanLeft := AM_PANLEFTKEY;
  ABindings.PanUp := AM_PANUPKEY;
  ABindings.PanDown := AM_PANDOWNKEY;
  ABindings.ZoomOut := Ord(AM_ZOOMOUTKEY);
  ABindings.ZoomIn := Ord(AM_ZOOMINKEY);
  ABindings.ZoomInAlternative := Ord(AM_ZOOMINKEY2);
  ABindings.Toggle := AM_TONGLEKEY;
  ABindings.GoBig := AM_GOBIGKEY;
  ABindings.Follow := AM_FOLLOWKEY;
  ABindings.Grid := AM_GRIDKEY;
  ABindings.Rotate := AM_ROTATEKEY;
  ABindings.Textured := AM_TEXTUREDAUTOMAP;
  ABindings.Mark := AM_MARKKEY;
  ABindings.ClearMarks := AM_CLEARMARKKEY;
end;

//==============================================================================
//
// AM_Responder
//
//==============================================================================
class function TAutomapRoutines.AM_Responder(AEv: Pevent_t): boolean;
var
  LMessage: string;
  LBindings: TAutomapKeyBindings;
begin
  result := false;

  if TAutomapRoutines.amstate = am_inactive then
  begin
    if (AEv._type = ev_keydown) and (AEv.data1 = AM_TONGLEKEY) then
    begin
      if allowautomapoverlay then
        TAutomapRoutines.amstate := automapstate_t((Ord(TAutomapRoutines.amstate) + 1) mod Ord(AM_NUMSTATES))
      else
      begin
        if TAutomapRoutines.amstate = am_inactive then
          TAutomapRoutines.amstate := am_only
        else
          TAutomapRoutines.amstate := am_inactive
      end;
      AM_Start;
      TGameSession.viewactive := false;
      result := true;
    end;
  end
  else if AEv._type = ev_keydown then
  begin
    result := true;
    TAutomapRoutines.AM_GetKeyBindings(LBindings);
    case TAutomapKeys.Classify(LBindings, AEv.data1) of
      akcPanRight:
        begin
          if not am_navigator.FollowPlayer then
            am_navigator.PanX := am_view.FrameToMap(F_PANINC)
          else
            result := false;
        end;
      akcPanLeft:
        begin
          if not am_navigator.FollowPlayer then
            am_navigator.PanX := -am_view.FrameToMap(F_PANINC)
          else
            result := false;
        end;
      akcPanUp:
        begin
          if not am_navigator.FollowPlayer then
            am_navigator.PanY := am_view.FrameToMap(F_PANINC)
          else
            result := false;
        end;
      akcPanDown:
        begin
          if not am_navigator.FollowPlayer then
            am_navigator.PanY := -am_view.FrameToMap(F_PANINC)
          else
            result := false;
        end;
      akcZoomOut:
        am_navigator.SetZoom(AUTOMAP_ZOOM_OUT, AUTOMAP_ZOOM_IN);
      akcZoomIn:
        am_navigator.SetZoom(AUTOMAP_ZOOM_IN, AUTOMAP_ZOOM_OUT);
      akcToggle:
        begin
          TAutomapRoutines.amstate := automapstate_t((Ord(TAutomapRoutines.amstate) + 1) mod Ord(AM_NUMSTATES));
          if TAutomapRoutines.amstate <> am_only then
          begin
            TAutomapData.bigstate := false;
            TGameSession.viewactive := true;
            if TAutomapRoutines.amstate = am_inactive then
              AM_Stop;
          end;
        end;
      akcGoBig:
        begin
          TAutomapData.bigstate := not TAutomapData.bigstate;
          if TAutomapData.bigstate then
          begin
            am_navigator.SaveScaleAndLocation;
            TAutomapRoutines.AM_minOutWindowScale;
          end
          else
            am_navigator.RestoreScaleAndLocation(TAutomapRoutines.AM_PlayerX, TAutomapRoutines.AM_PlayerY);
        end;
      akcFollow:
        begin
          am_navigator.FollowPlayer := not am_navigator.FollowPlayer;
          am_navigator.ForgetPlayerLocation;
          // the texts of Doom are in TDoomTexts (issue #278); the other games still have the variables
{$IF DEFINED(DOOM)}
          if am_navigator.FollowPlayer then
            TAutomapRoutines.plr._message := TDoomTexts.AMSTR_FOLLOWON
          else
            TAutomapRoutines.plr._message := ShortString(TDoomTexts.AMSTR_FOLLOWOFF);
{$ELSEIF DEFINED(STRIFE)}
          if am_navigator.FollowPlayer then
            TAutomapRoutines.plr._message := TStrifeTexts.AMSTR_FOLLOWON
          else
            TAutomapRoutines.plr._message := ShortString(TStrifeTexts.AMSTR_FOLLOWOFF);
{$ELSEIF DEFINED(HERETIC)}
          if am_navigator.FollowPlayer then
            TAutomapRoutines.plr._message := THereticTexts.AMSTR_FOLLOWON
          else
            TAutomapRoutines.plr._message := ShortString(THereticTexts.AMSTR_FOLLOWOFF);
{$ELSEIF DEFINED(HEXEN)}
          if am_navigator.FollowPlayer then
            TAutomapRoutines.plr._message := THexenTexts.AMSTR_FOLLOWON
          else
            TAutomapRoutines.plr._message := ShortString(THexenTexts.AMSTR_FOLLOWOFF);
{$ELSE}
          if am_navigator.FollowPlayer then
            TAutomapRoutines.plr._message := AMSTR_FOLLOWON
          else
            TAutomapRoutines.plr._message := ShortString(AMSTR_FOLLOWOFF);
{$IFEND}
        end;
      akcGrid:
        begin
          automapgrid := not automapgrid;
{$IF DEFINED(DOOM)}
          if automapgrid then
            TAutomapRoutines.plr._message := TDoomTexts.AMSTR_GRIDON
          else
            TAutomapRoutines.plr._message := ShortString(TDoomTexts.AMSTR_GRIDOFF);
{$ELSEIF DEFINED(STRIFE)}
          if automapgrid then
            TAutomapRoutines.plr._message := TStrifeTexts.AMSTR_GRIDON
          else
            TAutomapRoutines.plr._message := ShortString(TStrifeTexts.AMSTR_GRIDOFF);
{$ELSEIF DEFINED(HERETIC)}
          if automapgrid then
            TAutomapRoutines.plr._message := THereticTexts.AMSTR_GRIDON
          else
            TAutomapRoutines.plr._message := ShortString(THereticTexts.AMSTR_GRIDOFF);
{$ELSEIF DEFINED(HEXEN)}
          if automapgrid then
            TAutomapRoutines.plr._message := THexenTexts.AMSTR_GRIDON
          else
            TAutomapRoutines.plr._message := ShortString(THexenTexts.AMSTR_GRIDOFF);
{$ELSE}
          if automapgrid then
            TAutomapRoutines.plr._message := AMSTR_GRIDON
          else
            TAutomapRoutines.plr._message := ShortString(AMSTR_GRIDOFF);
{$IFEND}
        end;
      akcRotate:
        begin
          allowautomaprotate := not allowautomaprotate;
{$IF DEFINED(DOOM)}
          if allowautomaprotate then
            TAutomapRoutines.plr._message := TDoomTexts.AMSTR_ROTATEON
          else
            TAutomapRoutines.plr._message := ShortString(TDoomTexts.AMSTR_ROTATEOFF);
{$ELSEIF DEFINED(STRIFE)}
          if allowautomaprotate then
            TAutomapRoutines.plr._message := TStrifeTexts.AMSTR_ROTATEON
          else
            TAutomapRoutines.plr._message := ShortString(TStrifeTexts.AMSTR_ROTATEOFF);
{$ELSEIF DEFINED(HERETIC)}
          if allowautomaprotate then
            TAutomapRoutines.plr._message := THereticTexts.AMSTR_ROTATEON
          else
            TAutomapRoutines.plr._message := ShortString(THereticTexts.AMSTR_ROTATEOFF);
{$ELSEIF DEFINED(HEXEN)}
          if allowautomaprotate then
            TAutomapRoutines.plr._message := THexenTexts.AMSTR_ROTATEON
          else
            TAutomapRoutines.plr._message := ShortString(THexenTexts.AMSTR_ROTATEOFF);
{$ELSE}
          if allowautomaprotate then
            TAutomapRoutines.plr._message := AMSTR_ROTATEON
          else
            TAutomapRoutines.plr._message := ShortString(AMSTR_ROTATEOFF);
{$IFEND}
        end;
      akcTextured:
        begin
          texturedautomap := not texturedautomap;
          if texturedautomap then
            TAutomapRoutines.plr._message := 'TEXTURED AUTOMAP ON'
          else
            TAutomapRoutines.plr._message := 'TEXTURED AUTOMAP OFF';
        end;
      akcMark:
        begin
{$IF DEFINED(DOOM)}
          TDelphiRoutines.sprintf(LMessage, '%s %d', [TDoomTexts.AMSTR_MARKEDSPOT, am_marks.NextIndex]);
{$ELSEIF DEFINED(STRIFE)}
          TDelphiRoutines.sprintf(LMessage, '%s %d', [TStrifeTexts.AMSTR_MARKEDSPOT, am_marks.NextIndex]);
{$ELSEIF DEFINED(HERETIC)}
          TDelphiRoutines.sprintf(LMessage, '%s %d', [THereticTexts.AMSTR_MARKEDSPOT, am_marks.NextIndex]);
{$ELSEIF DEFINED(HEXEN)}
          TDelphiRoutines.sprintf(LMessage, '%s %d', [THexenTexts.AMSTR_MARKEDSPOT, am_marks.NextIndex]);
{$ELSE}
          TDelphiRoutines.sprintf(LMessage, '%s %d', [AMSTR_MARKEDSPOT, am_marks.NextIndex]);
{$IFEND}
          TAutomapRoutines.plr._message := ShortString(LMessage);
          TAutomapRoutines.AM_addMark;
        end;
      akcClearMarks:
        begin
          TAutomapRoutines.AM_clearMarks;
{$IF DEFINED(DOOM)}
          TAutomapRoutines.plr._message := ShortString(TDoomTexts.AMSTR_MARKSCLEARED);
{$ELSEIF DEFINED(STRIFE)}
          TAutomapRoutines.plr._message := ShortString(TStrifeTexts.AMSTR_MARKSCLEARED);
{$ELSEIF DEFINED(HERETIC)}
          TAutomapRoutines.plr._message := ShortString(THereticTexts.AMSTR_MARKSCLEARED);
{$ELSEIF DEFINED(HEXEN)}
          TAutomapRoutines.plr._message := ShortString(THexenTexts.AMSTR_MARKSCLEARED);
{$ELSE}
          TAutomapRoutines.plr._message := ShortString(AMSTR_MARKSCLEARED);
{$IFEND}
        end;
    else
      result := false;
    end;
  end
  else if AEv._type = ev_keyup then
  begin
    result := false;
    TAutomapRoutines.AM_GetKeyBindings(LBindings);
    case TAutomapKeys.Classify(LBindings, AEv.data1) of
      akcPanRight,
      akcPanLeft:
        begin
          if not am_navigator.FollowPlayer then
            am_navigator.PanX := 0;
        end;
      akcPanUp,
      akcPanDown:
        begin
          if not am_navigator.FollowPlayer then
            am_navigator.PanY := 0;
        end;
      akcZoomOut,
      akcZoomIn:
        am_navigator.SetZoom(FRACUNIT, FRACUNIT);
    end;
  end;

end;
//
//
//
var
  litelevels: array[0..NUMLITELEVELS - 1] of integer = (0, 4, 7, 10, 12, 14, 15, 15);

//==============================================================================
//
// AM_Ticker
//
//==============================================================================
class procedure TAutomapRoutines.AM_Ticker;
begin
  if TAutomapRoutines.amstate = am_inactive then
    exit;

  inc(TAutomapRoutines.amclock);

  // follow the player, change the zoom and the location of the window
  TAutomapRoutines.AM_CheckConfigured;
  am_navigator.Tick(TAutomapRoutines.AM_PlayerX, TAutomapRoutines.AM_PlayerY);

    // Update light level
    // AM_updateLightLev();

end;

//
// Clear automap frame buffer.
//
{$IFNDEF OPENGL}

//==============================================================================
//
// AM_clearFB
//
//==============================================================================
class procedure TAutomapRoutines.AM_clearFB(AColor: integer);
var
  LC: Cardinal;
{$IF DEFINED(HERETIC)}
  LDest: PLongWord;
  LDeststop: PLongWord;
{$ELSEIF DEFINED(HEXEN)}
  LDest: PLongWord;
  LDeststop: PLongWord;
  LRemain: integer;
  LActual: integer;
  LY: integer;
{$ENDIF}
begin
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  if Assigned(TAutomapRoutines.maplump) and (TAutomapRoutines.maplumpsize > 0) then
{$ELSE}
  if TRendererHires.videomode = vm32bit then
{$ENDIF}
  begin
{$IF DEFINED(HERETIC)}
    TDelphiRoutines.memcpy(screens[SCN_TMP], TAutomapRoutines.maplump, TAutomapRoutines.maplumpsize);
    TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, TAutomapRoutines.maplumpheight, 0, 0, SCN_FG, true);
{$ELSEIF DEFINED(HEXEN)}
    LRemain := SB_Y;
    TDelphiRoutines.memcpy(screens[SCN_TMP], TAutomapRoutines.maplump, TAutomapRoutines.maplumpsize);
    LY := 0;
    while LRemain > 0 do
    begin
      LActual := LRemain;
      if LActual > TAutomapRoutines.maplumpheight then
      begin
        LActual := TAutomapRoutines.maplumpheight;
        LRemain := LRemain - TAutomapRoutines.maplumpheight;
      end
      else
        LRemain := 0;
      TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, LActual, 0, LY, SCN_FG, true);
      LY := LY + LActual;
    end;
{$ELSE}
    LC := videopal[AColor];
    TWorkerRoutines.MT_memseti(TAutomapRoutines.fb32, LC, TAutomapRoutines.f_w * TAutomapRoutines.f_h);
{$ENDIF}
  end
  else
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  begin
    if TRendererHires.videomode = vm32bit then
    begin
      LC := videopal[AColor];
      LDest := @TAutomapRoutines.fb32[0];
      LDeststop := @TAutomapRoutines.fb32[TAutomapRoutines.f_w * TAutomapRoutines.f_h];
      while NativeInt(LDest) < NativeInt(LDeststop) do
      begin
        LDest^ := LC;
        inc(LDest);
      end;
    end
    else
      TWorkerRoutines.MT_memset(TAutomapRoutines.fb, AColor, TAutomapRoutines.f_w * TAutomapRoutines.f_h);
  end;
{$ELSE}
    TWorkerRoutines.MT_memset(TAutomapRoutines.fb, AColor, TAutomapRoutines.f_w * TAutomapRoutines.f_h);
{$ENDIF}
end;
{$ENDIF}

//==============================================================================
// AM_clipMline
//
// Automap clipping of lines (Cohen-Sutherland, in IdTech1\Automap).
//
//==============================================================================
class function TAutomapRoutines.AM_clipMline(AMl: Pmline_t; AFl: Pfline_t): boolean;
begin
  result := am_view.ClipLine(AMl^, AFl^);
end;
//==============================================================================
// AM_drawFline
//
// Classic Bresenham w/ whatever optimizations needed for speed
//
//==============================================================================
class procedure TAutomapRoutines.AM_drawFline(AFl: Pfline_t; AColor: integer);
{$IFDEF OPENGL}
begin
  TGlAutomapRoutines.gld_AddAutomapLine(AFl.a.x, AFl.a.y, AFl.b.x, AFl.b.y,  videopal[AColor]);
end;
{$ELSE}
var
  LTarget: TAutomapRasterTarget;
begin
  // For debugging only
{$IFDEF DEBUG}
  if (AFl.a.x < 0) or (AFl.a.x >= TAutomapRoutines.f_w) or
     (AFl.a.y < 0) or (AFl.a.y >= TAutomapRoutines.f_h) or
     (AFl.b.x < 0) or (AFl.b.x >= TAutomapRoutines.f_w) or
     (AFl.b.y < 0) or (AFl.b.y >= TAutomapRoutines.f_h) then
  begin
    I_Error('AM_drawFline(): fuck!');
    exit;
  end;
{$ENDIF}

  // The Bresenham is TAutomapLineRasterizer of IdTech1\Automap: here the
  // buffer and, in overlay mode, the window of the view that clips the line
  LTarget.Width := TAutomapRoutines.f_w;
  // JVAL Clip line if in overlay mode
  LTarget.Clipped := TAutomapRoutines.amstate = am_overlay;
  LTarget.ClipLeft := TRendererDraw.viewwindowx;
  LTarget.ClipTop := TRendererDraw.viewwindowy;
  LTarget.ClipRight := TRendererDraw.viewwindowx + TRendererDraw.viewwidth;
  LTarget.ClipBottom := TRendererDraw.viewwindowy + TRendererDraw.viewheight;
  if TRendererHires.videomode = vm32bit then
  begin
    LTarget.Pixels := TAutomapRoutines.fb32;
    TAutomapLineRasterizer.Draw32(LTarget, AFl^, videopal[AColor]);
  end
  else
  begin
    LTarget.Pixels := TAutomapRoutines.fb;
    TAutomapLineRasterizer.Draw8(LTarget, AFl^, AColor);
  end;
end;
{$ENDIF}

//
// Clip lines, draw visible parts of lines.
//

//==============================================================================
//
// AM_drawMline
//
//==============================================================================
class procedure TAutomapRoutines.AM_drawMline(AMl: Pmline_t; AColor: integer);
begin
  if AM_clipMline(AMl, @TAutomapData.fl) then
    AM_drawFline(@TAutomapData.fl, AColor); // draws it on frame buffer using fb coords
end;

//==============================================================================
// AM_drawGrid
//
// Draws flat (floor/ceiling tile) aligned grid lines.
//
//==============================================================================
class procedure TAutomapRoutines.AM_drawGrid(AColor: integer);
var
  LX, LY: fixed_t;
  LStart, LFinish: fixed_t;
  LMl: mline_t;
  LDw, LDh: double;
  LMinlen, LExtx, LExty: fixed_t;
  LMinx, LMiny: fixed_t;
  LRx, LRy: fixed_t;
  LWindow: TAutomapWindow;
begin
  LWindow := am_view.Window;
  LDw := LWindow.MapWidth;
  LDh := LWindow.MapHeight;

  LMinlen := trunc(sqrt(2.0 * LDw * LDw + 2.0 * LDh * LDh));
  LExtx := (LMinlen - LWindow.MapWidth) div 2;
  LExty := (LMinlen - LWindow.MapHeight) div 2;

  LMinx := LWindow.MapX;
  LMiny := LWindow.MapY;

  LRx := TAutomapRoutines.plr.mo.x div FRACTOMAPUNIT;
  LRy := TAutomapRoutines.plr.mo.y div FRACTOMAPUNIT;

  // Figure out start of vertical gridlines
  LStart := LWindow.MapX - LExtx;
  if ((LStart - TSetupBaseRoutines.bmaporgx div FRACTOMAPUNIT) mod (MAPBLOCKUNITS * FRACUNIT)) <> 0 then
    LStart := LStart {+ (MAPBLOCKUNITS * FRACUNIT)}
          - ((LStart - TSetupBaseRoutines.bmaporgx div FRACTOMAPUNIT) mod (MAPBLOCKUNITS * FRACUNIT));
  LFinish := LMinx + LMinlen - LExtx;

  // draw vertical gridlines
  LX := LStart;
  while LX < LFinish do
  begin
    LMl.a.x := LX;
    LMl.b.x := LX;
    LMl.a.y := LMiny - LExty;
    LMl.b.y := LMl.a.y + LMinlen;

    if allowautomaprotate then
    begin
      TAutomapRotation.Rotate(LMl.a.x, LMl.a.y, ANG90 - TAutomapRoutines.plr.mo.angle, LRx, LRy);
      TAutomapRotation.Rotate(LMl.b.x, LMl.b.y, ANG90 - TAutomapRoutines.plr.mo.angle, LRx, LRy);
    end;

    AM_drawMline(@LMl, AColor);
    LX := LX + (MAPBLOCKUNITS * MAPUNIT);
  end;

  // Figure out start of horizontal gridlines
  LStart := LMiny - LExty;
  if ((LStart - TSetupBaseRoutines.bmaporgy) mod (MAPBLOCKUNITS * FRACUNIT)) <> 0 then
    LStart := LStart {+ (MAPBLOCKUNITS * FRACUNIT)}
          - ((LStart - TSetupBaseRoutines.bmaporgy) mod (MAPBLOCKUNITS * FRACUNIT));
  LFinish := LMiny + LMinlen - LExty;

  // draw horizontal gridlines
  LY := LStart;
  while LY < LFinish do
  begin
    LMl.a.x := LMinx - LExtx;
    LMl.b.x := LMl.a.x + LMinlen;
    LMl.a.y := LY;
    LMl.b.y := LY;

    if allowautomaprotate then
    begin
      TAutomapRotation.Rotate(LMl.a.x, LMl.a.y, ANG90 - TAutomapRoutines.plr.mo.angle, LRx, LRy);
      TAutomapRotation.Rotate(LMl.b.x, LMl.b.y, ANG90 - TAutomapRoutines.plr.mo.angle, LRx, LRy);
    end;

    AM_drawMline(@LMl, AColor);
    LY := LY + (MAPBLOCKUNITS * MAPUNIT);
  end;
end;

//==============================================================================
//
// AM_rotate_dbl
//
//==============================================================================
class procedure TAutomapRoutines.AM_rotate_dbl(AX: Pfixed_t; AY: Pfixed_t; AA: angle_t; AXpos, AYpos: fixed_t);
begin
  TAutomapRotation.RotateExact(AX^, AY^, AA, AXpos, AYpos);
end;
//==============================================================================
// AM_drawWalls
//
// Determines visible lines, draws them.
// This is LineDef based, not LineSeg based.
//
//==============================================================================
class procedure TAutomapRoutines.AM_drawWalls;
var
  LI: integer;
  LL: mline_t;
  LPl: Pline_t;
  LPlrx, LPlry: fixed_t;
  LPlra: angle_t;
  LColor: integer;
begin
  LPlrx := TAutomapRoutines.plr.mo.x div FRACTOMAPUNIT;
  LPlry := TAutomapRoutines.plr.mo.y div FRACTOMAPUNIT;
  LPlra := ANG90 - TAutomapRoutines.plr.mo.angle;
  LPl := @TSetupBaseRoutines.lines[0];
  for LI := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    LL.a.x := LPl.v1.x div FRACTOMAPUNIT;
    LL.a.y := LPl.v1.y div FRACTOMAPUNIT;
    LL.b.x := LPl.v2.x div FRACTOMAPUNIT;
    LL.b.y := LPl.v2.y div FRACTOMAPUNIT;

    if allowautomaprotate then
    begin
      TAutomapRotation.Rotate(LL.a.x, LL.a.y, LPlra, LPlrx, LPlry);
      TAutomapRotation.Rotate(LL.b.x, LL.b.y, LPlra, LPlrx, LPlry);
    end;

    if (TAutomapRoutines.am_cheating <> 0) or (LPl.flags and ML_MAPPED <> 0) then
    begin
      if (LPl.flags and LINE_NEVERSEE <> 0) and (TAutomapRoutines.am_cheating = 0) then
      begin
        inc(LPl);
        continue;
      end;
      // the color of a wall is a rule of the game (DelphiDoom.Engine.Automap.Rules)
      if TAutomapGameRules.MappedWallColor(LPl, TAutomapRoutines.am_cheating, TAutomapRoutines.lightlev, LColor) then
        AM_drawMline(@LL, LColor);
    end
    else if TAutomapGameRules.ShowsAllMapLines(TAutomapRoutines.plr.powers[Ord(pw_allmap)] <> 0, TGameSession.GameMap) then
    begin
      if LPl.flags and LINE_NEVERSEE = 0 then
        AM_drawMline(@LL, TAutomapGameRules.AllMapWallColor);
    end;
    inc(LPl);
  end;
end;

//==============================================================================
//
// AM_drawLineCharacter
//
//==============================================================================
class procedure TAutomapRoutines.AM_drawLineCharacter(ALineguy: Pmline_tArray; ALineguylines: integer;
  AScale: fixed_t; AAngle: angle_t; AColor: integer;
  AX: fixed_t; AY: fixed_t);
var
  LI: integer;
  LL: mline_t;
  LPlg: Pmline_t;
begin
  if allowautomaprotate then
    AAngle := AAngle + ANG90 - TAutomapRoutines.plr.mo.angle;

  LPlg := @ALineguy[0];
  for LI := 0 to ALineguylines - 1 do
  begin
    LL.a.x := LPlg.a.x;
    LL.a.y := LPlg.a.y;

    if AScale <> 0 then
    begin
      LL.a.x := TEngineFixedRoutines.FixedMul(AScale, LL.a.x);
      LL.a.y := TEngineFixedRoutines.FixedMul(AScale, LL.a.y);
    end;

    if AAngle <> 0 then
      AM_rotate_dbl(@LL.a.x, @LL.a.y, AAngle, 0, 0);

    LL.a.x := LL.a.x + AX;
    LL.a.y := LL.a.y + AY;

    LL.b.x := LPlg.b.x;
    LL.b.y := LPlg.b.y;

    if AScale <> 0 then
    begin
      LL.b.x := TEngineFixedRoutines.FixedMul(AScale, LL.b.x);
      LL.b.y := TEngineFixedRoutines.FixedMul(AScale, LL.b.y);
    end;

    if AAngle <> 0 then
      AM_rotate_dbl(@LL.b.x, @LL.b.y, AAngle, 0, 0);

    LL.b.x := LL.b.x + AX;
    LL.b.y := LL.b.y + AY;

    AM_drawMline(@LL, AColor);
    inc(LPlg);
  end;
end;

//==============================================================================
//
// AM_drawPlayerTrace
//
//==============================================================================
class procedure TAutomapRoutines.AM_drawPlayerTrace(const AP: Pplayer_t; const AColor1: Integer);
const
  PTRACECOLORRANGE = AM_TRACE_COLOR_RANGE;
var
  LI: integer;
  LX, LY, LX2, LY2: fixed_t;
  LTrace: Pplayertrace_t;
  LPlrx, LPlry: fixed_t;
  LPlra: angle_t;
  LTraceline: mline_t;
  LColor: integer;
  LColordiff: integer;
begin
  LPlrx := TAutomapRoutines.plr.mo.x div FRACTOMAPUNIT;
  LPlry := TAutomapRoutines.plr.mo.y div FRACTOMAPUNIT;
  LPlra := ANG90 - TAutomapRoutines.plr.mo.angle;

  LX2 := LPlrx;
  LY2 := LPlry;

  automaptraceplayer := TDelphiRoutines.ibetween(automaptraceplayer, 0, NUMPLAYERTRACEHISTORY - 1);
  for LI := 1 to automaptraceplayer do
  begin
    LTrace := TPlayerTraceRoutines.P_GetPlayerTraceAtPos(AP, LI);
    if Assigned(LTrace) then
    begin
      LX := LTrace.x div FRACTOMAPUNIT;
      LY := LTrace.y div FRACTOMAPUNIT;

      if allowautomaprotate then
        TAutomapRotation.Rotate(LX, LY, LPlra, LPlrx, LPlry);

      if TMapUtilRoutines.P_AproxDistance(LX - LX2, LY - LY2) < (128 * FRACUNIT) div FRACTOMAPUNIT then
      begin

        LColordiff := (LI + TTickState.LevelTime div 4) and (2 * PTRACECOLORRANGE - 1);
        if LColordiff > PTRACECOLORRANGE then
          LColordiff := 2 * PTRACECOLORRANGE - LColordiff;

        LColor := AColor1 + LColordiff;

        AM_drawLineCharacter
          (@traceplayer_guy, NUMTTRACEPLAYERLINES, 4 * FRACUNIT, LTrace.angle,
           LColor, LX, LY);

        LTraceline.a.x := LX2 div 2 + LX div 2;
        LTraceline.a.y := LY2 div 2 + LY div 2;
        LTraceline.b.x := LX2;
        LTraceline.b.y := LY2;
        AM_drawMline(@LTraceline, LColor);
      end;
      LX2 := LX;
      LY2 := LY;
    end;
  end;
end;

//==============================================================================
//
// AM_drawPlayers
//
//==============================================================================
class procedure TAutomapRoutines.AM_drawPlayers;
var
  LI: integer;
  LP: Pplayer_t;
  LTheir_color, LColor, LTrcolor: integer;
  LX, LY: fixed_t;
begin
  if not TGameSession.NetGame then
  begin
    if TAutomapRoutines.am_cheating <> 0 then
      AM_drawLineCharacter
        (@cheat_player_arrow, NUMCHEATPLYRLINES, 0,
        TAutomapRoutines.plr.mo.angle, AM_OWN_CHEAT_ARROW_COLOR, TAutomapRoutines.plr.mo.x div FRACTOMAPUNIT, TAutomapRoutines.plr.mo.y div FRACTOMAPUNIT)
    else
      AM_drawLineCharacter
        (@player_arrow, NUMPLYRLINES, 0, TAutomapRoutines.plr.mo.angle,
        AM_OWN_ARROW_COLOR, TAutomapRoutines.plr.mo.x div FRACTOMAPUNIT, TAutomapRoutines.plr.mo.y div FRACTOMAPUNIT);
    AM_drawPlayerTrace(TAutomapRoutines.plr, AM_OWN_TRACE_COLOR);
    exit;
  end;

  LTheir_color := -1;
  for LI := 0 to MAXPLAYERS - 1 do
  begin
    inc(LTheir_color);
    LP := @TGameSession.Players[LI];

    if (TGameSession.DeathMatch <> 0) and not TGameSession.SingleDemo and (LP <> TAutomapRoutines.plr) then
      continue;

    if not TGameSession.PlayerInGame[LI] then
      continue;

    // the colors of the other players are a rule of the game (DelphiDoom.Engine.Automap.Rules)
    TAutomapGameRules.OtherPlayerColors(LTheir_color, LP, LColor, LTrcolor);

    LX := LP.mo.x;
    LY := LP.mo.y;

    if allowautomaprotate then
      TAutomapRotation.Rotate(LX, LY, ANG90 - TAutomapRoutines.plr.mo.angle, TAutomapRoutines.plr.mo.x div FRACTOMAPUNIT, TAutomapRoutines.plr.mo.y div FRACTOMAPUNIT);

    AM_drawLineCharacter
      (@player_arrow, NUMPLYRLINES, 0, LP.mo.angle,
       LColor, LX div FRACTOMAPUNIT, LY div FRACTOMAPUNIT);

    AM_drawPlayerTrace(LP, LTrcolor);
  end;
end;

//==============================================================================
//
// AM_drawThings
//
//==============================================================================
class procedure TAutomapRoutines.AM_drawThings;
var
  LI: integer;
  LT: Pmobj_t;
  LX, LY: fixed_t;
  LPlrx, LPlry: fixed_t;
  LPlra: angle_t;
  LStyle: TAutomapThingStyle;
begin
  LPlrx := TAutomapRoutines.plr.mo.x div FRACTOMAPUNIT;
  LPlry := TAutomapRoutines.plr.mo.y div FRACTOMAPUNIT;
  LPlra := ANG90 - TAutomapRoutines.plr.mo.angle;
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    LT := TSetupBaseRoutines.sectors[LI].thinglist;
    while Assigned(LT) do
    begin
      LX := LT.x div FRACTOMAPUNIT;
      LY := LT.y div FRACTOMAPUNIT;

      if allowautomaprotate then
        TAutomapRotation.Rotate(LX, LY, LPlra, LPlrx, LPlry);

      // the figure and the color of a thing are a rule of the game (DelphiDoom.Engine.Automap.Rules)
      TAutomapGameRules.DescribeThing(LT, TAutomapRoutines.lightlev, LStyle);
      case LStyle.Shape of
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
        atsKeySquare:
          AM_drawLineCharacter(
            @keysquare, NUMKEYSQUARELINES,
            LStyle.Scale, ANGLE_MAX - LPlra, LStyle.Color, LX, LY);
{$ENDIF}
        atsTriangle:
          AM_drawLineCharacter
            (@triangle_guy, NUMTRIANGLEGUYLINES,
            LStyle.Scale, LT.angle, LStyle.Color, LX, LY);
      else
        AM_drawLineCharacter
          (@thintriangle_guy, NUMTHINTRIANGLEGUYLINES,
          LStyle.Scale, LT.angle, LStyle.Color, LX, LY);
      end;
      LT := LT.snext;
    end;
  end;
end;

//==============================================================================
//
// AM_drawMarks
//
//==============================================================================
class procedure TAutomapRoutines.AM_drawMarks;
var
  LI, LFx, LFy, LW, LH: integer;
begin
  for LI := 0 to AM_NUMMARKPOINTS - 1 do
  begin
    if am_marks.IsUsed(LI) then
    begin
      LW := 5; // because something's wrong with the wad, i guess
      LH := 6; // because something's wrong with the wad, i guess
      LFx := am_marks.Point(LI).X;
      LFy := am_marks.Point(LI).Y;

      if allowautomaprotate then
        TAutomapRotation.Rotate(LFx, LFy, ANG90 - TAutomapRoutines.plr.mo.angle, TAutomapRoutines.plr.mo.x div FRACTOMAPUNIT, TAutomapRoutines.plr.mo.y div FRACTOMAPUNIT);

      LFx := am_view.MapToFrameX(LFx);
      LFy := am_view.MapToFrameY(LFy);

      if (LFx >= TAutomapRoutines.f_x) and (LFx <= TAutomapRoutines.f_w - LW) and (LFy >= TAutomapRoutines.f_y) and (LFy <= TAutomapRoutines.f_h - LH) then
{$IFDEF OPENGL}
        TGlAutomapRoutines.gld_AddAutomapPatch(LFx, LFy, TAutomapRoutines.marknumsid[LI])
{$ELSE}
        TVideoRoutines.V_DrawPatchZoomed(LFx, LFy, SCN_FG, TAutomapRoutines.marknums[LI], false, FRACUNIT * SCREENHEIGHT div 200);
{$ENDIF}
    end;
  end;
end;

//==============================================================================
//
// AM_drawCrosshair
//
//==============================================================================
class procedure TAutomapRoutines.AM_drawCrosshair(AColor: integer);
begin
{$IFNDEF OPENGL}
  if TRendererHires.videomode = vm32bit then
    TAutomapRoutines.fb32[(TAutomapRoutines.f_w * (TAutomapRoutines.f_h div 2)) + (TAutomapRoutines.f_w div 2)] := videopal[AColor] // single point for now
  else
    TAutomapRoutines.fb[(TAutomapRoutines.f_w * (TAutomapRoutines.f_h div 2)) + (TAutomapRoutines.f_w div 2)] := AColor; // single point for now
{$ELSE}
  TGlAutomapRoutines.gld_AddAutomapLine(TAutomapRoutines.f_w div 2 - 1, TAutomapRoutines.f_h div 2, TAutomapRoutines.f_w div 2 + 1, TAutomapRoutines.f_h div 2,  videopal[AColor]);
  TGlAutomapRoutines.gld_AddAutomapLine(TAutomapRoutines.f_w div 2, TAutomapRoutines.f_h div 2 - 1, TAutomapRoutines.f_w div 2, TAutomapRoutines.f_h div 2 + 1,  videopal[AColor]);
{$ENDIF}
end;

//==============================================================================
//
// AM_Drawer
//
//==============================================================================
class procedure TAutomapRoutines.AM_Drawer;
begin
  if TAutomapRoutines.amstate = am_inactive then
    exit;

  if am_navigator.FollowPlayer then
    am_navigator.CenterOnPlayer(TAutomapRoutines.plr.mo.x, TAutomapRoutines.plr.mo.y);

  if TAutomapRoutines.amstate = am_only then
  begin
{$IFDEF OPENGL}
    TGlAutomapRoutines.gld_ClearAMBuffer(TAutomapRoutines.f_w, TAutomapRoutines.f_h, TAutomapGameRules.GlBackgroundColor);
{$ELSE}
    TAutomapRoutines.AM_clearFB(TAutomapGameRules.BackgroundIndex);
{$ENDIF}
    if texturedautomap then
    begin
      TAutomapTextured.AM_setSubSectorDrawFuncs;
      TAutomapTextured.AM_drawSubSectors(am_view.Window);
    end;
  end;
  if automapgrid then
    TAutomapRoutines.AM_drawGrid(GRIDCOLORS);
  TAutomapRoutines.AM_drawWalls;

  TAutomapRoutines.AM_drawMarks;

  TAutomapRoutines.AM_drawPlayers;
  if TAutomapGameRules.ShowsThings(TAutomapRoutines.am_cheating, TAutomapRoutines.plr.powers[Ord(pw_allmap)] <> 0) then
    TAutomapRoutines.AM_drawThings;
  TAutomapRoutines.AM_drawCrosshair(XHAIRCOLORS);

{$IFDEF OPENGL}
  TGlAutomapRoutines.gld_DrawAutomap;
{$ENDIF}
end;

//==============================================================================
//
// AM_Init
//
//==============================================================================
class procedure TAutomapRoutines.AM_Init;
begin
  TAutomapTextured.AM_InitTextured;

  // The line drawings are TAutomapShapes (IdTech1\Automap)
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  TAutomapShapes.FillPlayerArrow(@player_arrow[0], assRaven);
{$ELSE}
  TAutomapShapes.FillPlayerArrow(@player_arrow[0], assDoom);
{$ENDIF}
  TAutomapShapes.FillCheatPlayerArrow(@cheat_player_arrow[0]);
  TAutomapShapes.FillTriangleGuy(@triangle_guy[0]);
  TAutomapShapes.FillThinTriangleGuy(@thintriangle_guy[0]);
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  TAutomapShapes.FillKeySquare(@keysquare[0]);
{$ENDIF}
  TAutomapShapes.FillTracePlayerGuy(@traceplayer_guy[0]);

////////////////////////////////////////////////////////////////////////////////
  cheat_amap.sequence := AnsiString(TEngineCheatRoutines.get_cheatseq_string(cheat_amap_seq));
  cheat_amap.p := TEngineCheatRoutines.get_cheatseq_string(0);

////////////////////////////////////////////////////////////////////////////////
  TDelphiRoutines.ZeroMemory(@TAutomapData.st_notify_AM_initVariables, SizeOf(TAutomapData.st_notify_AM_initVariables));
  TAutomapData.st_notify_AM_initVariables._type := ev_keyup;
  TAutomapData.st_notify_AM_initVariables.data1 := AM_MSGENTERED;

////////////////////////////////////////////////////////////////////////////////
  TDelphiRoutines.ZeroMemory(@TAutomapData.st_notify_AM_Stop, SizeOf(TAutomapData.st_notify_AM_Stop));
  TAutomapData.st_notify_AM_Stop._type := ev_keyup;
  TAutomapData.st_notify_AM_Stop.data1 := AM_MSGEXITED;

  TConsoleCommandRoutines.C_AddCmd('allowautomapoverlay', @TAutomapRoutines.CmdAllowautomapoverlay);
end;

//==============================================================================
//
// AM_ShutDown
//
//==============================================================================
class procedure TAutomapRoutines.AM_ShutDown;
begin
  TAutomapTextured.AM_ShutDownTextured;
end;

end.


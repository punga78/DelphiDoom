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
//  Player trace history
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_playertrace;

{$I Doom32.inc}

interface

uses
  doomdef,
  d_player,
  p_mobj_h,
  m_fixed,
  tables;

type
  playertrace_t = record  // stile-ok: S06 historic name of the record
    x, y, z: fixed_t;
    angle: angle_t;
    leveltime: integer;
  end;
  Pplayertrace_t = ^playertrace_t;

const
  NUMPLAYERTRACEHISTORY = 1024;
  HISTORYIGNOREDISTANCE = 64 * FRACUNIT;

type
  playertracehistory_t = record  // stile-ok: S05, S06 historic record of the unit
    numitems: integer;
    rover: integer;
    data: array[0..NUMPLAYERTRACEHISTORY - 1] of playertrace_t;
  end;
  Pplayertracehistory_t = ^playertracehistory_t;

const
  PLAYERFOLLOWDISTANCE = 256 * FRACUNIT;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic records of the unit
  TPlayerTraceRoutines = class sealed
  public
    class var
      playerhistory: array[0..MAXPLAYERS - 1] of playertracehistory_t;
  public
    /// <summary>Records the position of the player in its trace</summary>
    class procedure P_PlayerHistoryNotify(const AP: Pplayer_t); static;
    /// <summary>Empties the trace of the player</summary>
    class procedure P_ClearPlayerHistory(const AP: Pplayer_t); static;
    /// <summary>Moves a friend along the trace of the player; true when it follows</summary>
    class function P_FollowPlayer(const AMo: Pmobj_t; const AP: Pplayer_t): boolean; static;
    /// <summary>The entry of the trace of the player at that position</summary>
    class function P_GetPlayerTraceAtPos(const AP: Pplayer_t; const AAt: Integer): Pplayertrace_t; static;
  end;

implementation

uses
  d_delphi,
  g_game,
  m_rnd,
  p_common,
  p_maputl,
  p_tick,
  p_sight,
  r_main;

//==============================================================================
//
// P_PlayerHistoryNotify
//
//==============================================================================
class procedure TPlayerTraceRoutines.P_PlayerHistoryNotify(const AP: Pplayer_t);
var
  LPid: integer;
  LHistory: Pplayertracehistory_t;
  LNrover: integer;
  LDist: fixed_t;
  LPmo: Pmobj_t;
  LItem: Pplayertrace_t;
begin
  LPid := TCommonFriendActions.PlayerToId(AP);
  if (LPid < 0) or not TGameSession.PlayerInGame[LPid] then
    exit;

  LHistory := @TPlayerTraceRoutines.playerhistory[LPid];

  LPmo := AP.mo;
  if LHistory.numitems = 0 then
    LNrover := 0
  else
  begin
    LItem := @LHistory.data[LHistory.rover];
    LDist := TMapUtilRoutines.P_AproxDistance(LPmo.x - LItem.x, LPmo.y - LItem.y);
    if LDist < HISTORYIGNOREDISTANCE div 2 then
      exit;
    if LDist < HISTORYIGNOREDISTANCE then
      if TSightRoutines.P_CheckSightXYZ(LItem.x, LItem.y, LItem.z, LPmo) then
        exit;
    LNrover := LHistory.rover + 1;
    if LNrover >= NUMPLAYERTRACEHISTORY then
      LNrover := LNrover - NUMPLAYERTRACEHISTORY;
  end;

  LItem := @LHistory.data[LNrover];
  LItem.x := LPmo.x;
  LItem.y := LPmo.y;
  LItem.z := LPmo.z;
  LItem.angle := LPmo.angle;
  LItem.leveltime := TTickState.LevelTime;
  LHistory.rover := LNrover;
  if LHistory.numitems < NUMPLAYERTRACEHISTORY then
    inc(LHistory.numitems);
end;

//==============================================================================
//
// P_ClearPlayerHistory
//
//==============================================================================
class procedure TPlayerTraceRoutines.P_ClearPlayerHistory(const AP: Pplayer_t);
var
  LPid: integer;
  LHistory: Pplayertracehistory_t;
begin
  LPid := TCommonFriendActions.PlayerToId(AP);
  if (LPid < 0) or not TGameSession.PlayerInGame[LPid] then
    exit;

  LHistory := @TPlayerTraceRoutines.playerhistory[LPid];
  TDelphiRoutines.ZeroMemory(LHistory, SizeOf(playertracehistory_t));
end;

//==============================================================================
//
// P_FollowPlayer
//
//==============================================================================
class function TPlayerTraceRoutines.P_FollowPlayer(const AMo: Pmobj_t; const AP: Pplayer_t): boolean;
var
  LPid: integer;
  LHistory: Pplayertracehistory_t;
  LI: integer;
  LHpos: integer;
  LItem: Pplayertrace_t;
  LTmp: playertrace_t;
  LBestitem: Pplayertrace_t;
  LBestitem2: Pplayertrace_t;
  LBestitem3: Pplayertrace_t;
  LBestleveltime: fixed_t;
  LBestleveltime2: fixed_t;
  LDist: fixed_t;
  LDistfromplayer: fixed_t;
  LTracefromplayer: fixed_t;
  LTics: integer;
  LAng: angle_t;
  LSpeed: integer;
  LNewx, LNewy, LNewz: fixed_t;
  LSeeplayer: boolean;

  procedure _follow_item;
  begin
    AMo.target := AP.mo;
    LAng := TRendererMain.R_PointToAngle2(AMo.x, AMo.y, LItem.x, LItem.y);
    AMo.angle := LAng;
    LSpeed := AMo.info.speed;
    if LSpeed > FRACUNIT then
      LSpeed := LSpeed div FRACUNIT;
    AMo.momx := LSpeed * TEngineTableRoutines.finecosine[LAng shr ANGLETOFINESHIFT];
    AMo.momy := LSpeed * TEngineTableRoutines.finesine[LAng shr ANGLETOFINESHIFT];
    LDist := TMapUtilRoutines.P_AproxDistance(LItem.x - AMo.x, LItem.y - AMo.y);
    LTics := (LDist - PLAYERFOLLOWDISTANCE) div (LSpeed * FRACUNIT);
    if LTics < TICRATE div 5 then
      LTics := TICRATE div 5;
    AMo.playerfollowtime := TTickState.LevelTime + LTics;
    AMo.tracefollowtimestamp := LItem.leveltime;
    AMo.flags4_ex := AMo.flags4_ex or MF4_EX_TRACEDEFINED;
    AMo.tracex := LItem.x;
    AMo.tracey := LItem.y;
    AMo.tracez := LItem.z;
  end;

begin
  result := false;
  if not Assigned(AP) then
    exit;

  LSeeplayer := TSightRoutines.P_CheckSight(AMo, AP.mo);
  if LSeeplayer then
    if Assigned(AMo.target) then
      if AMo.target <> AP.mo then
        exit;

  LDistfromplayer := TMapUtilRoutines.P_AproxDistance(AMo.x - AP.mo.x, AMo.y - AP.mo.y);
  if LDistfromplayer < PLAYERFOLLOWDISTANCE then
    if LSeeplayer then
      exit;

  LPid := TCommonFriendActions.PlayerToId(AP);
  if (LPid < 0) or not TGameSession.PlayerInGame[LPid] then
    exit;

  if AMo.flags4_ex and MF4_EX_TRACEDEFINED <> 0 then
  begin
    LDist := TMapUtilRoutines.P_AproxDistance(AMo.tracex - AMo.x, AMo.tracey - AMo.y);
    if (LDist > HISTORYIGNOREDISTANCE) and TSightRoutines.P_CheckSightXYZ(AMo.tracex, AMo.tracey, AMo.tracez, AMo) then
    begin
      LTmp.x := AMo.tracex;
      LTmp.y := AMo.tracey;
      LTmp.z := AMo.tracez;
      LTmp.leveltime := AMo.tracefollowtimestamp;
      LItem := @LTmp;
      _follow_item;
      result := true;
      exit;
    end;
  end;

  LHistory := @TPlayerTraceRoutines.playerhistory[LPid];
  LBestitem := nil;
  LBestitem2 := nil;
  LBestitem3 := nil;
  LBestleveltime := -1;
  LBestleveltime2 := -1;
  for LI := LHistory.rover downto LHistory.rover - LHistory.numitems + 1 do
  begin
    if LI < 0 then
      LHpos := NUMPLAYERTRACEHISTORY + LI
    else
      LHpos := LI;
    LItem := @LHistory.data[LHpos];
    if LItem.leveltime > AMo.tracefollowtimestamp then
    begin
      if TSightRoutines.P_CheckSightXYZ(LItem.x, LItem.y, LItem.z, AMo) then
      begin
        if LItem.leveltime > LBestleveltime then
        begin
          LBestleveltime := LItem.leveltime;
          LBestitem := LItem;
        end;
        LTracefromplayer := TMapUtilRoutines.P_AproxDistance(LItem.x - AP.mo.x, LItem.y - AP.mo.y);
        if LTracefromplayer < LDistfromplayer then
        begin
          LBestitem3 := LItem;
          LDistfromplayer := LTracefromplayer;
        end;
      end
      else if TEngineRandomRoutines.N_Random < 32 then
      begin
        TMapUtilRoutines.P_LineTrace(AMo.x, AMo.y, AMo.z, LItem.x, LItem.y, LItem.z, LNewx, LNewy, LNewz);
        if (LNewx = LItem.x) and (LNewy = LItem.y) then
        begin
          if LItem.leveltime > LBestleveltime2 then
          begin
            LBestleveltime2 := LItem.leveltime;
            LBestitem2 := LItem;
          end;
          LTracefromplayer := TMapUtilRoutines.P_AproxDistance(LItem.x - AP.mo.x, LItem.y - AP.mo.y);
          if LTracefromplayer < LDistfromplayer then
          begin
            LBestitem3 := LItem;
            LDistfromplayer := LTracefromplayer;
          end;
        end;
      end;
    end;
  end;

  if Assigned(LBestitem) then
  begin
    LItem := LBestitem;
    _follow_item;
    result := true;
    exit;
  end;

  if Assigned(LBestitem2) then
  begin
    LItem := LBestitem2;
    _follow_item;
    result := true;
    exit;
  end;

  if Assigned(LBestitem3) then
  begin
    LItem := LBestitem3;
    _follow_item;
    result := true;
    exit;
  end;
end;

//==============================================================================
//
// P_GetPlayerTraceAtPos
//
//==============================================================================
class function TPlayerTraceRoutines.P_GetPlayerTraceAtPos(const AP: Pplayer_t; const AAt: Integer): Pplayertrace_t;
var
  LPid: integer;
  LHistory: Pplayertracehistory_t;
  LRover: integer;
begin
  LPid := TCommonFriendActions.PlayerToId(AP);
  if (LPid < 0) or not TGameSession.PlayerInGame[LPid] then
  begin
    result := nil;
    exit;
  end;

  LHistory := @TPlayerTraceRoutines.playerhistory[LPid];
  if LHistory.numitems = 0 then
  begin
    result := nil;
    exit;
  end;

  if AAt >= LHistory.numitems then
    LRover := LHistory.numitems - 1
  else
    LRover := AAt;

  LRover := LHistory.rover - LRover;
  if LRover >= NUMPLAYERTRACEHISTORY then
    LRover := LRover - NUMPLAYERTRACEHISTORY
  else if LRover < 0 then
    LRover := LRover + NUMPLAYERTRACEHISTORY;

  result := @LHistory.data[LRover];
end;

end.

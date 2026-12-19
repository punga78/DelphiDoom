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
//  Friends handling
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_friends;

{$I Doom32.inc}

interface

uses
  d_player,
  p_mobj_h;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TFriendRoutines = class sealed
  strict private
    class function RIT_HandleFriendsNearMe(AMo: Pmobj_t): boolean; static;
  public
    /// <summary>Wakes up the friendly monsters close to the player</summary>
    class procedure P_HandleFriendsNearMe(const AP: Pplayer_t); static;
    /// <summary>True when the two mobjs are on the same side</summary>
    class function P_BothFriends(AMo1, AMo2: Pmobj_t): boolean; static;
    /// <summary>Looks for an enemy monster; true when a target is taken</summary>
    class function P_LookForMonsters(AActor: Pmobj_t): boolean; static;
  end;

implementation

uses
  doomdef,
  d_think,
  g_game,
  info_common,
{$IFDEF DOOM}
  info_h,
{$ENDIF}
  m_fixed,
  m_rnd,
  p_local,
  p_maputl,
  p_mobj,
  p_setup,
  p_sight,
  p_tick,
  r_main,
  tables;

const
  MAXFRIENDRADIUS = 128 * FRACUNIT;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TFriendsData = class sealed
  public
    class var
      dplayermo: Pmobj_t;
  end;

//==============================================================================
//
// RIT_HandleFriendsNearMe
//
//==============================================================================
class function TFriendRoutines.RIT_HandleFriendsNearMe(AMo: Pmobj_t): boolean;
var
  LDist1: fixed_t;
  LDist2: fixed_t;
  LSpeed: fixed_t;
  LRealangle: angle_t;
begin
  result := true;

  if AMo.flags2_ex and MF2_EX_FRIEND = 0 then
    exit;

  if AMo.health <= 0 then
    exit;

  LDist1 := TMapUtilRoutines.P_AproxDistance(AMo.x - TFriendsData.dplayermo.x, AMo.y - TFriendsData.dplayermo.y);
  if LDist1 > MAXFRIENDRADIUS then
    exit;

  if AMo.health < AMo.info.spawnhealth then
    inc(AMo.health);

  LDist2 := TMapUtilRoutines.P_AproxDistance(AMo.x + AMo.momx - TFriendsData.dplayermo.x - TFriendsData.dplayermo.momx, AMo.y + AMo.momx - TFriendsData.dplayermo.y - TFriendsData.dplayermo.momx);
  if LDist2 > LDist1 then // Going away
  begin
    AMo.momx := AMo.momx * 15 div 16;
    AMo.momy := AMo.momy * 15 div 16;
    AMo.momz := AMo.momz * 15 div 16;
    exit;
  end;

  if LDist1 < MAXFRIENDRADIUS div 2 then
  begin
    if AMo.x < TFriendsData.dplayermo.x then
      AMo.momx := -AMo.info.speed * FRACUNIT
    else
      AMo.momx := AMo.info.speed * FRACUNIT;
    if AMo.y < TFriendsData.dplayermo.y then
      AMo.momy := -AMo.info.speed * FRACUNIT
    else
      AMo.momy := AMo.info.speed * FRACUNIT;
    exit;
  end;

  LSpeed := AMo.info.speed * FRACUNIT;

  LRealangle := TRendererMain.R_PointToAngle2(AMo.x, AMo.y, TFriendsData.dplayermo.x, TFriendsData.dplayermo.y) - ANG180;

  AMo.momx := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finecosine[LRealangle shr ANGLETOFINESHIFT]);
  AMo.momy := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finesine[LRealangle shr ANGLETOFINESHIFT]);
end;

//==============================================================================
//
// P_HandleFriendsNearMe
//
//==============================================================================
class procedure TFriendRoutines.P_HandleFriendsNearMe(const AP: Pplayer_t);
var
  LX: integer;
  LY: integer;
  LXl: integer;
  LXh: integer;
  LYl: integer;
  LYh: integer;
begin
  TFriendsData.dplayermo := AP.mo;
  if not Assigned(TFriendsData.dplayermo) then
    exit;

  if TSetupBaseRoutines.internalblockmapformat then
  begin
    LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(TRendererMain.viewy) + MAXFRIENDRADIUS - int64(TSetupBaseRoutines.bmaporgy));
    LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(TRendererMain.viewy) - MAXFRIENDRADIUS - int64(TSetupBaseRoutines.bmaporgy));
    LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(TRendererMain.viewx) + MAXFRIENDRADIUS - int64(TSetupBaseRoutines.bmaporgx));
    LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(TRendererMain.viewx) - MAXFRIENDRADIUS - int64(TSetupBaseRoutines.bmaporgx));
  end
  else
  begin
    LYh := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewy + MAXFRIENDRADIUS - TSetupBaseRoutines.bmaporgy);
    LYl := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewy - MAXFRIENDRADIUS - TSetupBaseRoutines.bmaporgy);
    LXh := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewx + MAXFRIENDRADIUS - TSetupBaseRoutines.bmaporgx);
    LXl := TEngineMapBlockRoutines.MapBlockInt(TRendererMain.viewx - MAXFRIENDRADIUS - TSetupBaseRoutines.bmaporgx);
  end;

  for LY := LYl to LYh do
    for LX := LXl to LXh do
      TMapUtilRoutines.P_BlockThingsIterator(LX, LY, RIT_HandleFriendsNearMe);
end;

//==============================================================================
//
// P_BothFriends
//
// JVAL: New function
//
//==============================================================================
class function TFriendRoutines.P_BothFriends(AMo1, AMo2: Pmobj_t): boolean;
var
  LF1, LF2: boolean;
begin
  if (not Assigned(AMo1)) or (not Assigned(AMo2)) then
  begin
    result := false;
    exit;
  end;

  LF1 := (Assigned(AMo1.player)) or (AMo1.flags2_ex and MF2_EX_FRIEND <> 0);
  if not LF1 then
  begin
    result := false;
    exit;
  end;

  LF2 := (Assigned(AMo2.player)) or (AMo2.flags2_ex and MF2_EX_FRIEND <> 0);
  if not LF2 then
  begin
    result := false;
    exit;
  end;

  if TGameSession.DeathMatch <> 0 then
    if Assigned(AMo1.player) then
      if Assigned(AMo2.player) then
      begin
        result := false;
        exit;
      end;

  result := true;
end;

const
  MONS_LOOK_RANGE = 20 * 64 * FRACUNIT;
  MONS_LOOK_LIMIT = 64;

//==============================================================================
//
// P_LookForMonsters
//
//==============================================================================
class function TFriendRoutines.P_LookForMonsters(AActor: Pmobj_t): boolean;
var
  LI: integer;
  LVisible: boolean;
  LCount: integer;
  LMo: Pmobj_t;
  LThink: Pthinker_t;
  LInher: integer;
  LMaxrange: fixed_t;
begin
  if AActor.flags2_ex and MF2_EX_FRIEND = 0 then
  begin
    LVisible := false;
    for LI := 0 to MAXPLAYERS - 1 do
      if TGameSession.PlayerInGame[LI] then
        if TSightRoutines.P_CheckSight(TGameSession.Players[LI].mo, AActor) then
        begin
          LVisible := true;
          break;
        end;

    // Is there any player to see monster?
    if not LVisible then
    begin
      result := false;
      exit;
    end;
  end;

  LCount := 0;
  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 <> @TMobjBaseRoutines.P_MobjThinker then
    begin
      LThink := LThink.next;
      continue;
    end;

    LMo := Pmobj_t(LThink);

    if (LMo.flags and MF_COUNTKILL = 0) or (LMo = AActor) or (LMo.health <= 0) then
    begin // Not a valid monster
      LThink := LThink.next;
      continue;
    end;

    if P_BothFriends(LMo, AActor) then
    begin // Friendly monsters do not hurt each other
      LThink := LThink.next;
      continue;
    end;

    LInher := TInfoCommonRoutines.Info_GetInheritance(LMo.info);
    if LInher = TInfoCommonRoutines.Info_GetInheritance(AActor.info) then
    begin
{$IFDEF DOOM}
      // JVAL
      // Same monsters does not kill each other,
      // only humanoids with weapons.
      if (LInher <> Ord(MT_POSSESSED)) and
         (LInher <> Ord(MT_SHOTGUY)) and
         (LInher <> Ord(MT_CHAINGUY)) then
{$ENDIF}
      begin
        LThink := LThink.next;
        continue;
      end;
    end;

    if AActor.info.maxtargetrange > 0 then
      LMaxrange := AActor.info.maxtargetrange * FRACUNIT
    else
      LMaxrange := MONS_LOOK_RANGE;

    if TMapUtilRoutines.P_AproxDistance(AActor.x - LMo.x, AActor.y - LMo.y) > LMaxrange then
    begin // Out of range
      LThink := LThink.next;
      continue;
    end;

    if TEngineRandomRoutines.P_Random < 16 then
    begin // Skip
      LThink := LThink.next;
      continue;
    end;

    inc(LCount);
    if LCount > MONS_LOOK_LIMIT then
    begin // Stop searching
      result := false;
      exit;
    end;

    if not TSightRoutines.P_CheckSight(AActor, LMo) then
    begin // Out of sight
      LThink := LThink.next;
      continue;
    end;

    // Found a target monster
    AActor.target := LMo;
    result := true;
    exit;
  end;

  result := false;
end;

end.

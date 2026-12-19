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
//
// DESCRIPTION:
//  Enemy thinking, AI.
//  Action Pointer Functions
//  that are associated with states/frames.
//
//  One copy for the four games (issue #185, step 2f-4). What a game does
//  differently is in TEnemyGameRules, the class of the unit
//  DelphiDoom.Engine.World.EnemyRules of the folder of the game (chosen by
//  the project: static calls, no virtual call and no interface in this path).
//  The actions of the monsters of each game (and the routines that only one
//  game has) stay in that unit.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_enemy;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_mobj_h;

type
  dirtype_t = (
    DI_EAST,
    DI_NORTHEAST,
    DI_NORTH,
    DI_NORTHWEST,
    DI_WEST,
    DI_SOUTHWEST,
    DI_SOUTH,
    DI_SOUTHEAST,
    DI_NODIR,
    NUMDIRS
  );

const
  /// <summary>The opposite direction, by direction (the one a monster turns around to)</summary>
  opposite: array[0..8] of dirtype_t = (
    DI_WEST, DI_SOUTHWEST, DI_SOUTH, DI_SOUTHEAST,
    DI_EAST, DI_NORTHEAST, DI_NORTH, DI_NORTHWEST, DI_NODIR
  );

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TEnemyBaseRoutines = class sealed
  strict private
    class function P_MoveDefault(AActor: Pmobj_t): boolean; static;
  public
    /// <summary>Alerts the monsters that can hear the noise of the target</summary>
    class procedure P_NoiseAlert(ATarget: Pmobj_t; AEmmiter: Pmobj_t); static;
    /// <summary>The melee range of the actor</summary>
    class function P_MeleeRange(AActor: Pmobj_t): fixed_t; static;
    /// <summary>Tries a step in the current direction; true when the actor moved</summary>
    class function P_TryWalk(AActor: Pmobj_t): boolean; static;
    /// <summary>Looks for a target; true when one is taken</summary>
    class function P_LookForTargets(AActor: Pmobj_t; AAllaround: boolean): boolean; static;
    /// <summary>Action: the actor turns towards its target</summary>
    class procedure A_FaceTarget(AActor: Pmobj_t); static;
    /// <summary>Moves the actor in its direction; false when blocked</summary>
    class function P_Move(AActor: Pmobj_t): boolean; static;
    /// <summary>Chooses a new direction of chase</summary>
    class procedure P_NewChaseDir(AActor: Pmobj_t); static;
  end;

implementation

uses
  d_delphi,
  d_player,
  doomdata,
  doomdef,
  g_game,
  i_system,
  m_rnd,
  p_common,
  p_friends,
  p_local,
  p_map,
  p_mobj,
  p_maputl,
  p_setup,
  r_defs,
  r_main,
  DelphiDoom.Engine.World.EnemyRules;

//
// ENEMY THINKING
// Enemies are allways spawned
// with targetplayer = -1, threshold = 0
// Most monsters are spawned unaware of all players,
// but some can be made preaware
//

//
// Called by P_NoiseAlert.
// Recursively traverse adjacent sectors,
// sound blocking lines cut off traversal.
//

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TEnemyData = class sealed
  public
    class var
      soundtarget: Pmobj_t;
  end;

const
  diags: array[0..3] of dirtype_t = (
    DI_NORTHWEST, DI_NORTHEAST, DI_SOUTHWEST, DI_SOUTHEAST
  );

type
  /// <summary>
  ///   The routine whose signature needs a type of the implementation uses: with it in the interface class the unit
  ///   would be initialised in another order
  /// </summary>
  // stile-ok: S05 the local class of the unit
  TEnemyLocalRoutines = class sealed
  public
    /// <summary>Only this unit calls it</summary>
    class procedure P_RecursiveSound(ASec: Psector_t; ASoundblocks: integer); static;
  end;

//==============================================================================
//
// P_RecursiveSound
//
//==============================================================================
class procedure TEnemyLocalRoutines.P_RecursiveSound(ASec: Psector_t; ASoundblocks: integer);
var
  LI: integer;
  LCheck: Pline_t;
  LOther: Psector_t;
begin
  // wake up all monsters in this sector
  if (ASec.validcount = TRendererMain.validcount) and
     (ASec.soundtraversed <= ASoundblocks + 1) then
    exit; // already flooded

  ASec.validcount := TRendererMain.validcount;
  ASec.soundtraversed := ASoundblocks + 1;
  ASec.soundtarget := TEnemyData.soundtarget;

  for LI := 0 to ASec.linecount - 1 do
  begin
    LCheck := ASec.lines[LI];
    if LCheck.flags and ML_TWOSIDED = 0 then
      continue;
    // JVAL: 20200407 - Avoid false ML_TWOSIDED flag
    if (LCheck.sidenum[1] < 0) or (LCheck.sidenum[0] < 0) then
      continue;

    TMapUtilRoutines.P_LineOpening(LCheck, false);

    if TMapUtilRoutines.openrange <= 0 then
      continue; // closed door

    if TSetupBaseRoutines.sides[LCheck.sidenum[0]].sector = ASec then
      LOther := TSetupBaseRoutines.sides[LCheck.sidenum[1]].sector
    else
      LOther := TSetupBaseRoutines.sides[LCheck.sidenum[0]].sector;

    if LCheck.flags and ML_SOUNDBLOCK <> 0 then
    begin
      if ASoundblocks = 0 then
        P_RecursiveSound(LOther, 1);
    end
    else
      P_RecursiveSound(LOther, ASoundblocks);
  end;
end;

//==============================================================================
//
// P_NoiseAlert
//
//==============================================================================
class procedure TEnemyBaseRoutines.P_NoiseAlert(ATarget: Pmobj_t; AEmmiter: Pmobj_t);
begin
  TEnemyData.soundtarget := ATarget;
  inc(TRendererMain.validcount);
  TEnemyLocalRoutines.P_RecursiveSound(Psubsector_t(AEmmiter.subsector).sector, 0);
end;

//==============================================================================
//
// P_MeleeRange
//
//==============================================================================
class function TEnemyBaseRoutines.P_MeleeRange(AActor: Pmobj_t): fixed_t;
begin
  result := AActor.info.meleerange;
  if result = 0 then
    result := MELEERANGE
  else if result < FRACUNIT then
    result := result * FRACUNIT;
end;

//==============================================================================
//
// P_TryWalk
//
//==============================================================================
class function TEnemyBaseRoutines.P_TryWalk(AActor: Pmobj_t): boolean;
begin
  if not P_Move(AActor) then
    result := false
  else
  begin
    AActor.movecount := TEngineRandomRoutines.P_Random and 15;
    result := true;
  end;
end;

//==============================================================================
//
// P_LookForTargets
//
//==============================================================================
class function TEnemyBaseRoutines.P_LookForTargets(AActor: Pmobj_t; AAllaround: boolean): boolean;
begin
  if AActor.flags2_ex and MF2_EX_FRIEND <> 0 then
  begin
    result := TFriendRoutines.P_LookForMonsters(AActor);
    if not result then
      if TEngineRandomRoutines.P_Random < 200 then
        result := TMonsterBaseActions.P_LookForPlayers(AActor, true);
  end
  else
    result := TMonsterBaseActions.P_LookForPlayers(AActor, AAllaround);
end;

//==============================================================================
//
// P_MoveDefault
// The move of Doom, Heretic and Strife (Hexen has its own, in the rules)
//
//==============================================================================
class function TEnemyBaseRoutines.P_MoveDefault(AActor: Pmobj_t): boolean;
var
  LTryx: fixed_t;
  LTryy: fixed_t;
  LTry_ok: boolean;
begin
  if AActor.movedir = Ord(DI_NODIR) then
  begin
    result := false;
    exit;
  end;

  if Ord(AActor.movedir) >= 8 then
    I_Error(TEnemyGameRules.WeirdMoveDirMessage, [Ord(AActor.movedir)]);

  LTryx := AActor.x + AActor.info.speed * xspeed[AActor.movedir];
  LTryy := AActor.y + AActor.info.speed * yspeed[AActor.movedir];

  LTry_ok := TMapBaseRoutines.P_TryMove(AActor, LTryx, LTryy);

  if not LTry_ok then
  begin
    // open any specials
    if (AActor.flags and MF_FLOAT <> 0) and TMapCheck.FloatOk then
    begin
      // must adjust height
      if AActor.z < TMapCheck.FloorZ then
        AActor.z := AActor.z + TCommonMovementActions.P_FloatSpeed(AActor)
      else
        AActor.z := AActor.z - TCommonMovementActions.P_FloatSpeed(AActor);

      AActor.flags := AActor.flags or MF_INFLOAT;
      result := true;
      exit;
    end;

    if TMapCheck.NumSpecHit = 0 then
    begin
      result := false;
      exit;
    end;

    AActor.movedir := Ord(DI_NODIR);
    result := TEnemyGameRules.UseSpecialLines(AActor);
    exit;
  end
  else
    TEnemyGameRules.ClearFloating(AActor);

  if AActor.flags and MF_FLOAT = 0 then
  begin
    if AActor.z > AActor.floorz then
      TMobjBaseRoutines.P_HitFloor(AActor);
    AActor.z := AActor.floorz;
  end;

  result := true;
end;

//==============================================================================
//
// P_Move
//
//==============================================================================
class function TEnemyBaseRoutines.P_Move(AActor: Pmobj_t): boolean;
begin
  if TEnemyGameRules.OwnsMove then
    result := TEnemyGameRules.Move(AActor)
  else
    result := P_MoveDefault(AActor);
end;

//==============================================================================
//
// A_FaceTarget
//
//==============================================================================
class procedure TEnemyBaseRoutines.A_FaceTarget(AActor: Pmobj_t);
begin
  if not Assigned(AActor.target) then
    exit;

  AActor.flags := AActor.flags and not MF_AMBUSH;

  AActor.angle :=
    TRendererMain.R_PointToAngle2(AActor.x, AActor.y, AActor.target.x, AActor.target.y);

  TEnemyGameRules.BlurAim(AActor);
end;

//==============================================================================
//
// P_NewChaseDir
//
//==============================================================================
class procedure TEnemyBaseRoutines.P_NewChaseDir(AActor: Pmobj_t);
var
  LDeltax: fixed_t;
  LDeltay: fixed_t;
  LTarget: Pmobj_t;
  LD: array[0..2] of dirtype_t;
  LOlddir: dirtype_t;
  LTurnaround: dirtype_t;
  LIdx: integer;
  LDist: fixed_t;

  procedure _DoNewChaseDir;
  var
    LTdir: dirtype_t;
  begin
    if LDeltax > 10 * FRACUNIT then
      LD[1] := DI_EAST
    else if LDeltax < -10 * FRACUNIT then
      LD[1] := DI_WEST
    else
      LD[1] := DI_NODIR;

    if LDeltay < -10 * FRACUNIT then
      LD[2] := DI_SOUTH
    else if LDeltay > 10 * FRACUNIT then
      LD[2] := DI_NORTH
    else
      LD[2] := DI_NODIR;

    // try direct route
    if (LD[1] <> DI_NODIR) and (LD[2] <> DI_NODIR) then
    begin
      if LDeltay < 0 then
        LIdx := 2
      else
        LIdx := 0;
      if LDeltax > 0 then
        inc(LIdx);
      AActor.movedir := Ord(diags[LIdx]);
      if (AActor.movedir <> Ord(LTurnaround)) and P_TryWalk(AActor) then
        exit;
    end;

    // try other directions
    if (TEngineRandomRoutines.P_Random > 200) or (abs(LDeltay) > abs(LDeltax)) then
    begin
      LTdir := LD[1];
      LD[1] := LD[2];
      LD[2] := LTdir;
    end;

    if LD[1] = LTurnaround then
      LD[1] := DI_NODIR;
    if LD[2] = LTurnaround then
      LD[2] := DI_NODIR;

    if LD[1] <> DI_NODIR then
    begin
      AActor.movedir := Ord(LD[1]);
      if P_TryWalk(AActor) then
        exit; // either moved forward or attacked
    end;

    if LD[2] <> DI_NODIR then
    begin
      AActor.movedir := Ord(LD[2]);
      if P_TryWalk(AActor) then
        exit;
    end;

    // there is no direct path to the player,
    // so pick another direction.
    if LOlddir <> DI_NODIR then
    begin
      AActor.movedir := Ord(LOlddir);
      if P_TryWalk(AActor) then
        exit;
    end;

    // randomly determine direction of search
    if TEngineRandomRoutines.P_Random and 1 <> 0 then
    begin
      for LTdir := DI_EAST to DI_SOUTHEAST do
      begin
        if LTdir <> LTurnaround then
        begin
          AActor.movedir := Ord(LTdir);
          if P_TryWalk(AActor) then
            exit;
        end;
      end;
    end
    else
    begin
      for LTdir := DI_SOUTHEAST downto DI_EAST do
      begin
        if LTdir <> LTurnaround then
        begin
          AActor.movedir := Ord(LTdir);
          if P_TryWalk(AActor) then
            exit;
        end;
      end;
    end;

    if LTurnaround <> DI_NODIR then
    begin
      AActor.movedir := Ord(LTurnaround);
      if P_TryWalk(AActor) then
        exit;
    end;

    AActor.movedir := Ord(DI_NODIR); // can not move
  end;

begin
  LTarget := AActor.target;
  if not Assigned(LTarget) then
  begin
    TEnemyGameRules.NoTarget(AActor);
    exit;
  end;

  LOlddir := dirtype_t(AActor.movedir);
  LTurnaround := opposite[Ord(LOlddir)];

  LDeltax := LTarget.x - AActor.x;
  LDeltay := LTarget.y - AActor.y;

  AActor.strafecount := 0;

  // JVAL: 20210209 - MF3_EX_CAUSEFEAR & MF3_EX_NOFEAR flags
  if LTarget.flags3_ex and MF3_EX_CAUSEFEAR <> 0 then
    if AActor.flags3_ex and MF3_EX_NOFEAR <> 0 then
      AActor.flags2_ex := AActor.flags2_ex or MF2_EX_FRIGHTENED;

  if AActor.flags2_ex and MF2_EX_FRIGHTENED <> 0 then
  begin
    LDeltax := -LDeltax;
    LDeltay := -LDeltay;
  end
  else if (LTarget.health > 0) and (AActor.flags4_ex and MF4_EX_BACKINGMELEE <> 0) and not TFriendRoutines.P_BothFriends(AActor, AActor.target) then
  begin
    if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
    begin
      LDist := TMapUtilRoutines.P_AproxDistance(LDeltax, LDeltay);
      if (AActor.info.missilestate <> 0) and
         TEnemyGameRules.CanBackAway(AActor) and
        (((LTarget.info.missilestate = 0) and (LDist < P_MeleeRange(LTarget) * 2)) or
         ((Assigned(LTarget.player)) and (LDist < P_MeleeRange(LTarget) * 3) and
          TEnemyGameRules.FleesMeleeWeapon(Pplayer_t(LTarget.player)))) then
      begin// Back away from melee attacker
        AActor.strafecount := TEngineRandomRoutines.P_Random and 15;
        LDeltax := -LDeltax;
        LDeltay := -LDeltay;
      end;
    end;
  end;

  _DoNewChaseDir;

  if AActor.strafecount > 0 then
    AActor.movecount := AActor.strafecount;
end;

end.

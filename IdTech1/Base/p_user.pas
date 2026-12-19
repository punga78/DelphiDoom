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
//  Player related stuff.
//  Bobbing POV/weapon, movement.
//  Pending weapon.
//
//  One copy for the four games (issue #185, step 2f-1). What a game does
//  differently is in TUserGameRules, the class of the unit
//  DelphiDoom.Engine.World.UserRules of the folder of the game (chosen by
//  the project: static calls, no virtual call and no interface in this path).
//  The routines are the ones of Doom: the rules add what the other games do
//  at the same place (the text of a rule is the text of the old routine).
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_user;

{$I Doom32.inc}

interface

uses
  m_fixed,
  tables,
  p_mobj_h,
  d_player;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TPlayerThinkRoutines = class sealed
  public
    class var
      /// The player stands on the floor or on a thing: written by P_MovePlayer and
      /// P_DeathThink, read by the P_CalcHeight routines (the state of the old
      /// unit, moved as it was: there is no other copy)
      onground: boolean;
  strict private
    class procedure P_CalcHeight205(APlayer: Pplayer_t); static;
    class procedure P_JumpAndCrouch(APlayer: Pplayer_t; const ACmd_jump, ACmd_crouch: byte); static;
  public
    /// <summary>The thinking of a player for one tic</summary>
    class procedure P_PlayerThink(APlayer: Pplayer_t); static;
    /// <summary>Calculates the view height and the bobbing</summary>
    class procedure P_CalcHeight(APlayer: Pplayer_t); static;
    /// <summary>Calculates the view height on slopes</summary>
    class procedure P_SlopesCalcHeight(APlayer: Pplayer_t); static;
    /// <summary>The thinking of a dead player</summary>
    class procedure P_DeathThink(APlayer: Pplayer_t); static;
    /// <summary>Moves the player according to its command</summary>
    class procedure P_MovePlayer(APlayer: Pplayer_t); static;
    /// <summary>Pushes the player along an angle</summary>
    class procedure P_Thrust(APlayer: Pplayer_t; AAngle: angle_t; const AMove: fixed_t); static;
  end;

implementation

uses
  d_delphi,
  g_game,
  p_common,
  p_local,
  p_tick,
  p_3dfloors, // JVAL: Slopes
  r_defs,
  r_main,
  p_pspr,
  d_ticcmd,
  d_event,
  doomdef,
  DelphiDoom.Engine.World.MapRules,
  DelphiDoom.Engine.World.UserRules;

//
// Movement.
//
const
// 16 pixels of bob
  MAXBOB = $100000;

//==============================================================================
//
// P_PlayerThink
//
//==============================================================================
class procedure TPlayerThinkRoutines.P_PlayerThink(APlayer: Pplayer_t);
begin
  TUserGameRules.PlayerThink(APlayer);
end;

//==============================================================================
//
// P_Thrust
// Moves the given origin along a given angle.
//
//==============================================================================
class procedure TPlayerThinkRoutines.P_Thrust(APlayer: Pplayer_t; AAngle: angle_t; const AMove: fixed_t);
begin
{$IFDEF FPC}
  AAngle := TDelphiRoutines._SHRW(AAngle, ANGLETOFINESHIFT);
{$ELSE}
  AAngle := AAngle shr ANGLETOFINESHIFT;
{$ENDIF}

  APlayer.mo.momx := APlayer.mo.momx + TEngineFixedRoutines.FixedMul(TUserGameRules.ThrustMove(APlayer, AMove), TEngineTableRoutines.finecosine[AAngle]);
  APlayer.mo.momy := APlayer.mo.momy + TEngineFixedRoutines.FixedMul(TUserGameRules.ThrustMove(APlayer, AMove), TEngineTableRoutines.finesine[AAngle]);
end;

//==============================================================================
//
// P_CalcHeight
// Calculate the walking / running height adjustment
//
//==============================================================================
class procedure TPlayerThinkRoutines.P_CalcHeight(APlayer: Pplayer_t);
var
  LAngle: integer;
  LClheight: fixed_t; // JVAL: 20211101 - Crouch
  LFlheight: fixed_t; // JVAL: 20211101 - Crouch
  LRange: fixed_t; // JVAL: 20211101 - Crouch
begin
  // Regular movement bobbing
  // (needs to be calculated for gun swing
  // even if not on ground)
  // OPTIMIZE: tablify angle
  // Note: a LUT allows for effects
  //  like a ramp with low health.

  if TUserGameRules.FlyBobs(APlayer) then
    APlayer.bob := FRACUNIT div 2
  else
  begin
    APlayer.bob := TEngineFixedRoutines.FixedMul(APlayer.mo.momx, APlayer.mo.momx) +
                  TEngineFixedRoutines.FixedMul(APlayer.mo.momy, APlayer.mo.momy);
    APlayer.bob := APlayer.bob div 4;

    if APlayer.bob > MAXBOB then
      APlayer.bob := MAXBOB;
  end;

  APlayer.oldviewz := APlayer.viewz;  // JVAL: Slopes

  // JVAL: 20211101 - Crouch
  if TUserGameRules.IsMorphed(APlayer) then
    APlayer.crouchheight := 0
  else
  begin
    APlayer.mo.height := APlayer.mo.info.height - APlayer.crouchheight;
    LClheight := T3dFloorRoutines.P_3dCeilingHeight(APlayer.mo);
    if APlayer.mo.z + APlayer.mo.height > LClheight then
    begin
      LFlheight := T3dFloorRoutines.P_3dFloorHeight(APlayer.mo);
      APlayer.mo.z := LClheight - APlayer.mo.height;
      if APlayer.mo.z < LFlheight then
      begin
        APlayer.mo.z := LFlheight;
        APlayer.lastautocrouchtime := TTickState.LevelTime;
        APlayer.lastongroundtime := TTickState.LevelTime;
        LRange := LClheight - LFlheight;
        APlayer.crouchheight := APlayer.mo.info.height - LRange;
        if APlayer.crouchheight > PMAXCROUCHHEIGHT then
          APlayer.crouchheight := PMAXCROUCHHEIGHT;
        APlayer.mo.height := APlayer.mo.info.height - APlayer.crouchheight;
      end;
    end;
  end;

  if (APlayer.cheats and CF_NOMOMENTUM <> 0) or not TPlayerThinkRoutines.onground then
  begin
    APlayer.viewz := APlayer.mo.z + PVIEWHEIGHT - APlayer.crouchheight;  // JVAL: 20211101 - Crouch

    if APlayer.viewz > APlayer.mo.ceilingz - 4 * FRACUNIT then
      APlayer.viewz := APlayer.mo.ceilingz - 4 * FRACUNIT;

//    player.viewz := player.mo.z + player.viewheight;  JVAL removed!
    exit;
  end;

  LAngle := (FINEANGLES div 20 * TTickState.LevelTime) and FINEMASK;
  APlayer.viewbob := TEngineFixedRoutines.FixedMul(APlayer.bob div 2, TEngineTableRoutines.finesine[LAngle]);

  // move viewheight
  if APlayer.playerstate = PST_LIVE then
  begin
    APlayer.viewheight := APlayer.viewheight + APlayer.deltaviewheight;

    if APlayer.viewheight > PVIEWHEIGHT then
    begin
      APlayer.viewheight := PVIEWHEIGHT;
      APlayer.deltaviewheight := 0;
    end;

    if APlayer.viewheight < PVIEWHEIGHT div 2 then
    begin
      APlayer.viewheight := PVIEWHEIGHT div 2;
      if APlayer.deltaviewheight <= 0 then
        APlayer.deltaviewheight := 1;
    end;

    if APlayer.deltaviewheight <> 0 then
    begin
      APlayer.deltaviewheight := APlayer.deltaviewheight + FRACUNIT div 4;
      if APlayer.deltaviewheight = 0 then
        APlayer.deltaviewheight := 1;
    end;
  end;

  if TUserGameRules.IsMorphed(APlayer) then
    APlayer.viewz := APlayer.mo.z + APlayer.viewheight - (20 * FRACUNIT)
  else
    APlayer.viewz := APlayer.mo.z + APlayer.viewheight + APlayer.viewbob - APlayer.crouchheight; // JVAL: 20211101 - Crouch

  TUserGameRules.AdjustViewZ(APlayer);

  if APlayer.viewz > APlayer.mo.ceilingz - 4 * FRACUNIT then
    APlayer.viewz := APlayer.mo.ceilingz - 4 * FRACUNIT;

  TUserGameRules.ClampViewZ(APlayer);
end;

//==============================================================================
//
// P_CalcHeight205
//
//==============================================================================
class procedure TPlayerThinkRoutines.P_CalcHeight205(APlayer: Pplayer_t);
var
  LAngle: integer;
begin
  // Regular movement bobbing
  // (needs to be calculated for gun swing
  // even if not on ground)
  // OPTIMIZE: tablify angle
  // Note: a LUT allows for effects
  //  like a ramp with low health.

  if TUserGameRules.FlyBobs(APlayer) then
    APlayer.bob := FRACUNIT div 2
  else
  begin
    APlayer.bob := TEngineFixedRoutines.FixedMul(APlayer.mo.momx, APlayer.mo.momx) +
                  TEngineFixedRoutines.FixedMul(APlayer.mo.momy, APlayer.mo.momy);
    APlayer.bob := APlayer.bob div 4;

    if APlayer.bob > MAXBOB then
      APlayer.bob := MAXBOB;
  end;

  APlayer.oldviewz := APlayer.viewz;  // JVAL: Slopes

  if (APlayer.cheats and CF_NOMOMENTUM <> 0) or not TPlayerThinkRoutines.onground then
  begin
    APlayer.viewz := APlayer.mo.z + PVIEWHEIGHT;

    if APlayer.viewz > APlayer.mo.ceilingz - 4 * FRACUNIT then
      APlayer.viewz := APlayer.mo.ceilingz - 4 * FRACUNIT;

//    player.viewz := player.mo.z + player.viewheight;  JVAL removed!
    exit;
  end;

  LAngle := (FINEANGLES div 20 * TTickState.LevelTime) and FINEMASK;
  APlayer.viewbob := TEngineFixedRoutines.FixedMul(APlayer.bob div 2, TEngineTableRoutines.finesine[LAngle]);

  // move viewheight
  if APlayer.playerstate = PST_LIVE then
  begin
    APlayer.viewheight := APlayer.viewheight + APlayer.deltaviewheight;

    if APlayer.viewheight > PVIEWHEIGHT then
    begin
      APlayer.viewheight := PVIEWHEIGHT;
      APlayer.deltaviewheight := 0;
    end;

    if APlayer.viewheight < PVIEWHEIGHT div 2 then
    begin
      APlayer.viewheight := PVIEWHEIGHT div 2;
      if APlayer.deltaviewheight <= 0 then
        APlayer.deltaviewheight := 1;
    end;

    if APlayer.deltaviewheight <> 0 then
    begin
      APlayer.deltaviewheight := APlayer.deltaviewheight + FRACUNIT div 4;
      if APlayer.deltaviewheight = 0 then
        APlayer.deltaviewheight := 1;
    end;
  end;

  if TUserGameRules.IsMorphed(APlayer) then
    APlayer.viewz := APlayer.mo.z + APlayer.viewheight - (20 * FRACUNIT)
  else
    APlayer.viewz := APlayer.mo.z + APlayer.viewheight + APlayer.viewbob;

  TUserGameRules.AdjustViewZ(APlayer);

  if APlayer.viewz > APlayer.mo.ceilingz - 4 * FRACUNIT then
    APlayer.viewz := APlayer.mo.ceilingz - 4 * FRACUNIT;

  TUserGameRules.ClampViewZ(APlayer);
end;

//==============================================================================
// P_SlopesCalcHeight
//
// JVAL: Slopes
//
//==============================================================================
class procedure TPlayerThinkRoutines.P_SlopesCalcHeight(APlayer: Pplayer_t);
var
  LAngle: integer;
  LOldviewz: fixed_t;
  LOldviewz2: fixed_t;
begin
  // Regular movement bobbing
  // (needs to be calculated for gun swing
  // even if not on ground)
  // OPTIMIZE: tablify angle
  // Note: a LUT allows for effects
  //  like a ramp with low health.

  if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
  begin
    P_CalcHeight(APlayer);
    exit;
  end;

  if (TGameRoutines.G_PlayingEngineVersion < TMapGameRules.SlopesVersion) or
     (TGameRoutines.G_PlayingEngineVersion >= VERSION205) then
  begin
    P_CalcHeight205(APlayer);
    exit;
  end;

  if TUserGameRules.FlyBobs(APlayer) then
    APlayer.bob := FRACUNIT div 2
  else
  begin
    APlayer.bob := TEngineFixedRoutines.FixedMul(APlayer.mo.momx, APlayer.mo.momx) +
                  TEngineFixedRoutines.FixedMul(APlayer.mo.momy, APlayer.mo.momy);
    APlayer.bob := APlayer.bob div 4;

    if APlayer.bob > MAXBOB then
      APlayer.bob := MAXBOB;
  end;

  LOldviewz := APlayer.viewz;

  if (APlayer.cheats and CF_NOMOMENTUM <> 0) or not TPlayerThinkRoutines.onground then
  begin
    APlayer.viewz := APlayer.mo.z + PVIEWHEIGHT;

    if APlayer.viewz > APlayer.mo.ceilingz - 4 * FRACUNIT then
      APlayer.viewz := APlayer.mo.ceilingz - 4 * FRACUNIT;

    if TUserGameRules.KeepsOldViewZInAir then
      APlayer.oldviewz := LOldviewz;

//    player.viewz := player.mo.z + player.viewheight;  JVAL removed!
    exit;
  end;

  LAngle := (FINEANGLES div 20 * TTickState.LevelTime) and FINEMASK;
  APlayer.viewbob := TEngineFixedRoutines.FixedMul(APlayer.bob div 2, TEngineTableRoutines.finesine[LAngle]) div (APlayer.slopetics + 1);

  // move viewheight
  if APlayer.playerstate = PST_LIVE then
  begin
    APlayer.viewheight := APlayer.viewheight + APlayer.deltaviewheight;

    if APlayer.viewheight > PVIEWHEIGHT then
    begin
      APlayer.viewheight := PVIEWHEIGHT;
      APlayer.deltaviewheight := 0;
    end;

    if APlayer.viewheight < PVIEWHEIGHT div 2 then
    begin
      APlayer.viewheight := PVIEWHEIGHT div 2;
      if APlayer.deltaviewheight <= 0 then
        APlayer.deltaviewheight := 1;
    end;

    if APlayer.deltaviewheight <> 0 then
    begin
      if APlayer.slopetics > 0 then
        APlayer.deltaviewheight := APlayer.deltaviewheight + (FRACUNIT div 4) * APlayer.slopetics
      else
        APlayer.deltaviewheight := APlayer.deltaviewheight + FRACUNIT div 4;
      if APlayer.deltaviewheight = 0 then
        APlayer.deltaviewheight := 1;
    end;
  end;

  if TUserGameRules.IsMorphed(APlayer) then
    APlayer.viewz := APlayer.mo.z + APlayer.viewheight - (20 * FRACUNIT)
  else if APlayer.slopetics > 0 then
  begin
    LOldviewz2 := APlayer.oldviewz;

    APlayer.viewz :=
      (APlayer.slopetics * APlayer.viewz +
       APlayer.mo.z + APlayer.viewheight + APlayer.viewbob) div (APlayer.slopetics + 1); // Extra smooth

    if LOldviewz2 < LOldviewz then
    begin
      if APlayer.viewz < LOldviewz then
        APlayer.viewz := LOldviewz;
    end
    else if LOldviewz2 > LOldviewz then
    begin
      if APlayer.viewz > LOldviewz then
        APlayer.viewz := LOldviewz;
    end;

    if APlayer.viewz < APlayer.mo.floorz + PVIEWHEIGHT div 2 - 4 * FRACUNIT then
      APlayer.viewz := APlayer.mo.floorz + PVIEWHEIGHT div 2 - 4 * FRACUNIT;
    if APlayer.viewz < APlayer.mo.floorz + 4 * FRACUNIT then
      APlayer.viewz := APlayer.mo.floorz + 4 * FRACUNIT;
  end
  else
    APlayer.viewz := APlayer.mo.z + APlayer.viewheight + APlayer.viewbob;

  TUserGameRules.AdjustViewZ(APlayer);

  if APlayer.viewz > APlayer.mo.ceilingz - 4 * FRACUNIT then
    APlayer.viewz := APlayer.mo.ceilingz - 4 * FRACUNIT;

  if APlayer.viewz < APlayer.mo.floorz + TUserGameRules.SlopesFloorMargin then
    APlayer.viewz := APlayer.mo.floorz + TUserGameRules.SlopesFloorMargin;

  APlayer.oldviewz := LOldviewz;
end;

//
// P_DeathThink
// Fall on your face when dying.
// Decrease POV height to floor height.
//
const
  ANG5 = ANG90 div 18;
  ANG355 = ANG270 +  ANG5 * 17; // add by JVAL

//==============================================================================
//
// P_DeathThink
//
//==============================================================================
class procedure TPlayerThinkRoutines.P_DeathThink(APlayer: Pplayer_t);
var
  LAngle: angle_t;
  LDelta: angle_t;
begin
  if TUserGameRules.OwnsDeathThink then
  begin
    TUserGameRules.DeathThink(APlayer);
    exit;
  end;

  TPspriteRoutines.P_MovePsprites(APlayer);

  // fall to the ground
  if APlayer.viewheight > 6 * FRACUNIT then
    APlayer.viewheight := APlayer.viewheight - FRACUNIT;

  if APlayer.viewheight < 6 * FRACUNIT then
    APlayer.viewheight := 6 * FRACUNIT;

  if APlayer.viewheight > 6 * FRACUNIT then
    if APlayer.lookdir < 45 then
    begin
      APlayer.lookdir := APlayer.lookdir + 5;
      APlayer.lookdir16 := APlayer.lookdir * 16; // JVAL Smooth Look Up/Down
    end;

  APlayer.deltaviewheight := 0;
  TPlayerThinkRoutines.onground := APlayer.mo.z <= APlayer.mo.floorz;
  P_SlopesCalcHeight(APlayer); // JVAL: Slopes

  if (Assigned(APlayer.attacker)) and (APlayer.attacker <> APlayer.mo) then
  begin

    LAngle := TRendererMain.R_PointToAngle2(
      APlayer.mo.x, APlayer.mo.y, APlayer.attackerx, APlayer.attackery);

    LDelta := LAngle - APlayer.mo.angle;

    if (LDelta < ANG5) or (LDelta > ANG355) then
    begin
      // Looking at killer,
      //  so fade damage flash down.
      APlayer.mo.angle := LAngle;

      if APlayer.damagecount <> 0 then
        APlayer.damagecount := APlayer.damagecount - 1;
    end
    else if LDelta < ANG180 then
      APlayer.mo.angle := APlayer.mo.angle + ANG5
    else
      APlayer.mo.angle := APlayer.mo.angle - ANG5;

  end
  else if APlayer.damagecount <> 0 then
    APlayer.damagecount := APlayer.damagecount - 1;

  if APlayer.cmd.buttons and BT_USE <> 0 then
    APlayer.playerstate := PST_REBORN;
end;

//==============================================================================
//
// P_JumpAndCrouch
// The jump and the crouch of a move (JVAL: 20211101 - Crouch)
//
//==============================================================================
class procedure TPlayerThinkRoutines.P_JumpAndCrouch(APlayer: Pplayer_t; const ACmd_jump, ACmd_crouch: byte);
begin
  if (TPlayerThinkRoutines.onground or (APlayer.cheats and CF_LOWGRAVITY <> 0)) and (ACmd_jump > 1) then
  begin
    // JVAL: 20211101 - Crouch
    if ACmd_crouch > 0 then
      APlayer.mo.momz := 4 * FRACUNIT
    else
      APlayer.mo.momz := 8 * FRACUNIT;
  end;

  // JVAL: 20211101 - Crouch
  if (TTickState.LevelTime - APlayer.lastongroundtime < TICRATE) and (ACmd_crouch <> 0) then
  begin
    APlayer.crouchheight := APlayer.crouchheight + ACmd_crouch * FRACUNIT;
    if APlayer.crouchheight > PMAXCROUCHHEIGHT then
      APlayer.crouchheight := PMAXCROUCHHEIGHT;
  end
  else if (TTickState.LevelTime - APlayer.lastautocrouchtime > TICRATE) and (APlayer.crouchheight <> 0) then
  begin
    APlayer.crouchheight := APlayer.crouchheight - 2 * FRACUNIT;
    if APlayer.crouchheight < 0 then
      APlayer.crouchheight := 0;
  end;
  if not TPlayerThinkRoutines.onground and (ACmd_crouch <> 0) then
    if APlayer.mo.momz > -4 * FRACUNIT then
    begin
      APlayer.mo.momz := APlayer.mo.momz - FRACUNIT div 2;
      if APlayer.mo.momz < -4 * FRACUNIT then
        APlayer.mo.momz := -4 * FRACUNIT;
    end;
end;

//==============================================================================
//
// P_MovePlayer
//
//==============================================================================
class procedure TPlayerThinkRoutines.P_MovePlayer(APlayer: Pplayer_t);
var
  LCmd: Pticcmd_t;
  LLook: integer;
  LLook16: integer; // JVAL Smooth Look Up/Down
  LLook2: integer;
  LCmd_crouch, LCmd_jump: byte;
begin
  LCmd := @APlayer.cmd;

  APlayer.mo.angle := APlayer.mo.angle + TDelphiRoutines._SHLW(LCmd.angleturn, 16);

  // Do not let the player control movement
  //  if not onground.
  TUserGameRules.SetOnGround(APlayer);

  if TPlayerThinkRoutines.onground then
    APlayer.lastongroundtime := TTickState.LevelTime; // JVAL: 20211101 - Crouch

  // JVAL: 20220225 - NOJUMP sector flag (UDMF)
  if Psubsector_t(APlayer.mo.subsector).sector.flags and SF_NOJUMP <> 0 then
    LCmd_jump := 0
  else if TUserGameRules.MapNoJump then
    LCmd_jump := 0
  else
    LCmd_jump := (LCmd.jump_crouch and CMD_JUMP_MASK) shr CMD_JUMP_SHIFT;

  // JVAL: 20220226 - NOCROUCH sector flag (UDMF)
  if Psubsector_t(APlayer.mo.subsector).sector.flags and SF_NOCROUCH <> 0 then
    LCmd_crouch := 0
  else if TUserGameRules.MapNoCrouch then
    LCmd_crouch := 0
  else
    LCmd_crouch := (LCmd.jump_crouch and CMD_CROUCH_MASK) shr CMD_CROUCH_SHIFT;

  TUserGameRules.MoveByCommand(APlayer, LCmd, LCmd_jump, LCmd_crouch);

// JVAL Look UP and DOWN
  if TGameDefState.zaxisshift then
  begin
    if TGameRoutines.G_PlayingEngineVersion < VERSION203 then // JVAL Smooth Look Up/Down
    begin
      LLook := TUserGameRules.LookUpDown(LCmd);
      if LLook > 7 then
        LLook := LLook - 16;

      if TUserGameRules.AimsAtTarget(APlayer) then
        APlayer.centering := true
      else if LLook <> 0 then
      begin
        if LLook = TOCENTER then
          APlayer.centering := true
        else
        begin
          APlayer.lookdir := APlayer.lookdir + 5 * LLook;
          if APlayer.lookdir > MAXLOOKDIR then
            APlayer.lookdir := MAXLOOKDIR
          else if APlayer.lookdir < MINLOOKDIR then
            APlayer.lookdir := MINLOOKDIR;
        end;
      end;
      APlayer.lookdir16 := APlayer.lookdir * 16;
    end
    else
    begin // JVAL Smooth Look Up/Down
      LLook16 := LCmd.lookupdown16;
      if LLook16 > 7 * 256 then
        LLook16 := LLook16 - 16 * 256;

      if TUserGameRules.AimsAtTarget(APlayer) then
        APlayer.centering := true
      else if LLook16 <> 0 then
      begin
        if LLook16 = TOCENTER * 256 then
          APlayer.centering := true
        else
        begin
          APlayer.lookdir16 := APlayer.lookdir16 + Round(5 * LLook16 / 16);
          APlayer.lookdir := APlayer.lookdir16 div 16;

          if APlayer.lookdir16 > MAXLOOKDIR * 16 then
            APlayer.lookdir16 := MAXLOOKDIR * 16
          else if APlayer.lookdir16 < MINLOOKDIR * 16 then
            APlayer.lookdir16 := MINLOOKDIR * 16;

          if APlayer.lookdir > MAXLOOKDIR then
            APlayer.lookdir := MAXLOOKDIR
          else if APlayer.lookdir < MINLOOKDIR then
            APlayer.lookdir := MINLOOKDIR;
        end;
      end;
    end;

    if APlayer.centering then
    begin
      if TGameRoutines.G_PlayingEngineVersion < VERSION203 then // JVAL Smooth Look Up/Down
      begin
        if APlayer.lookdir > 0 then
          APlayer.lookdir := APlayer.lookdir - 8
        else if APlayer.lookdir < 0 then
          APlayer.lookdir := APlayer.lookdir + 8;

        if abs(APlayer.lookdir) < 8 then
        begin
          APlayer.lookdir := 0;
          APlayer.centering := false;
        end;

        APlayer.lookdir16 := APlayer.lookdir * 16;
      end
      else
      begin // JVAL Smooth Look Up/Down
        if APlayer.lookdir16 > 0 then
          APlayer.lookdir16 := APlayer.lookdir16 - 8 * 16
        else if APlayer.lookdir16 < 0 then
          APlayer.lookdir16 := APlayer.lookdir16 + 8 * 16;

        if abs(APlayer.lookdir16) < 8 * 16 then
        begin
          APlayer.lookdir16 := 0;
          APlayer.centering := false;
        end;

        APlayer.lookdir := APlayer.lookdir16 div 16;
      end;
    end;
  end;

  if not TGameRoutines.G_NeedsCompatibilityMode then
  begin
  // JVAL Look LEFT and RIGHT
    LLook2 := LCmd.lookleftright;
    if LLook2 > 7 then
      LLook2 := LLook2 - 16;

    if TUserGameRules.AimsAtTarget(APlayer) then
      APlayer.forwarding := true
    else if LLook2 <> 0 then
    begin
      if LLook2 = TOFORWARD then
        APlayer.forwarding := true
      else
      begin
        APlayer.lookdir2 := (APlayer.lookdir2 + 2 * LLook2) and 255;
        if APlayer.lookdir2 in [64..127] then
          APlayer.lookdir2 := 63
        else if APlayer.lookdir2 in [128..191] then
          APlayer.lookdir2 := 192;
      end;
    end
    else
      if APlayer.oldlook2 <> 0 then
        APlayer.forwarding := true;

    if APlayer.forwarding then
    begin
      if APlayer.lookdir2 in [3..63] then
        APlayer.lookdir2 := APlayer.lookdir2 - 6
      else if APlayer.lookdir2 in [192..251] then
        APlayer.lookdir2 := APlayer.lookdir2 + 6;

      if (APlayer.lookdir2 < 8) or (APlayer.lookdir2 > 247) then
      begin
        APlayer.lookdir2 := 0;
        APlayer.forwarding := false;
      end;
    end;
    APlayer.mo.viewangle := APlayer.lookdir2 shl 24;

    APlayer.oldlook2 := LLook2;

    if not TUserGameRules.JumpsAlways then
      P_JumpAndCrouch(APlayer, LCmd_jump, LCmd_crouch);
  end
  else
    APlayer.lookdir2 := 0;

  if TUserGameRules.JumpsAlways then
    P_JumpAndCrouch(APlayer, LCmd_jump, LCmd_crouch);

  TUserGameRules.AfterMove(APlayer, LCmd);
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the thinker of the player (P_PlayerThink)              }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.PlayerThinker;

{$I Doom32.inc}

interface

uses
  m_fixed,
  d_player;

type
  /// <summary>
  ///   P_PlayerThink for Doom, Heretic and Strife (issue #185, step 2f-1): the three copies had
  ///   the same order of things (cheats, quake, aim, death, move, height, sectors, weapon, use,
  ///   weapon sprites, counters, colormap); what a game does at each point is a method of its
  ///   TUserGameRules. Hexen has another thinker (the classes, the morph, the ice, the poison)
  ///   and keeps its method: its project does not compile this unit
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface. It runs
  ///   every tic for every player
  /// </remarks>
  TPlayerThinker = class sealed
  public
    /// <summary>The thinker of a player</summary>
    class procedure Think(APlayer: Pplayer_t); static;
  end;

implementation

uses
  d_delphi,
  m_rnd,
  d_ticcmd,
  d_event,
  info_h,
  info,
  g_game,
  p_common,
  p_playertrace,
  p_friends,
  p_mobj_h,
  p_tick,
  p_pspr,
  p_local,
  p_setup,    // JVAL: 3d Floors
  p_slopes,   // JVAL: Slopes
  p_3dfloors, // JVAL: Slopes
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  p_map,
  p_maputl,
  p_user,
  r_main,
  r_defs,
  doomdef,
  DelphiDoom.Engine.World.UserRules;

//==============================================================================
//
// TPlayerThinker.Think
//
//==============================================================================
class procedure TPlayerThinker.Think(APlayer: Pplayer_t);
var
  LCmd: Pticcmd_t;
  LSec: Psector_t; // JVAL: 3d Floors
begin
  // fixme: do this in the cheat code
  if TUserGameRules.GuardsNilMobj then
    if not Assigned(APlayer.mo) then
      exit;

  if APlayer.cheats and CF_NOCLIP <> 0 then
    APlayer.mo.flags := APlayer.mo.flags or MF_NOCLIP
  else
    APlayer.mo.flags := APlayer.mo.flags and not MF_NOCLIP;

  // chain saw run forward
  LCmd := @APlayer.cmd;
  if APlayer.mo.flags and MF_JUSTATTACKED <> 0 then
  begin
    LCmd.angleturn := 0;
    LCmd.forwardmove := $c800 div 512;
    LCmd.sidemove := 0;
    APlayer.mo.flags := APlayer.mo.flags and not MF_JUSTATTACKED;
  end;

  if APlayer.quaketics > 0 then
  begin
    Dec(APlayer.quaketics, FRACUNIT);
    if APlayer.quaketics < 0 then
      APlayer.quaketics := 0;
  end;

  if APlayer.teleporttics > 0 then
  begin
    Dec(APlayer.teleporttics, FRACUNIT);
    if APlayer.teleporttics < 0 then
      APlayer.teleporttics := 0;
  end;

  TMapBaseRoutines.P_AimLineAttack(APlayer.mo, APlayer.mo.angle, 16 * 64 * FRACUNIT);
  if (not Assigned(APlayer.plinetarget)) and (Assigned(TMapAim.LineTarget)) then
    APlayer.pcrosstic := TTickState.LevelTime;
  APlayer.plinetarget := TMapAim.LineTarget;

  if APlayer.playerstate = PST_DEAD then
  begin
    TPlayerThinkRoutines.P_DeathThink(APlayer);
    exit;
  end;

  TPlayerTraceRoutines.P_PlayerHistoryNotify(APlayer);  // JVAL: 20211224 - Notify player history
  TFriendRoutines.P_HandleFriendsNearMe(APlayer);  // JVAL: 20220107 - Handle nearby friends

  TUserGameRules.BeforeMove(APlayer);

  // Move around.
  // Reactiontime is used to prevent movement
  //  for a bit after a teleport.
  if APlayer.mo.reactiontime <> 0 then
    APlayer.mo.reactiontime := APlayer.mo.reactiontime - 1
  else
    TPlayerThinkRoutines.P_MovePlayer(APlayer);

  TPlayerThinkRoutines.P_SlopesCalcHeight(APlayer); // JVAL: Slopes

  // JVAL: 3d Floors
  LSec := Psubsector_t(APlayer.mo.subsector).sector;
  if LSec.special <> 0 then
    TSpecRoutines.P_PlayerInSpecialSector(APlayer, LSec, TSlopeRoutines.P_FloorHeight(LSec, APlayer.mo.x, APlayer.mo.y));    // JVAL: 3d Floors
  if LSec.midsec >= 0 then
    if TSetupBaseRoutines.sectors[LSec.midsec].special <> 0 then
      TSpecRoutines.P_PlayerInSpecialSector(APlayer, @TSetupBaseRoutines.sectors[LSec.midsec], TSetupBaseRoutines.sectors[LSec.midsec].ceilingheight);  // JVAL: 3d Floors

  TUserGameRules.AfterSector(APlayer, LCmd);

  // Check for weapon change.

  // A special event has no other buttons.
  if LCmd.buttons and BT_SPECIAL <> 0 then
    LCmd.buttons := 0;

  TUserGameRules.ChangeWeapon(APlayer, LCmd);

  // check for use
  if LCmd.buttons and BT_USE <> 0 then
  begin
    if not APlayer.usedown then
    begin
      TUserGameRules.BeforeUseLines(APlayer);
      TMapBaseRoutines.P_UseLines(APlayer);
      APlayer.usedown := true;
    end;
  end
  else
    APlayer.usedown := false;

  TUserGameRules.BeforePsprites(APlayer);

  // cycle psprites
  TPspriteRoutines.P_MovePsprites(APlayer);

  // Counters, time dependend power ups.

  TUserGameRules.CountDown(APlayer);

  TUserGameRules.Colormap(APlayer);

  TUserGameRules.AtEnd(APlayer);
end;

end.

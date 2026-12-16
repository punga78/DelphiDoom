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
//  Handling interactions (i.e., collisions): pickups, damage, death.
//
//  One copy for the four games (issue #185, step 2f-2). What a game does
//  differently is in TInterGameRules, the class of the unit
//  DelphiDoom.Engine.World.InterRules of the folder of the game (chosen by
//  the project: static calls, no virtual call and no interface in this path).
//  What only one game has (the Hexen mana, the Heretic artifacts, the Strife
//  cards...) and the tables of the game (maxammo, p_maxhealth...) stay in that
//  unit, with the routines that use them.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_inter;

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
  TInteractionRoutines = class sealed
  strict private
    class function GiveBodyUpTo(APlayer: Pplayer_t; ANum: integer; AMaxhealth: integer): boolean; static;
  public
    /// <summary>The player touches a special thing and may pick it up</summary>
    class procedure P_TouchSpecialThing(ASpecial: Pmobj_t; AToucher: Pmobj_t); static;
    /// <summary>Damages a mobj; inflictor and source may be nil</summary>
    class procedure P_DamageMobj(ATarget, AInflictor, ASource: Pmobj_t; ADamage: integer); static;
    /// <summary>Applies the damage type flags of the inflictor; false when the damage is discarded</summary>
    class function P_DamageFlagFilter(ATarget, AInflictor: Pmobj_t; var ADamage: integer): boolean; static;
    /// <summary>Gives health to the player up to the maximum; false when it is not needed</summary>
    class function P_GiveBody(APlayer: Pplayer_t; ANum: integer): boolean; static;
    /// <summary>Console command: the player kills itself</summary>
    class procedure P_CmdSuicide; static;
  end;

implementation

uses
  c_cmds,
  d_delphi,
  doomdef,
  doomstat,
{$IFDEF HEXEN}
  g_demo,
{$ENDIF}
  g_game,
  i_system,
  DelphiDoom.Engine.World.InterRules;

//==============================================================================
//
// P_TouchSpecialThing
//
//==============================================================================
class procedure TInteractionRoutines.P_TouchSpecialThing(ASpecial: Pmobj_t; AToucher: Pmobj_t);
begin
  TInterGameRules.TouchSpecialThing(ASpecial, AToucher);
end;

//==============================================================================
//
// P_DamageMobj
//
//==============================================================================
class procedure TInteractionRoutines.P_DamageMobj(ATarget, AInflictor, ASource: Pmobj_t; ADamage: integer);
begin
  TInterGameRules.DamageMobj(ATarget, AInflictor, ASource, ADamage);
end;

//==============================================================================
//
// P_DamageFlagFilter
// The flags of the inflictor and of the target that stop the damage or halve it
// (freeze and flame damage). False: the target takes no damage
//
//==============================================================================
class function TInteractionRoutines.P_DamageFlagFilter(ATarget, AInflictor: Pmobj_t; var ADamage: integer): boolean;
begin
  result := false;

  if Assigned(AInflictor) then
  begin
    if AInflictor.flags3_ex and MF3_EX_FREEZEDAMAGE <> 0 then
    begin
      if ATarget.flags3_ex and MF3_EX_NOFREEZEDAMAGE <> 0 then
        exit;
      if ATarget.flags3_ex and MF3_EX_FREEZEDAMAGERESIST <> 0 then
        if ADamage > 1 then
          ADamage := TDelphiRoutines._SHR1(ADamage);
    end;
    if AInflictor.flags3_ex and MF3_EX_FLAMEDAMAGE <> 0 then
    begin
      if ATarget.flags3_ex and MF3_EX_NOFLAMEDAMAGE <> 0 then
        exit;
      if ATarget.flags4_ex and MF4_EX_FLAMEDAMAGERESIST <> 0 then
        if ADamage > 1 then
          ADamage := TDelphiRoutines._SHR1(ADamage);
    end;
  end;

  result := true;
end;

//==============================================================================
//
// GiveBodyUpTo
// Gives num health points, up to maxhealth
//
//==============================================================================
class function TInteractionRoutines.GiveBodyUpTo(APlayer: Pplayer_t; ANum: integer; AMaxhealth: integer): boolean;
begin
  if APlayer.health >= AMaxhealth then
  begin
    result := false;
    exit;
  end;

  APlayer.health := APlayer.health + ANum;
  if APlayer.health > AMaxhealth then
    APlayer.health := AMaxhealth;
  APlayer.mo.health := APlayer.health;

  result := true;
end;

//==============================================================================
//
// P_GiveBody
// Returns false if the body isn't needed at all
//
//==============================================================================
class function TInteractionRoutines.P_GiveBody(APlayer: Pplayer_t; ANum: integer): boolean;
begin
  if TInterGameRules.OwnsGiveBody then
    result := TInterGameRules.GiveBody(APlayer, ANum)
  else
    result := GiveBodyUpTo(APlayer, ANum, TInterGameRules.MaxPlayerHealth(APlayer));
end;

//==============================================================================
//
// P_CmdSuicide
//
//==============================================================================
class procedure TInteractionRoutines.P_CmdSuicide;
begin
  if TGameSession.DemoPlayback then
  begin
    I_Warning('P_CmdSuicide(): You can''t suicide during demo playback.'#13#10);
    exit;
  end;
  if TGameSession.DemoRecording then
  begin
    I_Warning('P_CmdSuicide(): You can''t suicide during demo recording.'#13#10);
    exit;
  end;

  if (TGameSession.GameState = GS_LEVEL) and (Assigned(TGameSession.Players[TGameSession.ConsolePlayer].mo)) then
  begin
    if TGameSession.Players[TGameSession.ConsolePlayer].health > 0 then
    begin
      TConsoleCommandRoutines.C_ExecuteCmd('closeconsole');
      P_DamageMobj(TGameSession.Players[TGameSession.ConsolePlayer].mo, nil, nil, 1000);
      TGameSession.Players[TGameSession.ConsolePlayer]._message := 'You give up too easy';
    end
    else
      TDelphiRoutines.printf('You''re already dead.'#13#10);
  end
  else
    I_Warning('P_CmdSuicide(): You can''t suicide if you aren''t playing.'#13#10);
end;

end.

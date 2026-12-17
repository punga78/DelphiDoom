{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the artifacts of the player (Heretic, Hexen)           }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.PlayerArtifacts;

{$I Doom32.inc}

// The inventory routines Heretic and Hexen have in common (issue #185, step 2f-1):
// the rest of the artifacts (P_UseArtifact, P_PlayerUseArtifact, P_ArtiTele) is of each
// game and is in its TUserGameRules unit

interface

uses
  d_player;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TPlayerArtifactRoutines = class sealed
  public
    /// <summary>Moves the player to the next artifact of the inventory</summary>
    class procedure P_PlayerNextArtifact(APlayer: Pplayer_t); static;
    /// <summary>The index of the player</summary>
    class function P_GetPlayerNum(APlayer: Pplayer_t): integer; static;
    /// <summary>Removes one artifact from a slot of the inventory</summary>
    class procedure P_PlayerRemoveArtifact(APlayer: Pplayer_t; ASlot: integer); static;
    /// <summary>Uses the health artifacts needed to save the player</summary>
    class procedure P_AutoUseHealth(APlayer: Pplayer_t; ASaveHealth: integer); static;
  end;

implementation

uses
  doomdef,
  g_game,
  sb_bar,
  DelphiDoom.Engine.World.UserRules;

class procedure TPlayerArtifactRoutines.P_PlayerNextArtifact(APlayer: Pplayer_t);
begin
  if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    dec(TStatusBarRoutines.inv_ptr);
    if TStatusBarRoutines.inv_ptr < 6 then
    begin
      dec(TStatusBarRoutines.curpos);
      if TStatusBarRoutines.curpos < 0 then
        TStatusBarRoutines.curpos := 0;
    end;
    if TStatusBarRoutines.inv_ptr < 0 then
    begin
      TStatusBarRoutines.inv_ptr := APlayer.inventorySlotNum - 1;
      if TStatusBarRoutines.inv_ptr < 6 then
        TStatusBarRoutines.curpos := TStatusBarRoutines.inv_ptr
      else
        TStatusBarRoutines.curpos := 6;
    end;

    APlayer.readyArtifact := artitype_t(APlayer.inventory[TStatusBarRoutines.inv_ptr]._type);
  end;
end;

class function TPlayerArtifactRoutines.P_GetPlayerNum(APlayer: Pplayer_t): integer;
var
  LI: integer;
begin
  for LI := 0 to MAXPLAYERS - 1 do
    if APlayer = @TGameSession.Players[LI] then
    begin
      result := LI;
      exit;
    end;

  result := 0;
end;

//==============================================================================
//----------------------------------------------------------------------------
//
// PROC P_PlayerRemoveArtifact
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TPlayerArtifactRoutines.P_PlayerRemoveArtifact(APlayer: Pplayer_t; ASlot: integer);
var
  LI: integer;
begin
  if TUserGameRules.SlotIsEmpty(APlayer, ASlot) then
    exit;

  dec(APlayer.artifactCount);
  dec(APlayer.inventory[ASlot].count);
  if APlayer.inventory[ASlot].count = 0 then
  begin // Used last of a type - compact the artifact list
    APlayer.readyArtifact := arti_none;
    APlayer.inventory[ASlot]._type := Ord(arti_none);
    for LI := ASlot + 1 to APlayer.inventorySlotNum - 1 do
      APlayer.inventory[LI - 1] := APlayer.inventory[LI];

    TUserGameRules.ClearFreedSlot(APlayer);
    dec(APlayer.inventorySlotNum);
    if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
    begin // Set position markers and get next readyArtifact
      dec(TStatusBarRoutines.inv_ptr);
      if TStatusBarRoutines.inv_ptr < 6 then
      begin
        dec(TStatusBarRoutines.curpos);
        if TStatusBarRoutines.curpos < 0 then
          TStatusBarRoutines.curpos := 0;
      end;
      if TStatusBarRoutines.inv_ptr >= APlayer.inventorySlotNum then
        TStatusBarRoutines.inv_ptr := APlayer.inventorySlotNum - 1;
      if TStatusBarRoutines.inv_ptr < 0 then
        TStatusBarRoutines.inv_ptr := 0;
      APlayer.readyArtifact := artitype_t(APlayer.inventory[TStatusBarRoutines.inv_ptr]._type);
    end;
  end;
end;

//==============================================================================
//
// P_AutoUseHealth
//
//==============================================================================
class procedure TPlayerArtifactRoutines.P_AutoUseHealth(APlayer: Pplayer_t; ASaveHealth: integer);
var
  LI: integer;
  LCount: integer;
  LNormalCount: integer;
  LNormalSlot: integer;
  LSuperCount: integer;
  LSuperSlot: integer;
begin
  LNormalCount := 0;
  LSuperCount := 0;
  LNormalSlot := 0;
  LSuperSlot := 0;

  for LI := 0 to APlayer.inventorySlotNum - 1 do
  begin
    if APlayer.inventory[LI]._type = Ord(arti_health) then
    begin
      LNormalSlot := LI;
      LNormalCount := APlayer.inventory[LI].count;
    end
    else if APlayer.inventory[LI]._type = Ord(arti_superhealth) then
    begin
      LSuperSlot := LI;
      LSuperCount := APlayer.inventory[LI].count;
    end;
  end;

  if (TGameSession.GameSkill = sk_baby) and (LNormalCount * 25 >= ASaveHealth) then
  begin // Use quartz flasks
    LCount := (ASaveHealth + 24) div 25;
    for LI := 0 to LCount - 1 do
    begin
      APlayer.health := APlayer.health + 25;
      P_PlayerRemoveArtifact(APlayer, LNormalSlot);
    end;
  end
  else if LSuperCount * 100 >= ASaveHealth then
  begin // Use mystic urns
    LCount := (ASaveHealth + 99) div 100;
    for LI := 0 to LCount - 1 do
    begin
      APlayer.health := APlayer.health + 100;
      P_PlayerRemoveArtifact(APlayer, LSuperSlot);
    end;
  end
  else if (TGameSession.GameSkill = sk_baby) and (LSuperCount * 100 + LNormalCount * 25 >= ASaveHealth) then
  begin // Use mystic urns and quartz flasks
    LCount := (ASaveHealth + 24) div 25;
    ASaveHealth := ASaveHealth - LCount * 25;
    for LI := 0 to LCount - 1 do
    begin
      APlayer.health := APlayer.health + 25;
      P_PlayerRemoveArtifact(APlayer, LNormalSlot);
    end;
    LCount := (ASaveHealth + 99) div 100;
    for LI := 0 to LCount - 1 do
    begin
      APlayer.health := APlayer.health + 100;
      P_PlayerRemoveArtifact(APlayer, LNormalSlot);
    end;
  end;

  APlayer.mo.health := APlayer.health;
end;
end.

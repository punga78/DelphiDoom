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
//  AAPTR
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_aaptr;

{$I Doom32.inc}

interface

uses
  p_mobj_h;

const
  AAPTR_DEFAULT = 0;
  AAPTR_NULL = $1;
  AAPTR_TARGET = $2;
  AAPTR_MASTER = $4;
  AAPTR_TRACER = $8;

  AAPTR_PLAYER_GETTARGET = $10;
  AAPTR_PLAYER_GETCONVERSATION = $20;

  AAPTR_PLAYER1 = $40;
  AAPTR_PLAYER2 = $80;
  AAPTR_PLAYER3 = $100;
  AAPTR_PLAYER4 = $200;
  AAPTR_PLAYER5 = $400;
  AAPTR_PLAYER6 = $800;
  AAPTR_PLAYER7 = $1000;
  AAPTR_PLAYER8 = $2000;

  AAPTR_FRIENDPLAYER = $4000;
  AAPTR_GET_LINETARGET = $8000;

  AAPTR_PLAYER_SELECTORS =
    AAPTR_PLAYER_GETTARGET or AAPTR_PLAYER_GETCONVERSATION;

  AAPTR_GENERAL_SELECTORS =
    AAPTR_TARGET or AAPTR_MASTER or AAPTR_TRACER or AAPTR_FRIENDPLAYER or AAPTR_GET_LINETARGET;

  AAPTR_STATIC_SELECTORS =
    AAPTR_PLAYER1 or AAPTR_PLAYER2 or AAPTR_PLAYER3 or AAPTR_PLAYER4 or
    AAPTR_PLAYER5 or AAPTR_PLAYER6 or AAPTR_PLAYER7 or AAPTR_PLAYER8 or
    AAPTR_NULL;

const
  PTROP_UNSAFETARGET = 1;
  PTROP_UNSAFEMASTER = 2;
  PTROP_NOSAFEGUARDS = PTROP_UNSAFETARGET or PTROP_UNSAFEMASTER;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TActorPointerRoutines = class sealed
  strict private
    class function AAPTR_RESOLVE_PLAYERNUM(const APlayernum: integer): Pmobj_t; static;
  public
    /// <summary>The mobj that a DECORATE actor pointer selector points to</summary>
    class function COPY_AAPTR(const AOrigin: Pmobj_t; const ASelector: integer): Pmobj_t; static;
    /// <summary>Assigns an actor pointer of a mobj (DECORATE)</summary>
    class procedure ASSIGN_AAPTR(const AToActor: Pmobj_t; const AToSlot: integer; const APtr: Pmobj_t; const AFlags: integer); static;
    /// <summary>Breaks a loop in the chain of the targets</summary>
    class procedure VerifyTargetChain(const AActor: Pmobj_t); static;
    /// <summary>Breaks a loop in the chain of the masters</summary>
    class procedure VerifyMasterChain(const AActor: Pmobj_t); static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  p_common,
  d_player,
  g_game,
  p_map;

//==============================================================================
//
// AAPTR_RESOLVE_PLAYERNUM
//
//==============================================================================
class function TActorPointerRoutines.AAPTR_RESOLVE_PLAYERNUM(const APlayernum: integer): Pmobj_t;
begin
  if not TDelphiRoutines.IsIntegerInRange(APlayernum, 0, MAXPLAYERS - 1) then
  begin
    result := nil;
    exit;
  end;

  if TGameSession.PlayerInGame[APlayernum] then
    result := TGameSession.Players[APlayernum].mo
  else
    result := nil;
end;

//==============================================================================
//
// COPY_AAPTR
//
//==============================================================================
class function TActorPointerRoutines.COPY_AAPTR(const AOrigin: Pmobj_t; const ASelector: integer): Pmobj_t;
var
  LI: integer;
begin
  if ASelector = AAPTR_DEFAULT then
  begin
    result := AOrigin;
    exit;
  end;

  if Assigned(AOrigin) then
  begin
    if Assigned(AOrigin.player) then
    begin
      case ASelector and AAPTR_PLAYER_SELECTORS of
      AAPTR_PLAYER_GETTARGET:
        begin
          TCommonAttackActions.P_BulletSlope(AOrigin);
          result := TMapAim.LineTarget;
          exit;
        end;
      AAPTR_PLAYER_GETCONVERSATION:
        begin
{$IFDEF STRIFE}
          result := Pplayer_t(AOrigin.player).lastdialogtalker;
{$ELSE}
          result := nil;
{$ENDIF}
          exit;
        end;
      end;
    end;
  end;

  case ASelector and AAPTR_GENERAL_SELECTORS of
  AAPTR_TARGET:
    begin
      result := AOrigin.target;
      exit;
    end;
  AAPTR_MASTER:
    begin
      result := AOrigin.master;
      exit;
    end;
  AAPTR_TRACER:
    begin
      result := AOrigin.tracer;
      exit;
    end;
  AAPTR_FRIENDPLAYER:
    begin
      if Assigned(AOrigin.player) then
        if TGameSession.NetGame and (TGameSession.DeathMatch = 0) then
          for LI := 0 to MAXPLAYERS - 1 do
            if TGameSession.PlayerInGame[LI] then
              if AOrigin.player <> @TGameSession.Players[LI] then
              begin
                result := TGameSession.Players[LI].mo;
                exit;
              end;

{$IFDEF STRIFE}
      if (AOrigin.flags and MF_ALLY <> 0) or (AOrigin.flags2_ex and MF2_EX_FRIEND <> 0) then
{$ELSE}
      if AOrigin.flags2_ex and MF2_EX_FRIEND <> 0 then
{$ENDIF}
        for LI := 0 to MAXPLAYERS - 1 do
          if TGameSession.PlayerInGame[LI] then
          begin
            result := TGameSession.Players[LI].mo;
            exit;
          end;

      result := nil;
      exit;
    end;
  AAPTR_GET_LINETARGET:
    begin
      TCommonAttackActions.P_BulletSlope(AOrigin);
      result := TMapAim.LineTarget;
      exit;
    end;
  end;

  case ASelector and AAPTR_STATIC_SELECTORS of
    AAPTR_PLAYER1:
      begin
        result := AAPTR_RESOLVE_PLAYERNUM(0);
        exit;
      end;
    AAPTR_PLAYER2:
      begin
        result := AAPTR_RESOLVE_PLAYERNUM(1);
        exit;
      end;
    AAPTR_PLAYER3:
      begin
        result := AAPTR_RESOLVE_PLAYERNUM(2);
        exit;
      end;
    AAPTR_PLAYER4:
      begin
        result := AAPTR_RESOLVE_PLAYERNUM(3);
        exit;
      end;
    AAPTR_PLAYER5:
      begin
        result := AAPTR_RESOLVE_PLAYERNUM(4);
        exit;
      end;
    AAPTR_PLAYER6:
      begin
        result := AAPTR_RESOLVE_PLAYERNUM(5);
        exit;
      end;
    AAPTR_PLAYER7:
      begin
        result := AAPTR_RESOLVE_PLAYERNUM(6);
        exit;
      end;
    AAPTR_PLAYER8:
      begin
        result := AAPTR_RESOLVE_PLAYERNUM(7);
        exit;
      end;
    AAPTR_NULL:
      begin
        result := nil;
        exit;
      end;
  end;

  result := AOrigin;
end;

//==============================================================================
//
// VerifyTargetChain
//
//==============================================================================
class procedure TActorPointerRoutines.VerifyTargetChain(const AActor: Pmobj_t);
var
  LOrigin, LNext, LCompare: Pmobj_t;
begin
  if (not Assigned(AActor)) or (AActor.flags and MF_MISSILE = 0) then
    exit;

  LOrigin := AActor;
  LNext := LOrigin.target;

  // origin: the most recent actor that has been verified as appearing only once
  // next: the next actor to be verified; will be "origin" in the next iteration

  while (Assigned(LNext)) and (LNext.flags and MF_MISSILE <> 0) do // we only care when there are missiles involved
  begin
    LCompare := AActor;
    // every new actor must prove not to be the first actor in the chain, or any subsequent actor
    // any actor up to and including "origin" has only appeared once
    while true do
    begin
      if LCompare = LNext then
      begin
        // if any of the actors from self to (inclusive) origin match the next actor,
        // self has reached/created a loop
        AActor.target := nil;
        exit;
      end;
      if LCompare = LOrigin then
        break; // when "compare" = origin, we know that the next actor is, and should be "next"
      LCompare := LCompare.target;
    end;

    LOrigin := LNext;
    LNext := LNext.target;
  end;
end;

//==============================================================================
//
// VerifyMasterChain
//
//==============================================================================
class procedure TActorPointerRoutines.VerifyMasterChain(const AActor: Pmobj_t);
var
  LOrigin, LNext, LCompare: Pmobj_t;
begin
  // See VerifyTargetChain for detailed comments.
  if not Assigned(AActor) then
    exit;
  LOrigin := AActor;
  LNext := LOrigin.master;
  while Assigned(LNext) do  // We always care (See "VerifyTargetChain")
  begin
    LCompare := AActor;
    while true do
    begin
      if LCompare = LNext then
      begin
        AActor.master := nil;
        exit;
      end;
      if LCompare = LOrigin then
        break;
      LCompare := LCompare.master;
    end;

    LOrigin := LNext;
    LNext := LNext.master;
  end;
end;

//==============================================================================
//
// ASSIGN_AAPTR
//
//==============================================================================
class procedure TActorPointerRoutines.ASSIGN_AAPTR(const AToActor: Pmobj_t; const AToSlot: integer; const APtr: Pmobj_t; const AFlags: integer);
begin
  case AToSlot of
  AAPTR_TARGET:
    begin
      AToActor.target := APtr;
      if AFlags and PTROP_UNSAFETARGET = 0 then
        VerifyTargetChain(AToActor);
    end;
  AAPTR_MASTER:
    begin
      AToActor.master := APtr;
      if AFlags and PTROP_UNSAFEMASTER = 0 then
        VerifyMasterChain(AToActor);
    end;
  AAPTR_TRACER: AToActor.tracer := APtr;
  end;
end;

end.

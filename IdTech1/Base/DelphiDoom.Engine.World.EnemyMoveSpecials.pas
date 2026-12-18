{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the lines a monster bumps into (p_enemy)               }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.World.EnemyMoveSpecials;

interface

uses
  p_mobj_h;

type
  /// <summary>
  ///   What a monster of Doom, Heretic and Strife does with the special lines its move bumped
  ///   into (issue #185, step 2f-4): it runs the scripts and tries to use them, like a player.
  ///   Hexen has other rules (the activation of its own specials) and does not compile this unit
  /// </summary>
  TEnemyMoveSpecials = class sealed
  public
    /// <summary>
    ///   Uses the lines in TMapCheck.SpecHit (TMapCheck.NumSpecHit goes down to 0). True if the last of them was
    ///   activated or used (a door that opens)
    /// </summary>
    class function UseHitLines(AActor: Pmobj_t): boolean; static;
  end;

implementation

uses
  d_delphi,
  doomdata,
  p_local,
  p_map,
  p_maputl,
  p_setup,
  DelphiDoom.Engine.World.SwitchRules,
  p_udmf,
  ps_main,
  r_defs,
  udmf_spec;

//==============================================================================
//
// TEnemyMoveSpecials.UseHitLines
//
//==============================================================================
class function TEnemyMoveSpecials.UseHitLines(AActor: Pmobj_t): boolean;
var
  LLd: Pline_t;
  LRet1, LRet2: boolean;
begin
  result := false;
  while TMapCheck.NumSpecHit > 0 do
  begin
    dec(TMapCheck.NumSpecHit);
    LLd := TMapCheck.SpecHit[TMapCheck.NumSpecHit];

    if LLd.flags and ML_TRIGGERSCRIPTS <> 0 then
      if AActor.flags2_ex and MF2_EX_DONTRUNSCRIPTS = 0 then
        TScriptMainRoutines.PS_EventUseLine(AActor, TDelphiRoutines.pDiff(LLd, TSetupBaseRoutines.lines, SizeOf(line_t)), TMapUtilRoutines.P_PointOnLineSide(AActor.x, AActor.y, LLd));

    // if the special is not a door
    // that can be opened,
    // return false
    LRet1 := TUdmfSpecRoutines.P_ActivateLine(LLd, AActor, 0, ULAC_USE);
    LRet2 := TSwitchRoutines.P_UseSpecialLine(AActor, LLd, 0);
    result := LRet1 or LRet2;
  end;
end;

end.

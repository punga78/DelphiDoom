{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the slam of the Maulotaur (Heretic, Hexen)             }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.MinotaurSlam;

{$I Doom32.inc}

// The thrust and the damage of a charging Maulotaur (issue #185, step 2f-2b). They
// were in p_inter, the same in Heretic and Hexen but for the dice of the damage
// (MinotaurSlamDice of TInterGameRules)

interface

uses
  p_mobj_h;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TMinotaurSlamRoutines = class sealed
  public
    /// <summary>Throws the target away with the slam of the minotaur</summary>
    class procedure P_MinotaurSlam(ASource: Pmobj_t; ATarget: Pmobj_t); static;
  end;

implementation

uses
  m_fixed,
  m_rnd,
  p_inter,
  p_local,
  r_main,
  tables,
  DelphiDoom.Engine.World.InterRules;

//==============================================================================
//
// P_MinotaurSlam
//
//==============================================================================
class procedure TMinotaurSlamRoutines.P_MinotaurSlam(ASource: Pmobj_t; ATarget: Pmobj_t);
var
  LAngle: angle_t;
  LThrust: fixed_t;
begin
  LAngle := TRendererMain.R_PointToAngle2(ASource.x, ASource.y, ATarget.x, ATarget.y);
  LAngle := LAngle shr ANGLETOFINESHIFT;
  LThrust := 16 * FRACUNIT + (TEngineRandomRoutines.P_Random * 1024);
  ATarget.momx := ATarget.momx + TEngineFixedRoutines.FixedMul(LThrust, TEngineTableRoutines.finecosine[LAngle]);
  ATarget.momy := ATarget.momy + TEngineFixedRoutines.FixedMul(LThrust, TEngineTableRoutines.finesine[LAngle]);
  TInteractionRoutines.P_DamageMobj(ATarget, nil, nil, TEngineMapBlockRoutines.HITDICE(TInterGameRules.MinotaurSlamDice));
  if Assigned(ATarget.player) then
    ATarget.reactiontime := 14 + (TEngineRandomRoutines.P_Random and 7);
end;

end.

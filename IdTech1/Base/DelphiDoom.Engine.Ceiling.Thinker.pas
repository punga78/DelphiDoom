{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the ceiling thinker as the library sees it             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Ceiling.Thinker;

// What changes from a game to the other around a classic ceiling (Doom, Heretic,
// Strife): the enumeration of the kinds, the fields of ceiling_t, where a sector
// keeps its ceiling thinker and the sounds. p_ceilng.pas, one for the three
// games, goes through here and names none of them

interface

uses
{$IFNDEF HERETIC}
  DelphiDoom.Engine.World.SectorSearch,
{$ENDIF}
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  r_defs,
  DelphiDoom.Thinkers.Ceiling.Types;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TCeilingThinkerRoutines = class sealed
  public
    //==============================================================================
    //
    // CeilingKindOf
    //
    // The kind of a classic ceiling (the ceiling_e of the game)
    //
    //==============================================================================
    class function CeilingKindOf(AType: ceiling_e): TCeilingKind; static;
    //==============================================================================
    //
    // CeilingLoadState
    //
    // Copies the fields of the thinker, which stays a record in the zone memory,
    // that the tic works on
    //
    //==============================================================================
    class procedure CeilingLoadState(ACeiling: Pceiling_t; out AState: TCeilingState); static;
    //==============================================================================
    //
    // CeilingStoreState
    //
    //==============================================================================
    class procedure CeilingStoreState(ACeiling: Pceiling_t; const AState: TCeilingState); static;
    //==============================================================================
    //
    // CeilingSectorBusy
    //
    // True when the sector already has a thinker that moves its ceiling
    //
    //==============================================================================
    class function CeilingSectorBusy(ASector: Psector_t): boolean; static;
    //==============================================================================
    //
    // CeilingAttach
    //
    // Writes in the sector the thinker of its ceiling (nil: none)
    //
    //==============================================================================
    class procedure CeilingAttach(ASector: Psector_t; ACeiling: Pceiling_t); static;
    //==============================================================================
    //
    // CeilingApply
    //
    // Does what the tic decided for the sector: the sounds and, for the changers of
    // Boom, the special and the texture. The removal is left to the caller
    //
    //==============================================================================
    class procedure CeilingApply(ACeiling: Pceiling_t; const AActions: TCeilingActions); static;
  end;


implementation

uses
  s_sound,
  sounddata;

//==============================================================================
//
// CeilingKindOf
//
//==============================================================================
class function TCeilingThinkerRoutines.CeilingKindOf(AType: ceiling_e): TCeilingKind;
begin
  case AType of
    lowerToFloor:
      result := TCeilingKind.LowerToFloor;
    raiseToHighest:
      result := TCeilingKind.RaiseToHighest;
    lowerAndCrush:
      result := TCeilingKind.LowerAndCrush;
    crushAndRaise:
      result := TCeilingKind.CrushAndRaise;
    fastCrushAndRaise:
      result := TCeilingKind.FastCrushAndRaise;
{$IFNDEF HERETIC}
    lowerToLowest:
      result := TCeilingKind.LowerToLowest;
    lowerToMaxFloor:
      result := TCeilingKind.LowerToMaxFloor;
    silentCrushAndRaise:
      result := TCeilingKind.SilentCrushAndRaise;
    genCeiling:
      result := TCeilingKind.GenCeiling;
    genCeilingChg:
      result := TCeilingKind.GenCeilingChg;
    genCeilingChg0:
      result := TCeilingKind.GenCeilingChg0;
    genCeilingChgT:
      result := TCeilingKind.GenCeilingChgT;
    genCrusher:
      result := TCeilingKind.GenCrusher;
    genSilentCrusher:
      result := TCeilingKind.GenSilentCrusher;
{$ENDIF}
  else
    // a scripted ceiling never reaches the classic thinker
    result := TCeilingKind.Other;
  end;
end;

//==============================================================================
//
// CeilingLoadState
//
//==============================================================================
class procedure TCeilingThinkerRoutines.CeilingLoadState(ACeiling: Pceiling_t; out AState: TCeilingState);
begin
  AState.Direction := ACeiling.direction;
  AState.Speed := ACeiling.speed;
{$IFDEF HERETIC}
  // no generalized crushers: nothing reads it
  AState.OldSpeed := 0;
{$ELSE}
  AState.OldSpeed := ACeiling.oldspeed;
{$ENDIF}
end;

//==============================================================================
//
// CeilingStoreState
//
//==============================================================================
class procedure TCeilingThinkerRoutines.CeilingStoreState(ACeiling: Pceiling_t; const AState: TCeilingState);
begin
  // the tic never changes the old speed
  ACeiling.direction := AState.Direction;
  ACeiling.speed := AState.Speed;
end;

//==============================================================================
//
// CeilingSectorBusy
//
//==============================================================================
class function TCeilingThinkerRoutines.CeilingSectorBusy(ASector: Psector_t): boolean;
begin
{$IFDEF HERETIC}
  result := ASector.specialdata <> nil;
{$ELSE}
  result := TSectorSearchRoutines.P_SectorActive(ceiling_special, ASector);
{$ENDIF}
end;

//==============================================================================
//
// CeilingAttach
//
//==============================================================================
class procedure TCeilingThinkerRoutines.CeilingAttach(ASector: Psector_t; ACeiling: Pceiling_t);
begin
{$IFDEF HERETIC}
  ASector.specialdata := ACeiling;
{$ELSE}
  ASector.ceilingdata := ACeiling;
{$ENDIF}
end;

//==============================================================================
//
// CeilingApply
//
//==============================================================================
class procedure TCeilingThinkerRoutines.CeilingApply(ACeiling: Pceiling_t; const AActions: TCeilingActions);
begin
  if TCeilingAction.MoveSound in AActions then
{$IFDEF HERETIC}
    TSoundRoutines.S_StartSound(@ACeiling.sector.soundorg, Ord(sfx_dormov));
{$ELSE}
    TSoundRoutines.S_StartSound(@ACeiling.sector.soundorg, Ord(sfx_stnmov));

  if TCeilingAction.TransferSpecial in AActions then
  begin
    ACeiling.sector.special := ACeiling.newspecial;
    //jff 3/14/98 transfer old special field as well
    ACeiling.sector.oldspecial := ACeiling.oldspecial;
  end;

  if TCeilingAction.ChangeTexture in AActions then
    ACeiling.sector.ceilingpic := ACeiling.texture;

  if TCeilingAction.StopSound in AActions then
    TSoundRoutines.S_StartSound(@ACeiling.sector.soundorg, Ord(sfx_pstop));
{$ENDIF}
end;

end.

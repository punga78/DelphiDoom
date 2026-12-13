{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the respawn of the special things (Heretic, Hexen)     }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.SpecialRespawn;

{$I Doom32.inc}

// The pickups of Heretic and Hexen hide for a while and come back (issue #185,
// step 2f-2b): the state actions of the hidden thing. They were in p_inter, the
// same in both games; what differs (the mace of Heretic goes to a new place) is
// the rule RepositionSpecial of TInterGameRules

interface

uses
  p_mobj_h;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TSpecialRespawnRoutines = class sealed
  public
    /// <summary>Hides a picked up special thing until it respawns</summary>
    class procedure P_HideSpecialThing(AThing: Pmobj_t); static;
    /// <summary>Action: the hidden artifact comes back</summary>
    class procedure A_RestoreArtifact(AArti: Pmobj_t); static;
    /// <summary>Action: first step of the respawn of a special thing</summary>
    class procedure A_RestoreSpecialThing1(AThing: Pmobj_t); static;
    /// <summary>Action: second step of the respawn of a special thing</summary>
    class procedure A_RestoreSpecialThing2(AThing: Pmobj_t); static;
  end;

implementation

uses
  info_h,
  p_mobj,
  s_sound,
  sounddata,
  DelphiDoom.Engine.World.InterRules;

//==============================================================================
//
// P_HideSpecialThing
//
//==============================================================================
class procedure TSpecialRespawnRoutines.P_HideSpecialThing(AThing: Pmobj_t);
begin
  AThing.flags := AThing.flags and not MF_SPECIAL;
  AThing.flags2 := AThing.flags2 or MF2_DONTDRAW;
  TMobjBaseRoutines.P_SetMobjState(AThing, S_HIDESPECIAL1);
end;

//==============================================================================
// A_RestoreArtifact
//
// Actions
//
//==============================================================================
class procedure TSpecialRespawnRoutines.A_RestoreArtifact(AArti: Pmobj_t);
begin
  AArti.flags := AArti.flags or MF_SPECIAL;
  TMobjBaseRoutines.P_SetMobjState(AArti, statenum_t(AArti.info.spawnstate));
  TSoundRoutines.S_StartSound(AArti, Ord(sfx_respawn));
end;

//==============================================================================
//
// A_RestoreSpecialThing1
//
//==============================================================================
class procedure TSpecialRespawnRoutines.A_RestoreSpecialThing1(AThing: Pmobj_t);
begin
  TInterGameRules.RepositionSpecial(AThing);
  AThing.flags2 := AThing.flags2 and not MF2_DONTDRAW;
  TSoundRoutines.S_StartSound(AThing, Ord(sfx_respawn));
end;

//==============================================================================
//
// A_RestoreSpecialThing2
//
//==============================================================================
class procedure TSpecialRespawnRoutines.A_RestoreSpecialThing2(AThing: Pmobj_t);
begin
  AThing.flags := AThing.flags or MF_SPECIAL;
  TMobjBaseRoutines.P_SetMobjState(AThing, statenum_t(AThing.info.spawnstate));
end;

end.

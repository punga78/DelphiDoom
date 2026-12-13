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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit p_sounds;

interface

uses
  p_mobj_h;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TMobjSoundRoutines = class sealed
  strict private
    class function P_IsBossFV(const actor: Pmobj_t): boolean; static;
  public
    //==============================================================================
    //
    // A_SeeSound
    //
    //==============================================================================
    class procedure A_SeeSound(actor: Pmobj_t; origin: Pmobj_t); static;
    //==============================================================================
    //
    // A_SeeSound1
    //
    //==============================================================================
    class procedure A_SeeSound1(actor: Pmobj_t); static;
    //==============================================================================
    //
    // A_PainSound
    //
    //==============================================================================
    class procedure A_PainSound(actor: Pmobj_t; origin: Pmobj_t); static;
    //==============================================================================
    //
    // A_PainSound1
    //
    //==============================================================================
    class procedure A_PainSound1(actor: Pmobj_t); static;
    //==============================================================================
    //
    // A_AttackSound
    //
    //==============================================================================
    class procedure A_AttackSound(actor: Pmobj_t; origin: Pmobj_t); static;
    //==============================================================================
    //
    // A_AttackSound1
    //
    //==============================================================================
    class procedure A_AttackSound1(actor: Pmobj_t); static;
    //==============================================================================
    //
    // A_MeleeSound
    //
    //==============================================================================
    class procedure A_MeleeSound(actor: Pmobj_t; origin: Pmobj_t); static;
    //==============================================================================
    //
    // A_MeleeSound1
    //
    //==============================================================================
    class procedure A_MeleeSound1(actor: Pmobj_t); static;
    //==============================================================================
    //
    // A_DeathSound
    //
    //==============================================================================
    class procedure A_DeathSound(actor: Pmobj_t; origin: Pmobj_t); static;
    //==============================================================================
    //
    // A_DeathSound1
    //
    //==============================================================================
    class procedure A_DeathSound1(actor: Pmobj_t); static;
    //==============================================================================
    //
    // A_ActiveSound
    //
    //==============================================================================
    class procedure A_ActiveSound(actor: Pmobj_t; origin: Pmobj_t); static;
    //==============================================================================
    //
    // A_ActiveSound1
    //
    //==============================================================================
    class procedure A_ActiveSound1(actor: Pmobj_t); static;
    //==============================================================================
    //
    // A_RipSound
    //
    //==============================================================================
    class procedure A_RipSound(actor: Pmobj_t; origin: Pmobj_t); static;
    //==============================================================================
    //
    // A_RipSound1
    //
    //==============================================================================
    class procedure A_RipSound1(actor: Pmobj_t); static;
  end;


implementation

uses
{$IFDEF DOOM_OR_STRIFE}
  info_h,
{$ENDIF}
  p_common,
  s_sound;

//==============================================================================
//
// P_IsBossFV
//
//==============================================================================
class function TMobjSoundRoutines.P_IsBossFV(const actor: Pmobj_t): boolean;
begin
  if
{$IFDEF DOOM}
     (actor._type = Ord(MT_SPIDER)) or
     (actor._type = Ord(MT_CYBORG)) or
{$ENDIF}
{$IFDEF HERETIC_OR_HEXEN}
     (actor.flags2 and MF2_BOSS <> 0) or
{$ENDIF}
{$IFDEF STRIFE}
     (actor._type = Ord(MT_ENTITY)) or
     (actor._type = Ord(MT_INQUISITOR)) or
{$ENDIF}
     (actor.flags_ex and MF_EX_BOSS <> 0) then
  begin
    result := true;
    exit;
  end;
  result := false;
end;

//==============================================================================
//
// A_SeeSound
//
//==============================================================================
class procedure TMobjSoundRoutines.A_SeeSound(actor: Pmobj_t; origin: Pmobj_t);
begin
  if actor.info.seesound = 0 then
    exit;

  if actor.flags_ex and MF_EX_RANDOMSEESOUND <> 0 then
    TCommonSoundActions.P_RandomSound(origin, actor.info.seesound)
  else
    TSoundRoutines.S_StartSound(origin, actor.info.seesound);

  if actor.flags4_ex and MF4_EX_ALWAYSFINISHSOUND <> 0 then
    TSoundRoutines.S_UnlinkSound(origin)
  else if actor.flags4_ex and MF4_EX_NEVERFINISHSOUND <> 0 then
  // From Woof: [FG] make seesounds uninterruptible
  else if full_sounds then
    TSoundRoutines.S_UnlinkSound(origin);
end;

//==============================================================================
//
// A_SeeSound1
//
//==============================================================================
class procedure TMobjSoundRoutines.A_SeeSound1(actor: Pmobj_t);
begin
  if TMobjSoundRoutines.P_IsBossFV(actor) or
     (actor.flags2_ex and MF2_EX_FULLVOLSEE <> 0) then
    A_SeeSound(actor, nil)
  else
    A_SeeSound(actor, actor);
end;

//==============================================================================
//
// A_PainSound
//
//==============================================================================
class procedure TMobjSoundRoutines.A_PainSound(actor: Pmobj_t; origin: Pmobj_t);
begin
  if actor.info.painsound = 0 then
    exit;

  if actor.flags_ex and MF_EX_RANDOMPAINSOUND <> 0 then
    TCommonSoundActions.P_RandomSound(origin, actor.info.painsound)
  else
    TSoundRoutines.S_StartSound(origin, actor.info.painsound);
end;

//==============================================================================
//
// A_PainSound1
//
//==============================================================================
class procedure TMobjSoundRoutines.A_PainSound1(actor: Pmobj_t);
begin
  if actor.flags2_ex and MF2_EX_FULLVOLPAIN <> 0 then
    A_PainSound(actor, nil)
  else
    A_PainSound(actor, actor);
end;

//==============================================================================
//
// A_AttackSound
//
//==============================================================================
class procedure TMobjSoundRoutines.A_AttackSound(actor: Pmobj_t; origin: Pmobj_t);
begin
  if actor.info.attacksound = 0 then
    exit;

  if actor.flags_ex and MF_EX_RANDOMATTACKSOUND <> 0 then
    TCommonSoundActions.P_RandomSound(origin, actor.info.attacksound)
  else
    TSoundRoutines.S_StartSound(origin, actor.info.attacksound);
end;

//==============================================================================
//
// A_AttackSound1
//
//==============================================================================
class procedure TMobjSoundRoutines.A_AttackSound1(actor: Pmobj_t);
begin
  if actor.flags2_ex and MF2_EX_FULLVOLATTACK <> 0 then
    A_AttackSound(actor, nil)
  else
    A_AttackSound(actor, actor);
end;

//==============================================================================
//
// A_MeleeSound
//
//==============================================================================
class procedure TMobjSoundRoutines.A_MeleeSound(actor: Pmobj_t; origin: Pmobj_t);
begin
  if actor.info.meleesound = 0 then
    exit;

  if actor.flags_ex and MF_EX_RANDOMMELEESOUND <> 0 then
    TCommonSoundActions.P_RandomSound(origin, actor.info.meleesound)
  else
    TSoundRoutines.S_StartSound(origin, actor.info.meleesound);
end;

//==============================================================================
//
// A_MeleeSound1
//
//==============================================================================
class procedure TMobjSoundRoutines.A_MeleeSound1(actor: Pmobj_t);
begin
  if actor.flags2_ex and MF2_EX_FULLVOLATTACK <> 0 then
    A_MeleeSound(actor, nil)
  else
    A_MeleeSound(actor, actor);
end;

//==============================================================================
//
// A_DeathSound
//
//==============================================================================
class procedure TMobjSoundRoutines.A_DeathSound(actor: Pmobj_t; origin: Pmobj_t);
begin
  if actor.info.deathsound = 0 then
    exit;

  if actor.flags_ex and MF_EX_RANDOMDEATHSOUND <> 0 then
    TCommonSoundActions.P_RandomSound(origin, actor.info.deathsound)
  else
    TSoundRoutines.S_StartSound(origin, actor.info.deathsound);
end;

//==============================================================================
//
// A_DeathSound1
//
//==============================================================================
class procedure TMobjSoundRoutines.A_DeathSound1(actor: Pmobj_t);
begin
  if TMobjSoundRoutines.P_IsBossFV(actor) or
     (actor.flags2_ex and MF2_EX_FULLVOLDEATH <> 0) then
    A_DeathSound(actor, nil)
  else
    A_DeathSound(actor, actor);
end;

//==============================================================================
//
// A_ActiveSound
//
//==============================================================================
class procedure TMobjSoundRoutines.A_ActiveSound(actor: Pmobj_t; origin: Pmobj_t);
begin
  if actor.info.activesound = 0 then
    exit;

  if actor.flags_ex and MF_EX_RANDOMACTIVESOUND <> 0 then
    TCommonSoundActions.P_RandomSound(origin, actor.info.activesound)
  else
    TSoundRoutines.S_StartSound(origin, actor.info.activesound);
end;

//==============================================================================
//
// A_ActiveSound1
//
//==============================================================================
class procedure TMobjSoundRoutines.A_ActiveSound1(actor: Pmobj_t);
begin
  if actor.flags2_ex and MF2_EX_FULLVOLACTIVE <> 0 then
    A_ActiveSound(actor, nil)
  else
    A_ActiveSound(actor, actor);
end;

//==============================================================================
//
// A_RipSound
//
//==============================================================================
class procedure TMobjSoundRoutines.A_RipSound(actor: Pmobj_t; origin: Pmobj_t);
begin
  if actor.info.ripsound = 0 then
    exit;

  if actor.flags4_ex and MF4_EX_RANDOMRIPSOUND <> 0 then
    TCommonSoundActions.P_RandomSound(origin, actor.info.ripsound)
  else
    TSoundRoutines.S_StartSound(origin, actor.info.ripsound);
end;

//==============================================================================
//
// A_RipSound1
//
//==============================================================================
class procedure TMobjSoundRoutines.A_RipSound1(actor: Pmobj_t);
begin
  if actor.flags4_ex and MF4_EX_FULLVOLRIP <> 0 then
    A_RipSound(actor, nil)
  else
    A_RipSound(actor, actor);
end;

end.


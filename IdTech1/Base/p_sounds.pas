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

unit p_sounds;

{$I Doom32.inc}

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
    /// <summary>True for the actors that are heard at full volume</summary>
    class function P_IsBossFV(const AActor: Pmobj_t): boolean; static;
  public
    /// <summary>Plays the see sound of the actor from the given origin</summary>
    class procedure A_SeeSound(AActor: Pmobj_t; AOrigin: Pmobj_t); static;
    /// <summary>Action of the states: see sound</summary>
    class procedure A_SeeSound1(AActor: Pmobj_t); static;
    /// <summary>Plays the pain sound of the actor from the given origin</summary>
    class procedure A_PainSound(AActor: Pmobj_t; AOrigin: Pmobj_t); static;
    /// <summary>Action of the states: pain sound</summary>
    class procedure A_PainSound1(AActor: Pmobj_t); static;
    /// <summary>Plays the attack sound of the actor from the given origin</summary>
    class procedure A_AttackSound(AActor: Pmobj_t; AOrigin: Pmobj_t); static;
    /// <summary>Action of the states: attack sound</summary>
    class procedure A_AttackSound1(AActor: Pmobj_t); static;
    /// <summary>Plays the melee sound of the actor from the given origin</summary>
    class procedure A_MeleeSound(AActor: Pmobj_t; AOrigin: Pmobj_t); static;
    /// <summary>Action of the states: melee sound</summary>
    class procedure A_MeleeSound1(AActor: Pmobj_t); static;
    /// <summary>Plays the death sound of the actor from the given origin</summary>
    class procedure A_DeathSound(AActor: Pmobj_t; AOrigin: Pmobj_t); static;
    /// <summary>Action of the states: death sound</summary>
    class procedure A_DeathSound1(AActor: Pmobj_t); static;
    /// <summary>Plays the active sound of the actor from the given origin</summary>
    class procedure A_ActiveSound(AActor: Pmobj_t; AOrigin: Pmobj_t); static;
    /// <summary>Action of the states: active sound</summary>
    class procedure A_ActiveSound1(AActor: Pmobj_t); static;
    /// <summary>Plays the rip sound of the actor from the given origin</summary>
    class procedure A_RipSound(AActor: Pmobj_t; AOrigin: Pmobj_t); static;
    /// <summary>Action of the states: rip sound</summary>
    class procedure A_RipSound1(AActor: Pmobj_t); static;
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
class function TMobjSoundRoutines.P_IsBossFV(const AActor: Pmobj_t): boolean;
begin
  if
{$IFDEF DOOM}
     (AActor._type = Ord(MT_SPIDER)) or
     (AActor._type = Ord(MT_CYBORG)) or
{$ENDIF}
{$IFDEF HERETIC_OR_HEXEN}
     (AActor.flags2 and MF2_BOSS <> 0) or
{$ENDIF}
{$IFDEF STRIFE}
     (AActor._type = Ord(MT_ENTITY)) or
     (AActor._type = Ord(MT_INQUISITOR)) or
{$ENDIF}
     (AActor.flags_ex and MF_EX_BOSS <> 0) then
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
class procedure TMobjSoundRoutines.A_SeeSound(AActor: Pmobj_t; AOrigin: Pmobj_t);
begin
  if AActor.info.seesound = 0 then
    exit;

  if AActor.flags_ex and MF_EX_RANDOMSEESOUND <> 0 then
    TCommonSoundActions.P_RandomSound(AOrigin, AActor.info.seesound)
  else
    TSoundRoutines.S_StartSound(AOrigin, AActor.info.seesound);

  if AActor.flags4_ex and MF4_EX_ALWAYSFINISHSOUND <> 0 then
    TSoundRoutines.S_UnlinkSound(AOrigin)
  else if AActor.flags4_ex and MF4_EX_NEVERFINISHSOUND <> 0 then
  // From Woof: [FG] make seesounds uninterruptible
  else if TSoundRoutines.full_sounds then
    TSoundRoutines.S_UnlinkSound(AOrigin);
end;

//==============================================================================
//
// A_SeeSound1
//
//==============================================================================
class procedure TMobjSoundRoutines.A_SeeSound1(AActor: Pmobj_t);
begin
  if TMobjSoundRoutines.P_IsBossFV(AActor) or
     (AActor.flags2_ex and MF2_EX_FULLVOLSEE <> 0) then
    A_SeeSound(AActor, nil)
  else
    A_SeeSound(AActor, AActor);
end;

//==============================================================================
//
// A_PainSound
//
//==============================================================================
class procedure TMobjSoundRoutines.A_PainSound(AActor: Pmobj_t; AOrigin: Pmobj_t);
begin
  if AActor.info.painsound = 0 then
    exit;

  if AActor.flags_ex and MF_EX_RANDOMPAINSOUND <> 0 then
    TCommonSoundActions.P_RandomSound(AOrigin, AActor.info.painsound)
  else
    TSoundRoutines.S_StartSound(AOrigin, AActor.info.painsound);
end;

//==============================================================================
//
// A_PainSound1
//
//==============================================================================
class procedure TMobjSoundRoutines.A_PainSound1(AActor: Pmobj_t);
begin
  if AActor.flags2_ex and MF2_EX_FULLVOLPAIN <> 0 then
    A_PainSound(AActor, nil)
  else
    A_PainSound(AActor, AActor);
end;

//==============================================================================
//
// A_AttackSound
//
//==============================================================================
class procedure TMobjSoundRoutines.A_AttackSound(AActor: Pmobj_t; AOrigin: Pmobj_t);
begin
  if AActor.info.attacksound = 0 then
    exit;

  if AActor.flags_ex and MF_EX_RANDOMATTACKSOUND <> 0 then
    TCommonSoundActions.P_RandomSound(AOrigin, AActor.info.attacksound)
  else
    TSoundRoutines.S_StartSound(AOrigin, AActor.info.attacksound);
end;

//==============================================================================
//
// A_AttackSound1
//
//==============================================================================
class procedure TMobjSoundRoutines.A_AttackSound1(AActor: Pmobj_t);
begin
  if AActor.flags2_ex and MF2_EX_FULLVOLATTACK <> 0 then
    A_AttackSound(AActor, nil)
  else
    A_AttackSound(AActor, AActor);
end;

//==============================================================================
//
// A_MeleeSound
//
//==============================================================================
class procedure TMobjSoundRoutines.A_MeleeSound(AActor: Pmobj_t; AOrigin: Pmobj_t);
begin
  if AActor.info.meleesound = 0 then
    exit;

  if AActor.flags_ex and MF_EX_RANDOMMELEESOUND <> 0 then
    TCommonSoundActions.P_RandomSound(AOrigin, AActor.info.meleesound)
  else
    TSoundRoutines.S_StartSound(AOrigin, AActor.info.meleesound);
end;

//==============================================================================
//
// A_MeleeSound1
//
//==============================================================================
class procedure TMobjSoundRoutines.A_MeleeSound1(AActor: Pmobj_t);
begin
  if AActor.flags2_ex and MF2_EX_FULLVOLATTACK <> 0 then
    A_MeleeSound(AActor, nil)
  else
    A_MeleeSound(AActor, AActor);
end;

//==============================================================================
//
// A_DeathSound
//
//==============================================================================
class procedure TMobjSoundRoutines.A_DeathSound(AActor: Pmobj_t; AOrigin: Pmobj_t);
begin
  if AActor.info.deathsound = 0 then
    exit;

  if AActor.flags_ex and MF_EX_RANDOMDEATHSOUND <> 0 then
    TCommonSoundActions.P_RandomSound(AOrigin, AActor.info.deathsound)
  else
    TSoundRoutines.S_StartSound(AOrigin, AActor.info.deathsound);
end;

//==============================================================================
//
// A_DeathSound1
//
//==============================================================================
class procedure TMobjSoundRoutines.A_DeathSound1(AActor: Pmobj_t);
begin
  if TMobjSoundRoutines.P_IsBossFV(AActor) or
     (AActor.flags2_ex and MF2_EX_FULLVOLDEATH <> 0) then
    A_DeathSound(AActor, nil)
  else
    A_DeathSound(AActor, AActor);
end;

//==============================================================================
//
// A_ActiveSound
//
//==============================================================================
class procedure TMobjSoundRoutines.A_ActiveSound(AActor: Pmobj_t; AOrigin: Pmobj_t);
begin
  if AActor.info.activesound = 0 then
    exit;

  if AActor.flags_ex and MF_EX_RANDOMACTIVESOUND <> 0 then
    TCommonSoundActions.P_RandomSound(AOrigin, AActor.info.activesound)
  else
    TSoundRoutines.S_StartSound(AOrigin, AActor.info.activesound);
end;

//==============================================================================
//
// A_ActiveSound1
//
//==============================================================================
class procedure TMobjSoundRoutines.A_ActiveSound1(AActor: Pmobj_t);
begin
  if AActor.flags2_ex and MF2_EX_FULLVOLACTIVE <> 0 then
    A_ActiveSound(AActor, nil)
  else
    A_ActiveSound(AActor, AActor);
end;

//==============================================================================
//
// A_RipSound
//
//==============================================================================
class procedure TMobjSoundRoutines.A_RipSound(AActor: Pmobj_t; AOrigin: Pmobj_t);
begin
  if AActor.info.ripsound = 0 then
    exit;

  if AActor.flags4_ex and MF4_EX_RANDOMRIPSOUND <> 0 then
    TCommonSoundActions.P_RandomSound(AOrigin, AActor.info.ripsound)
  else
    TSoundRoutines.S_StartSound(AOrigin, AActor.info.ripsound);
end;

//==============================================================================
//
// A_RipSound1
//
//==============================================================================
class procedure TMobjSoundRoutines.A_RipSound1(AActor: Pmobj_t);
begin
  if AActor.flags4_ex and MF4_EX_FULLVOLRIP <> 0 then
    A_RipSound(AActor, nil)
  else
    A_RipSound(AActor, AActor);
end;

end.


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
//  Radix: the sounds of the craft (RX_PlayerEngineSound and the siren of
//  RX_PlayerThink, radix_player.pas of Rad-X): the engine, that plays again
//  when it ends (another sound with the afterburner or the maneuver jets), and
//  the siren of a craft with little shield and an enemy that can see it.
//  Rad-X gave each sound a thing of the map (ENGINESOUND, a new AMBIENTSOUND
//  for every siren) as its place. Here the place is a point that follows the
//  craft, as the sounds of the sectors have: no thing is born, so the random
//  numbers of the game and the saved games do not change.
//
//------------------------------------------------------------------------------

unit radix_pilotsound;

{$I Doom32.inc}

interface

uses
  p_mobj_h,
  d_player,
  radix_playerstate;

//==============================================================================
//
// RX_PilotSoundsReset
// A level starts: the engines play from their beginning
//
//==============================================================================
procedure RX_PilotSoundsReset;

//==============================================================================
//
// RX_PilotEngineSound
// To call at every tic for a living craft
//
//==============================================================================
procedure RX_PilotEngineSound(const APnum: integer; const AP: Pplayer_t; const ARp: Pradixplayer_t);

//==============================================================================
//
// RX_PilotSiren
// To call at every tic for a living craft
//
//==============================================================================
procedure RX_PilotSiren(const APnum: integer; const AP: Pplayer_t; const ARp: Pradixplayer_t);

//==============================================================================
//
// RX_PilotMessageOrigin
// The place of the voice of a message, where the craft is now (messagesoundtarget
// of Rad-X): a place of its own, so that the voice and the weapons of the craft
// do not cut each other
//
//==============================================================================
function RX_PilotMessageOrigin(const APnum: integer; const AP: Pplayer_t): pointer;

//==============================================================================
//
// RX_PilotSoundIndex
// The number of a sound of RADIX.DAT; -1 when the table does not have it
//
//==============================================================================
function RX_PilotSoundIndex(const AName: string): integer;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixPilotSoundRoutines = class sealed
  strict private
    class procedure RX_PilotSoundIds; static;
    class function RX_AttackingEnemyNear(const APmo: Pmobj_t): boolean; static;

  public
    /// <summary>A level starts: the engines play from their beginning</summary>
    class procedure RX_PilotSoundsReset; static;

    /// <summary>To call at every tic for a living craft</summary>
    class procedure RX_PilotEngineSound(const APnum: integer; const AP: Pplayer_t; const ARp: Pradixplayer_t); static;

    /// <summary>To call at every tic for a living craft</summary>
    class procedure RX_PilotSiren(const APnum: integer; const AP: Pplayer_t; const ARp: Pradixplayer_t); static;

    /// <summary>
    ///   The place of the voice of a message, where the craft is now (messagesoundtarget
    ///   of Rad-X): a place of its own, so that the voice and the weapons of the craft
    ///   do not cut each other
    /// </summary>
    class function RX_PilotMessageOrigin(const APnum: integer; const AP: Pplayer_t): pointer; static;

    /// <summary>The number of a sound of RADIX.DAT; -1 when the table does not have it</summary>
    class function RX_PilotSoundIndex(const AName: string): integer; static;
  end;

implementation

uses
  d_delphi,
  d_think,
  doomdef,
  m_fixed,
  p_mobj,
  p_sight,
  p_tick,
  r_defs,
  s_sound,
  radix_logic,
  DelphiDoom.Radix.SoundPart;

const
  SND_ENGINE = 'SndEngine';
  SND_ENGINEAFTER = 'SndEngineAfter';
  SND_SIREN = 'SndSiren';
  // a sound whose length is not known is asked again after a second
  UNKNOWNDURATIONTICS = TICRATE;
  ATTACKINGWARNRANGE = 2048;

var
  engineorigins: array[0..MAXPLAYERS - 1] of degenmobj_t;
  sirenorigins: array[0..MAXPLAYERS - 1] of degenmobj_t;
  messageorigins: array[0..MAXPLAYERS - 1] of degenmobj_t;
  enginetics: array[0..MAXPLAYERS - 1] of integer;
  snd_engine_id: integer = -2;
  snd_engineafter_id: integer = -2;
  snd_siren_id: integer = -2;

procedure RX_PilotSoundsReset;
begin
  TRadixPilotSoundRoutines.RX_PilotSoundsReset;
end;

procedure RX_PilotEngineSound(const APnum: integer; const AP: Pplayer_t; const ARp: Pradixplayer_t);
begin
  TRadixPilotSoundRoutines.RX_PilotEngineSound(APnum, AP, ARp);
end;

procedure RX_PilotSiren(const APnum: integer; const AP: Pplayer_t; const ARp: Pradixplayer_t);
begin
  TRadixPilotSoundRoutines.RX_PilotSiren(APnum, AP, ARp);
end;

function RX_PilotMessageOrigin(const APnum: integer; const AP: Pplayer_t): pointer;
begin
  Result := TRadixPilotSoundRoutines.RX_PilotMessageOrigin(APnum, AP);
end;

function RX_PilotSoundIndex(const AName: string): integer;
begin
  Result := TRadixPilotSoundRoutines.RX_PilotSoundIndex(AName);
end;

//==============================================================================
//
// RX_PilotSoundIndex
//
//==============================================================================
class function TRadixPilotSoundRoutines.RX_PilotSoundIndex(const AName: string): integer;
var
  LNames: TArray<string>;
  LIndex: integer;
begin
  LNames := TRadixSoundPart.SoundNames;
  for LIndex := 0 to High(LNames) do
    if LNames[LIndex] = AName then
    begin
      result := LIndex;
      exit;
    end;
  result := -1;
end;

//==============================================================================
//
// RX_PilotSoundIds
//
//==============================================================================
class procedure TRadixPilotSoundRoutines.RX_PilotSoundIds;
begin
  if snd_engine_id <> -2 then
    exit;
  snd_engine_id := RX_PilotSoundIndex(SND_ENGINE);
  snd_engineafter_id := RX_PilotSoundIndex(SND_ENGINEAFTER);
  snd_siren_id := RX_PilotSoundIndex(SND_SIREN);
end;

//==============================================================================
//
// RX_PilotSoundsReset
//
//==============================================================================
class procedure TRadixPilotSoundRoutines.RX_PilotSoundsReset;
begin
  TDelphiRoutines.ZeroMemory(@enginetics, SizeOf(enginetics));
end;

//==============================================================================
//
// RX_PilotEngineSound
//
//==============================================================================
class procedure TRadixPilotSoundRoutines.RX_PilotEngineSound(const APnum: integer; const AP: Pplayer_t; const ARp: Pradixplayer_t);
var
  LSndid: integer;
  LDuration: integer;
begin
  RX_PilotSoundIds;

  engineorigins[APnum].x := AP.mo.x;
  engineorigins[APnum].y := AP.mo.y;
  engineorigins[APnum].z := AP.mo.z;

  if enginetics[APnum] <= 0 then
  begin
    if (ARp.radixpowers[Ord(rpu_maneuverjets)] > 0) or ARp.afterburner then
      LSndid := snd_engineafter_id
    else
      LSndid := snd_engine_id;

    if LSndid >= 0 then
      TSoundRoutines.S_StartSound(@engineorigins[APnum], RX_SoundName(LSndid));
    LDuration := RX_SoundDuration(LSndid);
    if LDuration <= 0 then
      LDuration := UNKNOWNDURATIONTICS;
    enginetics[APnum] := LDuration;
  end;

  dec(enginetics[APnum]);
end;

//==============================================================================
//
// RX_PilotMessageOrigin
//
//==============================================================================
class function TRadixPilotSoundRoutines.RX_PilotMessageOrigin(const APnum: integer; const AP: Pplayer_t): pointer;
begin
  messageorigins[APnum].x := AP.mo.x;
  messageorigins[APnum].y := AP.mo.y;
  messageorigins[APnum].z := AP.mo.z;
  result := @messageorigins[APnum];
end;

//==============================================================================
//
// RX_AttackingEnemyNear
// A living enemy that can attack, within the range, that sees the craft
//
//==============================================================================
class function TRadixPilotSoundRoutines.RX_AttackingEnemyNear(const APmo: Pmobj_t): boolean;
var
  LThink: Pthinker_t;
  LMo: Pmobj_t;
begin
  result := true;
  LThink := TTickState.ThinkerCap.next;
  while LThink <> @TTickState.ThinkerCap do
  begin
    if @LThink._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LMo := Pmobj_t(LThink);
      if (LMo.flags and MF_COUNTKILL <> 0) and (LMo.health > 0) and (LMo.flags2_ex and MF2_EX_FRIEND = 0) then
        if (LMo.info.missilestate > 0) or (LMo.info.meleestate > 0) then
          if (abs(LMo.x - APmo.x) <= ATTACKINGWARNRANGE * FRACUNIT) and
             (abs(LMo.y - APmo.y) <= ATTACKINGWARNRANGE * FRACUNIT) then
            if TSightRoutines.P_CheckSight(LMo, APmo) then
              exit;
    end;
    LThink := LThink.next;
  end;
  result := false;
end;

//==============================================================================
//
// RX_PilotSiren
// JVAL: 20200514 - Siren when on low health and enemies near
//
//==============================================================================
class procedure TRadixPilotSoundRoutines.RX_PilotSiren(const APnum: integer; const AP: Pplayer_t; const ARp: Pradixplayer_t);
var
  LDuration: integer;
begin
  if not ARp.threat then
    exit;

  RX_PilotSoundIds;
  if snd_siren_id < 0 then
    exit;
  LDuration := RX_SoundDuration(snd_siren_id);
  if LDuration < 0 then
    LDuration := UNKNOWNDURATIONTICS;
  if TTickState.LevelTime mod (LDuration + 1) <> 0 then
    exit;

  if RX_AttackingEnemyNear(AP.mo) then
  begin
    sirenorigins[APnum].x := AP.mo.x;
    sirenorigins[APnum].y := AP.mo.y;
    sirenorigins[APnum].z := AP.mo.z;
    TSoundRoutines.S_StartSound(@sirenorigins[APnum], RX_SoundName(snd_siren_id));
  end;
end;

end.

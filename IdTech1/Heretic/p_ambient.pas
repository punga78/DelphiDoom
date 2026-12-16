//------------------------------------------------------------------------------
//
//  DelphiHeretic is a source port of the game Heretic and it is
//  based on original Linux Doom as published by "id Software", on
//  Heretic source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_ambient;
{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The ambient sounds of Heretic as static methods with the names of the old free routines (issue #266): no virtual call
  ///   and no interface. The old names stay in the interface as delegates
  /// </summary>
  TAmbientSoundRoutines = class sealed
  public
    /// <summary>Clears the ambient sequences of the level</summary>
    class procedure P_InitAmbientSound; static;
    /// <summary>Adds an ambient sequence found in the things of the level</summary>
    class procedure P_AddAmbientSfx(const ASequence: integer); static;
    /// <summary>Plays one tic of the ambient sounds of the level</summary>
    class procedure P_AmbientSound; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  i_system,
  m_rnd,
  s_sound,
  sounddata;

const
  MAX_AMBIENT_SFX = 8; // Per level

// Types

type
  afxcmd_t = (
    afxcmd_play,    // (sound)
    afxcmd_playabsvol,  // (sound, volume)
    afxcmd_playrelvol,  // (sound, volume)
    afxcmd_delay,    // (ticks)
    afxcmd_delayrand,  // (andbits)
    afxcmd_end      // ()
  );

// Data

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TAmbientData = class sealed
  public
    class var
      LevelAmbientSfx: array[0..MAX_AMBIENT_SFX - 1] of PIntegerArray;
      AmbSfxPtr: PInteger;
      AmbSfxCount: integer;
      AmbSfxTics: integer;
      AmbSfxVolume: integer;
      AmbientSfx: array[0..9] of PIntegerArray;
  end;

type
  /// <summary>The ambient sound sequences, as writable typed constants (issue #279)</summary>
  TAmbientSequences = class sealed
  public
    const
      AmbSndSeqInit: array[0..0] of integer = (
      // Startup
        Ord(afxcmd_end)
      );

      AmbSndSeq1: array[0..2] of integer = (
     // Scream
        Ord(afxcmd_play),
        Ord(sfx_amb1),
        Ord(afxcmd_end)
      );

      AmbSndSeq2: array[0..2] of integer = (
      // Squish
        Ord(afxcmd_play),
        Ord(sfx_amb2),
        Ord(afxcmd_end)
      );

      AmbSndSeq3: array[0..36] of integer = (
      // Drops
        Ord(afxcmd_play),
        Ord(sfx_amb3),
        Ord(afxcmd_delay),
        16,
        Ord(afxcmd_delayrand),
        31,
        Ord(afxcmd_play),
        Ord(sfx_amb7),
        Ord(afxcmd_delay),
        16,
        Ord(afxcmd_delayrand),
        31,
        Ord(afxcmd_play),
        Ord(sfx_amb3),
        Ord(afxcmd_delay),
        16,
        Ord(afxcmd_delayrand),
        31,
        Ord(afxcmd_play),
        Ord(sfx_amb7),
        Ord(afxcmd_delay),
        16,
        Ord(afxcmd_delayrand),
        31,
        Ord(afxcmd_play),
        Ord(sfx_amb3),
        Ord(afxcmd_delay),
        16,
        Ord(afxcmd_delayrand),
        31,
        Ord(afxcmd_play),
        Ord(sfx_amb7),
        Ord(afxcmd_delay),
        16,
        Ord(afxcmd_delayrand),
        31,
        Ord(afxcmd_end)
      );

      AmbSndSeq4: array[0..37] of integer = (
      // SlowFootSteps
        Ord(afxcmd_play),
        Ord(sfx_amb4),
        Ord(afxcmd_delay),
        15,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb11),
        -3,
        Ord(afxcmd_delay),
        15,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb4),
        -3,
        Ord(afxcmd_delay),
        15,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb11),
        -3,
        Ord(afxcmd_delay),
        15,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb4),
        -3,
        Ord(afxcmd_delay),
        15,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb11),
        -3,
        Ord(afxcmd_delay),
        15,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb4),
        -3,
        Ord(afxcmd_delay),
        15,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb11),
        -3,
        Ord(afxcmd_end)
      );

      AmbSndSeq5: array[0..14] of integer = (
      // Heartbeat
        Ord(afxcmd_play),
        Ord(sfx_amb5),
        Ord(afxcmd_delay),
        35,
        Ord(afxcmd_play),
        Ord(sfx_amb5),
        Ord(afxcmd_delay),
        35,
        Ord(afxcmd_play),
        Ord(sfx_amb5),
        Ord(afxcmd_delay),
        35,
        Ord(afxcmd_play),
        Ord(sfx_amb5),
        Ord(afxcmd_end)
      );

      AmbSndSeq6: array[0..17] of integer = (
      // Bells
        Ord(afxcmd_play),
        Ord(sfx_amb6),
        Ord(afxcmd_delay),
        17,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb6),
        -8,
        Ord(afxcmd_delay),
        17,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb6),
        -8,
        Ord(afxcmd_delay),
        17,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb6),
        -8,
        Ord(afxcmd_end)
      );

      AmbSndSeq7: array[0..2] of integer = (
      // Growl
        Ord(afxcmd_play),
        Ord(sfx_bstsit),
        Ord(afxcmd_end)
      );

      AmbSndSeq8: array[0..2] of integer = (
      // Magic
        Ord(afxcmd_play),
        Ord(sfx_amb8),
        Ord(afxcmd_end)
      );

      AmbSndSeq9: array[0..27] of integer = (
      // Laughter
        Ord(afxcmd_play),
        Ord(sfx_amb9),
        Ord(afxcmd_delay),
        16,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb9),
        -4,
        Ord(afxcmd_delay),
        16,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb9),
        -4,
        Ord(afxcmd_delay),
        16,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb10),
        -4,
        Ord(afxcmd_delay),
        16,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb10),
        -4,
        Ord(afxcmd_delay),
        16,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb10),
        -4,
        Ord(afxcmd_end)
      );

      AmbSndSeq10: array[0..37] of integer = (
      // FastFootsteps
        Ord(afxcmd_play),
        Ord(sfx_amb4),
        Ord(afxcmd_delay),
        8,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb11),
        -3,
        Ord(afxcmd_delay),
        8,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb4),
        -3,
        Ord(afxcmd_delay),
        8,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb11),
        -3,
        Ord(afxcmd_delay),
        8,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb4),
        -3,
        Ord(afxcmd_delay),
        8,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb11),
        -3,
        Ord(afxcmd_delay),
        8,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb4),
        -3,
        Ord(afxcmd_delay),
        8,
        Ord(afxcmd_playrelvol),
        Ord(sfx_amb11),
        -3,
        Ord(afxcmd_end)
      );
  end;

//----------------------------------------------------------------------------
//
// PROC P_InitAmbientSound
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TAmbientSoundRoutines.P_InitAmbientSound;
begin
  TAmbientData.AmbSfxCount := 0;
  TAmbientData.AmbSfxVolume := 0;
  TAmbientData.AmbSfxTics := 10 * TICRATE;
  TAmbientData.AmbSfxPtr := @TAmbientSequences.AmbSndSeqInit[0];

  TAmbientData.AmbientSfx[0] := @TAmbientSequences.AmbSndSeq1;    // Scream
  TAmbientData.AmbientSfx[1] := @TAmbientSequences.AmbSndSeq2;    // Squish
  TAmbientData.AmbientSfx[2] := @TAmbientSequences.AmbSndSeq3;    // Drops
  TAmbientData.AmbientSfx[3] := @TAmbientSequences.AmbSndSeq4;    // SlowFootsteps
  TAmbientData.AmbientSfx[4] := @TAmbientSequences.AmbSndSeq5;    // Heartbeat
  TAmbientData.AmbientSfx[5] := @TAmbientSequences.AmbSndSeq6;    // Bells
  TAmbientData.AmbientSfx[6] := @TAmbientSequences.AmbSndSeq7;    // Growl
  TAmbientData.AmbientSfx[7] := @TAmbientSequences.AmbSndSeq8;    // Magic
  TAmbientData.AmbientSfx[8] := @TAmbientSequences.AmbSndSeq9;    // Laughter
  TAmbientData.AmbientSfx[9] := @TAmbientSequences.AmbSndSeq10;   // FastFootsteps
end;

//----------------------------------------------------------------------------
//
// PROC P_AddAmbientSfx
//
// Called by (P_mobj):P_SpawnMapThing during (P_setup):P_SetupLevel.
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TAmbientSoundRoutines.P_AddAmbientSfx(const ASequence: integer);
begin
  if TAmbientData.AmbSfxCount = MAX_AMBIENT_SFX then
  begin
    I_DevError('P_AddAmbientSfx(): Too many ambient sound sequences: %d.'#13#10, [TAmbientData.AmbSfxCount]);
    exit;
  end;

  TAmbientData.LevelAmbientSfx[TAmbientData.AmbSfxCount] := TAmbientData.AmbientSfx[ASequence];
  inc(TAmbientData.AmbSfxCount);
end;

//----------------------------------------------------------------------------
//
// PROC P_AmbientSound
//
// Called every tic by (P_tick):P_Ticker.
//
//----------------------------------------------------------------------------
//
//==============================================================================
class procedure TAmbientSoundRoutines.P_AmbientSound;
var
  LCommand: integer;
  LSound: integer;
  LDone: boolean;
begin
  if TAmbientData.AmbSfxCount = 0 then // No ambient sound sequences on current level
    exit;

  dec(TAmbientData.AmbSfxTics);
  if TAmbientData.AmbSfxTics <> 0 then
    exit;

  LDone := false;

  repeat
    LCommand := TAmbientData.AmbSfxPtr^;
    inc(TAmbientData.AmbSfxPtr);
    case LCommand of
      Ord(afxcmd_play):
        begin
          TAmbientData.AmbSfxVolume := TEngineRandomRoutines.P_Random div 4;
          TSoundRoutines.S_StartSoundAtVolume(nil, TAmbientData.AmbSfxPtr^, TAmbientData.AmbSfxVolume);
          inc(TAmbientData.AmbSfxPtr);
        end;
      Ord(afxcmd_playabsvol):
        begin
          LSound := TAmbientData.AmbSfxPtr^;
          inc(TAmbientData.AmbSfxPtr);
          TAmbientData.AmbSfxVolume := TAmbientData.AmbSfxPtr^;
          inc(TAmbientData.AmbSfxPtr);
          TSoundRoutines.S_StartSoundAtVolume(nil, LSound, TAmbientData.AmbSfxVolume);
        end;
      Ord(afxcmd_playrelvol):
        begin
          LSound := TAmbientData.AmbSfxPtr^;
          inc(TAmbientData.AmbSfxPtr);
          TAmbientData.AmbSfxVolume := TAmbientData.AmbSfxVolume + TAmbientData.AmbSfxPtr^;
          inc(TAmbientData.AmbSfxPtr);
          if TAmbientData.AmbSfxVolume < 0 then
            TAmbientData.AmbSfxVolume := 0
          else if TAmbientData.AmbSfxVolume > 127 then
            TAmbientData.AmbSfxVolume := 127;
          TSoundRoutines.S_StartSoundAtVolume(nil, LSound, TAmbientData.AmbSfxVolume);
        end;
      Ord(afxcmd_delay):
        begin
          TAmbientData.AmbSfxTics := TAmbientData.AmbSfxPtr^;
          inc(TAmbientData.AmbSfxPtr);
          LDone := true;
        end;
      Ord(afxcmd_delayrand):
        begin
          TAmbientData.AmbSfxTics := TEngineRandomRoutines.P_Random and TAmbientData.AmbSfxPtr^;
          inc(TAmbientData.AmbSfxPtr);
          LDone := true;
        end;
      Ord(afxcmd_end):
        begin
          TAmbientData.AmbSfxTics := 6 * TICRATE + TEngineRandomRoutines.P_Random;
          TAmbientData.AmbSfxPtr := @TAmbientData.LevelAmbientSfx[TEngineRandomRoutines.P_Random mod TAmbientData.AmbSfxCount][0];
          LDone := true;
        end;
      else
        I_Error('P_AmbientSound(): Unknown afxcmd %d', [LCommand]);
    end;
  until LDone;
end;

end.

//------------------------------------------------------------------------------
//
//  DelphiHexen is a source port of the game Hexen and it is
//  based on original Linux Doom as published by "id Software", on
//  Hexen source as published by "Raven" software and DelphiDoom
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

unit s_sndseq;
{$I Doom32.inc}

interface

uses
  d_delphi,
  p_mobj_h;

//==============================================================================
//
// S_InitSequenceScript
//
//==============================================================================
procedure S_InitSequenceScript;

//==============================================================================
//
// S_StartSequence
//
//==============================================================================
procedure S_StartSequence(AMobj: Pmobj_t; ASequence: integer);

//==============================================================================
//
// S_StartSequenceName
//
//==============================================================================
procedure S_StartSequenceName(AMobj: Pmobj_t; AName: string); // stile-ok: S10 il nome viene messo in maiuscolo sul posto

//==============================================================================
//
// S_StopSequence
//
//==============================================================================
procedure S_StopSequence(AMobj: Pmobj_t);

//==============================================================================
//
// S_StopAllSequences
//
//==============================================================================
procedure S_StopAllSequences;

//==============================================================================
//
// S_UpdateActiveSequences
//
//==============================================================================
procedure S_UpdateActiveSequences;

type
  Pseqnode_t = ^seqnode_t;
  seqnode_t = record // stile-ok: S05, S06 record storico del motore
    sequencePtr: PInteger;
    sequence: integer;
    mobj: Pmobj_t;
    currentSoundID: integer;
    delayTics: integer;
    volume: integer;
    stopSound: integer;
    prev, next: Pseqnode_t;
  end;

type
  seqitemtype_t = (
    SEQ_PLATFORM,
    SEQ_PLATFORM_HEAVY,    // same script as a normal platform
    SEQ_PLATFORM_METAL,
    SEQ_PLATFORM_CREAK,    // same script as a normal platform
    SEQ_PLATFORM_SILENCE,
    SEQ_PLATFORM_LAVA,
    SEQ_PLATFORM_WATER,
    SEQ_PLATFORM_ICE,
    SEQ_PLATFORM_EARTH,
    SEQ_PLATFORM_METAL2,
    SEQ_DOOR_STONE,
    SEQ_DOOR_HEAVY,
    SEQ_DOOR_METAL,
    SEQ_DOOR_CREAK,
    SEQ_DOOR_SILENCE,
    SEQ_DOOR_LAVA,
    SEQ_DOOR_WATER,
    SEQ_DOOR_ICE,
    SEQ_DOOR_EARTH,
    SEQ_DOOR_METAL2,
    SEQ_ESOUND_WIND,
    SEQ_NUMSEQ
  );

  seqtype_t = (
    SEQTYPE_STONE,
    SEQTYPE_HEAVY,
    SEQTYPE_METAL,
    SEQTYPE_CREAK,
    SEQTYPE_SILENCE,
    SEQTYPE_LAVA,
    SEQTYPE_WATER,
    SEQTYPE_ICE,
    SEQTYPE_EARTH,
    SEQTYPE_METAL2,
    SEQTYPE_NUMSEQ
  );

var
  ActiveSequences: integer;
  SequenceListHead: Pseqnode_t;

//==============================================================================
//
// S_GetSequenceOffset
//
//==============================================================================
function S_GetSequenceOffset(ASequence: integer; ASequencePtr: PInteger): integer;

//==============================================================================
//
// S_ChangeNodeData
//
//==============================================================================
procedure S_ChangeNodeData(ANodeNum: integer; ASeqOffset: integer; ADelayTics: integer;
  AVolume: integer; ACurrentSoundID: integer);

type
  /// <summary>
  ///   The sound sequences of Hexen (SNDSEQ) as static methods with the names of the old free routines (issue #266): no
  ///   virtual call and no interface. The old names stay in the interface as delegates
  /// </summary>
  TSoundSequenceRoutines = class sealed // stile-ok: S05 la unit tiene i record storici
  strict private
    /// <summary>Stops the program when a script is longer than the temporary buffer</summary>
    class procedure VerifySequencePtr(ABase: PIntegerArray; APtr: PInteger); static;
    /// <summary>The index of the sound with the given name, zero when unknown</summary>
    class function GetSoundOffset(const AName: string): integer; static;
  public
    /// <summary>Reads the SNDSEQ lump</summary>
    class procedure S_InitSequenceScript; static;
    /// <summary>Starts a sound sequence on an object</summary>
    class procedure S_StartSequence(AMobj: Pmobj_t; ASequence: integer); static;
    /// <summary>Starts the sound sequence with the given name</summary>
    class procedure S_StartSequenceName(AMobj: Pmobj_t; AName: string); static; // stile-ok: S10 il nome viene messo in maiuscolo sul posto
    /// <summary>Stops the sequence of an object</summary>
    class procedure S_StopSequence(AMobj: Pmobj_t); static;
    /// <summary>Plays one tic of the active sequences</summary>
    class procedure S_UpdateActiveSequences; static;
    /// <summary>Stops every sequence without the stop sounds</summary>
    class procedure S_StopAllSequences; static;
    /// <summary>The position of a sequence pointer inside its script, as saved in a game</summary>
    class function S_GetSequenceOffset(ASequence: integer; ASequencePtr: PInteger): integer; static;
    /// <summary>Restores the state of the active sequence number ANodeNum (saved games)</summary>
    class procedure S_ChangeNodeData(ANodeNum: integer; ASeqOffset: integer; ADelayTics: integer;
      AVolume: integer; ACurrentSoundID: integer); static;
  end;

implementation

uses
  g_game,
  i_system,
  m_rnd,
  sounddata,
  s_sound,
  DelphiDoom.Scanner.Scanner,
  DelphiDoom.Engine.Scanner.Log,
  w_wad,
  z_zone;
// HEADER FILES ------------------------------------------------------------

// MACROS ------------------------------------------------------------------

const
  SS_MAX_SCRIPTS = 64;
  SS_TEMPBUFFER_SIZE = 1024;
  SS_SEQUENCE_NAME_LENGTH = 32;

  SS_SCRIPT_NAME = 'SNDSEQ';
  SS_STRING_PLAY = 'play';
  SS_STRING_PLAYUNTILDONE = 'playuntildone';
  SS_STRING_PLAYTIME = 'playtime';
  SS_STRING_PLAYREPEAT = 'playrepeat';
  SS_STRING_DELAY = 'delay';
  SS_STRING_DELAYRAND = 'delayrand';
  SS_STRING_VOLUME = 'volume';
  SS_STRING_END = 'end';
  SS_STRING_STOPSOUND = 'stopsound';

// TYPES -------------------------------------------------------------------

type
  sscmds_t = (
    SS_CMD_NONE,
    SS_CMD_PLAY,
    SS_CMD_WAITUNTILDONE, // used by PLAYUNTILDONE
    SS_CMD_PLAYTIME,
    SS_CMD_PLAYREPEAT,
    SS_CMD_DELAY,
    SS_CMD_DELAYRAND,
    SS_CMD_VOLUME,
    SS_CMD_STOPSOUND,
    SS_CMD_END
  );

// PRIVATE DATA DEFINITIONS ------------------------------------------------

  SequenceTranslateItem_t = record // stile-ok: S05, S06 record storico del motore
    name: string[SS_SEQUENCE_NAME_LENGTH];
    scriptNum: integer;
    stopSound: integer;
  end;

var
  SequenceTranslate: array[0..Ord(SEQ_NUMSEQ) - 1] of SequenceTranslateItem_t = (
    (name: 'Platform'; scriptNum: 0; stopSound: 0;),
    (name: 'Platform'; scriptNum: 0; stopSound: 0;),      // a 'heavy' platform is just a platform
    (name: 'PlatformMetal'; scriptNum: 0; stopSound: 0;),
    (name: 'Platform'; scriptNum: 0; stopSound: 0;),      // same with a 'creak' platform
    (name: 'Silence'; scriptNum: 0; stopSound: 0;),
    (name: 'Lava'; scriptNum: 0; stopSound: 0;),
    (name: 'Water'; scriptNum: 0; stopSound: 0;),
    (name: 'Ice'; scriptNum: 0; stopSound: 0;),
    (name: 'Earth'; scriptNum: 0; stopSound: 0;),
    (name: 'PlatformMetal2'; scriptNum: 0; stopSound: 0;),
    (name: 'DoorNormal'; scriptNum: 0; stopSound: 0;),
    (name: 'DoorHeavy'; scriptNum: 0; stopSound: 0;),
    (name: 'DoorMetal'; scriptNum: 0; stopSound: 0;),
    (name: 'DoorCreak'; scriptNum: 0; stopSound: 0;),
    (name: 'Silence'; scriptNum: 0; stopSound: 0;),
    (name: 'Lava'; scriptNum: 0; stopSound: 0;),
    (name: 'Water'; scriptNum: 0; stopSound: 0;),
    (name: 'Ice'; scriptNum: 0; stopSound: 0;),
    (name: 'Earth'; scriptNum: 0; stopSound: 0;),
    (name: 'DoorMetal2'; scriptNum: 0; stopSound: 0;),
    (name: 'Wind'; scriptNum: 0; stopSound: 0;)
  );

var
  SequenceData: array[0..SS_MAX_SCRIPTS - 1] of PIntegerArray;

// CODE --------------------------------------------------------------------

//==============================================================================
//
// VerifySequencePtr
//
//   Verifies the integrity of the temporary ptr, and ensures that the ptr
//     isn't exceeding the size of the temporary buffer
//
//==============================================================================
class procedure TSoundSequenceRoutines.VerifySequencePtr(ABase: PIntegerArray; APtr: PInteger);
begin
  if NativeInt(APtr) - NativeInt(ABase) > SS_TEMPBUFFER_SIZE * SizeOf(integer) then
    I_Error('VerifySequencePtr:  tempPtr >= %d', [SS_TEMPBUFFER_SIZE]);
end;

//==============================================================================
//
// GetSoundOffset
//
//==============================================================================
class function TSoundSequenceRoutines.GetSoundOffset(const AName: string): integer;
var
  LCheck: string;
  LIndex: integer;
begin
  LCheck := strupper(AName);
  for LIndex := 0 to numsfx - 1 do
  begin
    if LCheck = strupper(S_sfx[LIndex].tagName) then
    begin
      Result := LIndex;
      exit;
    end;
  end;
  I_Warning('GetSoundOffset():  Unknown sound name %s', [AName]);
  Result := 0;
end;

//==============================================================================
//
// S_InitSequenceScript
//
//==============================================================================
class procedure TSoundSequenceRoutines.S_InitSequenceScript;
var
  LIndex, LSubIndex: integer;
  LInSequence: integer;
  LFreeSequence: integer;
  LTempDataStart: PIntegerArray;
  LTempDataPtr: PInteger;
  LScanner: TScriptScanner;
  LSequenceName: string;
  LDataSize: integer;
begin
  LInSequence := -1;
  ActiveSequences := 0;
  LTempDataStart := nil; // Avoid compiler warning
  LTempDataPtr := nil;
  LFreeSequence := 0;

  for LIndex := 0 to SS_MAX_SCRIPTS - 1 do
    SequenceData[LIndex] := nil;

  LScanner := TScriptScanner.Create(TWadRoutines.W_TextLumpName(SS_SCRIPT_NAME), TEngineScannerLog.Create);
  while LScanner.GetString do
  begin
    if LScanner.AsString[1] = ':' then
    begin
      if LInSequence <> -1 then
        I_Warning('S_InitSequenceScript():  Nested Script Error'#13#10);

      LTempDataStart := PIntegerArray(Z_Malloc(SS_TEMPBUFFER_SIZE, PU_STATIC, nil));
      TDelphiRoutines.memset(LTempDataStart, 0, SS_TEMPBUFFER_SIZE);
      LTempDataPtr := @LTempDataStart[0];
      LIndex := 0;
      while LIndex < SS_MAX_SCRIPTS do
      begin
        if not Assigned(SequenceData[LIndex]) then
        begin
          LFreeSequence := LIndex;
          break;
        end;
        inc(LIndex);
      end;

      if LIndex = SS_MAX_SCRIPTS then
        I_Error('S_InitSequenceScript(): Number of SS Scripts >= SS_MAX_SCRIPTS');

      LSequenceName := strupper(Copy(LScanner.AsString, 2, Length(LScanner.AsString) - 1));
      for LSubIndex := 0 to Ord(SEQ_NUMSEQ) - 1 do
      begin
        if strupper(SequenceTranslate[LSubIndex].name) = LSequenceName then
        begin
          SequenceTranslate[LSubIndex].scriptNum := LIndex;
          LInSequence := LSubIndex;
          break;
        end;
      end;
      continue; // parse the next command
    end;

    if LInSequence = -1 then
      continue;

    if LScanner.Compare(SS_STRING_PLAYUNTILDONE) then
    begin
      VerifySequencePtr(LTempDataStart, LTempDataPtr);
      LScanner.MustGetString;
      LTempDataPtr^ := Ord(SS_CMD_PLAY);
      inc(LTempDataPtr);
      LTempDataPtr^ := GetSoundOffset(LScanner.AsString);
      inc(LTempDataPtr);
      LTempDataPtr^ := Ord(SS_CMD_WAITUNTILDONE);
      inc(LTempDataPtr);
    end
    else if LScanner.Compare(SS_STRING_PLAY) then
    begin
      VerifySequencePtr(LTempDataStart, LTempDataPtr);
      LScanner.MustGetString;
      LTempDataPtr^ := Ord(SS_CMD_PLAY);
      inc(LTempDataPtr);
      LTempDataPtr^ := GetSoundOffset(LScanner.AsString);
      inc(LTempDataPtr);
    end
    else if LScanner.Compare(SS_STRING_PLAYTIME) then
    begin
      VerifySequencePtr(LTempDataStart, LTempDataPtr);
      LScanner.MustGetString;
      LTempDataPtr^ := Ord(SS_CMD_PLAY);
      inc(LTempDataPtr);
      LTempDataPtr^ := GetSoundOffset(LScanner.AsString);
      inc(LTempDataPtr);
      LScanner.MustGetInteger;
      LTempDataPtr^ := Ord(SS_CMD_DELAY);
      inc(LTempDataPtr);
      LTempDataPtr^ := LScanner.AsInteger;
      inc(LTempDataPtr);
    end
    else if LScanner.Compare(SS_STRING_PLAYREPEAT) then
    begin
      VerifySequencePtr(LTempDataStart, LTempDataPtr);
      LScanner.MustGetString;
      LTempDataPtr^ := Ord(SS_CMD_PLAYREPEAT);
      inc(LTempDataPtr);
      LTempDataPtr^ := GetSoundOffset(LScanner.AsString);
      inc(LTempDataPtr);
    end
    else if LScanner.Compare(SS_STRING_DELAY) then
    begin
      VerifySequencePtr(LTempDataStart, LTempDataPtr);
      LTempDataPtr^ := Ord(SS_CMD_DELAY);
      inc(LTempDataPtr);
      LScanner.MustGetInteger;
      LTempDataPtr^ := LScanner.AsInteger;
      inc(LTempDataPtr);
    end
    else if LScanner.Compare(SS_STRING_DELAYRAND) then
    begin
      VerifySequencePtr(LTempDataStart, LTempDataPtr);
      LTempDataPtr^ := Ord(SS_CMD_DELAYRAND);
      inc(LTempDataPtr);
      LScanner.MustGetInteger;
      LTempDataPtr^ := LScanner.AsInteger;
      inc(LTempDataPtr);
      LScanner.MustGetInteger;
      LTempDataPtr^ := LScanner.AsInteger;
      inc(LTempDataPtr);
    end
    else if LScanner.Compare(SS_STRING_VOLUME) then
    begin
      VerifySequencePtr(LTempDataStart, LTempDataPtr);
      LTempDataPtr^ := Ord(SS_CMD_VOLUME);
      inc(LTempDataPtr);
      LScanner.MustGetInteger;
      LTempDataPtr^ := LScanner.AsInteger;
      inc(LTempDataPtr);
    end
    else if LScanner.Compare(SS_STRING_END) then
    begin
      LTempDataPtr^ := Ord(SS_CMD_END);
      inc(LTempDataPtr);
      LDataSize := NativeInt(LTempDataPtr) - NativeInt(LTempDataStart);
      SequenceData[LFreeSequence] := PIntegerArray(Z_Malloc(LDataSize, PU_STATIC, nil));
      TDelphiRoutines.memcpy(SequenceData[LFreeSequence], LTempDataStart, LDataSize);
      Z_Free(LTempDataStart);
      LInSequence := -1;
    end
    else if LScanner.Compare(SS_STRING_STOPSOUND) then
    begin
      LScanner.MustGetString;
      SequenceTranslate[LInSequence].stopSound := GetSoundOffset(LScanner.AsString);
      LTempDataPtr^ := Ord(SS_CMD_STOPSOUND);
      inc(LTempDataPtr);
    end
    else
    begin
      I_Warning('S_InitSequenceScript:() Unknown commmand.'#13#10);
    end;
  end;
  LScanner.Free;
end;

//==============================================================================
//
//  S_StartSequence
//
//==============================================================================
class procedure TSoundSequenceRoutines.S_StartSequence(AMobj: Pmobj_t; ASequence: integer);
var
  LNode: Pseqnode_t;
begin
  S_StopSequence(AMobj); // Stop any previous sequence
  LNode := Pseqnode_t(Z_Malloc(SizeOf(seqnode_t), PU_STATIC, nil));
  LNode.sequencePtr := @SequenceData[SequenceTranslate[ASequence].scriptNum][0];
  LNode.sequence := ASequence;
  LNode.mobj := AMobj;
  LNode.delayTics := 0;
  LNode.stopSound := SequenceTranslate[ASequence].stopSound;
  LNode.volume := 127; // Start at max volume

  if not Assigned(SequenceListHead) then
  begin
    SequenceListHead := LNode;
    LNode.next := nil;
    LNode.prev := nil;
  end
  else
  begin
    SequenceListHead.prev := LNode;
    LNode.next := SequenceListHead;
    LNode.prev := nil;
    SequenceListHead := LNode;
  end;
  inc(ActiveSequences);
end;

//==============================================================================
//
//  S_StartSequenceName
//
//==============================================================================
class procedure TSoundSequenceRoutines.S_StartSequenceName(AMobj: Pmobj_t; AName: string); // stile-ok: S10 il nome viene messo in maiuscolo sul posto
var
  LIndex: integer;
begin
  AName := strupper(AName);
  for LIndex := 0 to Ord(SEQ_NUMSEQ) - 1 do
  begin
    if AName = strupper(SequenceTranslate[LIndex].name) then
    begin
      S_StartSequence(AMobj, LIndex);
      exit;
    end;
  end;
end;

//==============================================================================
//
//  S_StopSequence
//
//==============================================================================
class procedure TSoundSequenceRoutines.S_StopSequence(AMobj: Pmobj_t);
var
  LNode: Pseqnode_t;
begin
  LNode := SequenceListHead;
  while Assigned(LNode) do
  begin
    if LNode.mobj = AMobj then
    begin
      TSoundRoutines.S_StopSound(AMobj);
      if LNode.stopSound <> 0 then
        TSoundRoutines.S_StartSoundAtVolume(AMobj, LNode.stopSound, LNode.volume);

      if SequenceListHead = LNode then
        SequenceListHead := LNode.next;

      if Assigned(LNode.prev) then
        LNode.prev.next := LNode.next;

      if Assigned(LNode.next) then
        LNode.next.prev := LNode.prev;

      Z_Free(LNode);
      dec(ActiveSequences);
    end;
    LNode := LNode.next;
  end;
end;

//==============================================================================
//
//  S_UpdateActiveSequences
//
//==============================================================================
class procedure TSoundSequenceRoutines.S_UpdateActiveSequences;
var
  LNode: Pseqnode_t;
  LSndPlaying: boolean;
  LParm1, LParm2: integer;
begin
  if (ActiveSequences = 0) or TGameSession.Paused then
    exit; // No sequences currently playing/game is paused

  LNode := SequenceListHead;
  while Assigned(LNode) do
  begin
    if LNode.delayTics <> 0 then
    begin
      dec(LNode.delayTics);
      LNode := LNode.next;
      continue;
    end;

    LSndPlaying := TSoundRoutines.S_GetSoundPlayingInfo(LNode.mobj, LNode.currentSoundID);
    case LNode.sequencePtr^ of
      Ord(SS_CMD_PLAY):
        begin
          if not LSndPlaying then
          begin
            inc(LNode.sequencePtr);
            LNode.currentSoundID := LNode.sequencePtr^;
            TSoundRoutines.S_StartSoundAtVolume(LNode.mobj, LNode.currentSoundID, LNode.volume);
          end;
          inc(LNode.sequencePtr, 1);
        end;
      Ord(SS_CMD_WAITUNTILDONE):
        begin
          if not LSndPlaying then
          begin
            inc(LNode.sequencePtr);
            LNode.currentSoundID := 0;
          end;
        end;
      Ord(SS_CMD_PLAYREPEAT):
        begin
          if not LSndPlaying then
          begin
            inc(LNode.sequencePtr);
            LNode.currentSoundID := LNode.sequencePtr^;
            dec(LNode.sequencePtr);
            TSoundRoutines.S_StartSoundAtVolume(LNode.mobj, LNode.currentSoundID, LNode.volume);
          end;
        end;
      Ord(SS_CMD_DELAY):
        begin
          inc(LNode.sequencePtr);
          LNode.delayTics := LNode.sequencePtr^;
          inc(LNode.sequencePtr);
          LNode.currentSoundID := 0;
        end;
      Ord(SS_CMD_DELAYRAND):
        begin
          inc(LNode.sequencePtr);
          LParm1 := LNode.sequencePtr^;
          inc(LNode.sequencePtr);
          LParm2 := LNode.sequencePtr^;
          LNode.delayTics := LParm1 + TEngineRandomRoutines.M_Random mod (LParm2 - LParm1);
          LNode.currentSoundID := 0;
        end;
      Ord(SS_CMD_VOLUME):
        begin
          inc(LNode.sequencePtr);
          LNode.volume := (127 * LNode.sequencePtr^) div 100;
          inc(LNode.sequencePtr);
        end;
      Ord(SS_CMD_STOPSOUND):
        begin // Wait until something else stops the sequence
        end;
      Ord(SS_CMD_END):
        begin
          S_StopSequence(LNode.mobj);
        end;
    end;

    LNode := LNode.next;
  end;
end;

//==============================================================================
//
//  S_StopAllSequences
//
//==============================================================================
class procedure TSoundSequenceRoutines.S_StopAllSequences;
var
  LNode: Pseqnode_t;
begin
  LNode := SequenceListHead;
  while Assigned(LNode) do
  begin
    LNode.stopSound := 0; // don't play any stop sounds
    S_StopSequence(LNode.mobj);
    LNode := LNode.next;
  end;
end;

//==============================================================================
//
//  S_GetSequenceOffset
//
//==============================================================================
class function TSoundSequenceRoutines.S_GetSequenceOffset(ASequence: integer; ASequencePtr: PInteger): integer;
begin
  // integer(pointer) cut the address of the 64 bit program: the offset written in a saved game was garbage
  Result := (NativeInt(ASequencePtr) - NativeInt(SequenceData[SequenceTranslate[ASequence].scriptNum])) div SizeOf(integer);
end;

//==============================================================================
//
//  S_ChangeNodeData
//
//   nodeNum zero is the first node
//
//==============================================================================
class procedure TSoundSequenceRoutines.S_ChangeNodeData(ANodeNum: integer; ASeqOffset: integer; ADelayTics: integer;
  AVolume: integer; ACurrentSoundID: integer);
var
  LIndex: integer;
  LNode: Pseqnode_t;
begin
  LIndex := 0;
  LNode := SequenceListHead;

  while (Assigned(LNode)) and (LIndex < ANodeNum) do
  begin
    LNode := LNode.next;
    inc(LIndex);
  end;

  if not Assigned(LNode) then
    exit; // reach the end of the list before finding the nodeNum-th node

  LNode.delayTics := ADelayTics;
  LNode.volume := AVolume;
  inc(LNode.sequencePtr, ASeqOffset);
  LNode.currentSoundID := ACurrentSoundID;
end;

procedure S_InitSequenceScript;
begin
  TSoundSequenceRoutines.S_InitSequenceScript;
end;

procedure S_StartSequence(AMobj: Pmobj_t; ASequence: integer);
begin
  TSoundSequenceRoutines.S_StartSequence(AMobj, ASequence);
end;

procedure S_StartSequenceName(AMobj: Pmobj_t; AName: string); // stile-ok: S10 il nome viene messo in maiuscolo sul posto
begin
  TSoundSequenceRoutines.S_StartSequenceName(AMobj, AName);
end;

procedure S_StopSequence(AMobj: Pmobj_t);
begin
  TSoundSequenceRoutines.S_StopSequence(AMobj);
end;

procedure S_UpdateActiveSequences;
begin
  TSoundSequenceRoutines.S_UpdateActiveSequences;
end;

procedure S_StopAllSequences;
begin
  TSoundSequenceRoutines.S_StopAllSequences;
end;

function S_GetSequenceOffset(ASequence: integer; ASequencePtr: PInteger): integer;
begin
  Result := TSoundSequenceRoutines.S_GetSequenceOffset(ASequence, ASequencePtr);
end;

procedure S_ChangeNodeData(ANodeNum: integer; ASeqOffset: integer; ADelayTics: integer; AVolume: integer;
  ACurrentSoundID: integer);
begin
  TSoundSequenceRoutines.S_ChangeNodeData(ANodeNum, ASeqOffset, ADelayTics, AVolume, ACurrentSoundID);
end;

end.

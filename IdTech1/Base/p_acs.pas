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

unit p_acs;
{$I Doom32.inc}




interface

uses
  d_delphi,
  d_think,
  p_mobj_h,
  r_defs,
  DelphiDoom.Acs.Intf,
  DelphiDoom.Acs.Machine.Intf;

type
  /// The thinker of a script that runs. The part after the thinker is a TAcsScript of the
  /// library (same layout: it is saved as it is); the machine works on it
  acs_t = record // stile-ok: S05, S06 record storico del motore
    thinker: thinker_t;
    activator: Pmobj_t;
    line: Pline_t;
    side: integer;
    number: integer;
    infoIndex: integer;
    delayCount: integer;
    stack: array[0..31] of integer;
    stackPtr: integer;
    vars: array[0..9] of integer;
    ip: PInteger;
  end;
  Pacs_t = ^acs_t;

//==============================================================================
//
// P_PolyobjFinished
//
//==============================================================================
procedure P_PolyobjFinished(APolyObject: integer);

//==============================================================================
//
// P_TagFinished
//
//==============================================================================
procedure P_TagFinished(ATag: integer);

//==============================================================================
//
// P_StartACS
//
//==============================================================================
function P_StartACS(ANumber: integer; AMap: integer; AArgs: PByteArray;
  AActivator: Pmobj_t; ALine: Pline_t; ASide: integer): boolean;

//==============================================================================
//
// P_SuspendACS
//
//==============================================================================
function P_SuspendACS(ANumber: integer; AMap: integer): boolean;

//==============================================================================
//
// P_TerminateACS
//
//==============================================================================
function P_TerminateACS(ANumber: integer; AMap: integer): boolean;

//==============================================================================
//
// P_StartLockedACS
//
//==============================================================================
function P_StartLockedACS(ALine: Pline_t; AArgs: PByteArray; AMobj: Pmobj_t;
  ASide: integer): boolean;

//==============================================================================
//
// P_LoadACScripts
//
//==============================================================================
procedure P_LoadACScripts(const ALump: integer);

var
  // where the object code of the map is: the saved scripts keep their position as an offset from here
  ActionCodeBase: PByteArray;

//==============================================================================
//
// P_ACSMachine
// The virtual machine of the scripts: the saved games read and write its state
//
//==============================================================================
function P_ACSMachine: IAcsMachine;

//==============================================================================
//
// TH_InterpretACS
//
//==============================================================================
procedure TH_InterpretACS(AScript: Pacs_t);

//==============================================================================
//
// P_CheckACSStore
//
//==============================================================================
procedure P_CheckACSStore;

//==============================================================================
//
// P_ACSInitNewGame
//
//==============================================================================
procedure P_ACSInitNewGame;

//==============================================================================
//
// P_ACSInit
//
//==============================================================================
procedure P_ACSInit;

//==============================================================================
//
// P_ACSShutDown
//
//==============================================================================
procedure P_ACSShutDown;

//==============================================================================
//
// P_ConfigureAcs
// Gives the unit the compiler of the scripts of the maps and the machine that runs them.
// The composition root calls it
//
//==============================================================================
procedure P_ConfigureAcs(const ACompiler: IAcsCompiler; const AMachine: IAcsMachine);

type
  /// <summary>
  ///   The ACS scripts of the maps as static methods with the names of the old free routines (issue #266): no virtual call
  ///   and no interface. The old names stay in the interface as delegates, whose address identifies the thinker of a script
  /// </summary>
  TAcsScriptRoutines = class sealed // stile-ok: S05 la unit tiene i record storici
  strict private
    /// <summary>The machine given by the composition root</summary>
    class function ACS_Machine: IAcsMachine; static;
    /// <summary>True when the part of acs_t after the thinker is laid out as TAcsScript</summary>
    class function ACS_LayoutIsValid: boolean; static;
    /// <summary>Compiles the text of a script lump into object code</summary>
    class function P_CompileACSScript(const ALump: integer; out ASize: integer): pointer; static;
  public
    /// <summary>The virtual machine of the scripts: the saved games read and write its state</summary>
    class function P_ACSMachine: IAcsMachine; static;
    /// <summary>Gives the unit the compiler and the machine of the scripts</summary>
    class procedure P_ConfigureAcs(const ACompiler: IAcsCompiler; const AMachine: IAcsMachine); static;
    /// <summary>Runs one tic of a script</summary>
    class procedure TH_InterpretACS(AScript: Pacs_t); static;
    /// <summary>Loads the scripts of the map</summary>
    class procedure P_LoadACScripts(const ALump: integer); static;
    /// <summary>Starts a script</summary>
    class function P_StartACS(ANumber: integer; AMap: integer; AArgs: PByteArray;
      AActivator: Pmobj_t; ALine: Pline_t; ASide: integer): boolean; static;
    /// <summary>Runs the scripts deferred to the current map</summary>
    class procedure P_CheckACSStore; static;
    /// <summary>Starts a script if the player has the key</summary>
    class function P_StartLockedACS(ALine: Pline_t; AArgs: PByteArray; AMobj: Pmobj_t;
      ASide: integer): boolean; static;
    /// <summary>Terminates a script</summary>
    class function P_TerminateACS(ANumber: integer; AMap: integer): boolean; static;
    /// <summary>Suspends a script</summary>
    class function P_SuspendACS(ANumber: integer; AMap: integer): boolean; static;
    /// <summary>Clears the state of the scripts for a new game</summary>
    class procedure P_ACSInitNewGame; static;
    /// <summary>Wakes the scripts that wait for a tag</summary>
    class procedure P_TagFinished(ATag: integer); static;
    /// <summary>Wakes the scripts that wait for a polyobject</summary>
    class procedure P_PolyobjFinished(APolyObject: integer); static;
    /// <summary>Unloads the scripts at startup</summary>
    class procedure P_ACSInit; static;
    /// <summary>Unloads the scripts at shutdown</summary>
    class procedure P_ACSShutDown; static;
  end;

implementation

uses
  acs,
  DelphiDoom.Acs.Types,
  DelphiDoom.Acs.Machine.Types,
  doomdata,
  d_player,
  i_system,
  g_game,
  info_h,
  m_rnd,
  p_tick,
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  p_spec_h,
  p_spec,
  p_setup,
  p_mobj,
{$IFDEF HEXEN}
  p_things,
{$ELSE}
  p_udmf,
  udmf_mobj,
  udmf_spec,
  udmf_things,
{$ENDIF}
  po_man,
  r_data,
  s_sound,
  sounddata,
  sounds,
{$IFDEF HEXEN}
  s_sndseq,
  xn_strings,
{$ENDIF}
  doomdef,
  w_wad,
  z_zone;

const
  ACS_MAGIC = $534341;

var
  // given by the composition root (P_ConfigureAcs)
  acs_compiler: IAcsCompiler = nil;
  acs_vm: IAcsMachine = nil;

//==============================================================================
//
// ACS_Machine
//
//==============================================================================
class function TAcsScriptRoutines.ACS_Machine: IAcsMachine;
begin
  if not Assigned(acs_vm) then
    I_Error('P_ACS: the ACS machine was not configured');
  Result := acs_vm;
end;

//==============================================================================
//
// P_ACSMachine
//
//==============================================================================
class function TAcsScriptRoutines.P_ACSMachine: IAcsMachine;
begin
  Result := ACS_Machine;
end;

//==============================================================================
//
// ACS_LayoutIsValid
// The machine works on the memory of the thinker: the part after the thinker has to be laid out
// as the TAcsScript of the library
//
//==============================================================================
class function TAcsScriptRoutines.ACS_LayoutIsValid: boolean;
var
  LBase: NativeUInt;
begin
  LBase := SizeOf(thinker_t);
  Result :=
    (NativeUInt(@Pacs_t(nil).activator) = LBase) and
    (SizeOf(acs_t) = LBase + SizeOf(TAcsScript)) and
    (NativeUInt(@Pacs_t(nil).line) = LBase + NativeUInt(@PAcsScript(nil).Line)) and
    (NativeUInt(@Pacs_t(nil).side) = LBase + NativeUInt(@PAcsScript(nil).Side)) and
    (NativeUInt(@Pacs_t(nil).number) = LBase + NativeUInt(@PAcsScript(nil).Number)) and
    (NativeUInt(@Pacs_t(nil).infoIndex) = LBase + NativeUInt(@PAcsScript(nil).InfoIndex)) and
    (NativeUInt(@Pacs_t(nil).delayCount) = LBase + NativeUInt(@PAcsScript(nil).DelayCount)) and
    (NativeUInt(@Pacs_t(nil).stack) = LBase + NativeUInt(@PAcsScript(nil).Stack)) and
    (NativeUInt(@Pacs_t(nil).stackPtr) = LBase + NativeUInt(@PAcsScript(nil).StackPtr)) and
    (NativeUInt(@Pacs_t(nil).vars) = LBase + NativeUInt(@PAcsScript(nil).Vars)) and
    (NativeUInt(@Pacs_t(nil).ip) = LBase + NativeUInt(@PAcsScript(nil).Ip));
end;

//==============================================================================
//
// P_ConfigureAcs
//
//==============================================================================
class procedure TAcsScriptRoutines.P_ConfigureAcs(const ACompiler: IAcsCompiler; const AMachine: IAcsMachine);
begin
  if not ACS_LayoutIsValid then
    I_Error('P_ConfigureAcs(): acs_t does not have the layout of TAcsScript');
  acs_compiler := ACompiler;
  acs_vm := AMachine;
end;

//==============================================================================
//
// TH_InterpretACS
//
//==============================================================================
class procedure TAcsScriptRoutines.TH_InterpretACS(AScript: Pacs_t);
begin
  ACS_Machine.Execute(PAcsScript(System.PByte(AScript) + SizeOf(thinker_t)));
end;

//==============================================================================
//
// P_CompileACSScript
// The text of the lump becomes the object code of the script. A wrong script is a fatal
// error, as it was with the old compiler
//
//==============================================================================
class function TAcsScriptRoutines.P_CompileACSScript(const ALump: integer; out ASize: integer): pointer;
var
  LText: string;
  LSource: System.TArray<Byte>;
  LCode: System.TArray<Byte>;
  LIndex: integer;
begin
  if not Assigned(acs_compiler) then
    I_Error('P_CompileACSScript(): the ACS compiler was not configured');

  LText := TWadRoutines.W_TextLumpNum(ALump);
  SetLength(LSource, Length(LText));
  for LIndex := 1 to Length(LText) do
    LSource[LIndex - 1] := Byte(Ord(LText[LIndex]));

  try
    LCode := acs_compiler.Compile(itoa(ALump) + '.acs', LSource);
  except
    on E: EAcsCompileException do
      I_Error('%s', [E.Message]);
  end;

  ASize := Length(LCode);
  Result := Z_Malloc(Length(LCode), PU_LEVEL, nil);
  Move(LCode[0], Result^, Length(LCode));
end;

//==============================================================================
//
// P_LoadACScripts
//
//==============================================================================
class procedure TAcsScriptRoutines.P_LoadACScripts(const ALump: integer);
var
  LHeader: PInteger;
  LSize: integer;
  LNeedsCompile: boolean;
begin
  ActionCodeBase := nil;

  if ALump >= TWadRoutines.W_NumLumps then
  begin
    ACS_Machine.Unload;
    exit;
  end;

  LSize := TWadRoutines.W_LumpLength(ALump);
  LNeedsCompile := LSize < SizeOf(integer);
  LHeader := TWadRoutines.W_CacheLumpNum(ALump, PU_LEVEL);
  if not LNeedsCompile then
    LNeedsCompile := LHeader^ <> ACS_MAGIC;

  if LNeedsCompile then
  begin
    if acc_isscriptlump(ALump) then
      LHeader := P_CompileACSScript(ALump, LSize)
    else if acc_isscriptlump(ALump + 1) then
      LHeader := P_CompileACSScript(ALump + 1, LSize);
  end;

  // not an object code (the lump is some other lump of the map): no scripts
  if (not Assigned(LHeader)) or (LSize < SizeOf(integer) * 3) or (LHeader^ <> ACS_MAGIC) then
  begin
    ACS_Machine.Unload;
    exit;
  end;

  ACS_Machine.Load(System.PByte(LHeader), LSize);
  ActionCodeBase := PByteArray(ACS_Machine.CodeBase);
end;

//==============================================================================
//
// P_StartACS
//
//==============================================================================
class function TAcsScriptRoutines.P_StartACS(ANumber: integer; AMap: integer; AArgs: PByteArray;
  AActivator: Pmobj_t; ALine: Pline_t; ASide: integer): boolean;
var
  LArguments: TAcsArguments;
begin
  FillChar(LArguments, SizeOf(LArguments), 0);
  if Assigned(AArgs) then
    PInteger(@LArguments)^ := PInteger(AArgs)^;
  try
    Result := ACS_Machine.StartScript(ANumber, AMap, LArguments, AActivator, ALine, ASide);
  except
    on E: EAcsMachineException do
    begin
      I_Error('P_StartACS(): %s', [E.Message]);
      Result := false;
    end;
  end;
end;

//==============================================================================
//
// P_CheckACSStore
//
// Scans the ACS store and executes all scripts belonging to the current
// map.
//
//==============================================================================
class procedure TAcsScriptRoutines.P_CheckACSStore;
begin
  ACS_Machine.CheckStore;
end;

//==============================================================================
//
// P_StartLockedACS
//
//==============================================================================
class function TAcsScriptRoutines.P_StartLockedACS(ALine: Pline_t; AArgs: PByteArray; AMobj: Pmobj_t;
  ASide: integer): boolean;
var
  LIndex: integer;
  LLock: integer;
  LNewArgs: array[0..4] of byte;
  LLockedBuffer: string;
begin
  if not Assigned(AMobj.player) then
  begin
    Result := false;
    exit;
  end;

  LLock := AArgs[4];
  if LLock <> 0 then
  begin
{$IFDEF DOOM_OR_STRIFE}
    if not TDelphiRoutines.IsIntegerInRange(LLock, 1, Ord(NUMCARDS)) or not Pplayer_t(AMobj.player).cards[LLock - 1] then
{$ENDIF}
{$IFDEF HERETIC}
    if not TDelphiRoutines.IsIntegerInRange(LLock, 1, Ord(NUMKEYCARDS)) or not Pplayer_t(AMobj.player).keys[LLock - 1] then
{$ENDIF}
{$IFDEF HEXEN}
    if Pplayer_t(AMobj.player).keys and TDelphiRoutines._SHL(1, LLock - 1) = 0 then
{$ENDIF}
    begin
{$IFDEF DOOM_OR_STRIFE}
      if not TDelphiRoutines.IsIntegerInRange(LLock, 1, Ord(NUMCARDS)) then
        LLockedBuffer := 'YOU NEED A KEY'
      else
{$ENDIF}
{$IFDEF HERETIC}
      if not TDelphiRoutines.IsIntegerInRange(LLock, 1, Ord(NUMKEYCARDS)) then
        LLockedBuffer := 'YOU NEED A KEY'
      else
{$ENDIF}
      sprintf(LLockedBuffer, 'YOU NEED THE %s', [TextKeyMessages[LLock - 1]]);
{$IFDEF HEXEN}
      TInterRoutines.P_SetMessage(AMobj.player, LLockedBuffer, true);
{$ELSE}
      Pplayer_t(AMobj.player)._message := LLockedBuffer;
{$ENDIF}
{$IFDEF DOOM_OR_STRIFE}
      TSoundRoutines.S_StartSound(AMobj, Ord(sfx_oof));
{$ENDIF}
{$IFDEF HERETIC}
      TSoundRoutines.S_StartSound(AMobj, Ord(sfx_plroof));
{$ENDIF}
{$IFDEF HEXEN}
      TSoundRoutines.S_StartSound(AMobj, Ord(SFX_DOOR_LOCKED));
{$ENDIF}
      Result := false;
      exit;
    end;
  end;
  for LIndex := 0 to 3 do
    LNewArgs[LIndex] := AArgs[LIndex];

  LNewArgs[4] := 0;
  Result := P_StartACS(LNewArgs[0], LNewArgs[1], @LNewArgs[2], AMobj, ALine, ASide);
end;


//==============================================================================
//
// P_TerminateACS
//
//==============================================================================
class function TAcsScriptRoutines.P_TerminateACS(ANumber: integer; AMap: integer): boolean;
begin
  Result := ACS_Machine.TerminateScript(ANumber);
end;

//==============================================================================
//
// P_SuspendACS
//
//==============================================================================
class function TAcsScriptRoutines.P_SuspendACS(ANumber: integer; AMap: integer): boolean;
begin
  Result := ACS_Machine.SuspendScript(ANumber);
end;

//==============================================================================
// P_ACSInitNewGame
//
// P_Init
//
//==============================================================================
class procedure TAcsScriptRoutines.P_ACSInitNewGame;
begin
  ACS_Machine.InitNewGame;
end;

//==============================================================================
//
// P_TagFinished
//
//==============================================================================
class procedure TAcsScriptRoutines.P_TagFinished(ATag: integer);
begin
  ACS_Machine.TagFinished(ATag);
end;

//==============================================================================
//
// P_PolyobjFinished
//
//==============================================================================
class procedure TAcsScriptRoutines.P_PolyobjFinished(APolyObject: integer);
begin
  ACS_Machine.PolyobjectFinished(APolyObject);
end;

//==============================================================================
//
// P_ACSInit
//
//==============================================================================
class procedure TAcsScriptRoutines.P_ACSInit;
begin
  ACS_Machine.Unload;
end;

//==============================================================================
//
// P_ACSShutDown
//
//==============================================================================
class procedure TAcsScriptRoutines.P_ACSShutDown;
begin
  if Assigned(acs_vm) then
    acs_vm.Unload;
end;

function P_ACSMachine: IAcsMachine;
begin
  Result := TAcsScriptRoutines.P_ACSMachine;
end;

procedure P_ConfigureAcs(const ACompiler: IAcsCompiler; const AMachine: IAcsMachine);
begin
  TAcsScriptRoutines.P_ConfigureAcs(ACompiler, AMachine);
end;

procedure TH_InterpretACS(AScript: Pacs_t);
begin
  TAcsScriptRoutines.TH_InterpretACS(AScript);
end;

procedure P_LoadACScripts(const ALump: integer);
begin
  TAcsScriptRoutines.P_LoadACScripts(ALump);
end;

function P_StartACS(ANumber: integer; AMap: integer; AArgs: PByteArray; AActivator: Pmobj_t; ALine: Pline_t;
  ASide: integer): boolean;
begin
  Result := TAcsScriptRoutines.P_StartACS(ANumber, AMap, AArgs, AActivator, ALine, ASide);
end;

procedure P_CheckACSStore;
begin
  TAcsScriptRoutines.P_CheckACSStore;
end;

function P_StartLockedACS(ALine: Pline_t; AArgs: PByteArray; AMobj: Pmobj_t; ASide: integer): boolean;
begin
  Result := TAcsScriptRoutines.P_StartLockedACS(ALine, AArgs, AMobj, ASide);
end;

function P_TerminateACS(ANumber: integer; AMap: integer): boolean;
begin
  Result := TAcsScriptRoutines.P_TerminateACS(ANumber, AMap);
end;

function P_SuspendACS(ANumber: integer; AMap: integer): boolean;
begin
  Result := TAcsScriptRoutines.P_SuspendACS(ANumber, AMap);
end;

procedure P_ACSInitNewGame;
begin
  TAcsScriptRoutines.P_ACSInitNewGame;
end;

procedure P_TagFinished(ATag: integer);
begin
  TAcsScriptRoutines.P_TagFinished(ATag);
end;

procedure P_PolyobjFinished(APolyObject: integer);
begin
  TAcsScriptRoutines.P_PolyobjFinished(APolyObject);
end;

procedure P_ACSInit;
begin
  TAcsScriptRoutines.P_ACSInit;
end;

procedure P_ACSShutDown;
begin
  TAcsScriptRoutines.P_ACSShutDown;
end;

end.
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

unit info_common;

{$I Doom32.inc}

interface

uses
  d_delphi,
  doomtype,
  info_h,
  DelphiDoom.Engine.Info.Intf;

// MBF21 groups
const
  // infighting groups
  IG_INVALID = MININT;
  IG_DEFAULT = 0;
  IG_END = 1;
  // projectile groups
  PG_INVALID = MININT;
  PG_GROUPLESS = -1;
  PG_DEFAULT = 0;
{$IFDEF DOOM}
  PG_BARON = 1;
  PG_END = 2;
{$ELSE}
  PG_END = 1;
{$ENDIF}
  // Splash groups
  SG_INVALID = MININT;
  SG_DEFAULT = 0;
  SG_END = 1;

type
  /// <summary>
  ///   The routines on the info tables shared by the games, as static methods
  ///   (issue #266): same unit, no virtual call and no interface. The old names stay as one line delegates
  /// </summary>
  TInfoCommonRoutines = class sealed
  strict private
    /// <summary>
    ///   The configured finder of the things; I_Error without configuration
    /// </summary>
    class function Info_Things: IEngineInfoThings; static;
    /// <summary>
    ///   The configured names of the groups; I_Error without configuration
    /// </summary>
    class function Info_Groups: IEngineInfoGroups; static;
  public
    /// <summary>
    ///   Gives what finds the things and their ancestors (ComposeEngine)
    /// </summary>
    class procedure Info_ConfigureThings(const AThings: IEngineInfoThings); static;
    /// <summary>
    ///   Gives what walks the chains of states (ComposeEngine)
    /// </summary>
    class procedure Info_ConfigureStates(const AStates: IEngineInfoStates); static;
    /// <summary>
    ///   Gives the names of the MBF21 groups (ComposeEngine)
    /// </summary>
    class procedure Info_ConfigureGroups(const AGroups: IEngineInfoGroups); static;
    /// <summary>
    ///   The configured walker of the chains of states
    /// </summary>
    class function Info_States: IEngineInfoStates; static;
    /// <summary>
    ///   The thing with the given editor number
    /// </summary>
    class function Info_GetMobjNumForDoomNum(const ADoomedNumber: integer): integer; static;
    /// <summary>
    ///   Builds the lookup by editor number
    /// </summary>
    class procedure Info_InitDnLookUp; static;
    /// <summary>
    ///   Frees the lookup by editor number, if it was configured
    /// </summary>
    class procedure Info_ShutDownDnLookUp; static;
    /// <summary>
    ///   Warns about the states with an endless chain
    /// </summary>
    class procedure Info_CheckStates; static;
    /// <summary>
    ///   Checks the parameters of the actions of all the states
    /// </summary>
    class procedure Info_CheckStatesArgs; static;
    /// <summary>
    ///   Adds an empty state and returns its number
    /// </summary>
    class function Info_GetNewState: integer; static;
    /// <summary>
    ///   Adds a thing with the default values and returns its number
    /// </summary>
    class function Info_GetNewMobjInfo: integer; static;
    /// <summary>
    ///   The number of the sprite, adding it if it is new
    /// </summary>
    class function Info_GetSpriteNumForName(const AName: string): integer; static;
    /// <summary>
    ///   The name of the sprite, empty if the number is out of range
    /// </summary>
    class function Info_GetSpriteNameForNum(const ASpriteNumber: integer): string; static;
    /// <summary>
    ///   The number of the sprite, -1 if there is none
    /// </summary>
    class function Info_CheckSpriteNumForName(const AName: string): integer; static;
    /// <summary>
    ///   The thing with the given name
    /// </summary>
    class function Info_GetMobjNumForName(const AName: string): integer; static;
    /// <summary>
    ///   Writes the name of a thing, cut at the size of the field
    /// </summary>
    class procedure Info_SetMobjName(const AMobjNo: integer; const AName: string); static;
    /// <summary>
    ///   The name of the thing
    /// </summary>
    class function Info_GetMobjName(const AMobjNo: integer): string; overload; static;
    /// <summary>
    ///   The name of the thing
    /// </summary>
    class function Info_GetMobjName(const AMobjInfo: Pmobjinfo_t): string; overload; static;
    /// <summary>
    ///   Frees the tables and what hangs from the states
    /// </summary>
    class procedure Info_ShutDown; static;
    /// <summary>
    ///   The thing from which the given one descends
    /// </summary>
    class function Info_GetInheritance(const AMobjInfo: Pmobjinfo_t): integer; static;
    /// <summary>
    ///   Adds a second name to a thing
    /// </summary>
    class function Info_AddMobjNameAlias(const AAlias: string; const ATarget: string): boolean; static;
    /// <summary>
    ///   The states of the thing; the caller frees the list
    /// </summary>
    class function Info_GetStatesForMobjInfo(const AMobjNo: integer): TDNumberList; static;
    /// <summary>
    ///   Adds a thing to the owners of a state
    /// </summary>
    class procedure Info_AddStateOwner(const AState: Pstate_t; const AMobjIndex: integer); static;
    /// <summary>
    ///   Fills the owners of all the states
    /// </summary>
    class procedure Info_InitStateOwners; static;
    /// <summary>
    ///   Resolves a thing type by name, once; false if there is none
    /// </summary>
    class function Info_ResolveMobjType(const AName: string; const AMobjType: PInteger): boolean; static;
    /// <summary>
    ///   Keeps a copy of the actions of the built in states
    /// </summary>
    class procedure Info_SaveActions; static;
    /// <summary>
    ///   Restores the saved actions; false if none were saved
    /// </summary>
    class function Info_RestoreActions: boolean; static;
    /// <summary>
    ///   The text of an infighting group
    /// </summary>
    class function Info_InfightingGroupToString(const AGroup: integer): string; static;
    /// <summary>
    ///   The infighting group of a text
    /// </summary>
    class function Info_InfightingGroupToInt(const AText: string): integer; static;
    /// <summary>
    ///   The text of a projectile group
    /// </summary>
    class function Info_ProjectileGroupToString(const AGroup: integer): string; static;
    /// <summary>
    ///   The projectile group of a text
    /// </summary>
    class function Info_ProjectileGroupToInt(const AText: string): integer; static;
    /// <summary>
    ///   The text of a splash group
    /// </summary>
    class function Info_SplashGroupToString(const AGroup: integer): string; static;
    /// <summary>
    ///   The splash group of a text
    /// </summary>
    class function Info_SplashGroupToInt(const AText: string): integer; static;
  end;

implementation

uses
  d_think,
  i_system,
  m_fixed,
  p_common,
  p_spec_h,
  p_spec,
  info,
  DelphiDoom.Info.SpriteNames;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TInfoCommonData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // given by ComposeEngine (Info_ConfigureThings, Info_ConfigureStates, Info_ConfigureGroups)
      things_service: IEngineInfoThings = nil;
      states_service: IEngineInfoStates = nil;
      groups_service: IEngineInfoGroups = nil;
    class var
      save_actions: array[0..Ord(DO_NUMSTATES) - 1] of actionf_t;
      actions_saved: boolean;
  end;

//==============================================================================
//
// Info_ConfigureThings
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_ConfigureThings(const AThings: IEngineInfoThings);
begin
  TInfoCommonData.things_service := AThings;
end;

//==============================================================================
//
// Info_ConfigureStates
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_ConfigureStates(const AStates: IEngineInfoStates);
begin
  TInfoCommonData.states_service := AStates;
end;

//==============================================================================
//
// Info_ConfigureGroups
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_ConfigureGroups(const AGroups: IEngineInfoGroups);
begin
  TInfoCommonData.groups_service := AGroups;
end;

//==============================================================================
//
// Info_Things
//
//==============================================================================
class function TInfoCommonRoutines.Info_Things: IEngineInfoThings;
begin
  if not Assigned(TInfoCommonData.things_service) then
    I_Error('Info_Things(): the info tables are not configured (ComposeEngine was not called)');
  result := TInfoCommonData.things_service;
end;

//==============================================================================
//
// Info_States
//
//==============================================================================
class function TInfoCommonRoutines.Info_States: IEngineInfoStates;
begin
  if not Assigned(TInfoCommonData.states_service) then
    I_Error('Info_States(): the info tables are not configured (ComposeEngine was not called)');
  result := TInfoCommonData.states_service;
end;

//==============================================================================
//
// Info_Groups
//
//==============================================================================
class function TInfoCommonRoutines.Info_Groups: IEngineInfoGroups;
begin
  if not Assigned(TInfoCommonData.groups_service) then
    I_Error('Info_Groups(): the info tables are not configured (ComposeEngine was not called)');
  result := TInfoCommonData.groups_service;
end;

//==============================================================================
//
// Info_InitDnLookUp
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_InitDnLookUp;
begin
  Info_Things.Initialize;
end;

//==============================================================================
//
// Info_ShutDownDnLookUp
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_ShutDownDnLookUp;
begin
  if Assigned(TInfoCommonData.things_service) then
    TInfoCommonData.things_service.ShutDown;
end;

//==============================================================================
//
// Info_AddMobjNameAlias
//
//==============================================================================
class function TInfoCommonRoutines.Info_AddMobjNameAlias(const AAlias: string; const ATarget: string): boolean;
begin
  result := Info_Things.AddAlias(AAlias, ATarget);
end;

//==============================================================================
//
// Info_GetMobjNumForDoomNum
//
//==============================================================================
class function TInfoCommonRoutines.Info_GetMobjNumForDoomNum(const ADoomedNumber: integer): integer;
begin
  result := Info_Things.ThingForDoomedNumber(ADoomedNumber);
end;

//==============================================================================
//
// Info_CheckStates
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_CheckStates;
var
  LEndless: TArray<Integer>;
  LIndex: integer;
begin
  LEndless := Info_States.StatesWithEndlessChain;
  for LIndex := 0 to Length(LEndless) - 1 do
    I_Warning('Info_CheckStates(): State %d has possible infinite loop.'#13#10, [LEndless[LIndex]]);
end;

//==============================================================================
//
// Info_CheckStatesArgs
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_CheckStatesArgs;
var
  LIndex: integer;
begin
  for LIndex := 0 to TInfoRoutines.numstates - 1 do
    TCommonStateParamActions.P_CheckStateArgs(@TInfoRoutines.states[LIndex]);
end;

//==============================================================================
//
// Info_GetNewState
//
//==============================================================================
class function TInfoCommonRoutines.Info_GetNewState: integer;
const
  ST_GROWSTEP = 256;
begin
  if TInfoRoutines.numstates >= TInfoRoutines.numrealstates then
  begin
    TDelphiRoutines.realloc(pointer(TInfoRoutines.states), TInfoRoutines.numrealstates * SizeOf(state_t), (TInfoRoutines.numrealstates + ST_GROWSTEP) * SizeOf(state_t));
    TDelphiRoutines.ZeroMemory(@TInfoRoutines.states[TInfoRoutines.numrealstates], ST_GROWSTEP * SizeOf(state_t));
    TInfoRoutines.numrealstates := TInfoRoutines.numrealstates + ST_GROWSTEP;
  end;
  TInfoRoutines.states[TInfoRoutines.numstates].sprite := Ord(SPR_NULL);
  TInfoRoutines.states[TInfoRoutines.numstates].tics := -1;
  TInfoRoutines.states[TInfoRoutines.numstates].tics2 := -1;
  TInfoRoutines.states[TInfoRoutines.numstates].nextstate := statenum_t(TInfoRoutines.numstates);
  result := TInfoRoutines.numstates;
  inc(TInfoRoutines.numstates);
end;

//==============================================================================
//
// Info_GetNewMobjInfo
//
//==============================================================================
class function TInfoCommonRoutines.Info_GetNewMobjInfo: integer;
const
  MI_GROWSTEP = 64;
begin
  if TInfoRoutines.nummobjtypes >= TInfoRoutines.numrealmobjtypes then
  begin
    TDelphiRoutines.realloc(pointer(TInfoRoutines.mobjinfo), TInfoRoutines.numrealmobjtypes * SizeOf(mobjinfo_t), (TInfoRoutines.numrealmobjtypes + MI_GROWSTEP) * SizeOf(mobjinfo_t));
    TDelphiRoutines.ZeroMemory(@TInfoRoutines.mobjinfo[TInfoRoutines.numrealmobjtypes], MI_GROWSTEP * SizeOf(mobjinfo_t));
    TInfoRoutines.numrealmobjtypes := TInfoRoutines.numrealmobjtypes + MI_GROWSTEP;
  end;
{$IFDEF STRIFE}
  TInfoRoutines.mobjinfo[TInfoRoutines.nummobjtypes].name2 := '';
{$ENDIF}
  TInfoRoutines.mobjinfo[TInfoRoutines.nummobjtypes].inheritsfrom := -1; // Set to -1
  TInfoRoutines.mobjinfo[TInfoRoutines.nummobjtypes].doomednum := -1; // Set to -1
  TInfoRoutines.mobjinfo[TInfoRoutines.nummobjtypes].pushfactor := DEFPUSHFACTOR;
  TInfoRoutines.mobjinfo[TInfoRoutines.nummobjtypes].friction := ORIG_FRICTION;
  TInfoRoutines.mobjinfo[TInfoRoutines.nummobjtypes].scale := FRACUNIT;
  TInfoRoutines.mobjinfo[TInfoRoutines.nummobjtypes].gravity := FRACUNIT;
  TInfoRoutines.mobjinfo[TInfoRoutines.nummobjtypes].infighting_group := IG_DEFAULT;
  TInfoRoutines.mobjinfo[TInfoRoutines.nummobjtypes].projectile_group := PG_DEFAULT;
  TInfoRoutines.mobjinfo[TInfoRoutines.nummobjtypes].splash_group := SG_DEFAULT;
  result := TInfoRoutines.nummobjtypes;
  inc(TInfoRoutines.nummobjtypes);
end;

//==============================================================================
//
// Info_GetSpriteNumForName
//
//==============================================================================
class function TInfoCommonRoutines.Info_GetSpriteNumForName(const AName: string): integer;
var
  LIndex: integer;
  LCode: integer;
begin
  if TInfoSpriteNames.TryParseIndex(AName, TInfoRoutines.numsprites, result) then
    exit;

  if not TInfoSpriteNames.TryCode(AName, LCode) then
    I_Error('Info_GetSpriteNumForName(): Sprite name "%s" must have 4 characters', [AName]);

  for LIndex := 0 to TInfoRoutines.numsprites - 1 do
    if TInfoRoutines.sprnames[LIndex] = LCode then
    begin
      result := LIndex;
      exit;
    end;

  result := TInfoRoutines.numsprites;

  TInfoRoutines.sprnames[TInfoRoutines.numsprites] := LCode;
  inc(TInfoRoutines.numsprites);
  TDelphiRoutines.realloc(pointer(TInfoRoutines.sprnames), TInfoRoutines.numsprites * 4, (TInfoRoutines.numsprites + 1) * 4);
  TInfoRoutines.sprnames[TInfoRoutines.numsprites] := 0;
end;

//==============================================================================
//
// Info_GetSpriteNameForNum
//
//==============================================================================
class function TInfoCommonRoutines.Info_GetSpriteNameForNum(const ASpriteNumber: integer): string;
begin
  result := '';
  if (ASpriteNumber < 0) or (ASpriteNumber >= TInfoRoutines.numsprites) then
    exit;

  result := TInfoSpriteNames.NameOfCode(TInfoRoutines.sprnames[ASpriteNumber]);
end;

//==============================================================================
//
// Info_CheckSpriteNumForName
//
//==============================================================================
class function TInfoCommonRoutines.Info_CheckSpriteNumForName(const AName: string): integer;
var
  LIndex: integer;
  LCode: integer;
begin
  if TInfoSpriteNames.TryParseIndex(AName, TInfoRoutines.numsprites, result) then
    exit;

  if not TInfoSpriteNames.TryCode(AName, LCode) then
    I_Error('Info_CheckSpriteNumForName(): Sprite name "%s" must have 4 characters', [AName]);

  for LIndex := 0 to TInfoRoutines.numsprites - 1 do
    if TInfoRoutines.sprnames[LIndex] = LCode then
    begin
      result := LIndex;
      exit;
    end;

  result := -1;
end;

//==============================================================================
//
// Info_GetMobjNumForName
//
//==============================================================================
class function TInfoCommonRoutines.Info_GetMobjNumForName(const AName: string): integer;
begin
  result := Info_Things.ThingForName(AName);
end;

//==============================================================================
//
// Info_SetMobjName
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_SetMobjName(const AMobjNo: integer; const AName: string);
var
  LIndex: integer;
  LNameLength: integer;
begin
  LNameLength := Length(AName);
  if LNameLength > MOBJINFONAMESIZE then
    LNameLength := MOBJINFONAMESIZE;
  for LIndex := 0 to LNameLength - 1 do
    TInfoRoutines.mobjinfo[AMobjNo].name[LIndex] := AnsiChar(AName[LIndex + 1]);
  for LIndex := LNameLength to MOBJINFONAMESIZE - 1 do
    TInfoRoutines.mobjinfo[AMobjNo].name[LIndex] := #0;
end;

//==============================================================================
//
// Info_GetMobjName
//
//==============================================================================
class function TInfoCommonRoutines.Info_GetMobjName(const AMobjNo: integer): string;
var
  LIndex: integer;
  LCurrent: PAnsiChar;
begin
  result := '';
  LCurrent := @TInfoRoutines.mobjinfo[AMobjNo].name[0];
  for LIndex := 0 to MOBJINFONAMESIZE - 1 do
    if LCurrent^ = #0 then
      exit
    else
    begin
      result := result + LCurrent^;
      inc(LCurrent);
    end;
end;

//==============================================================================
//
// Info_GetMobjName
//
//==============================================================================
class function TInfoCommonRoutines.Info_GetMobjName(const AMobjInfo: Pmobjinfo_t): string;
var
  LIndex: integer;
  LCurrent: PAnsiChar;
begin
  result := '';
  LCurrent := @AMobjInfo.name[0];
  for LIndex := 0 to MOBJINFONAMESIZE - 1 do
    if LCurrent^ = #0 then
      exit
    else
    begin
      result := result + LCurrent^;
      inc(LCurrent);
    end;
end;

//==============================================================================
//
// Info_ShutDown
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_ShutDown;
var
  LIndex: integer;
begin
  Info_ShutDownDnLookUp;
  for LIndex := 0 to TInfoRoutines.numstates - 1 do
  begin
    if Assigned(TInfoRoutines.states[LIndex].params) then
      FreeAndNil(TInfoRoutines.states[LIndex].params);
    if Assigned(TInfoRoutines.states[LIndex].owners) then
      FreeAndNil(TInfoRoutines.states[LIndex].owners);
    if Assigned(TInfoRoutines.states[LIndex].dlights) then
      FreeAndNil(TInfoRoutines.states[LIndex].dlights);
{$IFDEF OPENGL}
    if Assigned(TInfoRoutines.states[LIndex].models) then
      FreeAndNil(TInfoRoutines.states[LIndex].models);
{$ENDIF}
    if Assigned(TInfoRoutines.states[LIndex].voxels) then
      FreeAndNil(TInfoRoutines.states[LIndex].voxels);
  end;

  TDelphiRoutines.memfree(pointer(TInfoRoutines.states), TInfoRoutines.numrealstates * SizeOf(state_t));
  TDelphiRoutines.memfree(pointer(TInfoRoutines.mobjinfo), TInfoRoutines.numrealmobjtypes * SizeOf(mobjinfo_t));
  TDelphiRoutines.memfree(pointer(TInfoRoutines.sprnames), (TInfoRoutines.numsprites + 1) * 4);
end;

//==============================================================================
//
// Info_GetInheritance
//
//==============================================================================
class function TInfoCommonRoutines.Info_GetInheritance(const AMobjInfo: Pmobjinfo_t): integer;
begin
  result := Info_Things.RootOf((NativeInt(AMobjInfo) - NativeInt(@TInfoRoutines.mobjinfo[0])) div SizeOf(mobjinfo_t));
end;

//==============================================================================
//
// Info_GetStatesForMobjInfo
//
//==============================================================================
class function TInfoCommonRoutines.Info_GetStatesForMobjInfo(const AMobjNo: integer): TDNumberList;
var
  LNumbers: TDNumberList;
  LFound: TArray<Integer>;
  LIndex: integer;
begin
  LNumbers := TDNumberList.Create;
  LFound := Info_States.StatesOfThing(AMobjNo);
  for LIndex := 0 to Length(LFound) - 1 do
    LNumbers.Add(LFound[LIndex]);
  result := LNumbers;
end;

//==============================================================================
//
// Info_AddStateOwner
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_AddStateOwner(const AState: Pstate_t; const AMobjIndex: integer);
begin
  if (AMobjIndex < 0) or (AMobjIndex >= TInfoRoutines.nummobjtypes) then
    exit;

  if not Assigned(AState.owners) then
    AState.owners := TDNumberList.Create;
  if AState.owners.IndexOf(AMobjIndex) < 0 then
    AState.owners.Add(AMobjIndex);
end;

//==============================================================================
//
// Info_InitStateOwners
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_InitStateOwners;
var
  LNumbers: TDNumberList;
  LIndex, LOther: integer;
begin
  for LIndex := 0 to TInfoRoutines.nummobjtypes - 1 do
  begin
    LNumbers := Info_GetStatesForMobjInfo(LIndex);
    for LOther := 0 to LNumbers.Count - 1 do
      Info_AddStateOwner(@TInfoRoutines.states[LNumbers.Numbers[LOther]], LIndex);
    LNumbers.Free;
  end;
end;

//==============================================================================
//
// Info_ResolveMobjType
//
//==============================================================================
class function TInfoCommonRoutines.Info_ResolveMobjType(const AName: string; const AMobjType: PInteger): boolean;
begin
  if AMobjType^ >= 0 then
  begin
    result := true;
    exit;
  end;

  if AMobjType^ = -2 then
    AMobjType^ := Info_GetMobjNumForName(AName);

  result := AMobjType^ >= 0;
end;

//==============================================================================
//
// Info_SaveActions
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_SaveActions;
var
  LIndex: integer;
begin
  for LIndex := 0 to Ord(DO_NUMSTATES) - 1 do
    TInfoCommonData.save_actions[LIndex] := TInfoRoutines.states[LIndex].action;
  TInfoCommonData.actions_saved := true;
end;

//==============================================================================
//
// Info_RestoreActions
//
//==============================================================================
class function TInfoCommonRoutines.Info_RestoreActions: boolean;
var
  LIndex: integer;
begin
  result := TInfoCommonData.actions_saved;
  if not result then
    exit;

  for LIndex := 0 to Ord(DO_NUMSTATES) - 1 do
    TInfoRoutines.states[LIndex].action := TInfoCommonData.save_actions[LIndex];
end;

//==============================================================================
//
// Info_InfightingGroupToString
//
//==============================================================================
class function TInfoCommonRoutines.Info_InfightingGroupToString(const AGroup: integer): string;
begin
  result := Info_Groups.InfightingToText(AGroup);
end;

//==============================================================================
//
// Info_InfightingGroupToInt
//
//==============================================================================
class function TInfoCommonRoutines.Info_InfightingGroupToInt(const AText: string): integer;
begin
  result := Info_Groups.InfightingToValue(AText);
end;

//==============================================================================
//
// Info_ProjectileGroupToString
//
//==============================================================================
class function TInfoCommonRoutines.Info_ProjectileGroupToString(const AGroup: integer): string;
begin
  result := Info_Groups.ProjectileToText(AGroup);
end;

//==============================================================================
//
// Info_ProjectileGroupToInt
//
//==============================================================================
class function TInfoCommonRoutines.Info_ProjectileGroupToInt(const AText: string): integer;
begin
  result := Info_Groups.ProjectileToValue(AText);
end;

//==============================================================================
//
// Info_SplashGroupToString
//
//==============================================================================
class function TInfoCommonRoutines.Info_SplashGroupToString(const AGroup: integer): string;
begin
  result := Info_Groups.SplashToText(AGroup);
end;

//==============================================================================
//
// Info_SplashGroupToInt
//
//==============================================================================
class function TInfoCommonRoutines.Info_SplashGroupToInt(const AText: string): integer;
begin
  result := Info_Groups.SplashToValue(AText);
end;

end.

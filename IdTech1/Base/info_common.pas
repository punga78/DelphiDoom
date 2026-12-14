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

//==============================================================================
//
// Info_ConfigureThings
//
// What finds the things by editor number and by name, and their ancestors: ComposeEngine
// gives it (issue #185, the rules are in IdTech1\Info)
//
//==============================================================================
procedure Info_ConfigureThings(const AThings: IEngineInfoThings);

//==============================================================================
//
// Info_ConfigureStates
//
// What walks the chains of states
//
//==============================================================================
procedure Info_ConfigureStates(const AStates: IEngineInfoStates);

//==============================================================================
//
// Info_ConfigureGroups
//
// The names of the MBF21 groups
//
//==============================================================================
procedure Info_ConfigureGroups(const AGroups: IEngineInfoGroups);

//==============================================================================
//
// Info_States
//
// The configured walker of the chains of states (info_fnd uses it)
//
//==============================================================================
function Info_States: IEngineInfoStates;

//==============================================================================
//
// Info_GetMobjNumForDoomNum
//
//==============================================================================
function Info_GetMobjNumForDoomNum(const ADoomedNumber: integer): integer;

//==============================================================================
//
// Info_InitDnLookUp
//
//==============================================================================
procedure Info_InitDnLookUp;

//==============================================================================
//
// Info_ShutDownDnLookUp
//
//==============================================================================
procedure Info_ShutDownDnLookUp;

//==============================================================================
//
// Info_CheckStates
//
//==============================================================================
procedure Info_CheckStates;

//==============================================================================
//
// Info_CheckStatesArgs
//
//==============================================================================
procedure Info_CheckStatesArgs;

//==============================================================================
//
// Info_GetNewState
//
//==============================================================================
function Info_GetNewState: integer;

//==============================================================================
//
// Info_GetNewMobjInfo
//
//==============================================================================
function Info_GetNewMobjInfo: integer;

//==============================================================================
//
// Info_GetSpriteNumForName
//
//==============================================================================
function Info_GetSpriteNumForName(const AName: string): integer;

//==============================================================================
//
// Info_GetSpriteNameForNum
//
//==============================================================================
function Info_GetSpriteNameForNum(const ASpriteNumber: integer): string;

//==============================================================================
//
// Info_CheckSpriteNumForName
//
//==============================================================================
function Info_CheckSpriteNumForName(const AName: string): integer;

//==============================================================================
//
// Info_GetMobjNumForName
//
//==============================================================================
function Info_GetMobjNumForName(const AName: string): integer;

//==============================================================================
//
// Info_SetMobjName
//
//==============================================================================
procedure Info_SetMobjName(const AMobjNo: integer; const AName: string);

//==============================================================================
//
// Info_GetMobjName
//
//==============================================================================
function Info_GetMobjName(const AMobjNo: integer): string; overload;

//==============================================================================
//
// Info_GetMobjName
//
//==============================================================================
function Info_GetMobjName(const AMobjInfo: Pmobjinfo_t): string; overload;

//==============================================================================
//
// Info_ShutDown
//
//==============================================================================
procedure Info_ShutDown;

//==============================================================================
//
// Info_GetInheritance
//
//==============================================================================
function Info_GetInheritance(const AMobjInfo: Pmobjinfo_t): integer;

//==============================================================================
//
// Info_AddMobjNameAlias
//
//==============================================================================
function Info_AddMobjNameAlias(const AAlias: string; const ATarget: string): boolean;

//==============================================================================
//
// Info_GetStatesForMobjInfo
//
//==============================================================================
function Info_GetStatesForMobjInfo(const AMobjNo: integer): TDNumberList;

//==============================================================================
//
// Info_AddStateOwner
//
//==============================================================================
procedure Info_AddStateOwner(const AState: Pstate_t; const AMobjIndex: integer);

//==============================================================================
//
// Info_InitStateOwners
//
//==============================================================================
procedure Info_InitStateOwners;

//==============================================================================
//
// Info_ResolveMobjType
//
//==============================================================================
function Info_ResolveMobjType(const AName: string; const AMobjType: PInteger): boolean;

//==============================================================================
//
// Info_SaveActions
//
//==============================================================================
procedure Info_SaveActions;

//==============================================================================
//
// Info_RestoreActions
//
//==============================================================================
function Info_RestoreActions: boolean;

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

//==============================================================================
//
// Info_InfightingGroupToString
//
//==============================================================================
function Info_InfightingGroupToString(const AGroup: integer): string;

//==============================================================================
//
// Info_InfightingGroupToInt
//
//==============================================================================
function Info_InfightingGroupToInt(const AText: string): integer;

//==============================================================================
//
// Info_ProjectileGroupToString
//
//==============================================================================
function Info_ProjectileGroupToString(const AGroup: integer): string;

//==============================================================================
//
// Info_ProjectileGroupToInt
//
//==============================================================================
function Info_ProjectileGroupToInt(const AText: string): integer;

//==============================================================================
//
// Info_SplashGroupToString
//
//==============================================================================
function Info_SplashGroupToString(const AGroup: integer): string;

//==============================================================================
//
// Info_SplashGroupToInt
//
//==============================================================================
function Info_SplashGroupToInt(const AText: string): integer;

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

var
  // given by ComposeEngine (Info_ConfigureThings, Info_ConfigureStates, Info_ConfigureGroups)
  things_service: IEngineInfoThings = nil;
  states_service: IEngineInfoStates = nil;
  groups_service: IEngineInfoGroups = nil;

procedure Info_ConfigureThings(const AThings: IEngineInfoThings);
begin
  TInfoCommonRoutines.Info_ConfigureThings(AThings);
end;

procedure Info_ConfigureStates(const AStates: IEngineInfoStates);
begin
  TInfoCommonRoutines.Info_ConfigureStates(AStates);
end;

procedure Info_ConfigureGroups(const AGroups: IEngineInfoGroups);
begin
  TInfoCommonRoutines.Info_ConfigureGroups(AGroups);
end;

function Info_States: IEngineInfoStates;
begin
  Result := TInfoCommonRoutines.Info_States;
end;

function Info_GetMobjNumForDoomNum(const ADoomedNumber: integer): integer;
begin
  Result := TInfoCommonRoutines.Info_GetMobjNumForDoomNum(ADoomedNumber);
end;

procedure Info_InitDnLookUp;
begin
  TInfoCommonRoutines.Info_InitDnLookUp;
end;

procedure Info_ShutDownDnLookUp;
begin
  TInfoCommonRoutines.Info_ShutDownDnLookUp;
end;

procedure Info_CheckStates;
begin
  TInfoCommonRoutines.Info_CheckStates;
end;

procedure Info_CheckStatesArgs;
begin
  TInfoCommonRoutines.Info_CheckStatesArgs;
end;

function Info_GetNewState: integer;
begin
  Result := TInfoCommonRoutines.Info_GetNewState;
end;

function Info_GetNewMobjInfo: integer;
begin
  Result := TInfoCommonRoutines.Info_GetNewMobjInfo;
end;

function Info_GetSpriteNumForName(const AName: string): integer;
begin
  Result := TInfoCommonRoutines.Info_GetSpriteNumForName(AName);
end;

function Info_GetSpriteNameForNum(const ASpriteNumber: integer): string;
begin
  Result := TInfoCommonRoutines.Info_GetSpriteNameForNum(ASpriteNumber);
end;

function Info_CheckSpriteNumForName(const AName: string): integer;
begin
  Result := TInfoCommonRoutines.Info_CheckSpriteNumForName(AName);
end;

function Info_GetMobjNumForName(const AName: string): integer;
begin
  Result := TInfoCommonRoutines.Info_GetMobjNumForName(AName);
end;

procedure Info_SetMobjName(const AMobjNo: integer; const AName: string);
begin
  TInfoCommonRoutines.Info_SetMobjName(AMobjNo, AName);
end;

function Info_GetMobjName(const AMobjNo: integer): string;
begin
  Result := TInfoCommonRoutines.Info_GetMobjName(AMobjNo);
end;

function Info_GetMobjName(const AMobjInfo: Pmobjinfo_t): string;
begin
  Result := TInfoCommonRoutines.Info_GetMobjName(AMobjInfo);
end;

procedure Info_ShutDown;
begin
  TInfoCommonRoutines.Info_ShutDown;
end;

function Info_GetInheritance(const AMobjInfo: Pmobjinfo_t): integer;
begin
  Result := TInfoCommonRoutines.Info_GetInheritance(AMobjInfo);
end;

function Info_AddMobjNameAlias(const AAlias: string; const ATarget: string): boolean;
begin
  Result := TInfoCommonRoutines.Info_AddMobjNameAlias(AAlias, ATarget);
end;

function Info_GetStatesForMobjInfo(const AMobjNo: integer): TDNumberList;
begin
  Result := TInfoCommonRoutines.Info_GetStatesForMobjInfo(AMobjNo);
end;

procedure Info_AddStateOwner(const AState: Pstate_t; const AMobjIndex: integer);
begin
  TInfoCommonRoutines.Info_AddStateOwner(AState, AMobjIndex);
end;

procedure Info_InitStateOwners;
begin
  TInfoCommonRoutines.Info_InitStateOwners;
end;

function Info_ResolveMobjType(const AName: string; const AMobjType: PInteger): boolean;
begin
  Result := TInfoCommonRoutines.Info_ResolveMobjType(AName, AMobjType);
end;

procedure Info_SaveActions;
begin
  TInfoCommonRoutines.Info_SaveActions;
end;

function Info_RestoreActions: boolean;
begin
  Result := TInfoCommonRoutines.Info_RestoreActions;
end;

function Info_InfightingGroupToString(const AGroup: integer): string;
begin
  Result := TInfoCommonRoutines.Info_InfightingGroupToString(AGroup);
end;

function Info_InfightingGroupToInt(const AText: string): integer;
begin
  Result := TInfoCommonRoutines.Info_InfightingGroupToInt(AText);
end;

function Info_ProjectileGroupToString(const AGroup: integer): string;
begin
  Result := TInfoCommonRoutines.Info_ProjectileGroupToString(AGroup);
end;

function Info_ProjectileGroupToInt(const AText: string): integer;
begin
  Result := TInfoCommonRoutines.Info_ProjectileGroupToInt(AText);
end;

function Info_SplashGroupToString(const AGroup: integer): string;
begin
  Result := TInfoCommonRoutines.Info_SplashGroupToString(AGroup);
end;

function Info_SplashGroupToInt(const AText: string): integer;
begin
  Result := TInfoCommonRoutines.Info_SplashGroupToInt(AText);
end;

//==============================================================================
//
// Info_ConfigureThings
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_ConfigureThings(const AThings: IEngineInfoThings);
begin
  things_service := AThings;
end;

//==============================================================================
//
// Info_ConfigureStates
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_ConfigureStates(const AStates: IEngineInfoStates);
begin
  states_service := AStates;
end;

//==============================================================================
//
// Info_ConfigureGroups
//
//==============================================================================
class procedure TInfoCommonRoutines.Info_ConfigureGroups(const AGroups: IEngineInfoGroups);
begin
  groups_service := AGroups;
end;

//==============================================================================
//
// Info_Things
//
//==============================================================================
class function TInfoCommonRoutines.Info_Things: IEngineInfoThings;
begin
  if not Assigned(things_service) then
    I_Error('Info_Things(): the info tables are not configured (ComposeEngine was not called)');
  result := things_service;
end;

//==============================================================================
//
// Info_States
//
//==============================================================================
class function TInfoCommonRoutines.Info_States: IEngineInfoStates;
begin
  if not Assigned(states_service) then
    I_Error('Info_States(): the info tables are not configured (ComposeEngine was not called)');
  result := states_service;
end;

//==============================================================================
//
// Info_Groups
//
//==============================================================================
class function TInfoCommonRoutines.Info_Groups: IEngineInfoGroups;
begin
  if not Assigned(groups_service) then
    I_Error('Info_Groups(): the info tables are not configured (ComposeEngine was not called)');
  result := groups_service;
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
  if Assigned(things_service) then
    things_service.ShutDown;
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
  for LIndex := 0 to numstates - 1 do
    TCommonStateParamActions.P_CheckStateArgs(@states[LIndex]);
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
  if numstates >= numrealstates then
  begin
    realloc(pointer(states), numrealstates * SizeOf(state_t), (numrealstates + ST_GROWSTEP) * SizeOf(state_t));
    TDelphiRoutines.ZeroMemory(@states[numrealstates], ST_GROWSTEP * SizeOf(state_t));
    numrealstates := numrealstates + ST_GROWSTEP;
  end;
  states[numstates].sprite := Ord(SPR_NULL);
  states[numstates].tics := -1;
  states[numstates].tics2 := -1;
  states[numstates].nextstate := statenum_t(numstates);
  result := numstates;
  inc(numstates);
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
  if nummobjtypes >= numrealmobjtypes then
  begin
    realloc(pointer(mobjinfo), numrealmobjtypes * SizeOf(mobjinfo_t), (numrealmobjtypes + MI_GROWSTEP) * SizeOf(mobjinfo_t));
    TDelphiRoutines.ZeroMemory(@mobjinfo[numrealmobjtypes], MI_GROWSTEP * SizeOf(mobjinfo_t));
    numrealmobjtypes := numrealmobjtypes + MI_GROWSTEP;
  end;
{$IFDEF STRIFE}
  mobjinfo[nummobjtypes].name2 := '';
{$ENDIF}
  mobjinfo[nummobjtypes].inheritsfrom := -1; // Set to -1
  mobjinfo[nummobjtypes].doomednum := -1; // Set to -1
  mobjinfo[nummobjtypes].pushfactor := DEFPUSHFACTOR;
  mobjinfo[nummobjtypes].friction := ORIG_FRICTION;
  mobjinfo[nummobjtypes].scale := FRACUNIT;
  mobjinfo[nummobjtypes].gravity := FRACUNIT;
  mobjinfo[nummobjtypes].infighting_group := IG_DEFAULT;
  mobjinfo[nummobjtypes].projectile_group := PG_DEFAULT;
  mobjinfo[nummobjtypes].splash_group := SG_DEFAULT;
  result := nummobjtypes;
  inc(nummobjtypes);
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
  if TInfoSpriteNames.TryParseIndex(AName, numsprites, result) then
    exit;

  if not TInfoSpriteNames.TryCode(AName, LCode) then
    I_Error('Info_GetSpriteNumForName(): Sprite name "%s" must have 4 characters', [AName]);

  for LIndex := 0 to numsprites - 1 do
    if sprnames[LIndex] = LCode then
    begin
      result := LIndex;
      exit;
    end;

  result := numsprites;

  sprnames[numsprites] := LCode;
  inc(numsprites);
  realloc(pointer(sprnames), numsprites * 4, (numsprites + 1) * 4);
  sprnames[numsprites] := 0;
end;

//==============================================================================
//
// Info_GetSpriteNameForNum
//
//==============================================================================
class function TInfoCommonRoutines.Info_GetSpriteNameForNum(const ASpriteNumber: integer): string;
begin
  result := '';
  if (ASpriteNumber < 0) or (ASpriteNumber >= numsprites) then
    exit;

  result := TInfoSpriteNames.NameOfCode(sprnames[ASpriteNumber]);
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
  if TInfoSpriteNames.TryParseIndex(AName, numsprites, result) then
    exit;

  if not TInfoSpriteNames.TryCode(AName, LCode) then
    I_Error('Info_CheckSpriteNumForName(): Sprite name "%s" must have 4 characters', [AName]);

  for LIndex := 0 to numsprites - 1 do
    if sprnames[LIndex] = LCode then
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
    mobjinfo[AMobjNo].name[LIndex] := AnsiChar(AName[LIndex + 1]);
  for LIndex := LNameLength to MOBJINFONAMESIZE - 1 do
    mobjinfo[AMobjNo].name[LIndex] := #0;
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
  LCurrent := @mobjinfo[AMobjNo].name[0];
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
  for LIndex := 0 to numstates - 1 do
  begin
    if Assigned(states[LIndex].params) then
      FreeAndNil(states[LIndex].params);
    if Assigned(states[LIndex].owners) then
      FreeAndNil(states[LIndex].owners);
    if Assigned(states[LIndex].dlights) then
      FreeAndNil(states[LIndex].dlights);
{$IFDEF OPENGL}
    if Assigned(states[LIndex].models) then
      FreeAndNil(states[LIndex].models);
{$ENDIF}
    if Assigned(states[LIndex].voxels) then
      FreeAndNil(states[LIndex].voxels);
  end;

  memfree(pointer(states), numrealstates * SizeOf(state_t));
  memfree(pointer(mobjinfo), numrealmobjtypes * SizeOf(mobjinfo_t));
  memfree(pointer(sprnames), (numsprites + 1) * 4);
end;

//==============================================================================
//
// Info_GetInheritance
//
//==============================================================================
class function TInfoCommonRoutines.Info_GetInheritance(const AMobjInfo: Pmobjinfo_t): integer;
begin
  result := Info_Things.RootOf((NativeInt(AMobjInfo) - NativeInt(@mobjinfo[0])) div SizeOf(mobjinfo_t));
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
  if (AMobjIndex < 0) or (AMobjIndex >= nummobjtypes) then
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
  for LIndex := 0 to nummobjtypes - 1 do
  begin
    LNumbers := Info_GetStatesForMobjInfo(LIndex);
    for LOther := 0 to LNumbers.Count - 1 do
      Info_AddStateOwner(@states[LNumbers.Numbers[LOther]], LIndex);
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

var
  save_actions: array[0..Ord(DO_NUMSTATES) - 1] of actionf_t;
  actions_saved: boolean = false;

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
    save_actions[LIndex] := states[LIndex].action;
  actions_saved := true;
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
  result := actions_saved;
  if not result then
    exit;

  for LIndex := 0 to Ord(DO_NUMSTATES) - 1 do
    states[LIndex].action := save_actions[LIndex];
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

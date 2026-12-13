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

unit deh_base;

{$I Doom32.inc}

interface

uses
  d_delphi,
  d_think,
  DelphiDoom.Actions.Intf,
  DelphiDoom.TableExport.Intf,
  DelphiDoom.TableExport.Saver.Intf,
  DelphiDoom.Engine.Dehacked.Intf;

//==============================================================================
//
// DEH_ConfigureApplier
//
// What reads a patch and applies it to the tables of the game (the class of the
// game, with the parser of IdTech1\Dehacked): ComposeEngine gives it
//
//==============================================================================
procedure DEH_ConfigureApplier(const AApplier: IEngineDehackedApplier);

//==============================================================================
//
// DEH_ConfigureExport
//
// The writers of the current tables (patch, ACTORDEF, WEAPONDEF, owners of the
// states and CSV): ComposeEngine gives them
//
//==============================================================================
procedure DEH_ConfigureExport(const ADeh: IExportDehWriter; const ACsv: IExportCsvWriter;
  const AActorDef: IExportActorDefWriter; const AWeaponDef: IExportWeaponDefWriter;
  const AOwners: IExportStateOwnersWriter; const ASaver: ITableExportSaver);

//==============================================================================
//
// DEH_CurrentSettings
//
//==============================================================================
function DEH_CurrentSettings: TDStringList;

//==============================================================================
//
// DEH_ActorDeclaration
//
//==============================================================================
function DEH_ActorDeclaration(const AIndex: integer): string;
//==============================================================================
//
// DEH_ParseText
//
//==============================================================================
procedure DEH_ParseText(const ADehText: string);

//==============================================================================
//
// DEH_ParseLumpName
//
//==============================================================================
function DEH_ParseLumpName(const ALumpName: string): boolean;

//==============================================================================
//
// DEH_ParseLumpNames
//
//==============================================================================
function DEH_ParseLumpNames(const ALumpName: string): boolean;

//==============================================================================
//
// DEH_ParseLumpNum
//
//==============================================================================
procedure DEH_ParseLumpNum(const ALump: integer);

//==============================================================================
//
// DEH_ParseFile
//
//==============================================================================
procedure DEH_ParseFile(const AFileName: string);

//==============================================================================
//
// DEH_StringToCString
//
//==============================================================================

//==============================================================================
//
// DEH_CStringToString
//
//==============================================================================
function DEH_CStringToString(const AText: string): string;

//==============================================================================
//
// DEH_StringValue
//
//==============================================================================
function DEH_StringValue(const AText: string): string;

//==============================================================================
//
// DEH_PrintCurrentSettings
//
//==============================================================================
procedure DEH_PrintCurrentSettings;

//==============================================================================
//
// DEH_SaveCurrentSettings
//
//==============================================================================
procedure DEH_SaveCurrentSettings(const AFileName: string);

//==============================================================================
//
// DEH_CurrentActordef
//
//==============================================================================
function DEH_CurrentActordef: string;

//==============================================================================
//
// DEH_PrintActordef
//
//==============================================================================
procedure DEH_PrintActordef;

//==============================================================================
//
// DEH_SaveActordef
//
//==============================================================================
procedure DEH_SaveActordef(const AFileName: string);

//==============================================================================
//
// DEH_CurrentWeapondef
//
//==============================================================================
function DEH_CurrentWeapondef: string;

//==============================================================================
//
// DEH_PrintWeapondef
//
//==============================================================================
procedure DEH_PrintWeapondef;

//==============================================================================
//
// DEH_SaveWeapondef
//
//==============================================================================
procedure DEH_SaveWeapondef(const AFileName: string);

//==============================================================================
//
// DEH_CurrentStateOwners
//
//==============================================================================
function DEH_CurrentStateOwners: string;

//==============================================================================
//
// DEH_PrintStateOwners
//
//==============================================================================
procedure DEH_PrintStateOwners;

//==============================================================================
//
// DEH_SaveStateOwners
//
//==============================================================================
procedure DEH_SaveStateOwners(const AFileName: string);

//==============================================================================
//
// DEH_PrintActions
//
//==============================================================================
procedure DEH_PrintActions;

//==============================================================================
//
// DEH_MobjInfoCSV
//
//==============================================================================
function DEH_MobjInfoCSV: TDStringList;

//==============================================================================
//
// DEH_SaveMobjInfoCSV
//
//==============================================================================
procedure DEH_SaveMobjInfoCSV(const AFileName: string);

//==============================================================================
//
// DEH_StatesCSV
//
//==============================================================================
function DEH_StatesCSV: TDStringList;

//==============================================================================
//
// DEH_SaveStatesCSV
//
//==============================================================================
procedure DEH_SaveStatesCSV(const AFileName: string);

//==============================================================================
//
// DEH_SpritesCSV
//
//==============================================================================
function DEH_SpritesCSV: TDStringList;

//==============================================================================
//
// DEH_SaveSpritesCSV
//
//==============================================================================
procedure DEH_SaveSpritesCSV(const AFileName: string);

//==============================================================================
//
// DEH_ActionName
//
//==============================================================================
function DEH_ActionName(AAction: actionf_t): string;

//==============================================================================
//
// DEH_ConfigureActions
//
//==============================================================================
procedure DEH_ConfigureActions(const ARegistry: IActionRegistry);

//==============================================================================
//
// DEH_AddNullAction
//
//==============================================================================
procedure DEH_AddNullAction;

//==============================================================================
//
// DEH_ActionCount
//
//==============================================================================
function DEH_ActionCount: integer;

//==============================================================================
//
// DEH_ActionProc
//
//==============================================================================
function DEH_ActionProc(const AIndex: integer): actionf_p1;

//==============================================================================
//
// DEH_ActionDeclaration
//
//==============================================================================
function DEH_ActionDeclaration(const AIndex: integer): string;

//==============================================================================
//
// DEH_ActionEntry
//
//==============================================================================
function DEH_ActionEntry(const AAction: actionf_t; var AEntry: TActionEntry): boolean;

//==============================================================================
//
// DEH_SearchActionFromHash
//
//==============================================================================
function DEH_SearchActionFromHash(const AActionName: string): integer;

//==============================================================================
//
// DEH_FindActionByName
//
//==============================================================================
function DEH_FindActionByName(const AName: string): integer;

//==============================================================================
//
// DEH_AmmoType
//
//==============================================================================
function DEH_AmmoType(const AText: string): integer;

//==============================================================================
//
// DEH_WeaponType
//
//==============================================================================
function DEH_WeaponType(const AText: string): integer;

//==============================================================================
//
// DEH_AddAction
//
//==============================================================================
procedure DEH_AddAction(const AHandler: actionf_p1; const ADeclaration: string); overload;

//==============================================================================
//
// DEH_AddAction
//
//==============================================================================
procedure DEH_AddAction(const AHandler: actionf_p1; const ADeclaration: string; const ADefaultArgs: array of integer); overload;

{$IFDEF  HEXEN}

//==============================================================================
//
// DEH_PlayerClass
//
//==============================================================================
function DEH_PlayerClass(const AText: string): integer;
{$ENDIF}

type
  /// <summary>
  ///   The DEHACKED routines of the engine (patches, export, actions), as static methods
  ///   (issue #266): same unit, no virtual call and no interface. The old names stay as one line delegates
  /// </summary>
  TDehBaseRoutines = class sealed
  strict private
    /// <summary>
    ///   The configured registry of the actions; I_Error without configuration
    /// </summary>
    class function DEH_ActionRegistry: IActionRegistry; static;
    /// <summary>
    ///   A new list with the given lines
    /// </summary>
    class function LinesToList(const ALines: TArray<string>): TDStringList; static;
    /// <summary>
    ///   The lines of the list
    /// </summary>
    class function ListToLines(const AList: TDStringList): TArray<string>; static;
    /// <summary>
    ///   The configured saver of the exports; I_Error without configuration
    /// </summary>
    class function DEH_Saver: ITableExportSaver; static;
    /// <summary>
    ///   The lines of the current DEHACKED settings
    /// </summary>
    class function DEH_SettingsLines: TArray<string>; static;
    /// <summary>
    ///   The lines of the CSV of the things
    /// </summary>
    class function DEH_MobjInfoLines: TArray<string>; static;
    /// <summary>
    ///   The lines of the CSV of the states
    /// </summary>
    class function DEH_StatesLines: TArray<string>; static;
    /// <summary>
    ///   The lines of the CSV of the sprites
    /// </summary>
    class function DEH_SpritesLines: TArray<string>; static;
    /// <summary>
    ///   Gives the patch to the class of the game
    /// </summary>
    class procedure DEH_ApplyList(const ALines: TDStringList); static;
  public
    /// <summary>
    ///   Gives what applies a patch to the tables of the game (ComposeEngine)
    /// </summary>
    class procedure DEH_ConfigureApplier(const AApplier: IEngineDehackedApplier); static;
    /// <summary>
    ///   Gives the writers of the current tables (ComposeEngine)
    /// </summary>
    class procedure DEH_ConfigureExport(const ADeh: IExportDehWriter; const ACsv: IExportCsvWriter;
      const AActorDef: IExportActorDefWriter; const AWeaponDef: IExportWeaponDefWriter;
      const AOwners: IExportStateOwnersWriter; const ASaver: ITableExportSaver); static;
    /// <summary>
    ///   The current tables as a DEHACKED patch; the caller frees the list
    /// </summary>
    class function DEH_CurrentSettings: TDStringList; static;
    /// <summary>
    ///   The ACTORDEF declaration of one thing
    /// </summary>
    class function DEH_ActorDeclaration(const AIndex: integer): string; static;
    /// <summary>
    ///   Applies a patch given as text
    /// </summary>
    class procedure DEH_ParseText(const ADehText: string); static;
    /// <summary>
    ///   Applies the patch of the lump; false if there is none
    /// </summary>
    class function DEH_ParseLumpName(const ALumpName: string): boolean; static;
    /// <summary>
    ///   Applies all the lumps and PK3 files with the name; false if there is none
    /// </summary>
    class function DEH_ParseLumpNames(const ALumpName: string): boolean; static;
    /// <summary>
    ///   Applies the patch of the lump number, if not negative
    /// </summary>
    class procedure DEH_ParseLumpNum(const ALump: integer); static;
    /// <summary>
    ///   Applies a patch file, searched in the folders of the patches
    /// </summary>
    class procedure DEH_ParseFile(const AFileName: string); static;
    /// <summary>
    ///   Replaces the C escapes of a text
    /// </summary>
    class function DEH_CStringToString(const AText: string): string; static;
    /// <summary>
    ///   The value of a string of a patch
    /// </summary>
    class function DEH_StringValue(const AText: string): string; static;
    /// <summary>
    ///   Prints the current DEHACKED settings
    /// </summary>
    class procedure DEH_PrintCurrentSettings; static;
    /// <summary>
    ///   Saves the current DEHACKED settings
    /// </summary>
    class procedure DEH_SaveCurrentSettings(const AFileName: string); static;
    /// <summary>
    ///   The current tables as ACTORDEF
    /// </summary>
    class function DEH_CurrentActordef: string; static;
    /// <summary>
    ///   Prints the current ACTORDEF
    /// </summary>
    class procedure DEH_PrintActordef; static;
    /// <summary>
    ///   Saves the current ACTORDEF
    /// </summary>
    class procedure DEH_SaveActordef(const AFileName: string); static;
    /// <summary>
    ///   The current tables as WEAPONDEF
    /// </summary>
    class function DEH_CurrentWeapondef: string; static;
    /// <summary>
    ///   Prints the current WEAPONDEF
    /// </summary>
    class procedure DEH_PrintWeapondef; static;
    /// <summary>
    ///   Saves the current WEAPONDEF
    /// </summary>
    class procedure DEH_SaveWeapondef(const AFileName: string); static;
    /// <summary>
    ///   The owners of the states as text
    /// </summary>
    class function DEH_CurrentStateOwners: string; static;
    /// <summary>
    ///   Prints the owners of the states
    /// </summary>
    class procedure DEH_PrintStateOwners; static;
    /// <summary>
    ///   Saves the owners of the states
    /// </summary>
    class procedure DEH_SaveStateOwners(const AFileName: string); static;
    /// <summary>
    ///   Prints the names of the actions
    /// </summary>
    class procedure DEH_PrintActions; static;
    /// <summary>
    ///   The CSV of the things; the caller frees the list
    /// </summary>
    class function DEH_MobjInfoCSV: TDStringList; static;
    /// <summary>
    ///   Saves the CSV of the things
    /// </summary>
    class procedure DEH_SaveMobjInfoCSV(const AFileName: string); static;
    /// <summary>
    ///   The CSV of the states; the caller frees the list
    /// </summary>
    class function DEH_StatesCSV: TDStringList; static;
    /// <summary>
    ///   Saves the CSV of the states
    /// </summary>
    class procedure DEH_SaveStatesCSV(const AFileName: string); static;
    /// <summary>
    ///   The CSV of the sprites; the caller frees the list
    /// </summary>
    class function DEH_SpritesCSV: TDStringList; static;
    /// <summary>
    ///   Saves the CSV of the sprites
    /// </summary>
    class procedure DEH_SaveSpritesCSV(const AFileName: string); static;
    /// <summary>
    ///   The name of an action
    /// </summary>
    class function DEH_ActionName(AAction: actionf_t): string; static;
    /// <summary>
    ///   Gives the registry of the actions (ComposeEngine)
    /// </summary>
    class procedure DEH_ConfigureActions(const ARegistry: IActionRegistry); static;
    /// <summary>
    ///   Registers the NULL action
    /// </summary>
    class procedure DEH_AddNullAction; static;
    /// <summary>
    ///   The number of the registered actions
    /// </summary>
    class function DEH_ActionCount: integer; static;
    /// <summary>
    ///   The routine of the action at the given index
    /// </summary>
    class function DEH_ActionProc(const AIndex: integer): actionf_p1; static;
    /// <summary>
    ///   The declaration of the action at the given index
    /// </summary>
    class function DEH_ActionDeclaration(const AIndex: integer): string; static;
    /// <summary>
    ///   Finds the entry of an action; false if it is not registered
    /// </summary>
    class function DEH_ActionEntry(const AAction: actionf_t; var AEntry: TActionEntry): boolean; static;
    /// <summary>
    ///   The index of the action with the given name, -1 if there is none
    /// </summary>
    class function DEH_SearchActionFromHash(const AActionName: string): integer; static;
    /// <summary>
    ///   The index of the action with the given name, -1 if there is none
    /// </summary>
    class function DEH_FindActionByName(const AName: string): integer; static;
    /// <summary>
    ///   The ammo type of a number or of a name
    /// </summary>
    class function DEH_AmmoType(const AText: string): integer; static;
    /// <summary>
    ///   The weapon type of a number or of a name
    /// </summary>
    class function DEH_WeaponType(const AText: string): integer; static;
    /// <summary>
    ///   Registers an action with its declaration
    /// </summary>
    class procedure DEH_AddAction(const AHandler: actionf_p1; const ADeclaration: string); overload; static;
    /// <summary>
    ///   Registers an action with its declaration
    /// </summary>
    class procedure DEH_AddAction(const AHandler: actionf_p1; const ADeclaration: string; const ADefaultArgs: array of integer); overload; static;
{$IFDEF  HEXEN}
    /// <summary>
    ///   The player class of a number or of a name
    /// </summary>
    class function DEH_PlayerClass(const AText: string): integer; static;
{$ENDIF}
  end;

implementation

uses
  TypInfo,
  deh_main,
  doomdef,
{$IFDEF DOOM_OR_STRIFE}
  d_items,
{$ENDIF}
  i_system,
  info,
  info_h,
  m_argv,
  sc_states,
  w_folders,
  w_pak,
  w_wad,
  DelphiDoom.Actions.Names,
  DelphiDoom.Dehacked.FileNames,
  DelphiDoom.Dehacked.Text,
  DelphiDoom.Dehacked.TokenName;

var
  // given by ComposeEngine (DEH_ConfigureActions)
  dehactions: IActionRegistry = nil;

procedure DEH_ConfigureApplier(const AApplier: IEngineDehackedApplier);
begin
  TDehBaseRoutines.DEH_ConfigureApplier(AApplier);
end;

procedure DEH_ConfigureExport(
  const ADeh: IExportDehWriter; const ACsv: IExportCsvWriter; const AActorDef: IExportActorDefWriter;
  const AWeaponDef: IExportWeaponDefWriter; const AOwners: IExportStateOwnersWriter; const ASaver: ITableExportSaver);
begin
  TDehBaseRoutines.DEH_ConfigureExport(ADeh, ACsv, AActorDef, AWeaponDef, AOwners, ASaver);
end;

function DEH_CurrentSettings: TDStringList;
begin
  Result := TDehBaseRoutines.DEH_CurrentSettings;
end;

function DEH_ActorDeclaration(const AIndex: integer): string;
begin
  Result := TDehBaseRoutines.DEH_ActorDeclaration(AIndex);
end;

procedure DEH_ParseText(const ADehText: string);
begin
  TDehBaseRoutines.DEH_ParseText(ADehText);
end;

function DEH_ParseLumpName(const ALumpName: string): boolean;
begin
  Result := TDehBaseRoutines.DEH_ParseLumpName(ALumpName);
end;

function DEH_ParseLumpNames(const ALumpName: string): boolean;
begin
  Result := TDehBaseRoutines.DEH_ParseLumpNames(ALumpName);
end;

procedure DEH_ParseLumpNum(const ALump: integer);
begin
  TDehBaseRoutines.DEH_ParseLumpNum(ALump);
end;

procedure DEH_ParseFile(const AFileName: string);
begin
  TDehBaseRoutines.DEH_ParseFile(AFileName);
end;

function DEH_CStringToString(const AText: string): string;
begin
  Result := TDehBaseRoutines.DEH_CStringToString(AText);
end;

function DEH_StringValue(const AText: string): string;
begin
  Result := TDehBaseRoutines.DEH_StringValue(AText);
end;

procedure DEH_PrintCurrentSettings;
begin
  TDehBaseRoutines.DEH_PrintCurrentSettings;
end;

procedure DEH_SaveCurrentSettings(const AFileName: string);
begin
  TDehBaseRoutines.DEH_SaveCurrentSettings(AFileName);
end;

function DEH_CurrentActordef: string;
begin
  Result := TDehBaseRoutines.DEH_CurrentActordef;
end;

procedure DEH_PrintActordef;
begin
  TDehBaseRoutines.DEH_PrintActordef;
end;

procedure DEH_SaveActordef(const AFileName: string);
begin
  TDehBaseRoutines.DEH_SaveActordef(AFileName);
end;

function DEH_CurrentWeapondef: string;
begin
  Result := TDehBaseRoutines.DEH_CurrentWeapondef;
end;

procedure DEH_PrintWeapondef;
begin
  TDehBaseRoutines.DEH_PrintWeapondef;
end;

procedure DEH_SaveWeapondef(const AFileName: string);
begin
  TDehBaseRoutines.DEH_SaveWeapondef(AFileName);
end;

function DEH_CurrentStateOwners: string;
begin
  Result := TDehBaseRoutines.DEH_CurrentStateOwners;
end;

procedure DEH_PrintStateOwners;
begin
  TDehBaseRoutines.DEH_PrintStateOwners;
end;

procedure DEH_SaveStateOwners(const AFileName: string);
begin
  TDehBaseRoutines.DEH_SaveStateOwners(AFileName);
end;

procedure DEH_PrintActions;
begin
  TDehBaseRoutines.DEH_PrintActions;
end;

function DEH_MobjInfoCSV: TDStringList;
begin
  Result := TDehBaseRoutines.DEH_MobjInfoCSV;
end;

procedure DEH_SaveMobjInfoCSV(const AFileName: string);
begin
  TDehBaseRoutines.DEH_SaveMobjInfoCSV(AFileName);
end;

function DEH_StatesCSV: TDStringList;
begin
  Result := TDehBaseRoutines.DEH_StatesCSV;
end;

procedure DEH_SaveStatesCSV(const AFileName: string);
begin
  TDehBaseRoutines.DEH_SaveStatesCSV(AFileName);
end;

function DEH_SpritesCSV: TDStringList;
begin
  Result := TDehBaseRoutines.DEH_SpritesCSV;
end;

procedure DEH_SaveSpritesCSV(const AFileName: string);
begin
  TDehBaseRoutines.DEH_SaveSpritesCSV(AFileName);
end;

function DEH_ActionName(AAction: actionf_t): string;
begin
  Result := TDehBaseRoutines.DEH_ActionName(AAction);
end;

procedure DEH_ConfigureActions(const ARegistry: IActionRegistry);
begin
  TDehBaseRoutines.DEH_ConfigureActions(ARegistry);
end;

procedure DEH_AddNullAction;
begin
  TDehBaseRoutines.DEH_AddNullAction;
end;

function DEH_ActionCount: integer;
begin
  Result := TDehBaseRoutines.DEH_ActionCount;
end;

function DEH_ActionProc(const AIndex: integer): actionf_p1;
begin
  Result := TDehBaseRoutines.DEH_ActionProc(AIndex);
end;

function DEH_ActionDeclaration(const AIndex: integer): string;
begin
  Result := TDehBaseRoutines.DEH_ActionDeclaration(AIndex);
end;

function DEH_ActionEntry(const AAction: actionf_t; var AEntry: TActionEntry): boolean;
begin
  Result := TDehBaseRoutines.DEH_ActionEntry(AAction, AEntry);
end;

function DEH_SearchActionFromHash(const AActionName: string): integer;
begin
  Result := TDehBaseRoutines.DEH_SearchActionFromHash(AActionName);
end;

function DEH_FindActionByName(const AName: string): integer;
begin
  Result := TDehBaseRoutines.DEH_FindActionByName(AName);
end;

function DEH_AmmoType(const AText: string): integer;
begin
  Result := TDehBaseRoutines.DEH_AmmoType(AText);
end;

function DEH_WeaponType(const AText: string): integer;
begin
  Result := TDehBaseRoutines.DEH_WeaponType(AText);
end;

procedure DEH_AddAction(const AHandler: actionf_p1; const ADeclaration: string);
begin
  TDehBaseRoutines.DEH_AddAction(AHandler, ADeclaration);
end;

procedure DEH_AddAction(const AHandler: actionf_p1; const ADeclaration: string; const ADefaultArgs: array of integer);
begin
  TDehBaseRoutines.DEH_AddAction(AHandler, ADeclaration, ADefaultArgs);
end;

{$IFDEF  HEXEN}
function DEH_PlayerClass(const AText: string): integer;
begin
  Result := TDehBaseRoutines.DEH_PlayerClass(AText);
end;

{$ENDIF}
//==============================================================================
//
// DEH_ActionRegistry
//
//==============================================================================
class function TDehBaseRoutines.DEH_ActionRegistry: IActionRegistry;
begin
  if not Assigned(dehactions) then
    I_Error('DEH_ActionRegistry(): the registry of the actions is not configured');
  Result := dehactions;
end;

//==============================================================================
//
// DEH_ConfigureActions
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_ConfigureActions(const ARegistry: IActionRegistry);
begin
  dehactions := ARegistry;
end;

var
  // given by ComposeEngine (DEH_ConfigureApplier)
  dehapplier: IEngineDehackedApplier = nil;

//==============================================================================
//
// DEH_ConfigureApplier
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_ConfigureApplier(const AApplier: IEngineDehackedApplier);
begin
  dehapplier := AApplier;
end;

var
  GDehWriter: IExportDehWriter;
  GCsvWriter: IExportCsvWriter;
  GActorDefWriter: IExportActorDefWriter;
  GWeaponDefWriter: IExportWeaponDefWriter;
  GOwnersWriter: IExportStateOwnersWriter;
  GSaver: ITableExportSaver;

//==============================================================================
//
// DEH_ConfigureExport
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_ConfigureExport(const ADeh: IExportDehWriter; const ACsv: IExportCsvWriter;
  const AActorDef: IExportActorDefWriter; const AWeaponDef: IExportWeaponDefWriter;
  const AOwners: IExportStateOwnersWriter; const ASaver: ITableExportSaver);
begin
  GSaver := ASaver;
  GDehWriter := ADeh;
  GCsvWriter := ACsv;
  GActorDefWriter := AActorDef;
  GWeaponDefWriter := AWeaponDef;
  GOwnersWriter := AOwners;
end;

//==============================================================================
//
// LinesToList
//
//==============================================================================
class function TDehBaseRoutines.LinesToList(const ALines: TArray<string>): TDStringList;
var
  LIndex: integer;
begin
  result := TDStringList.Create;
  for LIndex := 0 to Length(ALines) - 1 do
    result.Add(ALines[LIndex]);
end;

//==============================================================================
//
// ListToLines
//
//==============================================================================
class function TDehBaseRoutines.ListToLines(const AList: TDStringList): TArray<string>;
var
  LIndex: integer;
begin
  SetLength(result, AList.Count);
  for LIndex := 0 to AList.Count - 1 do
    result[LIndex] := AList.Strings[LIndex];
end;

//==============================================================================
//
// DEH_Saver
//
//==============================================================================
class function TDehBaseRoutines.DEH_Saver: ITableExportSaver;
begin
  if not Assigned(GSaver) then
    I_Error('DEH_Saver(): the export is not configured (ComposeEngine was not called)');
  result := GSaver;
end;

//==============================================================================
//
// DEH_SettingsLines
//
//==============================================================================
class function TDehBaseRoutines.DEH_SettingsLines: TArray<string>;
var
  LLines: TDStringList;
begin
  LLines := TDehBaseRoutines.DEH_CurrentSettings;
  try
    result := ListToLines(LLines);
  finally
    LLines.Free;
  end;
end;

//==============================================================================
//
// DEH_MobjInfoLines
//
//==============================================================================
class function TDehBaseRoutines.DEH_MobjInfoLines: TArray<string>;
var
  LLines: TDStringList;
begin
  LLines := TDehBaseRoutines.DEH_MobjInfoCSV;
  try
    result := ListToLines(LLines);
  finally
    LLines.Free;
  end;
end;

//==============================================================================
//
// DEH_StatesLines
//
//==============================================================================
class function TDehBaseRoutines.DEH_StatesLines: TArray<string>;
var
  LLines: TDStringList;
begin
  LLines := TDehBaseRoutines.DEH_StatesCSV;
  try
    result := ListToLines(LLines);
  finally
    LLines.Free;
  end;
end;

//==============================================================================
//
// DEH_SpritesLines
//
//==============================================================================
class function TDehBaseRoutines.DEH_SpritesLines: TArray<string>;
var
  LLines: TDStringList;
begin
  LLines := TDehBaseRoutines.DEH_SpritesCSV;
  try
    result := ListToLines(LLines);
  finally
    LLines.Free;
  end;
end;

//==============================================================================
//
// DEH_ApplyList
// The patch goes to the class of the game (it was DEH_Parse of deh_main)
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_ApplyList(const ALines: TDStringList);
begin
  if not Assigned(dehapplier) then
    I_Error('DEH_Parse(): the DEHACKED parser is not configured (ComposeEngine was not called)');
  dehapplier.Apply(ListToLines(ALines));
end;

//==============================================================================
//
// DEH_CurrentSettings
//
//==============================================================================
class function TDehBaseRoutines.DEH_CurrentSettings: TDStringList;
begin
  if not Assigned(GDehWriter) then
    I_Error('DEH_CurrentSettings(): the export is not configured (ComposeEngine was not called)');
  TDehMainRoutines.DEH_Init;
  result := LinesToList(GDehWriter.Write);
end;

//==============================================================================
//
// DEH_ActorDeclaration
//
//==============================================================================
class function TDehBaseRoutines.DEH_ActorDeclaration(const AIndex: integer): string;
begin
  if not Assigned(GActorDefWriter) then
    I_Error('DEH_ActorDeclaration(): the export is not configured (ComposeEngine was not called)');
  result := GActorDefWriter.Write(AIndex);
end;

//==============================================================================
//
// DEH_ParseText
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_ParseText(const ADehText: string);
var
  LLines: TDStringList;
begin
  LLines := TDStringList.Create;
  try
    LLines.Text := ADehText;
    DEH_ApplyList(LLines);
  finally
    LLines.Free;
  end;
end;

//==============================================================================
//
// DEH_ParseLumpName
//
//==============================================================================
class function TDehBaseRoutines.DEH_ParseLumpName(const ALumpName: string): boolean;
var
  LLump: integer;
begin
  LLump := TWadRoutines.W_CheckNumForName(ALumpName);
  if LLump >= 0 then
  begin
    DEH_ParseLumpNum(LLump);
    result := true;
  end
  else
    result := false;
end;

//==============================================================================
//
// DEH_ParseLumpNames
//
//==============================================================================
class function TDehBaseRoutines.DEH_ParseLumpNames(const ALumpName: string): boolean;
var
  LIndex: integer;
  LCount: integer;
  LUpperName: string;
begin
  LCount := 0;
  LUpperName := strupper(ALumpName);
  for LIndex := 0 to TWadRoutines.W_NumLumps - 1 do
    if TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(LIndex)) = LUpperName then
    begin
      DEH_ParseText(TWadRoutines.W_TextLumpNum(LIndex));
      inc(LCount);
    end;

  LCount := LCount + TPakRoutines.PAK_StringIterator(ALumpName, DEH_ParseText);
  LCount := LCount + TPakRoutines.PAK_StringIterator(ALumpName + '.DEH', DEH_ParseText);
  LCount := LCount + TPakRoutines.PAK_StringIterator(ALumpName + '.BEX', DEH_ParseText);

  result := LCount > 0;
end;

//==============================================================================
//
// DEH_ParseLumpNum
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_ParseLumpNum(const ALump: integer);
begin
  if ALump < 0 then
    exit;

  DEH_ParseText(TWadRoutines.W_TextLumpNum(ALump));
end;

//==============================================================================
//
// DEH_ParseFile
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_ParseFile(const AFileName: string);
var
  LFoundName: string;
  LFileNames: TDStringList;
  LLines: TDStringList;
  LIndex: integer;
  LDone: boolean;
  LStream: TPakStream;
  LCandidates: TArray<string>;
begin
  if AFileName = '' then
  begin
    I_Warning('DEH_ParseFile(): Please specify the dehacked file to parse'#13#10);
    exit;
  end;

  LFileNames := TDStringList.Create;
  LLines := TDStringList.Create;
  try
    LCandidates := TDehackedFileNames.Candidates(AFileName,
      function(AName: string): string
      begin
        Result := M_SaveFileName(AName);
      end);
    for LIndex := 0 to Length(LCandidates) - 1 do
      LFileNames.Add(LCandidates[LIndex]);

    LFoundName := '';
    LDone := false;
    for LIndex := 0 to LFileNames.Count - 1 do
    begin
      LStream := TPakStream.Create(LFileNames[LIndex], pm_short, '', FOLDER_DEHACKED);
      LStream.OnBeginBusy := I_BeginDiskBusy;
      if LStream.IOResult = 0 then
        LDone := LLines.LoadFromStream(LStream) and (LStream.IOResult = 0);
      LStream.Free;
      if LDone then
      begin
        LFoundName := LFileNames[LIndex];
        break;
      end;
    end;

    if not LDone then
    begin
      I_Warning('DEH_ParseFile(): %s not found'#13#10, [AFileName]);
      exit;
    end;

    printf(' parsing file %s'#13#10, [LFoundName]);
    DEH_ApplyList(LLines);

  finally
    LLines.Free;
    LFileNames.Free;
  end;
end;

//==============================================================================
//
// DEH_CStringToString
//
//==============================================================================
class function TDehBaseRoutines.DEH_CStringToString(const AText: string): string;
begin
  result := TDehackedText.CStringToString(AText);
end;

//==============================================================================
//
// DEH_StringValue
//
//==============================================================================
class function TDehBaseRoutines.DEH_StringValue(const AText: string): string;
begin
  result := TDehackedText.StringValue(AText);
end;

//==============================================================================
//
// DEH_PrintCurrentSettings
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_PrintCurrentSettings;
var
  LLines: TDSTringList;
  LIndex: integer;
begin
  LLines := DEH_CurrentSettings;
  try
    for LIndex := 0 to LLines.Count - 1 do
      printf('%s'#13#10, [LLines[LIndex]]);
  finally
    LLines.Free;
  end;
end;

//==============================================================================
//
// DEH_SaveCurrentSettings
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_SaveCurrentSettings(const AFileName: string);
begin
  DEH_Saver.SaveLines(AFileName, '.bex', 'Please specify the filename to save current DEHACKED settings'#13#10,
    'DEHACKED settings saved to %s'#13#10, DEH_SettingsLines);
end;

//==============================================================================
//
// DEH_CurrentActordef
//
//==============================================================================
class function TDehBaseRoutines.DEH_CurrentActordef: string;
begin
  if not Assigned(GActorDefWriter) then
    I_Error('DEH_CurrentActordef(): the export is not configured (ComposeEngine was not called)');
  result := GActorDefWriter.WriteAll;
end;

//==============================================================================
//
// DEH_PrintActordef
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_PrintActordef;
var
  LLines: TDSTringList;
  LIndex: integer;
begin
  LLines := TDSTringList.Create;
  try
    LLines.Text := DEH_CurrentActordef;
    for LIndex := 0 to LLines.Count - 1 do
      printf('%s'#13#10, [LLines[LIndex]]);
  finally
    LLines.Free;
  end;
end;

//==============================================================================
//
// DEH_SaveActordef
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_SaveActordef(const AFileName: string);
begin
  DEH_Saver.SaveText(AFileName, '.txt', 'Please specify the filename to save current ACTORDEF settings'#13#10,
    'ACTORDEF settings saved to %s'#13#10, DEH_CurrentActordef);
end;

//==============================================================================
//
// DEH_CurrentWeapondef
//
//==============================================================================
class function TDehBaseRoutines.DEH_CurrentWeapondef: string;
begin
  if not Assigned(GWeaponDefWriter) then
    I_Error('DEH_CurrentWeapondef(): the export is not configured (ComposeEngine was not called)');
  result := GWeaponDefWriter.WriteAll;
end;

//==============================================================================
//
// DEH_PrintWeapondef
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_PrintWeapondef;
var
  LLines: TDSTringList;
  LIndex: integer;
begin
  LLines := TDSTringList.Create;
  try
    LLines.Text := DEH_CurrentWeapondef;
    for LIndex := 0 to LLines.Count - 1 do
      printf('%s'#13#10, [LLines[LIndex]]);
  finally
    LLines.Free;
  end;
end;

//==============================================================================
//
// DEH_SaveWeapondef
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_SaveWeapondef(const AFileName: string);
begin
  DEH_Saver.SaveText(AFileName, '.txt', 'Please specify the filename to save current WEAPONDEF settings'#13#10,
    'WEAPONDEF settings saved to %s'#13#10, DEH_CurrentWeapondef);
end;

//==============================================================================
//
// DEH_CurrentStateOwners
//
//==============================================================================
class function TDehBaseRoutines.DEH_CurrentStateOwners: string;
begin
  if not Assigned(GOwnersWriter) then
    I_Error('DEH_CurrentStateOwners(): the export is not configured (ComposeEngine was not called)');
  result := GOwnersWriter.Write;
end;

//==============================================================================
//
// DEH_PrintStateOwners
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_PrintStateOwners;
var
  LLines: TDSTringList;
  LIndex: integer;
begin
  LLines := TDSTringList.Create;
  try
    LLines.Text := DEH_CurrentStateOwners;
    for LIndex := 0 to LLines.Count - 1 do
      printf('%s'#13#10, [LLines[LIndex]]);
  finally
    LLines.Free;
  end;
end;

//==============================================================================
//
// DEH_SaveStateOwners
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_SaveStateOwners(const AFileName: string);
begin
  DEH_Saver.SaveText(AFileName, '.txt', 'Please specify the filename to save current state owners'#13#10,
    'State owners saved to %s'#13#10, DEH_CurrentStateOwners);
end;

//==============================================================================
//
// DEH_PrintActions
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_PrintActions;
var
  LIndex: integer;
begin
  for LIndex := 0 to DEH_ActionCount - 1 do
    printf('A_%s'#13#10, [DEH_ActionRegistry.Entry(LIndex).Name]);
end;

//==============================================================================
//
// DEH_MobjInfoCSV
//
//==============================================================================
class function TDehBaseRoutines.DEH_MobjInfoCSV: TDStringList;
var
  LSettings: TDStringList;
begin
  TDehMainRoutines.DEH_Init;
  LSettings := DEH_CurrentSettings;
  try
    result := LinesToList(GCsvWriter.MobjInfo(ListToLines(LSettings)));
  finally
    LSettings.Free;
  end;
end;

//==============================================================================
//
// DEH_SaveMobjInfoCSV
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_SaveMobjInfoCSV(const AFileName: string);
begin
  DEH_Saver.SaveLines(AFileName, '.csv', 'Please specify the filename to save current MobjInfo'#13#10,
    'MobjInfo saved to %s'#13#10, DEH_MobjInfoLines);
end;

//==============================================================================
//
// DEH_StatesCSV
//
//==============================================================================
class function TDehBaseRoutines.DEH_StatesCSV: TDStringList;
var
  LSettings: TDStringList;
begin
  TDehMainRoutines.DEH_Init;
  LSettings := DEH_CurrentSettings;
  try
    result := LinesToList(GCsvWriter.States(ListToLines(LSettings)));
  finally
    LSettings.Free;
  end;
end;

//==============================================================================
//
// DEH_SaveStatesCSV
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_SaveStatesCSV(const AFileName: string);
begin
  DEH_Saver.SaveLines(AFileName, '.csv', 'Please specify the filename to save current States'#13#10,
    'States saved to %s'#13#10, DEH_StatesLines);
end;

//==============================================================================
//
// DEH_SpritesCSV
//
//==============================================================================
class function TDehBaseRoutines.DEH_SpritesCSV: TDStringList;
begin
  if not Assigned(GCsvWriter) then
    I_Error('DEH_SpritesCSV(): the export is not configured (ComposeEngine was not called)');
  result := LinesToList(GCsvWriter.Sprites);
end;

//==============================================================================
//
// DEH_SaveSpritesCSV
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_SaveSpritesCSV(const AFileName: string);
begin
  DEH_Saver.SaveLines(AFileName, '.csv', 'Please specify the filename to save current Sprites'#13#10,
    'Sprites saved to %s'#13#10, DEH_SpritesLines);
end;

//==============================================================================
//
// DEH_ActionName
//
//==============================================================================
class function TDehBaseRoutines.DEH_ActionName(AAction: actionf_t): string;
begin
  result := DEH_ActionRegistry.NameOfHandler(@AAction.acp1);
end;

//==============================================================================
//
// DEH_AddNullAction
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_AddNullAction;
begin
  DEH_ActionRegistry.Register('NULL', nil, [], '');
end;

//==============================================================================
//
// DEH_ActionCount
//
//==============================================================================
class function TDehBaseRoutines.DEH_ActionCount: integer;
begin
  result := DEH_ActionRegistry.Count;
end;

//==============================================================================
//
// DEH_ActionProc
//
//==============================================================================
class function TDehBaseRoutines.DEH_ActionProc(const AIndex: integer): actionf_p1;
begin
  result := actionf_p1(DEH_ActionRegistry.Entry(AIndex).Handler);
end;

//==============================================================================
//
// DEH_ActionDeclaration
//
//==============================================================================
class function TDehBaseRoutines.DEH_ActionDeclaration(const AIndex: integer): string;
begin
  result := DEH_ActionRegistry.Entry(AIndex).Declaration;
end;

//==============================================================================
//
// DEH_ActionEntry
//
//==============================================================================
class function TDehBaseRoutines.DEH_ActionEntry(const AAction: actionf_t; var AEntry: TActionEntry): boolean;
var
  LIndex: integer;
begin
  LIndex := DEH_ActionRegistry.IndexOfHandler(@AAction.acp1);
  result := LIndex >= 0;
  if result then
    AEntry := DEH_ActionRegistry.Entry(LIndex);
end;

//==============================================================================
//
// DEH_SearchActionFromHash
//
//==============================================================================
class function TDehBaseRoutines.DEH_SearchActionFromHash(const AActionName: string): integer;
begin
  result := DEH_ActionRegistry.IndexOfName(AActionName);
end;

//==============================================================================
//
// DEH_FindActionByName
//
//==============================================================================
class function TDehBaseRoutines.DEH_FindActionByName(const AName: string): integer;
begin
  result := DEH_ActionRegistry.IndexOfName(AName);
end;

//==============================================================================
//
// DEH_AmmoType
//
//==============================================================================
class function TDehBaseRoutines.DEH_AmmoType(const AText: string): integer;
var
  LToken: string;
begin
  if not Assigned(ammotype_tokens) then
  begin
    result := atoi(AText, -1);
    exit;
  end;

  if StrIsInteger(AText) then
  begin
    result := atoi(AText, -1);
    exit;
  end;

{$IFNDEF HEXEN}
  LToken := TDehackedTokenName.Canonical(AText, 'AM_');
{$ELSE}
  LToken := strupper(AText);
{$ENDIF}

  result := ammotype_tokens.IndexOf(LToken);
end;

//==============================================================================
//
// DEH_WeaponType
//
//==============================================================================
class function TDehBaseRoutines.DEH_WeaponType(const AText: string): integer;
var
  LToken: string;
begin
  if not Assigned(weapontype_tokens) then
  begin
    result := atoi(AText, -1);
    exit;
  end;

  if StrIsInteger(AText) then
  begin
    result := atoi(AText, -1);
    exit;
  end;

  LToken := TDehackedTokenName.Canonical(AText, 'WP_');

  result := weapontype_tokens.IndexOf(LToken);
end;

//==============================================================================
//
// DEH_AddAction
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_AddAction(const AHandler: actionf_p1; const ADeclaration: string);
begin
  try
    DEH_ActionRegistry.Register(TActionNames.FromDeclaration(ADeclaration), @AHandler, [], ADeclaration);
  except
    on E: EActionRegistryException do
      I_Error('DEH_AddAction(): %s', [E.Message]);
  end;
end;

//==============================================================================
//
// DEH_AddAction
//
//==============================================================================
class procedure TDehBaseRoutines.DEH_AddAction(const AHandler: actionf_p1; const ADeclaration: string; const ADefaultArgs: array of integer);
begin
  try
    DEH_ActionRegistry.Register(TActionNames.FromDeclaration(ADeclaration), @AHandler, ADefaultArgs, ADeclaration);
  except
    on E: EActionRegistryException do
      I_Error('DEH_AddAction(): %s', [E.Message]);
  end;
end;

{$IFDEF HEXEN}

//==============================================================================
//
// DEH_PlayerClass
//
//==============================================================================
class function TDehBaseRoutines.DEH_PlayerClass(const AText: string): integer;
var
  LToken: string;
begin
  if not Assigned(playerclass_tokens) then
  begin
    result := atoi(AText, -1);
    exit;
  end;

  if StrIsInteger(AText) then
  begin
    result := atoi(AText, -1);
    exit;
  end;

  LToken := TDehackedTokenName.Canonical(AText, 'PCLASS_');

  result := playerclass_tokens.IndexOf(LToken);
end;
{$ENDIF}

end.

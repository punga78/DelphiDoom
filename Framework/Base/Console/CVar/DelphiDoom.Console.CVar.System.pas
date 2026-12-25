{******************************************************************************}
{                                                                              }
{  DelphiDoom: console library - idTech 4 cvar system                          }
{                                                                              }
{  Port of Doom 3 (id Software, GPL v3): framework\CVarSystem.cpp              }
{  (idCVarSystemLocal, without its commands: see CVar.Commands).               }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Console.CVar.System;

{$I DelphiDoom.Console.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibCVars.Intf, DelphiDoom.IdLib.Text.CmdArgs,
  DelphiDoom.Scanner.IdDict, DelphiDoom.Console.CmdSystem.Types, DelphiDoom.Console.CmdSystem.Intf,
  DelphiDoom.Console.CmdSystem.Completions, DelphiDoom.Console.CVar.Types, DelphiDoom.Console.CVar.Context,
  DelphiDoom.Console.CVar.Variable, DelphiDoom.Console.CVar.Intf;

type
  /// <summary>
  ///   idCVarSystemLocal as an object: the variables (in the order they were made, found by name
  ///   without regard to case), the modified flags, and the line command. It is also the
  ///   reader of values that the command system and the lexer use ("$name"). Use it through the
  ///   interfaces (it counts references).
  /// </summary>
  TCVarSystem = class(TInterfacedObject, ICVarSystem, ICVarReader, IIdLibCVars, ICVarCommand)
  strict private
    FLog: IIdLibLog;
    FContext: TCVarContext;
    FInitialized: Boolean;
    FVariables: TObjectList<TCVar>;
    FIndex: TDictionary<AnsiString, TCVar>;
    FBooleanCompletion: TCmdCompletions;
    FMoveToDict: TIdDict;
    function Key(const AName: AnsiString): AnsiString;
    function FindInternal(const AName: AnsiString): TCVar;
    procedure SetInternal(const AName, AValue: AnsiString; const AFlags: Integer);
    procedure AddVariable(const AVariable: TCVar);
    function LookupBool(const AName: AnsiString): Boolean;
  public
    /// <summary>The log and the session are optional (nil: silent, single player)</summary>
    constructor Create(const ALog: IIdLibLog = nil; const ASession: IConsoleSession = nil);
    destructor Destroy; override;

    // ICVarSystem
    /// <summary>
    /// See ICVarSystem.Init.
    /// </summary>
    procedure Init;
    /// <summary>
    /// See ICVarSystem.Shutdown.
    /// </summary>
    procedure Shutdown;
    /// <summary>
    /// See ICVarSystem.IsInitialized.
    /// </summary>
    function IsInitialized: Boolean;
    /// <summary>
    /// Registers a declaration: merges it into the existing cvar of that name or makes a new one. A
    /// boolean cvar without value completion receives the "0"/"1" completion.
    /// </summary>
    /// <param name="ADefinition">Declaration of the cvar.</param>
    /// <returns>The cvar, owned by the system.</returns>
    function Register(const ADefinition: TCVarDefinition): TCVar;
    /// <summary>
    /// Finds a cvar by name, ignoring case.
    /// </summary>
    /// <returns>The cvar, or nil if there is none.</returns>
    function Find(const AName: AnsiString): TCVar;
    /// <summary>
    /// Sets an existing cvar to the value, or creates a cvar with that value; AFlags are added
    /// without CVAR_STATIC. Setting an existing cvar goes through its value rules (range, cheat
    /// check).
    /// </summary>
    procedure SetCVarString(const AName, AValue: AnsiString; const AFlags: Integer = 0);
    /// <summary>
    /// Sets a cvar to "1" or "0"; see SetCVarString.
    /// </summary>
    procedure SetCVarBool(const AName: AnsiString; const AValue: Boolean; const AFlags: Integer = 0);
    /// <summary>
    /// Sets a cvar from an integer; see SetCVarString.
    /// </summary>
    procedure SetCVarInteger(const AName: AnsiString; const AValue: Integer; const AFlags: Integer = 0);
    /// <summary>
    /// Sets a cvar from a float written with the engine float format; see SetCVarString.
    /// </summary>
    procedure SetCVarFloat(const AName: AnsiString; const AValue: Single; const AFlags: Integer = 0);
    /// <summary>
    /// See ICVarSystem.CommandCompletion.
    /// </summary>
    procedure CommandCompletion(const ACallback: TCmdCompletionCallback);
    /// <summary>
    /// Tokenizes the command string and, if its first word names a cvar that has value completion,
    /// runs that completion with the callback.
    /// </summary>
    procedure ArgCompletion(const ACommandString: AnsiString; const ACallback: TCmdCompletionCallback);
    /// <summary>
    /// See ICVarSystem.SetModifiedFlags.
    /// </summary>
    procedure SetModifiedFlags(const AFlags: Integer);
    /// <summary>
    /// See ICVarSystem.GetModifiedFlags.
    /// </summary>
    function GetModifiedFlags: Integer;
    /// <summary>
    /// See ICVarSystem.ClearModifiedFlags.
    /// </summary>
    procedure ClearModifiedFlags(const AFlags: Integer);
    /// <summary>
    /// Sets every cvar that has one of the flags back to its reset value, forced (read only and
    /// init cvars included).
    /// </summary>
    procedure ResetFlaggedVariables(const AFlags: Integer);
    /// <summary>
    /// Drops the value completion of every cvar that has one of the flags.
    /// </summary>
    procedure RemoveFlaggedAutoCompletion(const AFlags: Integer);
    /// <summary>
    /// Builds one line per cvar with one of the flags, in creation order.
    /// </summary>
    /// <param name="ASetCommand">Command word written at the start of each line, for example
    /// "seta".</param>
    /// <returns>Lines of the form: command name "value", each ended by a line feed.</returns>
    function WriteFlaggedVariables(const AFlags: Integer; const ASetCommand: AnsiString): AnsiString;
    /// <summary>
    /// Copies name and value of every cvar with one of the flags into a dictionary owned by the
    /// system.
    /// </summary>
    /// <returns>The dictionary; the next call empties it, so the caller must not keep it.</returns>
    function MoveCVarsToDict(const AFlags: Integer): TIdDict;
    /// <summary>
    /// Gives every cvar named in the dictionary the value there, as a server update; names with no
    /// cvar are skipped.
    /// </summary>
    procedure SetCVarsFromDict(const ADict: TIdDict);
    /// <summary>
    /// See ICVarSystem.Count.
    /// </summary>
    function Count: Integer;
    /// <summary>
    /// The cvar at the index, in creation order; no range check beyond the list's own.
    /// </summary>
    function Item(const AIndex: Integer): TCVar;
    /// <summary>
    /// Implements cvar_restart: read only and init cvars are kept, cvars made by the user (not
    /// static) are removed, the others go back to the reset value.
    /// </summary>
    procedure Restart;

    // ICVarReader (and IIdLibCVars)
    /// <summary>
    /// The text value of the cvar; an empty string when it does not exist.
    /// </summary>
    function GetCVarString(const AName: AnsiString): AnsiString;
    /// <summary>
    /// The boolean value of the cvar; False when it does not exist.
    /// </summary>
    function GetCVarBool(const AName: AnsiString): Boolean;
    /// <summary>
    /// The integer value of the cvar; 0 when it does not exist.
    /// </summary>
    function GetCVarInteger(const AName: AnsiString): Integer;
    /// <summary>
    /// The float value of the cvar; 0 when it does not exist.
    /// </summary>
    function GetCVarFloat(const AName: AnsiString): Single;

    // ICVarCommand
    /// <summary>
    /// Handles a console line whose first word may be a cvar name. With one word prints the value,
    /// the reset value and the description; with more words sets the value to the rest of the line.
    /// </summary>
    /// <returns>True when the first word is a cvar (the line was handled), False
    /// otherwise.</returns>
    function Command(const AArgs: TIdCmdArgs): Boolean;
  end;

implementation

uses
  DelphiDoom.IdLib.Text.Strings;

{ TCVarSystem }

constructor TCVarSystem.Create(const ALog: IIdLibLog; const ASession: IConsoleSession);
begin
  inherited Create;
  FLog := ALog;
  FContext := TCVarContext.Create(ALog, ASession);
  FContext.BoolLookup := LookupBool;
  FVariables := TObjectList<TCVar>.Create(True);
  FIndex := TDictionary<AnsiString, TCVar>.Create;
  FBooleanCompletion := TCmdCompletions.Create;
  FMoveToDict := TIdDict.Create(ALog);
end;

destructor TCVarSystem.Destroy;
begin
  FMoveToDict.Free;
  FBooleanCompletion.Free;
  FIndex.Free;
  FVariables.Free;
  FContext.Free;
  inherited Destroy;
end;

function TCVarSystem.Key(const AName: AnsiString): AnsiString;
begin
  Result := TIdStrings.ToLower(AName);
end;

function TCVarSystem.FindInternal(const AName: AnsiString): TCVar;
begin
  if not FIndex.TryGetValue(Key(AName), Result) then
    Result := nil;
end;

procedure TCVarSystem.AddVariable(const AVariable: TCVar);
begin
  FVariables.Add(AVariable);
  FIndex.AddOrSetValue(Key(AVariable.Name), AVariable);
end;

function TCVarSystem.LookupBool(const AName: AnsiString): Boolean;
begin
  Result := GetCVarBool(AName);
end;

procedure TCVarSystem.SetInternal(const AName, AValue: AnsiString; const AFlags: Integer);
var
  LVariable: TCVar;
begin
  LVariable := FindInternal(AName);
  if Assigned(LVariable) then
  begin
    LVariable.SetString(AValue);
    LVariable.AddFlags(AFlags and not CVAR_STATIC);
    LVariable.UpdateCheat;
  end
  else
    AddVariable(TCVar.Create(FContext, AName, AValue, AFlags));
end;

procedure TCVarSystem.Init;
begin
  FContext.ModifiedFlags := 0;
  FInitialized := True;
end;

procedure TCVarSystem.Shutdown;
begin
  FIndex.Clear;
  FVariables.Clear;
  FMoveToDict.Clear;
  FInitialized := False;
end;

function TCVarSystem.IsInitialized: Boolean;
begin
  Result := FInitialized;
end;

function TCVarSystem.Register(const ADefinition: TCVarDefinition): TCVar;
var
  LDefinition: TCVarDefinition;
begin
  LDefinition := ADefinition;
  // idCVar( ... ): a boolean variable without completion gets the boolean one
  if not Assigned(LDefinition.ValueCompletion) and ((LDefinition.Flags and CVAR_BOOL) <> 0) then
    LDefinition.ValueCompletion := FBooleanCompletion.CompleteBoolean;
  Result := FindInternal(LDefinition.Name);
  if Assigned(Result) then
    Result.Update(LDefinition)
  else
  begin
    Result := TCVar.Create(FContext, LDefinition);
    AddVariable(Result);
  end;
end;

function TCVarSystem.Find(const AName: AnsiString): TCVar;
begin
  Result := FindInternal(AName);
end;

procedure TCVarSystem.SetCVarString(const AName, AValue: AnsiString; const AFlags: Integer);
begin
  SetInternal(AName, AValue, AFlags);
end;

procedure TCVarSystem.SetCVarBool(const AName: AnsiString; const AValue: Boolean; const AFlags: Integer);
begin
  if AValue then
    SetInternal(AName, '1', AFlags)
  else
    SetInternal(AName, '0', AFlags);
end;

procedure TCVarSystem.SetCVarInteger(const AName: AnsiString; const AValue: Integer; const AFlags: Integer);
begin
  SetInternal(AName, AnsiString(IntToStr(AValue)), AFlags);
end;

procedure TCVarSystem.SetCVarFloat(const AName: AnsiString; const AValue: Single; const AFlags: Integer);
begin
  SetInternal(AName, TIdStrings.FloatToText(AValue), AFlags);
end;

function TCVarSystem.GetCVarString(const AName: AnsiString): AnsiString;
var
  LVariable: TCVar;
begin
  LVariable := FindInternal(AName);
  if Assigned(LVariable) then
    Result := LVariable.GetString
  else
    Result := '';
end;

function TCVarSystem.GetCVarBool(const AName: AnsiString): Boolean;
var
  LVariable: TCVar;
begin
  LVariable := FindInternal(AName);
  Result := Assigned(LVariable) and LVariable.GetBool;
end;

function TCVarSystem.GetCVarInteger(const AName: AnsiString): Integer;
var
  LVariable: TCVar;
begin
  LVariable := FindInternal(AName);
  if Assigned(LVariable) then
    Result := LVariable.GetInteger
  else
    Result := 0;
end;

function TCVarSystem.GetCVarFloat(const AName: AnsiString): Single;
var
  LVariable: TCVar;
begin
  LVariable := FindInternal(AName);
  if Assigned(LVariable) then
    Result := LVariable.GetFloat
  else
    Result := 0.0;
end;

function TCVarSystem.Command(const AArgs: TIdCmdArgs): Boolean;
var
  LVariable: TCVar;
begin
  LVariable := FindInternal(AArgs.Argv(0));
  if not Assigned(LVariable) then
    Exit(False);

  if AArgs.Argc = 1 then
  begin
    // print the variable
    FContext.Print('"' + string(LVariable.Name) + '" is:"' + string(LVariable.GetString) + '"^7 default:"' +
      string(LVariable.ResetString) + '"'#10);
    if Length(LVariable.Description) > 0 then
      FContext.Print('^7' + string(LVariable.Description) + #10);
  end
  else
    // set the value
    LVariable.SetValue(AArgs.Args, False, False);
  Result := True;
end;

procedure TCVarSystem.CommandCompletion(const ACallback: TCmdCompletionCallback);
var
  LIndex: Integer;
begin
  for LIndex := 0 to FVariables.Count - 1 do
    ACallback(FVariables[LIndex].Name);
end;

procedure TCVarSystem.ArgCompletion(const ACommandString: AnsiString; const ACallback: TCmdCompletionCallback);
var
  LArgs: TIdCmdArgs;
  LIndex: Integer;
begin
  LArgs := TIdCmdArgs.Create(Self);
  try
    LArgs.TokenizeString(ACommandString, False);
    for LIndex := 0 to FVariables.Count - 1 do
    begin
      if not Assigned(FVariables[LIndex].ValueCompletion) then
        Continue;
      if TIdStrings.Icmp(LArgs.Argv(0), FVariables[LIndex].Name) = 0 then
      begin
        FVariables[LIndex].ValueCompletion(LArgs, ACallback);
        Break;
      end;
    end;
  finally
    LArgs.Free;
  end;
end;

procedure TCVarSystem.SetModifiedFlags(const AFlags: Integer);
begin
  FContext.SetModifiedFlags(AFlags);
end;

function TCVarSystem.GetModifiedFlags: Integer;
begin
  Result := FContext.ModifiedFlags;
end;

procedure TCVarSystem.ClearModifiedFlags(const AFlags: Integer);
begin
  FContext.ModifiedFlags := FContext.ModifiedFlags and not AFlags;
end;

procedure TCVarSystem.ResetFlaggedVariables(const AFlags: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 0 to FVariables.Count - 1 do
    if (FVariables[LIndex].Flags and AFlags) <> 0 then
      FVariables[LIndex].SetToResetValue(True, True);
end;

procedure TCVarSystem.RemoveFlaggedAutoCompletion(const AFlags: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 0 to FVariables.Count - 1 do
    if (FVariables[LIndex].Flags and AFlags) <> 0 then
      FVariables[LIndex].ClearValueCompletion;
end;

function TCVarSystem.WriteFlaggedVariables(const AFlags: Integer; const ASetCommand: AnsiString): AnsiString;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to FVariables.Count - 1 do
    if (FVariables[LIndex].Flags and AFlags) <> 0 then
      Result := Result + ASetCommand + ' ' + FVariables[LIndex].Name + ' "' + FVariables[LIndex].GetString + '"'#10;
end;

function TCVarSystem.MoveCVarsToDict(const AFlags: Integer): TIdDict;
var
  LIndex: Integer;
begin
  FMoveToDict.Clear;
  for LIndex := 0 to FVariables.Count - 1 do
    if (FVariables[LIndex].Flags and AFlags) <> 0 then
      FMoveToDict.SetValue(FVariables[LIndex].Name, FVariables[LIndex].GetString);
  Result := FMoveToDict;
end;

procedure TCVarSystem.SetCVarsFromDict(const ADict: TIdDict);
var
  LIndex: Integer;
  LKeyValue: TIdKeyValue;
  LVariable: TCVar;
begin
  for LIndex := 0 to ADict.GetNumKeyVals - 1 do
    if ADict.TryGetKeyVal(LIndex, LKeyValue) then
    begin
      LVariable := FindInternal(LKeyValue.Key);
      if Assigned(LVariable) then
        LVariable.ServerSetString(LKeyValue.Value);
    end;
end;

function TCVarSystem.Count: Integer;
begin
  Result := FVariables.Count;
end;

function TCVarSystem.Item(const AIndex: Integer): TCVar;
begin
  Result := FVariables[AIndex];
end;

procedure TCVarSystem.Restart;
var
  LIndex: Integer;
  LVariable: TCVar;
begin
  LIndex := 0;
  while LIndex < FVariables.Count do
  begin
    LVariable := FVariables[LIndex];

    // don't mess with rom values
    if (LVariable.Flags and (CVAR_ROM or CVAR_INIT)) <> 0 then
    begin
      Inc(LIndex);
      Continue;
    end;

    // throw out any variables the user created
    if (LVariable.Flags and CVAR_STATIC) = 0 then
    begin
      FIndex.Remove(Key(LVariable.Name));
      FVariables.Delete(LIndex);
      Continue;
    end;

    LVariable.Reset;
    Inc(LIndex);
  end;
end;

end.

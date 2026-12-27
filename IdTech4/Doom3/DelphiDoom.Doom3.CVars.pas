{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the cvars of the engine               }
{                                                                              }
{  Port of Doom 3 (id Software): names, defaults and flags of the cvars of     }
{  framework\Common.cpp, framework\EventLoop.cpp and framework\FileSystem.cpp  }
{  that the host library reads.                                                }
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
unit DelphiDoom.Doom3.CVars;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.Console.CVar.Intf, DelphiDoom.Console.CVar.Variable, DelphiDoom.Console.CmdSystem.Types,
  DelphiDoom.D3Host.Intf, DelphiDoom.D3Host.Input.Intf;

type
  /// <summary>
  ///   The cvar system as the host library sees it: the contracts of <c>idCommon</c>, of the keys, of the usercmd
  ///   generator and of the event loop over one <c>ICVarSystem</c>. Every value is read by name at each call.
  /// </summary>
  TD3EngineCVars = class(TInterfacedObject, ID3CommonCVars, ID3CommonSettings, ID3CVarServices, ID3CVarValues,
    ID3JournalSettings)
  strict private
    FSystem: ICVarSystem;
    function TryFind(const AName: AnsiString; out AVariable: TCVar): Boolean;
  public
    /// <summary>Over a cvar system</summary>
    constructor Create(const ASystem: ICVarSystem);
    /// <summary>
    ///   Registers the cvars of the engine; the folders of the file system have the given values until the command
    ///   line or a config file changes them
    /// </summary>
    procedure RegisterEngineCVars(const ABasePath, ASavePath: AnsiString);
    { ID3CommonCVars }
    /// <summary><c>cvarSystem->IsInitialized</c></summary>
    function IsInitialized: Boolean;
    /// <summary>The value of a cvar as an integer, 0 if there is none</summary>
    function GetCVarInteger(const AName: AnsiString): Integer;
    /// <summary>The value of a cvar as a boolean, False if there is none</summary>
    function GetCVarBool(const AName: AnsiString): Boolean;
    /// <summary>Sets a cvar, creating it if needed</summary>
    procedure SetCVarBool(const AName: AnsiString; const AValue: Boolean);
    /// <summary>Sets a cvar, creating it if needed</summary>
    procedure SetCVarString(const AName, AValue: AnsiString);
    { ID3CommonSettings }
    /// <summary><c>developer</c></summary>
    function Developer: Boolean;
    /// <summary><c>com_timestampPrints</c></summary>
    function TimestampPrints: Integer;
    /// <summary><c>logFile</c></summary>
    function LogFile: Integer;
    /// <summary><c>logFile</c> to 0</summary>
    procedure DisableLogFile;
    /// <summary><c>logFileName</c></summary>
    function LogFileName: AnsiString;
    { ID3CVarServices }
    /// <summary>The names of the cvars</summary>
    procedure CommandCompletion(const ACallback: TCmdCompletionCallback);
    /// <summary>The values of a cvar</summary>
    procedure ArgCompletion(const ACommandString: AnsiString; const ACallback: TCmdCompletionCallback);
    /// <summary>Marks the flags as modified</summary>
    procedure SetModifiedFlags(const AFlags: Integer);
    /// <summary>The flags of the cvars changed since the last clear</summary>
    function GetModifiedFlags: Integer;
    /// <summary>Forgets the changes with the flags</summary>
    procedure ClearModifiedFlags(const AFlags: Integer);
    /// <summary>Sets a cvar, creating it if needed</summary>
    procedure SetCVarInteger(const AName: AnsiString; const AValue: Integer);
    /// <summary>The text of a cvar, empty if there is none</summary>
    function GetCVarString(const AName: AnsiString): AnsiString;
    { ID3CVarValues }
    /// <summary>The value of a cvar as a float, 0 if there is none</summary>
    function GetFloat(const AName: AnsiString): Single;
    /// <summary>The value of a cvar as an integer, 0 if there is none</summary>
    function GetInteger(const AName: AnsiString): Integer;
    /// <summary>The value of a cvar as a boolean, False if there is none</summary>
    function GetBool(const AName: AnsiString): Boolean;
    { ID3JournalSettings }
    /// <summary><c>com_journal</c></summary>
    function JournalLevel: Integer;
    /// <summary>Sets <c>com_journal</c></summary>
    procedure SetJournalLevel(const ALevel: Integer);
  end;

implementation

uses
  DelphiDoom.Console.CVar.Types, DelphiDoom.D3Host.Input.Types;

constructor TD3EngineCVars.Create(const ASystem: ICVarSystem);
begin
  inherited Create;
  FSystem := ASystem;
end;

procedure TD3EngineCVars.RegisterEngineCVars(const ABasePath, ASavePath: AnsiString);

  procedure Declare(const AName, AValue: AnsiString; const AFlags: Integer);
  begin
    FSystem.Register(TCVarDefinition.Create(AName, AValue, AFlags, ''));
  end;

var
  LDefault: TD3CVarDefault;
begin
  Declare('com_preciseTic', '1', CVAR_BOOL or CVAR_SYSTEM);
  Declare('com_asyncInput', '0', CVAR_BOOL or CVAR_SYSTEM);
  Declare('com_asyncSound', '1', CVAR_INTEGER or CVAR_SYSTEM);
  Declare('developer', '0', CVAR_BOOL or CVAR_SYSTEM or CVAR_NOCHEAT);
  Declare('com_speeds', '0', CVAR_BOOL or CVAR_SYSTEM or CVAR_NOCHEAT);
  Declare('com_timestampPrints', '0', CVAR_SYSTEM);
  Declare('timescale', '1', CVAR_SYSTEM or CVAR_FLOAT);
  Declare('logFile', '0', CVAR_SYSTEM or CVAR_NOCHEAT);
  Declare('logFileName', 'qconsole.log', CVAR_SYSTEM or CVAR_NOCHEAT);
  Declare('com_journal', '0', CVAR_INIT or CVAR_SYSTEM);
  Declare('fs_basepath', ABasePath, CVAR_SYSTEM or CVAR_INIT);
  Declare('fs_savepath', ASavePath, CVAR_SYSTEM or CVAR_INIT);
  Declare('fs_cdpath', '', CVAR_SYSTEM or CVAR_INIT);
  Declare('fs_devpath', '', CVAR_SYSTEM or CVAR_INIT);
  Declare('fs_game', '', CVAR_SYSTEM or CVAR_INIT or CVAR_SERVERINFO);
  Declare('fs_game_base', '', CVAR_SYSTEM or CVAR_INIT or CVAR_SERVERINFO);
  // RenderSystem_init.cpp: read by the particle models of the render world when the game is loaded
  FSystem.Register(TCVarDefinition.Create('r_skipParticles', '0', CVAR_RENDERER or CVAR_INTEGER,
    '1 = skip all particle systems', 0, 1));
  for LDefault in D3_USERCMD_CVARS do
    // the flags of the host library are the bits of the cvar system (CVarSystem.h)
    Declare(LDefault.Name, LDefault.Value, LDefault.Flags);
  // the console (Console.cpp, a build without DEBUG; com_allowConsole of Common.cpp)
  Declare('con_speed', '3', CVAR_SYSTEM);
  Declare('con_notifyTime', '3', CVAR_SYSTEM);
  Declare('con_noPrint', '1', CVAR_BOOL or CVAR_SYSTEM or CVAR_NOCHEAT);
  Declare('com_allowConsole', '0', CVAR_BOOL or CVAR_SYSTEM or CVAR_NOCHEAT);
end;

function TD3EngineCVars.TryFind(const AName: AnsiString; out AVariable: TCVar): Boolean;
begin
  AVariable := FSystem.Find(AName);
  Result := Assigned(AVariable);
end;

function TD3EngineCVars.IsInitialized: Boolean;
begin
  Result := FSystem.IsInitialized;
end;

function TD3EngineCVars.GetCVarInteger(const AName: AnsiString): Integer;
begin
  Result := GetInteger(AName);
end;

function TD3EngineCVars.GetCVarBool(const AName: AnsiString): Boolean;
begin
  Result := GetBool(AName);
end;

procedure TD3EngineCVars.SetCVarBool(const AName: AnsiString; const AValue: Boolean);
begin
  FSystem.SetCVarBool(AName, AValue);
end;

procedure TD3EngineCVars.SetCVarString(const AName, AValue: AnsiString);
begin
  FSystem.SetCVarString(AName, AValue);
end;

function TD3EngineCVars.Developer: Boolean;
begin
  Result := GetBool('developer');
end;

function TD3EngineCVars.TimestampPrints: Integer;
begin
  Result := GetInteger('com_timestampPrints');
end;

function TD3EngineCVars.LogFile: Integer;
begin
  Result := GetInteger('logFile');
end;

procedure TD3EngineCVars.DisableLogFile;
begin
  FSystem.SetCVarBool('logFile', False);
end;

function TD3EngineCVars.LogFileName: AnsiString;
begin
  Result := GetCVarString('logFileName');
end;

procedure TD3EngineCVars.CommandCompletion(const ACallback: TCmdCompletionCallback);
begin
  FSystem.CommandCompletion(ACallback);
end;

procedure TD3EngineCVars.ArgCompletion(const ACommandString: AnsiString; const ACallback: TCmdCompletionCallback);
begin
  FSystem.ArgCompletion(ACommandString, ACallback);
end;

procedure TD3EngineCVars.SetModifiedFlags(const AFlags: Integer);
begin
  FSystem.SetModifiedFlags(AFlags);
end;

function TD3EngineCVars.GetModifiedFlags: Integer;
begin
  Result := FSystem.GetModifiedFlags;
end;

procedure TD3EngineCVars.ClearModifiedFlags(const AFlags: Integer);
begin
  FSystem.ClearModifiedFlags(AFlags);
end;

procedure TD3EngineCVars.SetCVarInteger(const AName: AnsiString; const AValue: Integer);
begin
  FSystem.SetCVarInteger(AName, AValue);
end;

function TD3EngineCVars.GetCVarString(const AName: AnsiString): AnsiString;
var
  LVariable: TCVar;
begin
  Result := '';
  if TryFind(AName, LVariable) then
    Result := LVariable.GetString;
end;

function TD3EngineCVars.GetFloat(const AName: AnsiString): Single;
var
  LVariable: TCVar;
begin
  Result := 0;
  if TryFind(AName, LVariable) then
    Result := LVariable.GetFloat;
end;

function TD3EngineCVars.GetInteger(const AName: AnsiString): Integer;
var
  LVariable: TCVar;
begin
  Result := 0;
  if TryFind(AName, LVariable) then
    Result := LVariable.GetInteger;
end;

function TD3EngineCVars.GetBool(const AName: AnsiString): Boolean;
var
  LVariable: TCVar;
begin
  Result := False;
  if TryFind(AName, LVariable) then
    Result := LVariable.GetBool;
end;

function TD3EngineCVars.JournalLevel: Integer;
begin
  Result := GetInteger('com_journal');
end;

procedure TD3EngineCVars.SetJournalLevel(const ALevel: Integer);
begin
  FSystem.SetCVarInteger('com_journal', ALevel);
end;

end.

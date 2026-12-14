{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the host of the script machine            }
{                                                                              }
{  Port of Doom 3 (id Software): what game\script takes from gameLocal (time,  }
{  msec, realClientTime, random, DPrintf: game\Game_local.cpp), from the cvars }
{  and from the paths of the file system.                                      }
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
unit DelphiDoom.D3Game.ScriptHost;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.DoomScript.Intf, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.ScriptCVars.Intf,
  DelphiDoom.D3Game.ScriptClock.Intf, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   <c>IDoomScriptHost</c> of the game and its <c>ID3ScriptClock</c>. The time is the last one given to
  ///   <c>SetTime</c> (the map runner gives the time of the frame before the entities think, while the game still has
  ///   the old one); the length of a frame and <c>sys.random</c> are the ones of the game, so that scripts and
  ///   entities draw from one generator.
  ///   <para>The machine is built before the game: <c>Attach</c> gives the game, which is not owned.</para>
  /// </summary>
  TD3ScriptHost = class(TInterfacedObject, IDoomScriptHost, ID3ScriptClock, IDoomScriptUnsupportedEvents)
  strict private
    FCVars: ID3ScriptCVars;
    FPrinter: ID3GamePrinter;
    FBasePath: AnsiString;
    FGame: TD3GameLocal;
    FTime: Integer;
    FUnsupported: TDictionary<AnsiString, Boolean>;
  public
    /// <summary>
    ///   <c>ACVars</c> may be nil (every cvar is off). <c>ABasePath</c> is the folder of the OS paths of the scripts;
    ///   empty: an OS path is the relative one.
    /// </summary>
    constructor Create(const ACVars: ID3ScriptCVars; const APrinter: ID3GamePrinter;
      const ABasePath: AnsiString = '');
    /// <summary>Releases the names already warned about</summary>
    destructor Destroy; override;
    /// <summary>A warning the first time a script calls an event that the entity does not answer</summary>
    procedure EventNotSupported(const AEventName, AEntityName: AnsiString);
    /// <summary>The game of the machine (nil to detach)</summary>
    procedure Attach(const AGame: TD3GameLocal);
    /// <summary>gameLocal.time and realClientTime</summary>
    procedure SetTime(const ATime: Integer);
    /// <summary>gameLocal.time</summary>
    function GetTime: Integer;
    /// <summary>gameLocal.msec</summary>
    function GetFrameMsec: Integer;
    /// <summary>gameLocal.realClientTime: without a server it is the time of the game</summary>
    function GetRealClientTime: Integer;
    /// <summary>gameLocal.random.RandomFloat; an error with no game</summary>
    function RandomFloat: Single;
    /// <summary>The base path and the relative one</summary>
    function RelativePathToOSPath(const APath: AnsiString): AnsiString;
    /// <summary>The path without the base path; empty if it is not under it</summary>
    function OSPathToRelativePath(const APath: AnsiString): AnsiString;
    /// <summary>g_debugScript</summary>
    function DebugScript: Boolean;
    /// <summary>developer</summary>
    function Developer: Boolean;
    /// <summary>g_disasm</summary>
    function Disassemble: Boolean;
    /// <summary>idGameLocal::DPrintf: printed only in developer mode</summary>
    procedure DebugPrintf(const AText: string);
  end;

implementation

uses
  DelphiDoom.D3Game.Types;

const
  SNoGame = 'TD3ScriptHost: no game is attached';
  SEventNotSupported = 'script event ''%s'' is not supported (first on entity ''%s'')';

constructor TD3ScriptHost.Create(const ACVars: ID3ScriptCVars; const APrinter: ID3GamePrinter;
  const ABasePath: AnsiString);
begin
  inherited Create;
  FCVars := ACVars;
  FPrinter := APrinter;
  FUnsupported := TDictionary<AnsiString, Boolean>.Create;
  FBasePath := ABasePath;
  if (FBasePath <> '') and not CharInSet(FBasePath[Length(FBasePath)], ['/', '\']) then
    FBasePath := FBasePath + '/';
end;

destructor TD3ScriptHost.Destroy;
begin
  FUnsupported.Free;
  inherited Destroy;
end;

procedure TD3ScriptHost.EventNotSupported(const AEventName, AEntityName: AnsiString);
begin
  if FUnsupported.ContainsKey(AEventName) then
    Exit;
  FUnsupported.Add(AEventName, True);
  FPrinter.Warning(AnsiString(Format(SEventNotSupported, [string(AEventName), string(AEntityName)])));
end;

procedure TD3ScriptHost.Attach(const AGame: TD3GameLocal);
begin
  FGame := AGame;
end;

procedure TD3ScriptHost.SetTime(const ATime: Integer);
begin
  FTime := ATime;
end;

function TD3ScriptHost.GetTime: Integer;
begin
  Result := FTime;
end;

function TD3ScriptHost.GetFrameMsec: Integer;
begin
  if Assigned(FGame) then
    Result := FGame.Msec
  else
    Result := D3_USERCMD_MSEC;
end;

function TD3ScriptHost.GetRealClientTime: Integer;
begin
  Result := FTime;
end;

function TD3ScriptHost.RandomFloat: Single;
begin
  if not Assigned(FGame) then
    raise ED3GameException.Create(SNoGame);
  Result := FGame.RandomFloat;
end;

function TD3ScriptHost.RelativePathToOSPath(const APath: AnsiString): AnsiString;
begin
  Result := FBasePath + APath;
end;

function TD3ScriptHost.OSPathToRelativePath(const APath: AnsiString): AnsiString;
begin
  if SameText(string(Copy(APath, 1, Length(FBasePath))), string(FBasePath)) then
    Result := Copy(APath, Length(FBasePath) + 1, MaxInt)
  else
    Result := '';
end;

function TD3ScriptHost.DebugScript: Boolean;
begin
  Result := Assigned(FCVars) and FCVars.GetDebugScript;
end;

function TD3ScriptHost.Developer: Boolean;
begin
  Result := Assigned(FCVars) and FCVars.GetDeveloper;
end;

function TD3ScriptHost.Disassemble: Boolean;
begin
  Result := Assigned(FCVars) and FCVars.GetDisassemble;
end;

procedure TD3ScriptHost.DebugPrintf(const AText: string);
begin
  if Developer then
    FPrinter.Printf(AnsiString(AText));
end;

end.

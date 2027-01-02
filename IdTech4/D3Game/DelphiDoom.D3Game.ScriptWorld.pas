{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the world the sys events of the scripts   }
{  reach                                                                       }
{                                                                              }
{  Port of Doom 3 (id Software): game\script\Script_Thread.cpp (the use of the }
{  game in Event_GetEntity, Event_Spawn, Event_CopySpawnArgs, Event_OnSignal   }
{  and Event_ClearSignalThread).                                               }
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
unit DelphiDoom.D3Game.ScriptWorld;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Scanner.IdDict, DelphiDoom.DoomScript.Intf, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   <c>IDoomScriptWorld</c> over the game. The machine is built before the game: <c>Attach</c> gives the game,
  ///   which is not owned.
  /// </summary>
  TD3ScriptWorld = class(TInterfacedObject, IDoomScriptWorld)
  strict private
    FPrinter: ID3GamePrinter;
    FGame: TD3GameLocal;
    function Game: TD3GameLocal;
  public
    /// <summary>The printer receives the warnings for what is not ported</summary>
    constructor Create(const APrinter: ID3GamePrinter);
    /// <summary>The game of the machine (nil to detach)</summary>
    procedure Attach(const AGame: TD3GameLocal);
    /// <summary>gameLocal.FindEntity, as a number</summary>
    function FindEntity(const AName: AnsiString): Integer;
    /// <summary>gameLocal.SpawnEntityDef</summary>
    function SpawnEntity(const ASpawnArgs: TIdDict): Integer;
    /// <summary>spawnArgs.Copy( ent->spawnArgs ); a warning for no entity (the original crashes)</summary>
    procedure CopyEntitySpawnArgs(const AEntityNumber: Integer; const ATarget: TIdDict);
    /// <summary>ent->SetSignal( signal, thread, function )</summary>
    procedure SetSignal(const AEntityNumber, ASignal, AThreadNum: Integer; const AFunctionName: AnsiString);
    /// <summary>ent->ClearSignalThread( signal, thread )</summary>
    procedure ClearSignalThread(const AEntityNumber, ASignal, AThreadNum: Integer);
  end;

implementation

uses
  DelphiDoom.D3Game.Types;

const
  SNoGame = 'TD3ScriptWorld: no game is attached';
  SNoEntityToCopy = 'copySpawnArgs: no entity' + #10;

constructor TD3ScriptWorld.Create(const APrinter: ID3GamePrinter);
begin
  inherited Create;
  FPrinter := APrinter;
end;

procedure TD3ScriptWorld.Attach(const AGame: TD3GameLocal);
begin
  FGame := AGame;
end;

function TD3ScriptWorld.Game: TD3GameLocal;
begin
  if not Assigned(FGame) then
    raise ED3GameException.Create(SNoGame);
  Result := FGame;
end;

function TD3ScriptWorld.FindEntity(const AName: AnsiString): Integer;
var
  LEntity: TD3Entity;
begin
  LEntity := Game.FindEntity(AName);
  if Assigned(LEntity) then
    Result := LEntity.EntityNumber
  else
    Result := -1;
end;

function TD3ScriptWorld.SpawnEntity(const ASpawnArgs: TIdDict): Integer;
var
  LEntity: TD3Entity;
begin
  LEntity := nil;
  if Game.SpawnEntityDef(ASpawnArgs, LEntity) and Assigned(LEntity) then
    Result := LEntity.EntityNumber
  else
    Result := -1;
end;

procedure TD3ScriptWorld.CopyEntitySpawnArgs(const AEntityNumber: Integer; const ATarget: TIdDict);
var
  LEntity: TD3Entity;
begin
  LEntity := nil;
  if (AEntityNumber >= 0) and (AEntityNumber < D3_MAX_GENTITIES) then
    LEntity := Game.Entities[AEntityNumber];
  if Assigned(LEntity) then
    ATarget.Copy(LEntity.SpawnArgs)
  else
    FPrinter.Warning(SNoEntityToCopy);
end;

procedure TD3ScriptWorld.SetSignal(const AEntityNumber, ASignal, AThreadNum: Integer;
  const AFunctionName: AnsiString);
var
  LEntity: TD3Entity;
begin
  // the library has ended the thread for a name with no entity
  LEntity := Game.GetEntityByNumber(AEntityNumber);
  if Assigned(LEntity) then
    LEntity.SetSignal(ASignal, AThreadNum, AFunctionName);
end;

procedure TD3ScriptWorld.ClearSignalThread(const AEntityNumber, ASignal, AThreadNum: Integer);
var
  LEntity: TD3Entity;
begin
  LEntity := Game.GetEntityByNumber(AEntityNumber);
  if Assigned(LEntity) then
    LEntity.ClearSignalThread(ASignal, AThreadNum);
end;

end.

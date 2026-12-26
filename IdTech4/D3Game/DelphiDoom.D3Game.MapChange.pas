{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the persistent player info between maps   }
{                                                                              }
{  Port of Doom 3 (id Software): the part of framework\Session.cpp that keeps  }
{  mapSpawnData.persistentPlayerInfo (idSessionLocal::RunGameTic on a "map"    }
{  command, StartNewGame, ExecuteMapChange with SetPersistentPlayerInfo).      }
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
unit DelphiDoom.D3Game.MapChange;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Game.PersistentPlayerInfo.Intf;

type
  /// <summary>
  ///   The session side of <c>persistentPlayerInfo</c>, between the session and the game: it decorates what the game
  ///   asks of the session and the loader of the maps. When the game asks for <c>map name</c> (idTarget_EndLevel) the
  ///   player's info is taken before the map is unloaded, and the next map gives it to its player; <c>devmap</c>
  ///   keeps the info of the last <c>map</c>; a map loaded again (the restart menu: MoveToNewMap with si_map, or
  ///   LoadGame of the autosave) keeps the info it was loaded with; a map loaded for any other reason (the console:
  ///   StartNewGame) starts with none.
  /// </summary>
  TD3MapChange = class(TInterfacedObject, ID3SessionCommandSource, ID3MapLoader, ID3MapReloader)
  strict private
    FCommands: ID3SessionCommandSource;
    FLoader: ID3MapLoader;
    FGame: ID3PersistentPlayerInfo;
    FClientNum: Integer;
    FInfo: TIdDict;
    FCarry: Boolean;
  public
    /// <summary>
    ///   Over the commands of the game, the loader that spawns the player and the persistent info of the game; the
    ///   info is the one of the player of <c>AClientNum</c> (single player: 0)
    /// </summary>
    constructor Create(const ACommands: ID3SessionCommandSource; const ALoader: ID3MapLoader;
      const AGame: ID3PersistentPlayerInfo; const AClientNum: Integer = 0);
    destructor Destroy; override;
    /// <summary>The command of the game; a <c>map</c> takes the info of the player first</summary>
    function GetSessionCommand: AnsiString;
    /// <summary>The info given to the game (or emptied), then the map with its player</summary>
    procedure LoadMap(const AMapName: AnsiString);
    /// <summary>The map with the info it was last given (not emptied), then its player</summary>
    procedure ReloadMap(const AMapName: AnsiString);
    /// <summary>Of the inner loader</summary>
    procedure UnloadMap;
    /// <summary>mapSpawnData.persistentPlayerInfo of the client: what the next map gives to the player</summary>
    property Info: TIdDict read FInfo;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.CmdArgs;

const
  SMapCommand = 'map';
  SDevMapCommand = 'devmap';

constructor TD3MapChange.Create(const ACommands: ID3SessionCommandSource; const ALoader: ID3MapLoader;
  const AGame: ID3PersistentPlayerInfo; const AClientNum: Integer);
begin
  inherited Create;
  if not Assigned(ACommands) then
    raise EArgumentNilException.Create('ACommands');
  if not Assigned(ALoader) then
    raise EArgumentNilException.Create('ALoader');
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  FCommands := ACommands;
  FLoader := ALoader;
  FGame := AGame;
  FClientNum := AClientNum;
  FInfo := TIdDict.Create;
end;

destructor TD3MapChange.Destroy;
begin
  FInfo.Free;
  inherited Destroy;
end;

function TD3MapChange.GetSessionCommand: AnsiString;
var
  LArgs: TIdCmdArgs;
  LVerb: string;
  LHasMap: Boolean;
begin
  Result := FCommands.GetSessionCommand;
  if Result = '' then
    Exit;
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(Result, False);
    LVerb := string(LArgs.Argv(0));
    LHasMap := LArgs.Argv(1) <> '';
  finally
    LArgs.Free;
  end;
  // a map command with no name loads nothing (TD3SessionCommand)
  if not LHasMap then
    Exit;
  if SameText(LVerb, SMapCommand) then
  begin
    // get current player states
    FInfo.Assign(FGame.GetPersistentPlayerInfo(FClientNum));
    FCarry := True;
  end
  else if SameText(LVerb, SDevMapCommand) then
    // the info of the last map command stays
    FCarry := True;
end;

procedure TD3MapChange.LoadMap(const AMapName: AnsiString);
begin
  // StartNewGame clears the info; MoveToNewMap gives it to the next map
  if not FCarry then
    FInfo.Clear;
  FCarry := False;
  FGame.SetPersistentPlayerInfo(FClientNum, FInfo);
  FLoader.LoadMap(AMapName);
end;

procedure TD3MapChange.ReloadMap(const AMapName: AnsiString);
begin
  // MoveToNewMap does not clear mapSpawnData.persistentPlayerInfo
  FCarry := True;
  LoadMap(AMapName);
end;

procedure TD3MapChange.UnloadMap;
begin
  FLoader.UnloadMap;
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - loading, running and closing a map        }
{                                                                              }
{  Port of Doom 3 (id Software): game\Game_local.cpp (LoadMap, InitFromNewMap, }
{  the order of MapShutdown) and the render world of the map (loaded as the    }
{  session does). The PVS, restart and saved games are not ported.             }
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
unit DelphiDoom.D3Game.MapRunner;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.MapFile.Map, DelphiDoom.MapFile.Intf, DelphiDoom.D3Host.Session.Intf,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.MapCollision.Intf,
  DelphiDoom.D3Game.MapScript.Intf, DelphiDoom.D3Game.ScriptClock.Intf;

type
  /// <summary>
  ///   The game of a session of D3Host: <c>LoadMap</c> reads the .map file and its collision models, empties the
  ///   table of the game and populates it; <c>RunFrame</c> runs a frame; <c>UnloadMap</c> takes everything of the
  ///   map away.
  ///   <para>The game, with its class system, script bridge and clip, is built once by the composition root and
  ///   serves one map after another: the runner owns only the map file. Free the runner before the game, and call
  ///   <c>UnloadMap</c> first (the destructor does not touch the game).</para>
  /// </summary>
  TD3MapRunner = class(TInterfacedObject, ID3MapLoader, ID3GameRunner, ID3SessionCommandSource)
  strict private
    FGame: TD3GameLocal;
    FReader: IMapFileReader;
    FCollision: ID3MapCollision;
    FScript: ID3MapScript;
    FClock: ID3ScriptClock;
    FClip: TD3Clip;
    FMap: TMapFile;
    FLoaded: Boolean;
    procedure SetClock(const ATime: Integer);
    procedure Populate;
    procedure ReleaseMap;
  public
    /// <summary>
    ///   Over a game that is not owned. <c>ACollision</c> may be nil only for a game with no clip; <c>AScript</c>
    ///   and <c>AClock</c> may be nil for a game with no script machine.
    /// </summary>
    constructor Create(const AGame: TD3GameLocal; const AReader: IMapFileReader; const ACollision: ID3MapCollision;
      const AScript: ID3MapScript; const AClock: ID3ScriptClock);
    destructor Destroy; override;
    /// <summary>
    ///   <c>idGameLocal::InitFromNewMap</c>: unloads the map that is loaded, then loads this one. The name of the map
    ///   of the game is the one of the file read (without extension). On an error nothing stays loaded and the error
    ///   goes on to the caller.
    /// </summary>
    procedure LoadMap(const AMapName: AnsiString);
    /// <summary>The part of <c>idGameLocal::MapShutdown</c> that this game has; harmless with no map</summary>
    procedure UnloadMap;
    /// <summary>A frame of the game (nothing with no map). The tic number is not used</summary>
    procedure RunFrame(const ATicNumber: Integer);
    /// <summary><c>gameLocal.sessionCommand</c> of the map that is loaded (empty with no map)</summary>
    function GetSessionCommand: AnsiString;
    /// <summary>A map is loaded</summary>
    property Loaded: Boolean read FLoaded;
  end;

implementation

uses
  DelphiDoom.D3Game.MapFileSource;

const
  SCouldNotLoad = 'Couldn''t load %s';

constructor TD3MapRunner.Create(const AGame: TD3GameLocal; const AReader: IMapFileReader;
  const ACollision: ID3MapCollision; const AScript: ID3MapScript; const AClock: ID3ScriptClock);
begin
  inherited Create;
  FGame := AGame;
  FReader := AReader;
  FCollision := ACollision;
  FScript := AScript;
  FClock := AClock;
  FClip := AGame.GetClip;
end;

destructor TD3MapRunner.Destroy;
begin
  FMap.Free;
  inherited Destroy;
end;

procedure TD3MapRunner.SetClock(const ATime: Integer);
begin
  if Assigned(FClock) then
    FClock.SetTime(ATime);
end;

procedure TD3MapRunner.LoadMap(const AMapName: AnsiString);
begin
  UnloadMap;
  FMap := FReader.Parse(AMapName);
  if not Assigned(FMap) then
    FGame.Error(AnsiString(Format(SCouldNotLoad, [string(AMapName)])));
  try
    Populate;
  except
    ReleaseMap;
    raise;
  end;
  FLoaded := True;
end;

procedure TD3MapRunner.Populate;
begin
  FGame.MapName := FMap.Name;
  // the session loads the render world of the map (its .proc) before the game: idSessionLocal::ExecuteMapChange;
  // a map with no .proc gets a world of a single area
  if Assigned(FGame.RenderWorld) then
    FGame.RenderWorld.InitFromMap(FMap.Name);
  // idPVS::Init: with g_dormancy on, from the portals of the render world just loaded
  FGame.InitDormancy;
  if Assigned(FCollision) then
    FCollision.LoadMap(FMap);
  if Assigned(FGame.AasMaps) then
    FGame.AasMaps.Load(FMap.Name, FMap.GeometryCrc);

  // the entity table, time zero
  FGame.NewMap;
  SetClock(FGame.Time);
  if Assigned(FClip) then
    FClip.Init;

  if Assigned(FScript) then
    FScript.InitForMap;

  // the source is only read while the map is populated
  FGame.MapSource := TD3MapFileSource.Create(FMap);
  FGame.MapPopulate;
  FGame.MapSource := nil;
end;

procedure TD3MapRunner.ReleaseMap;
begin
  FGame.MapSource := nil;
  // the entities go first: their clip models are in the sectors and their events in the queue of the machine
  FGame.MapClear;
  if Assigned(FScript) then
    FScript.Restart;
  if Assigned(FClip) then
    FClip.Shutdown;
  if Assigned(FCollision) then
    FCollision.FreeMap;
  if Assigned(FGame.AasMaps) then
    FGame.AasMaps.Unload;
  FreeAndNil(FMap);
  FGame.MapName := '';
end;

procedure TD3MapRunner.UnloadMap;
begin
  if not FLoaded then
    Exit;
  FLoaded := False;
  ReleaseMap;
end;

procedure TD3MapRunner.RunFrame(const ATicNumber: Integer);
begin
  if not FLoaded then
    Exit;
  // the time the frame is going to have: the events posted while the entities think start from it
  SetClock(FGame.Time + FGame.Msec);
  FGame.RunFrame;
end;

function TD3MapRunner.GetSessionCommand: AnsiString;
begin
  if FLoaded then
    Result := FGame.SessionCommand
  else
    Result := '';
end;

end.

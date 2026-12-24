{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the late links of the composition     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.EngineLinks;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Intf, DelphiDoom.D3Host.Session.Intf,
  DelphiDoom.D3Host.Session, DelphiDoom.D3Host.KeyInput, DelphiDoom.D3Host.Lifecycle,
  DelphiDoom.D3Game.Composition;

type
  /// <summary>
  ///   What <c>idCommon</c> and the session need before it exists: the shutdown of the life cycle, the key states,
  ///   <c>session->Stop</c>, and the loader and runner of the game that is loaded. The targets are not owned and are
  ///   set by the composition root.
  /// </summary>
  TD3EngineLinks = class(TInterfacedObject, ID3CommonLifecycle, ID3KeyTracker, ID3CommonSession, ID3MapLoader,
    ID3GameRunner, ID3SessionCommandSource)
  strict private
    FLifecycle: TD3Lifecycle;
    FKeys: TD3KeyInput;
    FSession: TD3Session;
    FGame: TD3GameComposition;
    FMapLoaded: TProc<TD3GameComposition>;
    function LoadedGame: TD3GameComposition;
  public
    /// <summary>The life cycle, the keys and the session (nil to detach)</summary>
    procedure Attach(const ALifecycle: TD3Lifecycle; const AKeys: TD3KeyInput; const ASession: TD3Session);
    /// <summary>The game that is loaded (nil when there is none)</summary>
    procedure SetGame(const AGame: TD3GameComposition);
    /// <summary>
    ///   What runs after every map is loaded and its player spawned, before its first frame (the restore of a save);
    ///   nil: nothing
    /// </summary>
    procedure SetMapLoaded(const AMapLoaded: TProc<TD3GameComposition>);
    { ID3CommonLifecycle }
    /// <summary><c>idCommonLocal::Shutdown</c> of the life cycle</summary>
    procedure Shutdown;
    { ID3KeyTracker }
    /// <summary>To the keys</summary>
    procedure PreliminaryKeyEvent(const AKey: Integer; const ADown: Boolean);
    { ID3CommonSession }
    /// <summary><c>session->Stop</c></summary>
    procedure Stop;
    /// <summary>Nothing: there is no screen</summary>
    procedure UpdateScreen;
    /// <summary>Nothing: there is no screen</summary>
    procedure PacifierUpdate;
    /// <summary>Nothing: there are no menus</summary>
    procedure ProcessEvent(const AEvent: TD3SysEvent);
    { ID3MapLoader }
    /// <summary>With the loader of the game; raises if there is no game</summary>
    procedure LoadMap(const AMapName: AnsiString);
    /// <summary>With the loader of the game; harmless with no game</summary>
    procedure UnloadMap;
    { ID3GameRunner }
    /// <summary>A frame of the game; raises if there is no game</summary>
    procedure RunFrame(const ATicNumber: Integer);
    { ID3SessionCommandSource }
    /// <summary>Of the game; empty with no game</summary>
    function GetSessionCommand: AnsiString;
  end;

implementation

const
  SNoGame = 'no game is loaded';

procedure TD3EngineLinks.Attach(const ALifecycle: TD3Lifecycle; const AKeys: TD3KeyInput;
  const ASession: TD3Session);
begin
  FLifecycle := ALifecycle;
  FKeys := AKeys;
  FSession := ASession;
end;

procedure TD3EngineLinks.SetGame(const AGame: TD3GameComposition);
begin
  FGame := AGame;
end;

procedure TD3EngineLinks.SetMapLoaded(const AMapLoaded: TProc<TD3GameComposition>);
begin
  FMapLoaded := AMapLoaded;
end;

function TD3EngineLinks.LoadedGame: TD3GameComposition;
begin
  if not Assigned(FGame) then
    raise ED3HostException.Create(SNoGame);
  Result := FGame;
end;

procedure TD3EngineLinks.Shutdown;
begin
  if Assigned(FLifecycle) then
    FLifecycle.Shutdown;
end;

procedure TD3EngineLinks.PreliminaryKeyEvent(const AKey: Integer; const ADown: Boolean);
begin
  if Assigned(FKeys) then
    FKeys.PreliminaryKeyEvent(AKey, ADown);
end;

procedure TD3EngineLinks.Stop;
begin
  if Assigned(FSession) then
    FSession.Stop;
end;

procedure TD3EngineLinks.UpdateScreen;
begin
end;

procedure TD3EngineLinks.PacifierUpdate;
begin
end;

procedure TD3EngineLinks.ProcessEvent(const AEvent: TD3SysEvent);
begin
  // there are no menus that take events
end;

procedure TD3EngineLinks.LoadMap(const AMapName: AnsiString);
begin
  LoadedGame.Loader.LoadMap(AMapName);
  if Assigned(FMapLoaded) then
  begin
    try
      FMapLoaded(FGame);
    except
      // the session leaves no map running: the map that cannot be restored goes
      FGame.Loader.UnloadMap;
      raise;
    end;
  end;
end;

procedure TD3EngineLinks.UnloadMap;
begin
  if Assigned(FGame) then
    FGame.Loader.UnloadMap;
end;

procedure TD3EngineLinks.RunFrame(const ATicNumber: Integer);
begin
  LoadedGame.Runner.RunFrame(ATicNumber);
end;

function TD3EngineLinks.GetSessionCommand: AnsiString;
begin
  Result := '';
  if Assigned(FGame) then
    Result := FGame.SessionCommands.GetSessionCommand;
end;

end.

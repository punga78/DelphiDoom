{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the late links of the composition     }
{                                                                              }
{  ProcessEvent and LoadMap port a few lines of framework\Session.cpp          }
{  (idSessionLocal::ProcessEvent, ExecuteMapChange) of the Doom 3 GPL Source   }
{  Code (id Software), Copyright (C) 1999-2011 id Software LLC, a ZeniMax      }
{  Media company: this unit is therefore available under the GNU General       }
{  Public License, version 3 or (at your option) any later version, with the   }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt). The repository as a whole is GPL v2 or later.}
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.EngineLinks;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Intf, DelphiDoom.D3Host.Session.Intf,
  DelphiDoom.D3Host.Session, DelphiDoom.D3Host.KeyInput, DelphiDoom.D3Host.Lifecycle, DelphiDoom.D3Host.Input.Intf,
  DelphiDoom.D3Game.Composition, DelphiDoom.D3Host.Console;

type
  /// <summary>
  ///   What <c>idCommon</c> and the session need before it exists: the shutdown of the life cycle, the key states,
  ///   <c>session->Stop</c>, the loader and runner of the game that is loaded, and the parts of
  ///   <c>idSessionLocal</c> that touch the input: the bindings of the keys pressed in game (<c>ProcessEvent</c>) and
  ///   the reset of the usercmd generator around a map load (<c>ExecuteMapChange</c>). The targets are not owned and
  ///   are set by the composition root.
  /// </summary>
  TD3EngineLinks = class(TInterfacedObject, ID3CommonLifecycle, ID3KeyTracker, ID3CommonSession, ID3MapLoader,
    ID3GameRunner, ID3SessionCommandSource, ID3MapReloader)
  strict private
    FLifecycle: TD3Lifecycle;
    FKeys: TD3KeyInput;
    FSession: TD3Session;
    FGame: TD3GameComposition;
    FUsercmd: ID3UsercmdGenerator;
    FMapLoaded: TProc<TD3GameComposition>;
    FConsole: TD3Console;
    function LoadedGame: TD3GameComposition;
    procedure ExecuteMapChange(const AMapName: AnsiString; const AReload: Boolean);
  public
    /// <summary>The life cycle, the keys and the session (nil to detach)</summary>
    procedure Attach(const ALifecycle: TD3Lifecycle; const AKeys: TD3KeyInput; const ASession: TD3Session);
    /// <summary>The usercmd generator that a map load resets (nil to detach)</summary>
    procedure SetUsercmd(const AUsercmd: ID3UsercmdGenerator);
    /// <summary>The pull-down console that takes the events before the menus and the bindings (nil: none; not owned)</summary>
    procedure SetConsole(const AConsole: TD3Console);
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
    /// <summary>
    ///   <c>idSessionLocal::ProcessEvent</c>: escape with no menu up closes the console and opens the main menu; then
    ///   the console (its key, and every key and character while it is open), the active menu, out of game the
    ///   console forced to take the event, in game the binding of a key that goes down
    ///   (<c>idKeyInput::ExecKeyBinding</c>)
    /// </summary>
    procedure ProcessEvent(const AEvent: TD3SysEvent);
    { ID3MapLoader }
    /// <summary>
    ///   With the loader of the game, between <c>usercmdGen->InitForNewMap</c> and <c>usercmdGen->Clear</c>; raises if
    ///   there is no game
    /// </summary>
    procedure LoadMap(const AMapName: AnsiString);
    { ID3MapReloader }
    /// <summary>As LoadMap, the player given what he brought into the map (the loader of the game reloads)</summary>
    procedure ReloadMap(const AMapName: AnsiString);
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

uses
  DelphiDoom.D3Host.Input.Types;

const
  SNoGame = 'no game is loaded';

procedure TD3EngineLinks.Attach(const ALifecycle: TD3Lifecycle; const AKeys: TD3KeyInput;
  const ASession: TD3Session);
begin
  FLifecycle := ALifecycle;
  FKeys := AKeys;
  FSession := ASession;
end;

procedure TD3EngineLinks.SetUsercmd(const AUsercmd: ID3UsercmdGenerator);
begin
  FUsercmd := AUsercmd;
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
var
  LInGame: Boolean;
begin
  // hitting escape anywhere brings up the menu (the menus of the session; the console closes first)
  if Assigned(FSession) and not FSession.MenuActive and (AEvent.EvType = SE_KEY) and (AEvent.EvValue2 = 1) and
    (AEvent.EvValue = K_ESCAPE) then
  begin
    if Assigned(FConsole) then
      FConsole.Close;
    if FSession.ProcessEvent(AEvent) then
      Exit;
  end;
  // let the pull-down console take it if desired
  if Assigned(FConsole) and FConsole.ProcessEvent(AEvent, False) then
    Exit;
  // menus / etc
  if Assigned(FSession) and FSession.ProcessEvent(AEvent) then
    Exit;
  LInGame := Assigned(FSession) and (FSession.Status = TD3SessionState.ssInGame);
  // if we aren't in a game, force the console to take it
  if not LInGame then
  begin
    if Assigned(FConsole) then
      FConsole.ProcessEvent(AEvent, True);
    Exit;
  end;
  // in game, exec bindings for all key downs
  if Assigned(FKeys) and (AEvent.EvType = SE_KEY) and (AEvent.EvValue2 = 1) and (AEvent.EvValue <> K_ESCAPE) then
    FKeys.ExecKeyBinding(AEvent.EvValue);
end;

procedure TD3EngineLinks.SetConsole(const AConsole: TD3Console);
begin
  FConsole := AConsole;
end;

procedure TD3EngineLinks.LoadMap(const AMapName: AnsiString);
begin
  ExecuteMapChange(AMapName, False);
end;

procedure TD3EngineLinks.ReloadMap(const AMapName: AnsiString);
begin
  ExecuteMapChange(AMapName, True);
end;

procedure TD3EngineLinks.ExecuteMapChange(const AMapName: AnsiString; const AReload: Boolean);
var
  LReloader: ID3MapReloader;
begin
  // for the synchronous networking we needed to roll the angles over from level to level, but now we can just clear
  // everything
  if Assigned(FUsercmd) then
    FUsercmd.InitForNewMap;
  if AReload and Supports(LoadedGame.Loader, ID3MapReloader, LReloader) then
    LReloader.ReloadMap(AMapName)
  else
    LoadedGame.Loader.LoadMap(AMapName);
  if Assigned(FUsercmd) then
    FUsercmd.Clear;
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

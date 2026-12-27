{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - the minimal session                       }
{                                                                              }
{  Written for this repository: NOT a port of idSessionLocal (Session.cpp      }
{  needs the game, the renderer, the sound and the GUIs). It has only the      }
{  states that a program without a window needs: no map or a map running.      }
{  The menus (the port of Session_menu.cpp) come from an ID3SessionMenu, the   }
{  saves from an ID3SessionSaves. What it does on died, at the start of a map  }
{  (the autosave of MoveToNewMap) and on the restart of the restart menu       }
{  follows the order of RunGameTic, MoveToNewMap and                            }
{  HandleRestartMenuCommands without their code.                               }
{  There is no C++ parity for it.                                              }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Host.Session;

{$I DelphiDoom.D3Host.inc}

interface

uses
  DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Input.Intf, DelphiDoom.D3Host.Lifecycle.Intf,
  DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Host.SessionMenu.Intf;

type
  /// <summary>The state of the session</summary>
  TD3SessionState = (ssIdle, ssLoading, ssInGame);

  /// <summary>
  ///   The session that the life cycle drives: Map loads a map through the injected loader and from then on every
  ///   Frame runs a game frame; Stop unloads it. Screen updates are counted. With a source of commands, what the game
  ///   asks after a frame is done (<c>TD3SessionCommand</c>): another map, the restart menu, or stop. With the menus
  ///   (<c>AttachMenu</c>) the active gui takes the events, stops the game frames while it is up, is drawn by the
  ///   screen updates, and a map load shows the loading gui; without them idle sessions do nothing. With the saves
  ///   (<c>AttachSaves</c>) a map that is not a devmap is saved when it starts (the autosave), the restart loads
  ///   that save, and the menus save and load by name (the map comes from the header of the save).
  /// </summary>
  TD3Session = class(TInterfacedObject, ID3SessionLifecycle, ID3ScreenUpdater, ID3SessionGames)
  strict private
    FState: TD3CommonState;
    FLoader: ID3MapLoader;
    FRunner: ID3GameRunner;
    FCommands: ID3SessionCommandSource;
    FMenu: ID3SessionMenu;
    FSaves: ID3SessionSaves;
    FGameCommand: AnsiString;
    FStatus: TD3SessionState;
    FMapName: AnsiString;
    FServerMap: AnsiString;
    FFrames: Integer;
    FScreenUpdates: Integer;
    FAutosaves: Integer;
    FRestarts: Integer;
    FMapLoads: Integer;
    FGameSaves: Integer;
    FLoads: Integer;
    procedure ExecuteGameCommand;
    procedure ExecuteMapChange(const AMapName: AnsiString; const AReload: Boolean);
    procedure MoveToNewMap(const AMapName: AnsiString; const ADevMap, AReload: Boolean);
    procedure UnloadMap;
  public
    /// <summary>A session over the loader and the runner of the game; <c>ACommands</c> may be nil</summary>
    constructor Create(const AState: TD3CommonState; const ALoader: ID3MapLoader; const ARunner: ID3GameRunner;
      const ACommands: ID3SessionCommandSource = nil);
    /// <summary>The menus of the session (nil to detach)</summary>
    procedure AttachMenu(const AMenu: ID3SessionMenu);
    /// <summary>The saves of the session (nil to detach: no autosave, the restart loads the map again)</summary>
    procedure AttachSaves(const ASaves: ID3SessionSaves);
    /// <summary>No map</summary>
    procedure Init;
    /// <summary>Unloads the running map</summary>
    procedure Shutdown;
    /// <summary>The gui events of the menus, then a frame of the game (none while a gui is up) and what it asks</summary>
    procedure Frame;
    /// <summary>The gui events of the menus; nothing without them</summary>
    procedure GuiFrameEvents;
    /// <summary>The main menu (idSessionLocal::StartMenu); without the menus the session is idle</summary>
    procedure StartMenu(const APlayIntro: Boolean);
    /// <summary>Nothing: there is no CD key</summary>
    procedure WriteCDKey;
    /// <summary>Counts the update; the menus draw the screen</summary>
    procedure UpdateScreen(const AOutOfSequence: Boolean);
    /// <summary>
    ///   The map command (StartNewGame, MoveToNewMap): unloads a running map, loads the new one (the loader starts its
    ///   main script); with the menus the loading gui is drawn and the active gui is dropped at the end; with the saves
    ///   and not <c>ADevMap</c> the game is saved under the autosave name of the map
    /// </summary>
    procedure Map(const AMapName: AnsiString; const ADevMap: Boolean = False);
    /// <summary>
    ///   The <c>restart</c> of the restart menu: the autosave of the last map (<c>si_map</c>) is loaded into the map
    ///   loaded again (LoadGame, no new autosave); if there is none the map starts again (MoveToNewMap). Both give the
    ///   player what he brought into the map when the loader is an <c>ID3MapReloader</c>. Nothing if no map was ever
    ///   loaded.
    /// </summary>
    procedure RestartMap;
    /// <summary>
    ///   idSessionLocal::SaveGame( name ) of the menus (not an autosave): only in game and with the saves; false when
    ///   nothing was written
    /// </summary>
    function SaveGame(const ASaveName: AnsiString): Boolean;
    /// <summary>
    ///   idSessionLocal::LoadGame: the header of the save gives the map (not the last map of the session), which is
    ///   loaded again for the player of the header and receives the save (no autosave); the gui is dropped. False when
    ///   there are no saves or the file is not a save of the game (nothing changes)
    /// </summary>
    function LoadGame(const ASaveName: AnsiString): Boolean;
    /// <summary>Unloads the running map and drops the gui</summary>
    procedure Stop;
    /// <summary>Session_Disconnect_f: Stop, then the main menu</summary>
    procedure Disconnect;
    /// <summary>The part of session->ProcessEvent of the menus; false if the event is not taken</summary>
    function ProcessEvent(const AEvent: TD3SysEvent): Boolean;
    /// <summary>guiActive: a menu of the session is up (false without menus)</summary>
    function MenuActive: Boolean;
    /// <summary>No map, loading, in game</summary>
    property Status: TD3SessionState read FStatus;
    /// <summary>The map that is running</summary>
    property MapName: AnsiString read FMapName;
    /// <summary>mapSpawnData.serverInfo "si_map": the last map loaded, also after it was unloaded</summary>
    property ServerMap: AnsiString read FServerMap;
    /// <summary>Game frames run so far, over all maps</summary>
    property GameFrames: Integer read FFrames;
    /// <summary>Screen updates asked</summary>
    property ScreenUpdates: Integer read FScreenUpdates;
    /// <summary>The last command the game gave the session; empty if none</summary>
    property GameCommand: AnsiString read FGameCommand;
    /// <summary>The autosaves written at the start of the maps</summary>
    property Autosaves: Integer read FAutosaves;
    /// <summary>The restarts of the restart menu</summary>
    property Restarts: Integer read FRestarts;
    /// <summary>
    ///   The maps loaded so far (ExecuteMapChange that succeeded): a new map, the next level, a restart that loads
    ///   the same map again; what was made on the world of a map is made again when it changes
    /// </summary>
    property MapLoads: Integer read FMapLoads;
    /// <summary>The saves of SaveGame (the menus) that were written</summary>
    property GameSaves: Integer read FGameSaves;
    /// <summary>The saves restored by LoadGame (the menus and the restart)</summary>
    property GameLoads: Integer read FLoads;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Host.SessionCommand;

constructor TD3Session.Create(const AState: TD3CommonState; const ALoader: ID3MapLoader;
  const ARunner: ID3GameRunner; const ACommands: ID3SessionCommandSource);
begin
  inherited Create;
  FState := AState;
  FLoader := ALoader;
  FRunner := ARunner;
  FCommands := ACommands;
end;

procedure TD3Session.AttachMenu(const AMenu: ID3SessionMenu);
begin
  FMenu := AMenu;
end;

procedure TD3Session.AttachSaves(const ASaves: ID3SessionSaves);
begin
  FSaves := ASaves;
end;

procedure TD3Session.Init;
begin
  FStatus := ssIdle;
end;

procedure TD3Session.Shutdown;
begin
  Stop;
end;

procedure TD3Session.Frame;
begin
  // send frame and mouse events to active guis
  if Assigned(FMenu) then
    FMenu.GuiFrameEvents;
  if (FStatus = ssInGame) and not (Assigned(FMenu) and FMenu.IsActive) then
  begin
    FRunner.RunFrame(FState.TicNumber);
    Inc(FFrames);
    ExecuteGameCommand;
  end;
end;

procedure TD3Session.ExecuteGameCommand;
var
  LText: AnsiString;
  LCommand: TD3SessionCommand;
begin
  if not Assigned(FCommands) then
    Exit;
  LText := FCommands.GetSessionCommand;
  if LText = '' then
    Exit;
  FGameCommand := LText;
  LCommand := TD3SessionCommand.Parse(LText);
  case LCommand.Action of
    saLoadMap:
      Map(LCommand.MapName, LCommand.DevMap);
    saDied:
      begin
        // restart on the same map: the restart menu; without the menus the session stops
        UnloadMap;
        if Assigned(FMenu) then
          FMenu.ShowRestartMenu
        else
          Stop;
      end;
    saStop:
      // disconnect goes back to the menu (the original buffers "stoprecording ; disconnect")
      if TD3SessionCommand.IsDisconnect(LText) then
        Disconnect
      else
        Stop;
  end;
end;

procedure TD3Session.GuiFrameEvents;
begin
  if Assigned(FMenu) then
    FMenu.GuiFrameEvents;
end;

procedure TD3Session.StartMenu(const APlayIntro: Boolean);
begin
  if Assigned(FMenu) then
    FMenu.StartMenu(APlayIntro)
  else
    FStatus := ssIdle;
end;

procedure TD3Session.WriteCDKey;
begin
end;

procedure TD3Session.UpdateScreen(const AOutOfSequence: Boolean);
begin
  Inc(FScreenUpdates);
  if Assigned(FMenu) then
    FMenu.UpdateScreen;
end;

procedure TD3Session.ExecuteMapChange(const AMapName: AnsiString; const AReload: Boolean);
var
  LReloader: ID3MapReloader;
begin
  Stop;
  FStatus := ssLoading;
  FServerMap := AMapName;
  if Assigned(FMenu) then
    FMenu.BeginMapChange(AMapName);
  try
    if AReload and Supports(FLoader, ID3MapReloader, LReloader) then
      LReloader.ReloadMap(AMapName)
    else
      FLoader.LoadMap(AMapName);
  except
    FStatus := ssIdle;
    if Assigned(FMenu) then
      FMenu.EndMapChange;
    raise;
  end;
  FMapName := AMapName;
  Inc(FMapLoads);
  if Assigned(FMenu) then
  begin
    FMenu.FinishMapChange(Self);
    FMenu.EndMapChange;
  end;
  FStatus := ssInGame;
end;

procedure TD3Session.MoveToNewMap(const AMapName: AnsiString; const ADevMap, AReload: Boolean);
begin
  ExecuteMapChange(AMapName, AReload);
  // autosave at the beginning of the level
  if Assigned(FSaves) and not ADevMap and FSaves.SaveGame(FSaves.GetAutoSaveName(AMapName), FServerMap, True) then
    Inc(FAutosaves);
  if Assigned(FMenu) then
    FMenu.ClearGui;
end;

procedure TD3Session.Map(const AMapName: AnsiString; const ADevMap: Boolean);
begin
  MoveToNewMap(AMapName, ADevMap, False);
end;

function TD3Session.SaveGame(const ASaveName: AnsiString): Boolean;
begin
  // (the messages of the original, "Not playing a game.", are not printed by the session)
  Result := (FStatus = ssInGame) and Assigned(FSaves) and FSaves.SaveGame(ASaveName, FServerMap, False);
  if Result then
    Inc(FGameSaves);
end;

function TD3Session.LoadGame(const ASaveName: AnsiString): Boolean;
var
  LMapName: AnsiString;
  LCanRestore: Boolean;
begin
  if not Assigned(FSaves) or not FSaves.OpenSaveGame(ASaveName, LMapName, LCanRestore) then
    Exit(False);
  if LMapName <> '' then
  begin
    // the map of the header, for the player with the persistent info of the header
    ExecuteMapChange(LMapName, True);
    if LCanRestore then
    begin
      try
        FSaves.RestoreGame(ASaveName);
      except
        // no map is left running: a map that cannot be restored goes
        Stop;
        raise;
      end;
      Inc(FLoads);
    end;
    if Assigned(FMenu) then
      FMenu.ClearGui;
  end;
  Result := True;
end;

procedure TD3Session.RestartMap;
begin
  if FServerMap = '' then
    Exit;
  Inc(FRestarts);
  if not (Assigned(FSaves) and LoadGame(FSaves.GetAutoSaveName(FServerMap))) then
    // if we can't load the autosave then just restart the map
    MoveToNewMap(FServerMap, False, True);
end;

procedure TD3Session.UnloadMap;
begin
  if FStatus = ssInGame then
    FLoader.UnloadMap;
  FStatus := ssIdle;
  FMapName := '';
end;

procedure TD3Session.Stop;
begin
  UnloadMap;
  // drop all guis
  if Assigned(FMenu) then
    FMenu.ClearGui;
end;

procedure TD3Session.Disconnect;
begin
  Stop;
  if Assigned(FMenu) then
    FMenu.StartMenu(False);
end;

function TD3Session.ProcessEvent(const AEvent: TD3SysEvent): Boolean;
begin
  Result := Assigned(FMenu) and FMenu.ProcessEvent(AEvent);
end;

function TD3Session.MenuActive: Boolean;
begin
  Result := Assigned(FMenu) and FMenu.IsActive;
end;

end.

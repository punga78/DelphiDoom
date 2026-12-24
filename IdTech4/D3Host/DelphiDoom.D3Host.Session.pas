{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - the minimal session                       }
{                                                                              }
{  Written for this repository: NOT a port of idSessionLocal (Session.cpp      }
{  needs the game, the renderer, the sound and the GUIs). It has only the      }
{  states that a program without a window needs: no map or a map running.      }
{  The menus (the port of Session_menu.cpp) come from an ID3SessionMenu.       }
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
  ///   asks after a frame is done (<c>TD3SessionCommand</c>): another map, or stop. With the menus
  ///   (<c>AttachMenu</c>) the active gui takes the events, stops the game frames while it is up, is drawn by the
  ///   screen updates, and a map load shows the loading gui; without them idle sessions do nothing.
  /// </summary>
  TD3Session = class(TInterfacedObject, ID3SessionLifecycle, ID3ScreenUpdater)
  strict private
    FState: TD3CommonState;
    FLoader: ID3MapLoader;
    FRunner: ID3GameRunner;
    FCommands: ID3SessionCommandSource;
    FMenu: ID3SessionMenu;
    FGameCommand: AnsiString;
    FStatus: TD3SessionState;
    FMapName: AnsiString;
    FFrames: Integer;
    FScreenUpdates: Integer;
    procedure ExecuteGameCommand;
  public
    /// <summary>A session over the loader and the runner of the game; <c>ACommands</c> may be nil</summary>
    constructor Create(const AState: TD3CommonState; const ALoader: ID3MapLoader; const ARunner: ID3GameRunner;
      const ACommands: ID3SessionCommandSource = nil);
    /// <summary>The menus of the session (nil to detach)</summary>
    procedure AttachMenu(const AMenu: ID3SessionMenu);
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
    ///   The map command: unloads a running map, loads the new one (the loader starts its main script); with the menus
    ///   the loading gui is drawn and the active gui is dropped at the end (MoveToNewMap)
    /// </summary>
    procedure Map(const AMapName: AnsiString);
    /// <summary>Unloads the running map and drops the gui</summary>
    procedure Stop;
    /// <summary>Session_Disconnect_f: Stop, then the main menu</summary>
    procedure Disconnect;
    /// <summary>The part of session->ProcessEvent of the menus; false if the event is not taken</summary>
    function ProcessEvent(const AEvent: TD3SysEvent): Boolean;
    /// <summary>No map, loading, in game</summary>
    property Status: TD3SessionState read FStatus;
    /// <summary>The map that is running</summary>
    property MapName: AnsiString read FMapName;
    /// <summary>Game frames run so far, over all maps</summary>
    property GameFrames: Integer read FFrames;
    /// <summary>Screen updates asked</summary>
    property ScreenUpdates: Integer read FScreenUpdates;
    /// <summary>The last command the game gave the session; empty if none</summary>
    property GameCommand: AnsiString read FGameCommand;
  end;

implementation

uses
  DelphiDoom.D3Host.SessionCommand;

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
      Map(LCommand.MapName);
    saStop:
      // disconnect goes back to the menu (the original buffers "stoprecording ; disconnect"); died would open the
      // restart menu, which is not ported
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

procedure TD3Session.Map(const AMapName: AnsiString);
begin
  Stop;
  FStatus := ssLoading;
  if Assigned(FMenu) then
    FMenu.BeginMapChange(AMapName);
  try
    FLoader.LoadMap(AMapName);
  except
    FStatus := ssIdle;
    if Assigned(FMenu) then
      FMenu.EndMapChange;
    raise;
  end;
  FMapName := AMapName;
  if Assigned(FMenu) then
  begin
    FMenu.FinishMapChange(Self);
    FMenu.EndMapChange;
    FMenu.ClearGui;
  end;
  FStatus := ssInGame;
end;

procedure TD3Session.Stop;
begin
  if FStatus = ssInGame then
    FLoader.UnloadMap;
  FStatus := ssIdle;
  FMapName := '';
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

end.

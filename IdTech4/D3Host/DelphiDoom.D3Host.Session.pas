{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - the minimal session                       }
{                                                                              }
{  Written for this repository: NOT a port of idSessionLocal (Session.cpp      }
{  needs the game, the renderer, the sound and the GUIs). It has only the      }
{  states that a program without a window needs: no map or a map running.      }
{  There is no C++ parity for it.                                              }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Host.Session;

{$I DelphiDoom.D3Host.inc}

interface

uses
  DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Input.Intf, DelphiDoom.D3Host.Lifecycle.Intf,
  DelphiDoom.D3Host.Session.Intf;

type
  /// <summary>The state of the session</summary>
  TD3SessionState = (ssIdle, ssLoading, ssInGame);

  /// <summary>
  ///   The session that the life cycle drives: Map loads a map through the injected loader and from then on every
  ///   Frame runs a game frame; Stop unloads it. Idle sessions do nothing (the menu is not ported). Screen updates
  ///   are counted and nothing is drawn. With a source of commands, what the game asks after a frame is done
  ///   (<c>TD3SessionCommand</c>): another map, or stop.
  /// </summary>
  TD3Session = class(TInterfacedObject, ID3SessionLifecycle, ID3ScreenUpdater)
  strict private
    FState: TD3CommonState;
    FLoader: ID3MapLoader;
    FRunner: ID3GameRunner;
    FCommands: ID3SessionCommandSource;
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
    /// <summary>No map</summary>
    procedure Init;
    /// <summary>Unloads the running map</summary>
    procedure Shutdown;
    /// <summary>A frame of the game, then what the game asks of the session</summary>
    procedure Frame;
    /// <summary>Nothing: there are no menus</summary>
    procedure GuiFrameEvents;
    /// <summary>The menu is not ported: the session is idle</summary>
    procedure StartMenu(const APlayIntro: Boolean);
    /// <summary>Nothing: there is no CD key</summary>
    procedure WriteCDKey;
    /// <summary>Counts the update, draws nothing</summary>
    procedure UpdateScreen(const AOutOfSequence: Boolean);
    /// <summary>The map command: unloads a running map, loads the new one (the loader starts its main script)</summary>
    procedure Map(const AMapName: AnsiString);
    /// <summary>Unloads the running map</summary>
    procedure Stop;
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
  if FStatus = ssInGame then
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
      Stop;
  end;
end;

procedure TD3Session.GuiFrameEvents;
begin
end;

procedure TD3Session.StartMenu(const APlayIntro: Boolean);
begin
  FStatus := ssIdle;
end;

procedure TD3Session.WriteCDKey;
begin
end;

procedure TD3Session.UpdateScreen(const AOutOfSequence: Boolean);
begin
  Inc(FScreenUpdates);
end;

procedure TD3Session.Map(const AMapName: AnsiString);
begin
  Stop;
  FStatus := ssLoading;
  try
    FLoader.LoadMap(AMapName);
  except
    FStatus := ssIdle;
    raise;
  end;
  FMapName := AMapName;
  FStatus := ssInGame;
end;

procedure TD3Session.Stop;
begin
  if FStatus = ssInGame then
    FLoader.UnloadMap;
  FStatus := ssIdle;
  FMapName := '';
end;

end.

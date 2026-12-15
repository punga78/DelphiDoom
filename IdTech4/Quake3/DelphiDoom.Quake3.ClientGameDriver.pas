{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - when the cgame of the client starts         }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                 }
{  CL_InitCGame and CL_CGameRendering as CL_Frame calls them (cl_main.c).      }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.ClientGameDriver;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.ClientState, DelphiDoom.Q3Host.ClientGame.Intf, DelphiDoom.Q3Render.Intf,
  DelphiDoom.Quake3.Console.Intf, DelphiDoom.Quake3.Sound.Intf, DelphiDoom.Q3Host.ClientUi.Intf,
  DelphiDoom.Quake3.LocalGame.Intf, DelphiDoom.Quake3.Cinematic.Intf;

type
  /// <summary>
  ///   Looks at the state of the client after the messages of the server were read: a new gamestate (a new level)
  ///   starts ui and cgame again, a new valid snapshot is drawn once. While a menu is up the frame is drawn at
  ///   every call, so that the menu moves also when no snapshot comes (the game is paused). The same when the state
  ///   has a cl.serverTime (a server across the network, or a client with a window): as in the C, every frame is drawn. Out of a game the local
  ///   game says what is drawn: the main menu (opened when it is not up) or the connection screen
  /// </summary>
  TQ3ClientGameDriver = class
  strict private
    FState: TQ3ClientState;
    FGame: IQ3ClientGame;
    FFrames: IQ3RenderFrames;
    FOverlay: IQ3ConsoleOverlay;
    FNotify: IQ3ConsoleNotify;
    FSound: IQ3ClientSound;
    FUi: IQ3ClientUi;
    FLocalGame: IQ3LocalGame;
    FCinematic: IQ3CinematicScreen;
    FGamestate: Integer;
    FLastSnapshot: Integer;
    FStarts: Integer;
    FDraws: Integer;
    procedure DrawFrame(const APicture: TProc);
    procedure DrawPicture;
    procedure DrawMainMenu;
    procedure DrawConnecting;
    procedure DrawOverlay;
    procedure DrawCinematic;
    procedure ShowMainMenu;
    function IsMenuUp: Boolean;
  public
    /// <summary>
    ///   The state is not owned: it must live as long as the driver. With AFrames every drawing of cgame is a frame
    ///   of the renderer (SCR_UpdateScreen); a drawing that raises aborts its frame. AOverlay (the console) is drawn
    ///   over the picture of cgame, inside the frame. ANotify are the notify lines, cleared when cgame has started.
    ///   ASound begins a level before cgame starts on a new gamestate; AUi (the menus) starts again before it.
    ///   Without ALocalGame nothing is drawn out of a game
    /// </summary>
    constructor Create(const AState: TQ3ClientState; const AGame: IQ3ClientGame;
      const AFrames: IQ3RenderFrames = nil; const AOverlay: IQ3ConsoleOverlay = nil;
      const ANotify: IQ3ConsoleNotify = nil; const ASound: IQ3ClientSound = nil; const AUi: IQ3ClientUi = nil;
      const ALocalGame: IQ3LocalGame = nil);
    /// <summary>CL_MapLoading: the connection screen is drawn once, before a level is loaded; nothing without ui</summary>
    procedure ShowConnecting;
    /// <summary>AServerMessageNumber is the number of the last message of the server that was read</summary>
    procedure Update(AServerMessageNumber: Integer);
    /// <summary>How many times cgame was started</summary>
    property Starts: Integer read FStarts;
    /// <summary>The frames cgame drew</summary>
    property Draws: Integer read FDraws;
    /// <summary>
    ///   The cinematic of the client (nil: none). While it plays (CA_CINEMATIC) it is run and drawn at every call,
    ///   before anything else: neither the main menu nor the game is drawn under it
    /// </summary>
    property Cinematic: IQ3CinematicScreen read FCinematic write FCinematic;
  end;

implementation

{ TQ3ClientGameDriver }

constructor TQ3ClientGameDriver.Create(const AState: TQ3ClientState; const AGame: IQ3ClientGame;
  const AFrames: IQ3RenderFrames; const AOverlay: IQ3ConsoleOverlay; const ANotify: IQ3ConsoleNotify;
  const ASound: IQ3ClientSound; const AUi: IQ3ClientUi;
  const ALocalGame: IQ3LocalGame);
begin
  inherited Create;
  if not Assigned(AState) then
    raise EArgumentNilException.Create('AState');
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  FState := AState;
  FGame := AGame;
  FFrames := AFrames;
  FOverlay := AOverlay;
  FNotify := ANotify;
  FSound := ASound;
  FUi := AUi;
  FLocalGame := ALocalGame;
  FLastSnapshot := -1;
end;

function TQ3ClientGameDriver.IsMenuUp: Boolean;
begin
  Result := Assigned(FUi) and FUi.IsActive;
end;

procedure TQ3ClientGameDriver.DrawOverlay;
begin
  if Assigned(FOverlay) then
    FOverlay.Draw;
end;

// SCR_DrawScreenField: cgame (not under a menu that hides it), the menu, then the console over them
procedure TQ3ClientGameDriver.DrawPicture;
begin
  if not (IsMenuUp and FUi.IsFullscreen) then
    FGame.Draw;
  if IsMenuUp then
    FUi.Refresh;
  DrawOverlay;
end;

procedure TQ3ClientGameDriver.DrawMainMenu;
begin
  FUi.Refresh;
  DrawOverlay;
end;

// SCR_DrawScreenField in CA_CINEMATIC: the cinematic (not under a menu that hides it), the menu, the console
procedure TQ3ClientGameDriver.DrawCinematic;
begin
  if not (IsMenuUp and FUi.IsFullscreen) then
    FCinematic.Draw;
  if IsMenuUp then
    FUi.Refresh;
  DrawOverlay;
end;

// CA_CONNECTING to CA_CONNECTED: only the connection screen (a menu opened over it is drawn after it)
procedure TQ3ClientGameDriver.DrawConnecting;
begin
  FUi.DrawConnectScreen(False);
  if IsMenuUp then
    FUi.Refresh;
  DrawOverlay;
end;

procedure TQ3ClientGameDriver.DrawFrame(const APicture: TProc);
begin
  if not Assigned(FFrames) then
  begin
    APicture();
    Exit;
  end;
  FFrames.BeginFrame;
  try
    APicture();
    FFrames.EndFrame(IntToStr(FLastSnapshot));
  except
    // the error of the drawing is the one to report: no half frame is drawn on top of it
    FFrames.AbortFrame;
    raise;
  end;
end;

// CL_Frame: "if disconnected, bring up the menu"
procedure TQ3ClientGameDriver.ShowMainMenu;
begin
  if not FUi.IsRunning then
    FUi.Start(False);
  if not FUi.IsActive then
  begin
    FUi.OpenMenu(Q3_UIMENU_MAIN);
    // what was printed before is not shown over the menu
    if Assigned(FNotify) then
      FNotify.ClearNotify;
  end;
  DrawFrame(DrawMainMenu);
end;

procedure TQ3ClientGameDriver.ShowConnecting;
begin
  if Assigned(FUi) and FUi.IsRunning then
    DrawFrame(DrawConnecting);
end;

procedure TQ3ClientGameDriver.Update(AServerMessageNumber: Integer);
var
  LNumber, LServerTime: Integer;
begin
  if FState.GamestateCount <> FGamestate then
  begin
    FGamestate := FState.GamestateCount;
    // CL_FlushMemory: the sound starts again before CL_InitCGame
    if Assigned(FSound) then
      FSound.BeginLevel;
    // CL_StartHunkUsers comes before CL_InitCGame, while the client is loading
    if Assigned(FUi) then
      FUi.Start(True);
    FGame.Start(AServerMessageNumber);
    // CL_InitCGame: what was printed while loading is not shown over the game
    if Assigned(FNotify) then
      FNotify.ClearNotify;
    Inc(FStarts);
    FLastSnapshot := -1;
  end;
  // CL_Frame: SCR_RunCinematic, then SCR_UpdateScreen draws the cinematic for cls.state CA_CINEMATIC
  if Assigned(FCinematic) and FCinematic.IsPlaying then
  begin
    FCinematic.Run;
    if FCinematic.IsPlaying then
    begin
      DrawFrame(DrawCinematic);
      Exit;
    end;
  end;
  if Assigned(FLocalGame) and Assigned(FUi) then
    case FLocalGame.Situation of
      TQ3Situation.Disconnected:
        begin
          ShowMainMenu;
          Exit;
        end;
      TQ3Situation.Connecting:
        begin
          ShowConnecting;
          Exit;
        end;
    end;
  if not FGame.IsRunning then
    Exit;
  FState.CurrentSnapshotNumber(LNumber, LServerTime);
  if FState.SnapshotValid and ((LNumber <> FLastSnapshot) or IsMenuUp or FState.HasServerTime) then
  begin
    FLastSnapshot := LNumber;
    DrawFrame(DrawPicture);
    Inc(FDraws);
  end;
end;

end.

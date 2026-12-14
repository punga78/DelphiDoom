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
  DelphiDoom.Quake3.Console.Intf, DelphiDoom.Quake3.Sound.Intf, DelphiDoom.Q3Host.ClientUi.Intf;

type
  /// <summary>
  ///   Looks at the state of the client after the messages of the server were read: a new gamestate (a new level)
  ///   starts ui and cgame again, a new valid snapshot is drawn once. While a menu is up the frame is drawn at
  ///   every call, so that the menu moves also when no snapshot comes (the game is paused)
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
    FGamestate: Integer;
    FLastSnapshot: Integer;
    FStarts: Integer;
    FDraws: Integer;
    procedure DrawFrame;
    procedure DrawPicture;
    function IsMenuUp: Boolean;
  public
    /// <summary>
    ///   The state is not owned: it must live as long as the driver. With AFrames every drawing of cgame is a frame
    ///   of the renderer (SCR_UpdateScreen); a drawing that raises aborts its frame. AOverlay (the console) is drawn
    ///   over the picture of cgame, inside the frame. ANotify are the notify lines, cleared when cgame has started.
    ///   ASound begins a level before cgame starts on a new gamestate; AUi (the menus) starts again before it
    /// </summary>
    constructor Create(const AState: TQ3ClientState; const AGame: IQ3ClientGame;
      const AFrames: IQ3RenderFrames = nil; const AOverlay: IQ3ConsoleOverlay = nil;
      const ANotify: IQ3ConsoleNotify = nil; const ASound: IQ3ClientSound = nil; const AUi: IQ3ClientUi = nil);
    /// <summary>AServerMessageNumber is the number of the last message of the server that was read</summary>
    procedure Update(AServerMessageNumber: Integer);
    /// <summary>How many times cgame was started</summary>
    property Starts: Integer read FStarts;
    /// <summary>The frames cgame drew</summary>
    property Draws: Integer read FDraws;
  end;

implementation

{ TQ3ClientGameDriver }

constructor TQ3ClientGameDriver.Create(const AState: TQ3ClientState; const AGame: IQ3ClientGame;
  const AFrames: IQ3RenderFrames; const AOverlay: IQ3ConsoleOverlay; const ANotify: IQ3ConsoleNotify;
  const ASound: IQ3ClientSound; const AUi: IQ3ClientUi);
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
  FLastSnapshot := -1;
end;

function TQ3ClientGameDriver.IsMenuUp: Boolean;
begin
  Result := Assigned(FUi) and FUi.IsActive;
end;

// SCR_DrawScreenField: cgame (not under a menu that hides it), the menu, then the console over them
procedure TQ3ClientGameDriver.DrawPicture;
begin
  if not (IsMenuUp and FUi.IsFullscreen) then
    FGame.Draw;
  if IsMenuUp then
    FUi.Refresh;
  if Assigned(FOverlay) then
    FOverlay.Draw;
end;

procedure TQ3ClientGameDriver.DrawFrame;
begin
  if not Assigned(FFrames) then
  begin
    DrawPicture;
    Exit;
  end;
  FFrames.BeginFrame;
  try
    DrawPicture;
    FFrames.EndFrame(IntToStr(FLastSnapshot));
  except
    // the error of the drawing is the one to report: no half frame is drawn on top of it
    FFrames.AbortFrame;
    raise;
  end;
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
  if not FGame.IsRunning then
    Exit;
  FState.CurrentSnapshotNumber(LNumber, LServerTime);
  if FState.SnapshotValid and ((LNumber <> FLastSnapshot) or IsMenuUp) then
  begin
    FLastSnapshot := LNumber;
    DrawFrame;
    Inc(FDraws);
  end;
end;

end.

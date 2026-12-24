{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the keys and mouse of the menus             }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_KeyEvent,    }
{  CL_CharEvent, Key_ClearStates (cl_keys.c), CL_MouseEvent (cl_input.c).      }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Menu.Input;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf,
  DelphiDoom.Q3Host.ClientUi.Intf, DelphiDoom.Quake3.DummyClient, DelphiDoom.Quake3.Input.Intf,
  DelphiDoom.Quake3.Menu.Intf;

type
  /// <summary>
  ///   Stands between the console of the window and the input of the game. While ui runs the events are kept until
  ///   Deliver (without a ui they go on at once). Esc in a game opens the menu of the game, out of a server the
  ///   main menu. With a menu up the
  ///   presses of keys, buttons and wheel and the characters go to ui and not to the game; releases go to both, so
  ///   that a key held before is let go
  /// </summary>
  TQ3MenuInput = class(TInterfacedObject, IGameHostEventSink, IQ3MenuState, IQ3MenuPump)
  strict private
    const
      // K_CHAR_FLAG of keycodes.h: a character and not a key
      CHAR_FLAG = 1024;
      // the keys that WM_CHAR also gives as control characters (ctrl-h is how the fields of ui delete)
      BACKSPACE_CHARACTER = 8;
      TAB_CHARACTER = 9;
      ENTER_CHARACTER = 13;
      ESCAPE_CHARACTER = 27;
      // WHEEL_DELTA
      WHEEL_NOTCH = 120;
    type
      TKeys = set of Byte;
    var
      FNext: IGameHostEventSink;
      FUi: TFunc<IQ3ClientUi>;
      FPhase: TFunc<TQ3DummyClientPhase>;
      FSetDown: TProc<Integer, Boolean>;
      FDemoPlaying: TFunc<Boolean>;
      FStopDemo: TProc;
      FCgame: IQ3CgameCatcher;
      FQueue: TQueue<TGameHostEvent>;
      // the keys that are down, by their number of keycodes.h
      FDown: TKeys;
    function EndsDemo(AKey: Integer): Boolean;
    function RunningUi: IQ3ClientUi;
    function ActiveUi: IQ3ClientUi;
    procedure Route(const AEvent: TGameHostEvent);
    procedure KeyDown(const AEvent: TGameHostEvent);
    procedure ButtonDown(const AEvent: TGameHostEvent);
    procedure CharacterDown(const AUi: IQ3ClientUi; const AEvent: TGameHostEvent);
    procedure Press(AKey: Integer);
    procedure Release(AKey: Integer);
    procedure Wheel(const AEvent: TGameHostEvent);
    procedure ReleaseAll;
    class function IsKey(AKey: Integer): Boolean; static;
  public
    /// <summary>
    ///   ANext takes what the menus do not; AUi gives the ui (nil while there is none) and APhase how far the client
    ///   is; ASetDown (optional) keeps the state of the keys the modules ask with Key_IsDown. EArgumentNilException
    ///   if one of the others is missing. With ADemoPlaying and AStopDemo a key or the first button ends a demo
    ///   (CL_KeyEvent) when no menu is up. While ACgame (optional) catches, Esc goes on to it and the mouse is
    ///   its own
    /// </summary>
    constructor Create(const ANext: IGameHostEventSink; const AUi: TFunc<IQ3ClientUi>;
      const APhase: TFunc<TQ3DummyClientPhase>; const ASetDown: TProc<Integer, Boolean> = nil;
      const ADemoPlaying: TFunc<Boolean> = nil; const AStopDemo: TProc = nil; const ACgame: IQ3CgameCatcher = nil);
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure Post(const AEvent: TGameHostEvent);
    /// <inheritdoc/>
    function IsActive: Boolean;
    /// <inheritdoc/>
    procedure Deliver(const AMouse: IQ3MouseLook);
  end;

implementation

uses
  Winapi.Windows, DelphiDoom.Quake3.Input.KeyNumbers;

{ TQ3MenuInput }

constructor TQ3MenuInput.Create(const ANext: IGameHostEventSink; const AUi: TFunc<IQ3ClientUi>;
  const APhase: TFunc<TQ3DummyClientPhase>; const ASetDown: TProc<Integer, Boolean>;
  const ADemoPlaying: TFunc<Boolean>; const AStopDemo: TProc; const ACgame: IQ3CgameCatcher);
begin
  inherited Create;
  if not Assigned(ANext) then
    raise EArgumentNilException.Create('ANext');
  if not Assigned(AUi) then
    raise EArgumentNilException.Create('AUi');
  if not Assigned(APhase) then
    raise EArgumentNilException.Create('APhase');
  FNext := ANext;
  FUi := AUi;
  FPhase := APhase;
  FSetDown := ASetDown;
  FDemoPlaying := ADemoPlaying;
  FStopDemo := AStopDemo;
  FCgame := ACgame;
  FQueue := TQueue<TGameHostEvent>.Create;
end;

destructor TQ3MenuInput.Destroy;
begin
  FQueue.Free;
  inherited Destroy;
end;

// "if ( down && ( key < 128 || key == K_MOUSE1 ) && clc.demoplaying && !cls.keyCatchers )": the key becomes
// Esc, which disconnects
function TQ3MenuInput.EndsDemo(AKey: Integer): Boolean;
const
  FIRST_SPECIAL_KEY = 128;
begin
  Result := Assigned(FDemoPlaying) and Assigned(FStopDemo) and FDemoPlaying() and
    (((AKey > 0) and (AKey < FIRST_SPECIAL_KEY)) or (AKey = TQ3KeyNumbers.OfButton(hmbLeft)));
  if Result then
    FStopDemo();
end;

function TQ3MenuInput.RunningUi: IQ3ClientUi;
begin
  Result := FUi();
  if Assigned(Result) and not Result.IsRunning then
    Result := nil;
end;

function TQ3MenuInput.ActiveUi: IQ3ClientUi;
begin
  Result := RunningUi;
  if Assigned(Result) and not Result.IsActive then
    Result := nil;
end;

class function TQ3MenuInput.IsKey(AKey: Integer): Boolean;
begin
  Result := (AKey > 0) and (AKey <= High(Byte));
end;

function TQ3MenuInput.IsActive: Boolean;
var
  LUi: IQ3ClientUi;
begin
  LUi := ActiveUi;
  Result := Assigned(LUi);
end;

procedure TQ3MenuInput.Post(const AEvent: TGameHostEvent);
var
  LUi: IQ3ClientUi;
begin
  LUi := RunningUi;
  // the order is kept also when the ui goes while events wait
  if Assigned(LUi) or (FQueue.Count > 0) then
    FQueue.Enqueue(AEvent)
  else
    FNext.Post(AEvent);
end;

procedure TQ3MenuInput.Deliver(const AMouse: IQ3MouseLook);
var
  LUi: IQ3ClientUi;
  LDeltaX: Integer;
  LDeltaY: Integer;
begin
  // the cursor moves before the clicks on it
  LUi := ActiveUi;
  if Assigned(LUi) and Assigned(AMouse) then
  begin
    AMouse.Read(LDeltaX, LDeltaY);
    // IN_MouseMove: no motion, no event
    if (LDeltaX <> 0) or (LDeltaY <> 0) then
      LUi.MouseEvent(LDeltaX, LDeltaY);
  end
  else if Assigned(FCgame) and FCgame.IsCatching then
    FCgame.MoveMouse(AMouse);
  while FQueue.Count > 0 do
    Route(FQueue.Dequeue);
end;

procedure TQ3MenuInput.Press(AKey: Integer);
begin
  if not IsKey(AKey) then
    Exit;
  Include(FDown, Byte(AKey));
  if Assigned(FSetDown) then
    FSetDown(AKey, True);
end;

// CL_KeyEvent: a release reaches ui when a menu is up, whatever the press reached
procedure TQ3MenuInput.Release(AKey: Integer);
var
  LUi: IQ3ClientUi;
begin
  if not IsKey(AKey) then
    Exit;
  Exclude(FDown, Byte(AKey));
  if Assigned(FSetDown) then
    FSetDown(AKey, False);
  LUi := ActiveUi;
  if Assigned(LUi) then
    LUi.KeyEvent(AKey, False);
end;

// CL_CharEvent: the console key is never a character
procedure TQ3MenuInput.CharacterDown(const AUi: IQ3ClientUi; const AEvent: TGameHostEvent);
var
  LCharacter: Integer;
begin
  case AEvent.VirtualKey of
    VK_BACK:
      LCharacter := BACKSPACE_CHARACTER;
    VK_TAB:
      LCharacter := TAB_CHARACTER;
    VK_RETURN:
      LCharacter := ENTER_CHARACTER;
    VK_ESCAPE:
      LCharacter := ESCAPE_CHARACTER;
  else
    case AEvent.Character of
      32..95, 97..125, 160..255:
        LCharacter := Integer(AEvent.Character);
    else
      Exit;
    end;
  end;
  AUi.KeyEvent(LCharacter or CHAR_FLAG, True);
end;

procedure TQ3MenuInput.KeyDown(const AEvent: TGameHostEvent);
var
  LUi: IQ3ClientUi;
  LKey: Integer;
begin
  LKey := TQ3KeyNumbers.OfKey(AEvent.VirtualKey, AEvent.ScanCode);
  Press(LKey);
  LUi := ActiveUi;
  if Assigned(LUi) then
  begin
    if IsKey(LKey) then
      LUi.KeyEvent(LKey, True);
    // WM_CHAR comes after WM_KEYDOWN, and the key may have closed the menu
    if LUi.IsActive then
      CharacterDown(LUi, AEvent);
    Exit;
  end;
  if EndsDemo(LKey) then
    Exit;
  // "escape always gets out of CGAME stuff"
  if (AEvent.VirtualKey = VK_ESCAPE) and Assigned(FCgame) and FCgame.IsCatching then
  begin
    FNext.Post(AEvent);
    Exit;
  end;
  LUi := RunningUi;
  // "escape is always handled special": in a game it opens the menu
  if (AEvent.VirtualKey = VK_ESCAPE) and Assigned(LUi) and (FPhase() = TQ3DummyClientPhase.Playing) then
    LUi.OpenMenu(Q3_UIMENU_INGAME)
  // disconnected: a second Esc may come before the main menu is opened again
  else if (AEvent.VirtualKey = VK_ESCAPE) and Assigned(LUi) and (FPhase() = TQ3DummyClientPhase.Waiting) then
    LUi.OpenMenu(Q3_UIMENU_MAIN)
  else
    FNext.Post(AEvent);
end;

procedure TQ3MenuInput.ButtonDown(const AEvent: TGameHostEvent);
var
  LUi: IQ3ClientUi;
  LKey: Integer;
begin
  LKey := TQ3KeyNumbers.OfButton(AEvent.Button);
  Press(LKey);
  LUi := ActiveUi;
  if not Assigned(LUi) then
  begin
    if not EndsDemo(LKey) then
      FNext.Post(AEvent);
  end
  else if IsKey(LKey) then
    LUi.KeyEvent(LKey, True);
end;

// MainWndProc: every notch is a press and a release
procedure TQ3MenuInput.Wheel(const AEvent: TGameHostEvent);
var
  LUi: IQ3ClientUi;
  LKey: Integer;
  LNotch: Integer;
begin
  LUi := ActiveUi;
  if not Assigned(LUi) then
  begin
    FNext.Post(AEvent);
    Exit;
  end;
  LKey := TQ3KeyNumbers.WHEEL_UP;
  if AEvent.WheelDelta < 0 then
    LKey := TQ3KeyNumbers.WHEEL_DOWN;
  for LNotch := 1 to Abs(AEvent.WheelDelta) div WHEEL_NOTCH do
  begin
    LUi.KeyEvent(LKey, True);
    LUi.KeyEvent(LKey, False);
  end;
end;

// Key_ClearStates
procedure TQ3MenuInput.ReleaseAll;
var
  LKey: Integer;
begin
  for LKey := 1 to High(Byte) do
    if Byte(LKey) in FDown then
      Release(LKey);
end;

procedure TQ3MenuInput.Route(const AEvent: TGameHostEvent);
begin
  case AEvent.Kind of
    hekKeyDown:
      KeyDown(AEvent);
    hekKeyUp:
      begin
        FNext.Post(AEvent);
        Release(TQ3KeyNumbers.OfKey(AEvent.VirtualKey, AEvent.ScanCode));
      end;
    hekMouseDown:
      ButtonDown(AEvent);
    hekMouseUp:
      begin
        FNext.Post(AEvent);
        Release(TQ3KeyNumbers.OfButton(AEvent.Button));
      end;
    hekMouseWheel:
      Wheel(AEvent);
  else
    begin
      // the releases are lost with the focus
      if (AEvent.Kind = hekActive) and not AEvent.Focused then
        ReleaseAll;
      FNext.Post(AEvent);
    end;
  end;
end;

end.

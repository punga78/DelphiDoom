{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the joystick of the client                  }
{                                                                              }
{  IN_StartupJoystick, JoyToF, JoyToI, joyDirectionKeys and IN_JoyMove         }
{  (win32\win_input.c), the joystick cvars of IN_Init. Based on the Quake III  }
{  Arena GPL Source Code (id Software). Copyright (C) 1999-2005 Id Software,   }
{  Inc. This unit is derived from the Quake III Arena source code and is       }
{  therefore available under the GNU General Public License, version 2 or (at  }
{  your option) any later version.                                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Joystick.Input;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Console.Q3.Intf,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Quake3.Joystick.Intf;

type
  /// <summary>
  ///   The joystick of win_input.c: the buttons are the keys JOY1..JOY32, the first four axes and the hat are the
  ///   arrows and JOY16..JOY27 (joyDirectionKeys), the fifth and sixth axes of a trackball move the mouse. The keys go
  ///   to the events of the window as the keyboard does (CL_KeyEvent: console, ui, cgame and the bindings see them),
  ///   with TQ3KeyNumbers.VirtualKeyOf. As in the C there is no SE_JOYSTICK_AXIS, so CL_JoystickMove has nothing to
  ///   read. Difference from the C, declared: the JOYn keys never reach TQ3InputState (it counts virtual keys), the
  ///   arrows do
  /// </summary>
  TQ3JoystickInput = class(TInterfacedObject, IQ3Joystick, IQ3JoystickBall)
  strict private
    const
      DIRECTION_COUNT = 16;
      // the bits of the hat in the direction state
      POV_FORWARD_BIT = 12;
      POV_BACKWARD_BIT = 13;
      POV_RIGHT_BIT = 14;
      POV_LEFT_BIT = 15;
      // the axes that are directions, and the six of a trackball
      DIRECTION_AXES = 4;
      BALL_AXIS_COUNT = 6;
      BALL_X_AXIS = 4;
      BALL_Y_AXIS = 5;
      BUTTON_BITS = 32;
    var
      FSystem: IQ3JoystickSystem;
      FEvents: IGameHostEventSink;
      FCVars: IQ3CVarSystem;
      FPrint: IQ3HostConsole;
      FAvailable: Boolean;
      FId: Cardinal;
      FCaps: TQ3JoystickCaps;
      FOldButtons: Cardinal;
      FOldDirections: Cardinal;
      FBallX: Integer;
      FBallY: Integer;
    procedure Print(const AText: string);
    procedure PostKey(AKeyNumber: Integer; ADown: Boolean);
    procedure Startup;
    procedure PostButtons(AButtons: Cardinal);
    procedure PostDirections(const APosition: TQ3JoystickPosition);
    procedure MoveBall(const APosition: TQ3JoystickPosition);
    procedure PrintDebug(const APosition: TQ3JoystickPosition);
    class function DirectionKey(AIndex: Integer): Integer; static;
    class function HexText(AValue: Cardinal): string; static;
  public
    /// <summary>
    ///   ASystem is the joystick API, AEvents the head of the events of the window, ACVars the cvars of the client,
    ///   APrint the console. EArgumentNilException if one is missing
    /// </summary>
    constructor Create(const ASystem: IQ3JoystickSystem; const AEvents: IGameHostEventSink;
      const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole);
    /// <summary>The cvars of IN_Init for the joystick (the latched values apply)</summary>
    class procedure Register(const ACVars: IQ3CVarSystem); static;
    /// <summary>JoyToF: from 0..65535 to -1..1</summary>
    class function AxisValue(AValue: Integer): Single; static;
    /// <summary>JoyToI: from 0..65535 to -32768..32767</summary>
    class function AxisOffset(AValue: Integer): Integer; static;
    /// <inheritdoc/>
    procedure Init;
    /// <inheritdoc/>
    procedure Frame;
    /// <inheritdoc/>
    procedure TakeMotion(out ADeltaX, ADeltaY: Integer);
    /// <summary>A joystick was found at the last Init</summary>
    function IsAvailable: Boolean;
  end;

implementation

uses
  DelphiDoom.Console.Q3.Types, DelphiDoom.Quake3.Input.KeyNumbers;

const
  SSystemIsNil = 'TQ3JoystickInput: the joystick system is nil';
  SEventsIsNil = 'TQ3JoystickInput: the events are nil';
  SCVarsIsNil = 'TQ3JoystickInput: the cvars are nil';
  SPrintIsNil = 'TQ3JoystickInput: the console is nil';

resourcestring
  SNotActive = 'Joystick is not active.';
  SNoDriver = 'joystick not found -- driver not present';
  SNoValidJoystick = 'joystick not found -- no valid joysticks (%s)';
  SInvalidCaps = 'joystick not found -- invalid joystick capabilities (%s)';
  SFound = 'Joystick found.';
  SName = 'Pname: %s';
  SOemVxd = 'OemVxD: %s';
  SRegistryKey = 'RegKey: %s';
  SButtons = 'Numbuttons: %d / %d';
  SAxes = 'Axis: %d / %d';
  SCaps = 'Caps: 0x%s';
  SHasPov = 'HASPOV';
  SNoPov = 'no POV';
  SDebugLine = '%8s %5d %5.2f %5.2f %5.2f %5.2f %6d %6d';

{ TQ3JoystickInput }

constructor TQ3JoystickInput.Create(const ASystem: IQ3JoystickSystem; const AEvents: IGameHostEventSink;
  const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole);
begin
  inherited Create;
  if not Assigned(ASystem) then
    raise EArgumentNilException.Create(SSystemIsNil);
  if not Assigned(AEvents) then
    raise EArgumentNilException.Create(SEventsIsNil);
  if not Assigned(ACVars) then
    raise EArgumentNilException.Create(SCVarsIsNil);
  if not Assigned(APrint) then
    raise EArgumentNilException.Create(SPrintIsNil);
  FSystem := ASystem;
  FEvents := AEvents;
  FCVars := ACVars;
  FPrint := APrint;
end;

class procedure TQ3JoystickInput.Register(const ACVars: IQ3CVarSystem);
begin
  ACVars.Get('in_joystick', '0', Q3_CVAR_ARCHIVE or Q3_CVAR_LATCH);
  ACVars.Get('in_joyBallScale', '0.02', Q3_CVAR_ARCHIVE);
  ACVars.Get('in_debugjoystick', '0', Q3_CVAR_TEMP);
  ACVars.Get('joy_threshold', '0.15', Q3_CVAR_ARCHIVE);
end;

class function TQ3JoystickInput.AxisValue(AValue: Integer): Single;
begin
  // move centerpoint to zero, convert range from -32768..32767 to -1..1
  Result := (AValue - 32768) / 32768.0;
  if Result < -1 then
    Result := -1;
  if Result > 1 then
    Result := 1;
end;

class function TQ3JoystickInput.AxisOffset(AValue: Integer): Integer;
begin
  Result := AValue - 32768;
end;

class function TQ3JoystickInput.HexText(AValue: Cardinal): string;
begin
  // %x of the C: the digits it needs, in lower case
  Result := LowerCase(IntToHex(AValue, 1));
end;

class function TQ3JoystickInput.DirectionKey(AIndex: Integer): Integer;
const
  // joyDirectionKeys: K_LEFTARROW, K_RIGHTARROW, K_UPARROW, K_DOWNARROW, then K_JOY16..K_JOY27
  ARROWS: array[0..3] of Integer = (134, 135, 132, 133);
  FIRST_JOYSTICK_DIRECTION = TQ3KeyNumbers.JOY1 + 15;
begin
  if AIndex < Length(ARROWS) then
    Result := ARROWS[AIndex]
  else
    Result := FIRST_JOYSTICK_DIRECTION + AIndex - Length(ARROWS);
end;

procedure TQ3JoystickInput.Print(const AText: string);
begin
  FPrint.Print(AnsiString(AText + #10));
end;

procedure TQ3JoystickInput.PostKey(AKeyNumber: Integer; ADown: Boolean);
var
  LEvent: TGameHostEvent;
begin
  if ADown then
    LEvent := TGameHostEvent.Make(hekKeyDown)
  else
    LEvent := TGameHostEvent.Make(hekKeyUp);
  LEvent.VirtualKey := TQ3KeyNumbers.VirtualKeyOf(AKeyNumber);
  FEvents.Post(LEvent);
end;

procedure TQ3JoystickInput.Startup;
var
  LDeviceCount: Cardinal;
  LResult: Cardinal;
  LPosition: TQ3JoystickPosition;
begin
  // assume no joystick
  FAvailable := False;
  if FCVars.VariableIntegerValue('in_joystick') = 0 then
  begin
    Print(SNotActive);
    Exit;
  end;
  // verify joystick driver is present
  LDeviceCount := FSystem.DeviceCount;
  if LDeviceCount = 0 then
  begin
    Print(SNoDriver);
    Exit;
  end;
  // cycle through the joystick ids for the first valid one; without one the id is past the last and the error is the
  // one of the last
  LResult := Q3_JOYERR_NOERROR;
  FId := 0;
  while FId < LDeviceCount do
  begin
    LResult := FSystem.GetPosition(FId, Q3_JOY_RETURNCENTERED, LPosition);
    if LResult = Q3_JOYERR_NOERROR then
      Break;
    Inc(FId);
  end;
  if LResult <> Q3_JOYERR_NOERROR then
  begin
    Print(Format(SNoValidJoystick, [HexText(LResult)]));
    Exit;
  end;
  // get the capabilities of the selected joystick
  FCaps := Default(TQ3JoystickCaps);
  LResult := FSystem.GetCaps(FId, FCaps);
  if LResult <> Q3_JOYERR_NOERROR then
  begin
    Print(Format(SInvalidCaps, [HexText(LResult)]));
    Exit;
  end;
  Print(SFound);
  Print(Format(SName, [FCaps.Name]));
  Print(Format(SOemVxd, [FCaps.OemVxd]));
  Print(Format(SRegistryKey, [FCaps.RegistryKey]));
  Print(Format(SButtons, [FCaps.ButtonCount, FCaps.MaxButtons]));
  Print(Format(SAxes, [FCaps.AxisCount, FCaps.MaxAxes]));
  Print(Format(SCaps, [HexText(FCaps.Caps)]));
  if FCaps.Caps and Q3_JOYCAPS_HASPOV <> 0 then
    Print(SHasPov)
  else
    Print(SNoPov);
  // old button and POV states default to no buttons pressed
  FOldButtons := 0;
  FOldDirections := 0;
  // mark the joystick as available
  FAvailable := True;
end;

procedure TQ3JoystickInput.Init;
begin
  Register(FCVars);
  Startup;
end;

procedure TQ3JoystickInput.PrintDebug(const APosition: TQ3JoystickPosition);
begin
  Print(Format(SDebugLine, [HexText(APosition.Buttons), APosition.Pov, AxisValue(Integer(APosition.Axes[0])),
    AxisValue(Integer(APosition.Axes[1])), AxisValue(Integer(APosition.Axes[2])),
    AxisValue(Integer(APosition.Axes[3])), AxisOffset(Integer(APosition.Axes[4])),
    AxisOffset(Integer(APosition.Axes[5]))], TFormatSettings.Invariant));
end;

procedure TQ3JoystickInput.PostButtons(AButtons: Cardinal);
var
  LIndex: Integer;
  LCount: Integer;
  LMask: Cardinal;
begin
  // a key event for each state change; JOYCAPS has 32 buttons at most, the bits of dwButtons
  LCount := FCaps.ButtonCount;
  if LCount > BUTTON_BITS then
    LCount := BUTTON_BITS;
  for LIndex := 0 to LCount - 1 do
  begin
    LMask := Cardinal(1) shl LIndex;
    if (AButtons and LMask <> 0) and (FOldButtons and LMask = 0) then
      PostKey(TQ3KeyNumbers.JOY1 + LIndex, True);
    if (AButtons and LMask = 0) and (FOldButtons and LMask <> 0) then
      PostKey(TQ3KeyNumbers.JOY1 + LIndex, False);
  end;
  FOldButtons := AButtons;
end;

procedure TQ3JoystickInput.PostDirections(const APosition: TQ3JoystickPosition);
var
  LDirections: Cardinal;
  LIndex: Integer;
  LAxisValue: Single;
  LThreshold: Single;
  LMask: Cardinal;
begin
  LDirections := 0;
  LThreshold := FCVars.VariableValue('joy_threshold');
  // convert main joystick motion into 6 direction button bits
  LIndex := 0;
  while (Cardinal(LIndex) < FCaps.AxisCount) and (LIndex < DIRECTION_AXES) do
  begin
    // the zero-centered value of the axis, in the order X, Y, Z, R
    LAxisValue := AxisValue(Integer(APosition.Axes[LIndex]));
    if LAxisValue < -LThreshold then
      LDirections := LDirections or (Cardinal(1) shl (LIndex * 2))
    else if LAxisValue > LThreshold then
      LDirections := LDirections or (Cardinal(1) shl (LIndex * 2 + 1));
    Inc(LIndex);
  end;
  // convert POV information from a direction into 4 button bits
  if (FCaps.Caps and Q3_JOYCAPS_HASPOV <> 0) and (APosition.Pov <> Q3_JOY_POVCENTERED) then
  begin
    if APosition.Pov = Q3_JOY_POVFORWARD then
      LDirections := LDirections or (Cardinal(1) shl POV_FORWARD_BIT);
    if APosition.Pov = Q3_JOY_POVBACKWARD then
      LDirections := LDirections or (Cardinal(1) shl POV_BACKWARD_BIT);
    if APosition.Pov = Q3_JOY_POVRIGHT then
      LDirections := LDirections or (Cardinal(1) shl POV_RIGHT_BIT);
    if APosition.Pov = Q3_JOY_POVLEFT then
      LDirections := LDirections or (Cardinal(1) shl POV_LEFT_BIT);
  end;
  // determine which bits have changed and key an auxillary event for each change
  for LIndex := 0 to DIRECTION_COUNT - 1 do
  begin
    LMask := Cardinal(1) shl LIndex;
    if (LDirections and LMask <> 0) and (FOldDirections and LMask = 0) then
      PostKey(DirectionKey(LIndex), True);
    if (LDirections and LMask = 0) and (FOldDirections and LMask <> 0) then
      PostKey(DirectionKey(LIndex), False);
  end;
  FOldDirections := LDirections;
end;

procedure TQ3JoystickInput.MoveBall(const APosition: TQ3JoystickPosition);
var
  LScale: Single;
  LX: Single;
  LY: Single;
  LDeltaX: Integer;
  LDeltaY: Integer;
begin
  // if there is a trackball like interface, simulate mouse moves
  if FCaps.AxisCount < BALL_AXIS_COUNT then
    Exit;
  LScale := FCVars.VariableValue('in_joyBallScale');
  // int * float in float, then into an int: towards zero
  LX := AxisOffset(Integer(APosition.Axes[BALL_X_AXIS])) * LScale;
  LY := AxisOffset(Integer(APosition.Axes[BALL_Y_AXIS])) * LScale;
  LDeltaX := Trunc(LX);
  LDeltaY := Trunc(LY);
  if (LDeltaX <> 0) or (LDeltaY <> 0) then
  begin
    Inc(FBallX, LDeltaX);
    Inc(FBallY, LDeltaY);
  end;
end;

procedure TQ3JoystickInput.Frame;
var
  LPosition: TQ3JoystickPosition;
begin
  // verify joystick is available and that the user wants to use it
  if not FAvailable then
    Exit;
  // collect the joystick data, if possible; one read error leaves the joystick on and the state as it was
  if FSystem.GetPosition(FId, Q3_JOY_RETURNALL, LPosition) <> Q3_JOYERR_NOERROR then
    Exit;
  if FCVars.VariableIntegerValue('in_debugjoystick') <> 0 then
    PrintDebug(LPosition);
  PostButtons(LPosition.Buttons);
  PostDirections(LPosition);
  MoveBall(LPosition);
end;

procedure TQ3JoystickInput.TakeMotion(out ADeltaX, ADeltaY: Integer);
begin
  ADeltaX := FBallX;
  ADeltaY := FBallY;
  FBallX := 0;
  FBallY := 0;
end;

function TQ3JoystickInput.IsAvailable: Boolean;
begin
  Result := FAvailable;
end;

end.

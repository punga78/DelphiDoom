{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the user command from keys and mouse        }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_CreateCmd,   }
{  CL_AdjustAngles, CL_CmdButtons, CL_KeyMove, CL_MouseMove (cl_input.c).      }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Quake3.Input.UserCmdBuilder;
{$I DelphiDoom.Quake3.inc}

// Overflow and range checks are off: the times and the angles are 32 bit ints of the C.

interface

uses
  DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Quake3.Types, DelphiDoom.Quake3.Input.Intf,
  DelphiDoom.Quake3.Console.Intf;

type
  /// <summary>
  ///   CL_CreateCmd with the default values of the cvars (cl_run 1, sensitivity 5, m_yaw and m_pitch 0.022,
  ///   cl_yawspeed and cl_pitchspeed 140) from the buttons the bindings press. The events of the window have no
  ///   time, so a button let go during the frame counts as half of it (what the C does without a time)
  /// </summary>
  TQ3UserCmdBuilder = class(TInterfacedObject, IQ3UserCmdSource)
  strict private
    FKeys: IQ3KeyInput;
    FButtons: IQ3ButtonState;
    FMouse: IQ3MouseLook;
    FConsole: IQ3ConsoleState;
    FChat: IQ3ChatState;
    FYaw: Single;
    FPitch: Single;
    FGamestate: Integer;
    function IsConsoleOpen: Boolean;
    function IsTalking: Boolean;
    procedure AdjustAngles(AMilliseconds: Integer);
    procedure CommandButtons(var ACommand: TQ3UserCmd);
    procedure KeyMove(var ACommand: TQ3UserCmd);
    procedure MouseMove(var ACommand: TQ3UserCmd; ASensitivity: Single);
    class function ClampChar(AValue: Integer): ShortInt; static;
    class function AngleToShort(AAngle: Single): Integer; static;
  public
    /// <summary>
    ///   AKeys says whether any key is down, AButtons what the bindings pressed; AMouse may be nil (no mouse);
    ///   AConsole is the console of the window and AChat its chat line (nil: there is none); both make the player
    ///   "talking", only the console stops the mouse. EArgumentNilException if AKeys or AButtons is nil
    /// </summary>
    constructor Create(const AKeys: IQ3KeyInput; const AButtons: IQ3ButtonState; const AMouse: IQ3MouseLook;
      const AConsole: IQ3ConsoleState = nil; const AChat: IQ3ChatState = nil);
    /// <summary>The view angles start from 0 again with every gamestate (CL_ClearState)</summary>
    function CreateCommand(const AContext: TQ3CommandContext): TQ3HostUserCmd;
  end;

implementation

uses
  System.SysUtils;

const
  PITCH_ANGLE = 0;
  YAW_ANGLE = 1;
  // usercmd_t buttons
  BUTTON_TALK = 2;
  BUTTON_WALKING = 16;
  BUTTON_ANY = 2048;
  RUN_SPEED = 127;
  WALK_SPEED = 64;
  MAXIMUM_FRAME_MILLISECONDS = 200;
  MAXIMUM_PITCH_STEP = 90;
  MOUSE_SENSITIVITY = 5;
  MOUSE_YAW = 0.022;
  MOUSE_PITCH = 0.022;
  MOUSE_SIDE = 0.25;
  MOUSE_FORWARD = 0.25;
  TURN_SPEED = 140;
  TURN_SPEED_KEY = 1.5;

{ TQ3UserCmdBuilder }

constructor TQ3UserCmdBuilder.Create(const AKeys: IQ3KeyInput; const AButtons: IQ3ButtonState;
  const AMouse: IQ3MouseLook; const AConsole: IQ3ConsoleState; const AChat: IQ3ChatState);
begin
  inherited Create;
  if not Assigned(AKeys) then
    raise EArgumentNilException.Create('AKeys');
  if not Assigned(AButtons) then
    raise EArgumentNilException.Create('AButtons');
  FKeys := AKeys;
  FButtons := AButtons;
  FMouse := AMouse;
  FConsole := AConsole;
  FChat := AChat;
end;

// cls.keyCatchers of the window: the console or the chat line
function TQ3UserCmdBuilder.IsTalking: Boolean;
begin
  Result := IsConsoleOpen or (Assigned(FChat) and FChat.IsActive);
end;

function TQ3UserCmdBuilder.IsConsoleOpen: Boolean;
begin
  Result := Assigned(FConsole) and FConsole.IsOpen;
end;

class function TQ3UserCmdBuilder.ClampChar(AValue: Integer): ShortInt;
begin
  if AValue < Low(ShortInt) then
    Result := Low(ShortInt)
  else if AValue > High(ShortInt) then
    Result := High(ShortInt)
  else
    Result := AValue;
end;

class function TQ3UserCmdBuilder.AngleToShort(AAngle: Single): Integer;
begin
  Result := Trunc(AAngle * 65536 / 360) and $FFFF;
end;

procedure TQ3UserCmdBuilder.AdjustAngles(AMilliseconds: Integer);
var
  LSpeed: Single;
begin
  LSpeed := 0.001 * AMilliseconds;
  if FButtons.IsActive(qbSpeed) then
    LSpeed := LSpeed * TURN_SPEED_KEY;
  if not FButtons.IsActive(qbStrafe) then
  begin
    FYaw := FYaw - LSpeed * TURN_SPEED * FButtons.State(qbTurnRight);
    FYaw := FYaw + LSpeed * TURN_SPEED * FButtons.State(qbTurnLeft);
  end;
  FPitch := FPitch - LSpeed * TURN_SPEED * FButtons.State(qbLookUp);
  FPitch := FPitch + LSpeed * TURN_SPEED * FButtons.State(qbLookDown);
end;

// CL_CmdButtons
procedure TQ3UserCmdBuilder.CommandButtons(var ACommand: TQ3UserCmd);
var
  LButton: TQ3Button;
begin
  // a button pressed and let go within the frame is sent too
  for LButton := qbButton0 to qbButton14 do
    if FButtons.IsActive(LButton) or FButtons.WasPressed(LButton) then
      ACommand.Buttons := ACommand.Buttons or (1 shl (Ord(LButton) - Ord(qbButton0)));
  // cls.keyCatchers: the others see the player talking, and no key counts as "any"
  if IsTalking then
    ACommand.Buttons := ACommand.Buttons or BUTTON_TALK
  else if FKeys.IsAnyHeld then
    ACommand.Buttons := ACommand.Buttons or BUTTON_ANY;
end;

procedure TQ3UserCmdBuilder.KeyMove(var ACommand: TQ3UserCmd);
var
  LSpeed: Integer;
  LForward: Integer;
  LSide: Integer;
  LUp: Integer;
begin
  // cl_run is 1: the speed key walks
  LSpeed := RUN_SPEED;
  if FButtons.IsActive(qbSpeed) then
  begin
    ACommand.Buttons := ACommand.Buttons or BUTTON_WALKING;
    LSpeed := WALK_SPEED;
  end;
  // every += of the C truncates toward zero on its own
  LSide := 0;
  if FButtons.IsActive(qbStrafe) then
  begin
    LSide := Trunc(LSide + LSpeed * FButtons.State(qbTurnRight));
    LSide := Trunc(LSide - LSpeed * FButtons.State(qbTurnLeft));
  end;
  LSide := Trunc(LSide + LSpeed * FButtons.State(qbMoveRight));
  LSide := Trunc(LSide - LSpeed * FButtons.State(qbMoveLeft));
  LUp := Trunc(LSpeed * FButtons.State(qbUp));
  LUp := Trunc(LUp - LSpeed * FButtons.State(qbDown));
  LForward := Trunc(LSpeed * FButtons.State(qbForward));
  LForward := Trunc(LForward - LSpeed * FButtons.State(qbBack));
  ACommand.ForwardMove := ClampChar(LForward);
  ACommand.RightMove := ClampChar(LSide);
  ACommand.UpMove := ClampChar(LUp);
end;

procedure TQ3UserCmdBuilder.MouseMove(var ACommand: TQ3UserCmd; ASensitivity: Single);
var
  LDeltaX: Integer;
  LDeltaY: Integer;
  LScale: Single;
  LX: Single;
  LY: Single;
begin
  if not Assigned(FMouse) then
    Exit;
  FMouse.Read(LDeltaX, LDeltaY);
  // read and thrown away while the console is down, or closing it would turn by all that was moved meanwhile
  if IsConsoleOpen then
    Exit;
  // the sensitivity of cgame scales it (the field of view of a zoom); no acceleration, no smoothing
  LScale := MOUSE_SENSITIVITY * ASensitivity;
  LX := LDeltaX * LScale;
  LY := LDeltaY * LScale;
  if (LX = 0) and (LY = 0) then
    Exit;
  // freelook, unless the strafe key turns the mouse into movement
  if FButtons.IsActive(qbStrafe) then
  begin
    ACommand.RightMove := ClampChar(Trunc(ACommand.RightMove + MOUSE_SIDE * LX));
    ACommand.ForwardMove := ClampChar(Trunc(ACommand.ForwardMove - MOUSE_FORWARD * LY));
  end
  else
  begin
    FYaw := FYaw - MOUSE_YAW * LX;
    FPitch := FPitch + MOUSE_PITCH * LY;
  end;
end;

function TQ3UserCmdBuilder.CreateCommand(const AContext: TQ3CommandContext): TQ3HostUserCmd;
var
  LCommand: TQ3UserCmd;
  LOldPitch: Single;
  LMilliseconds: Integer;
begin
  if AContext.Gamestate <> FGamestate then
  begin
    FGamestate := AContext.Gamestate;
    FYaw := 0;
    FPitch := 0;
  end;
  LMilliseconds := AContext.Milliseconds;
  if LMilliseconds > MAXIMUM_FRAME_MILLISECONDS then
    LMilliseconds := MAXIMUM_FRAME_MILLISECONDS;
  LOldPitch := FPitch;
  LCommand := Default(TQ3UserCmd);
  AdjustAngles(LMilliseconds);
  CommandButtons(LCommand);
  KeyMove(LCommand);
  MouseMove(LCommand, AContext.Sensitivity);
  // the angles must not wrap
  if FPitch - LOldPitch > MAXIMUM_PITCH_STEP then
    FPitch := LOldPitch + MAXIMUM_PITCH_STEP
  else if LOldPitch - FPitch > MAXIMUM_PITCH_STEP then
    FPitch := LOldPitch - MAXIMUM_PITCH_STEP;
  LCommand.Weapon := Byte(AContext.Weapon);
  LCommand.ServerTime := AContext.ServerTime;
  LCommand.Angles[PITCH_ANGLE] := AngleToShort(FPitch);
  LCommand.Angles[YAW_ANGLE] := AngleToShort(FYaw);
  FKeys.NextFrame;
  FButtons.NextFrame;
  Move(LCommand, Result[0], SizeOf(Result));
end;

end.

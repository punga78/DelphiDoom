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
  DelphiDoom.Quake3.Console.Intf, DelphiDoom.Quake3.Menu.Intf;

type
  /// <summary>
  ///   CL_CreateCmd from the buttons the bindings press, with the cvars of the client read at every command. The
  ///   events of the window have no time, so a button let go during the frame counts as half of it (what the C does
  ///   without a time). There is no CL_JoystickMove (the joystick of win_input.c posts keys and mouse moves, never an
  ///   SE_JOYSTICK_AXIS) and no cl_showmouserate
  /// </summary>
  TQ3UserCmdBuilder = class(TInterfacedObject, IQ3UserCmdSource)
  strict private
    FKeys: IQ3KeyInput;
    FButtons: IQ3ButtonState;
    FMouse: IQ3MouseLook;
    FConsole: IQ3ConsoleState;
    FChat: IQ3ChatState;
    FSettings: IQ3MoveSettings;
    FCentering: IQ3ViewCentering;
    FMenu: IQ3MenuState;
    FCgame: IQ3CgameCatcher;
    // the settings of the command being made
    FMove: TQ3MoveSettings;
    FPreviousX: Integer;
    FPreviousY: Integer;
    FMouseLookHeld: Boolean;
    FYaw: Single;
    FPitch: Single;
    FGamestate: Integer;
    function IsConsoleOpen: Boolean;
    function IsTalking: Boolean;
    procedure AdjustAngles(AMilliseconds: Integer);
    procedure CommandButtons(var ACommand: TQ3UserCmd);
    procedure KeyMove(var ACommand: TQ3UserCmd);
    procedure MouseMove(var ACommand: TQ3UserCmd; ASensitivity: Single; AMilliseconds: Integer);
    function IsCenteringAsked: Boolean;
    class function ClampChar(AValue: Single): ShortInt; static;
    class function AngleToShort(AAngle: Single): Integer; static;
  public
    /// <summary>
    ///   AKeys says whether any key is down, AButtons what the bindings pressed; AMouse may be nil (no mouse);
    ///   AConsole is the console of the window and AChat its chat line (nil: there is none); both make the player
    ///   "talking", only the console stops the mouse. ASettings are the cvars (nil: the values they are born with)
    ///   and ACentering the "centerview" command (nil: none). A menu (AMenu) makes the player "talking" too.
    ///   EArgumentNilException if AKeys or AButtons is nil
    /// </summary>
    constructor Create(const AKeys: IQ3KeyInput; const AButtons: IQ3ButtonState; const AMouse: IQ3MouseLook;
      const AConsole: IQ3ConsoleState = nil; const AChat: IQ3ChatState = nil; const ASettings: IQ3MoveSettings = nil;
      const ACentering: IQ3ViewCentering = nil; const AMenu: IQ3MenuState = nil;
      const ACgame: IQ3CgameCatcher = nil);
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

{ TQ3UserCmdBuilder }

constructor TQ3UserCmdBuilder.Create(const AKeys: IQ3KeyInput; const AButtons: IQ3ButtonState;
  const AMouse: IQ3MouseLook; const AConsole: IQ3ConsoleState; const AChat: IQ3ChatState;
  const ASettings: IQ3MoveSettings; const ACentering: IQ3ViewCentering; const AMenu: IQ3MenuState;
  const ACgame: IQ3CgameCatcher);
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
  FSettings := ASettings;
  FCentering := ACentering;
  FMenu := AMenu;
  FCgame := ACgame;
end;

// cls.keyCatchers of the window: the console, the chat line, a menu or cgame
function TQ3UserCmdBuilder.IsTalking: Boolean;
begin
  Result := IsConsoleOpen or (Assigned(FChat) and FChat.IsActive) or (Assigned(FMenu) and FMenu.IsActive) or
    (Assigned(FCgame) and FCgame.IsCatching);
end;

function TQ3UserCmdBuilder.IsConsoleOpen: Boolean;
begin
  Result := Assigned(FConsole) and FConsole.IsOpen;
end;

// (int) and then ClampChar; clamped as a float, so that a huge cvar does not leave the integers
class function TQ3UserCmdBuilder.ClampChar(AValue: Single): ShortInt;
begin
  if AValue <= Low(ShortInt) then
    Result := Low(ShortInt)
  else if AValue >= High(ShortInt) then
    Result := High(ShortInt)
  else
    Result := Trunc(AValue);
end;

class function TQ3UserCmdBuilder.AngleToShort(AAngle: Single): Integer;
const
  // beyond a 32 bit int the (int) of the x86 gives 0x80000000, whose low 16 bits are 0
  INTEGER_LIMIT = 2147483648.0;
var
  LUnits: Double;
begin
  LUnits := AAngle * 65536 / 360;
  if Abs(LUnits) >= INTEGER_LIMIT then
    Exit(0);
  Result := Trunc(LUnits) and $FFFF;
end;

procedure TQ3UserCmdBuilder.AdjustAngles(AMilliseconds: Integer);
var
  LSpeed: Single;
begin
  LSpeed := 0.001 * AMilliseconds;
  if FButtons.IsActive(qbSpeed) then
    LSpeed := LSpeed * FMove.AngleSpeedKey;
  if not FButtons.IsActive(qbStrafe) then
  begin
    FYaw := FYaw - LSpeed * FMove.YawSpeed * FButtons.State(qbTurnRight);
    FYaw := FYaw + LSpeed * FMove.YawSpeed * FButtons.State(qbTurnLeft);
  end;
  FPitch := FPitch - LSpeed * FMove.PitchSpeed * FButtons.State(qbLookUp);
  FPitch := FPitch + LSpeed * FMove.PitchSpeed * FButtons.State(qbLookDown);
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
  // in_speed.active ^ cl_run->integer: with cl_run the speed key walks, without it runs
  if (Ord(FButtons.IsActive(qbSpeed)) xor FMove.Run) <> 0 then
    LSpeed := RUN_SPEED
  else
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

procedure TQ3UserCmdBuilder.MouseMove(var ACommand: TQ3UserCmd; ASensitivity: Single; AMilliseconds: Integer);
var
  LDeltaX: Integer;
  LDeltaY: Integer;
  LRate: Single;
  LScale: Single;
  LX: Single;
  LY: Single;
begin
  if not Assigned(FMouse) then
    Exit;
  FMouse.Read(LDeltaX, LDeltaY);
  // read and thrown away while the console is down, or closing it would turn by all that was moved meanwhile
  // the mouse is also lost when cgame catches it (CL_MouseEvent gives it to CG_MOUSE_EVENT)
  if IsConsoleOpen or (Assigned(FCgame) and FCgame.IsCatching) then
  begin
    FPreviousX := 0;
    FPreviousY := 0;
    Exit;
  end;
  LX := LDeltaX;
  LY := LDeltaY;
  // mouse smoothing: the mean of this reading and the one before
  if FMove.MouseFilter then
  begin
    LX := (LDeltaX + FPreviousX) * 0.5;
    LY := (LDeltaY + FPreviousY) * 0.5;
  end;
  FPreviousX := LDeltaX;
  FPreviousY := LDeltaY;
  LRate := 0;
  if AMilliseconds > 0 then
    LRate := Sqrt(LX * LX + LY * LY) / AMilliseconds;
  // the sensitivity of cgame scales it (the field of view of a zoom)
  LScale := (FMove.Sensitivity + LRate * FMove.MouseAccel) * ASensitivity;
  LX := LX * LScale;
  LY := LY * LScale;
  if (LX = 0) and (LY = 0) then
    Exit;
  // the strafe key turns the mouse into movement
  if FButtons.IsActive(qbStrafe) then
    ACommand.RightMove := ClampChar(ACommand.RightMove + FMove.MouseSide * LX)
  else
    FYaw := FYaw - FMove.MouseYaw * LX;
  if (FButtons.IsActive(qbMouseLook) or (FMove.FreeLook <> 0)) and not FButtons.IsActive(qbStrafe) then
    FPitch := FPitch + FMove.MousePitch * LY
  else
    ACommand.ForwardMove := ClampChar(ACommand.ForwardMove - FMove.MouseForward * LY);
end;

// the "centerview" command, and IN_MLookUp: "-mlook" without freelook centres the view too
function TQ3UserCmdBuilder.IsCenteringAsked: Boolean;
var
  LReleased: Boolean;
begin
  LReleased := (FMouseLookHeld or FButtons.WasPressed(qbMouseLook)) and not FButtons.IsActive(qbMouseLook);
  FMouseLookHeld := FButtons.IsActive(qbMouseLook);
  Result := Assigned(FCentering) and FCentering.TakeRequest;
  if LReleased and (FMove.FreeLook = 0) then
    Result := True;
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
  if Assigned(FSettings) then
    FMove := FSettings.Current
  else
    FMove := TQ3MoveSettings.Defaults;
  // IN_CenterView runs from the command buffer, before CL_CreateCmd takes the old angles
  if IsCenteringAsked then
    FPitch := -(AContext.DeltaPitch * (360 / 65536));
  LOldPitch := FPitch;
  LCommand := Default(TQ3UserCmd);
  AdjustAngles(LMilliseconds);
  CommandButtons(LCommand);
  KeyMove(LCommand);
  MouseMove(LCommand, AContext.Sensitivity, LMilliseconds);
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

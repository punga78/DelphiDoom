{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the contracts of the input of the client    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Input.Intf;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Q3Host.Client.Types, DelphiDoom.Quake3.Types;

type
  /// <summary>
  ///   The buttons of cl_input.c that the bindings press: the movement ones and the 15 of the user command
  ///   (qbButton0 is the fire, qbButton1 the talk balloon, qbButton2 the item held)
  /// </summary>
  TQ3Button = (qbForward, qbBack, qbMoveLeft, qbMoveRight, qbTurnLeft, qbTurnRight, qbLookUp, qbLookDown, qbUp,
    qbDown, qbSpeed, qbStrafe, qbMouseLook, qbButton0, qbButton1, qbButton2, qbButton3, qbButton4, qbButton5,
    qbButton6, qbButton7, qbButton8, qbButton9, qbButton10, qbButton11, qbButton12, qbButton13, qbButton14);

  /// <summary>What the buttons did since the last NextFrame</summary>
  // stile-ok: S05 contratti dell'input
  IQ3ButtonState = interface
    ['{B7E2A5C1-3F84-4D69-A0B2-9C6D1E48F357}']
    /// <summary>The button is down</summary>
    function IsActive(AButton: TQ3Button): Boolean;
    /// <summary>The button went down since the last frame, also if it is up again</summary>
    function WasPressed(AButton: TQ3Button): Boolean;
    /// <summary>CL_KeyState: the fraction of the frame the button was down</summary>
    function State(AButton: TQ3Button): Single;
    /// <summary>Forgets the presses and releases: they have gone into a command</summary>
    procedure NextFrame;
  end;

  /// <summary>
  ///   Keys and mouse buttons of the client, by virtual key of Windows (VK_LBUTTON, VK_RBUTTON and VK_MBUTTON are the
  ///   buttons): what is down now and what went down or up since the last NextFrame
  /// </summary>
  // stile-ok: S05 contratti dell'input
  IQ3KeyInput = interface
    ['{6E1B4A90-2D57-4C83-9F06-B3A8E5D1C742}']
    /// <summary>The key is down</summary>
    function IsHeld(AKey: Integer): Boolean;
    /// <summary>The key went down since the last frame, also if it is up again</summary>
    function WasPressed(AKey: Integer): Boolean;
    /// <summary>The key went up since the last frame</summary>
    function WasReleased(AKey: Integer): Boolean;
    /// <summary>Some key or button is down (anykeydown)</summary>
    function IsAnyHeld: Boolean;
    /// <summary>The player has asked to leave (Esc, or the window is being closed)</summary>
    function IsQuitRequested: Boolean;
    /// <summary>Forgets the presses and releases: they have gone into a command</summary>
    procedure NextFrame;
  end;

  /// <summary>The cursor of the system, in pixels of the screen</summary>
  // stile-ok: S05 contratti dell'input
  IQ3Cursor = interface
    ['{C4D82F13-7A9E-4B56-8C20-5E1F3A9D6B84}']
    /// <summary>Where the cursor is</summary>
    procedure GetPosition(out AX, AY: Integer);
    /// <summary>Moves the cursor</summary>
    procedure SetPosition(AX, AY: Integer);
  end;

  /// <summary>The relative motion of the mouse</summary>
  // stile-ok: S05 contratti dell'input
  IQ3MouseLook = interface
    ['{91A6C3E8-04BD-4F2A-A7D5-28E9B160F4C3}']
    /// <summary>What the mouse moved since the last call, positive right and down; 0 while it is not taken</summary>
    procedure Read(out ADeltaX, ADeltaY: Integer);
  end;

  /// <summary>The cvars of CL_Init that make the user command, as read for one command</summary>
  // stile-ok: S05 contratti dell'input
  TQ3MoveSettings = record
    /// <summary>cl_run</summary>
    Run: Integer;
    /// <summary>cl_freelook</summary>
    FreeLook: Integer;
    /// <summary>m_filter</summary>
    MouseFilter: Boolean;
    /// <summary>sensitivity</summary>
    Sensitivity: Single;
    /// <summary>cl_mouseAccel</summary>
    MouseAccel: Single;
    /// <summary>m_pitch</summary>
    MousePitch: Single;
    /// <summary>m_yaw</summary>
    MouseYaw: Single;
    /// <summary>m_forward</summary>
    MouseForward: Single;
    /// <summary>m_side</summary>
    MouseSide: Single;
    /// <summary>cl_yawspeed</summary>
    YawSpeed: Single;
    /// <summary>cl_pitchspeed</summary>
    PitchSpeed: Single;
    /// <summary>cl_anglespeedkey</summary>
    AngleSpeedKey: Single;
    /// <summary>The values the cvars are born with</summary>
    class function Defaults: TQ3MoveSettings; static;
  end;

  /// <summary>Where the command maker reads how to move</summary>
  // stile-ok: S05 contratti dell'input
  IQ3MoveSettings = interface
    ['{7B52E0D4-1C9A-4F38-B6E7-20A4D95C8F13}']
    /// <summary>The settings as they are now</summary>
    function Current: TQ3MoveSettings;
  end;

  /// <summary>A "centerview" that waits for the next command</summary>
  // stile-ok: S05 contratti dell'input
  IQ3ViewCentering = interface
    ['{E3A9C71F-5D20-4B84-9A3E-C68F1B0D5274}']
    /// <summary>True once after the view was asked to be centred</summary>
    function TakeRequest: Boolean;
  end;

  /// <summary>Makes the user commands of the client (CL_CreateCmd)</summary>
  // stile-ok: S05 contratti dell'input
  IQ3UserCmdSource = interface
    ['{2F7C9B45-E613-4D08-B1A4-7C85D2E3096F}']
    /// <summary>The command of this frame</summary>
    function CreateCommand(const AContext: TQ3CommandContext): TQ3HostUserCmd;
  end;

implementation

{ TQ3MoveSettings }

class function TQ3MoveSettings.Defaults: TQ3MoveSettings;
begin
  Result := Default(TQ3MoveSettings);
  Result.Run := 1;
  Result.FreeLook := 1;
  Result.Sensitivity := 5;
  Result.MousePitch := 0.022;
  Result.MouseYaw := 0.022;
  Result.MouseForward := 0.25;
  Result.MouseSide := 0.25;
  Result.YawSpeed := 140;
  Result.PitchSpeed := 140;
  Result.AngleSpeedKey := 1.5;
end;

end.

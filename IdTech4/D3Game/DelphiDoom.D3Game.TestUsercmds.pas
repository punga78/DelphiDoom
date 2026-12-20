{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a synthetic usercmd for the tests          }
{                                                                              }
{  Written for the repository: the usercmd of a program with no input devices  }
{  (Doom3 -headless), set by a console command, so that a run can press the    }
{  attack button and send the impulses of the weapons. It is not in the        }
{  original.                                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.TestUsercmds;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.Usercmds.Intf;

type
  /// <summary>
  ///   A usercmd that holds the buttons it is told and sends an impulse once (it flips UCF_IMPULSE_SEQUENCE, as the
  ///   usercmd generator does). With no command it is empty: the player presses nothing.
  /// </summary>
  TD3TestUsercmds = class(TInterfacedObject, ID3UsercmdSource)
  strict private
    FButtons: Byte;
    FImpulse: ShortInt;
    FFlags: Byte;
    FForwardMove: ShortInt;
    FRightMove: ShortInt;
    FYaw: SmallInt;
  public
    /// <summary>The name of the console command</summary>
    const CommandName = 'testUsercmd';
    /// <summary>The text of the help of the command</summary>
    const CommandDescription = 'test aid: testUsercmd attack 0|1, testUsercmd impulse <n>, testUsercmd forward <n>, ' +
      'testUsercmd right <n>, testUsercmd yaw <short angle>, testUsercmd clear';
    /// <summary>The command of the tic: the buttons held, the last impulse and its sequence bit</summary>
    function TicCmd(const ATicNumber: Integer): TD3Usercmd;
    /// <summary>Holds or releases the buttons of the mask (BUTTON_*)</summary>
    procedure SetButtons(const AMask: Byte; const ADown: Boolean);
    /// <summary>Sends an impulse (IMPULSE_*) at the next think of the player</summary>
    procedure SendImpulse(const AImpulse: Integer);
    /// <summary>Releases every button</summary>
    procedure Clear;
    /// <summary>usercmd.forwardmove and rightmove of every tic (-127..127)</summary>
    procedure SetMoves(const AForwardMove, ARightMove: Integer);
    /// <summary>usercmd.angles[ YAW ] of every tic, as a short (ANGLE2SHORT: 16384 is 90 degrees)</summary>
    procedure SetYaw(const AYaw: Integer);
    /// <summary>
    ///   The console command: <c>attack 1</c> holds the attack button, <c>attack 0</c> releases it,
    ///   <c>impulse &lt;n&gt;</c> sends an impulse, <c>forward</c>/<c>right &lt;n&gt;</c> move,
    ///   <c>yaw &lt;n&gt;</c> turns,
    ///   <c>clear</c> releases the buttons; false for anything else
    /// </summary>
    function Execute(const AArgs: TIdCmdArgs): Boolean;
    /// <summary>The buttons held</summary>
    property Buttons: Byte read FButtons;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.Strings, DelphiDoom.IdLib.Math.Math;

function TD3TestUsercmds.TicCmd(const ATicNumber: Integer): TD3Usercmd;
begin
  Result := Default(TD3Usercmd);
  Result.GameFrame := ATicNumber;
  Result.Buttons := FButtons;
  Result.Impulse := FImpulse;
  Result.Flags := FFlags;
  Result.ForwardMove := FForwardMove;
  Result.RightMove := FRightMove;
  // YAW of the angles
  Result.Angles[1] := FYaw;
end;

procedure TD3TestUsercmds.SetMoves(const AForwardMove, ARightMove: Integer);
begin
  FForwardMove := ShortInt(TIdMath.ClampInt(-127, 127, AForwardMove));
  FRightMove := ShortInt(TIdMath.ClampInt(-127, 127, ARightMove));
end;

procedure TD3TestUsercmds.SetYaw(const AYaw: Integer);
begin
  // a short wraps, as ANGLE2SHORT does
  FYaw := SmallInt(AYaw and $FFFF);
end;

procedure TD3TestUsercmds.SetButtons(const AMask: Byte; const ADown: Boolean);
begin
  if ADown then
    FButtons := FButtons or AMask
  else
    FButtons := FButtons and not AMask;
end;

procedure TD3TestUsercmds.SendImpulse(const AImpulse: Integer);
begin
  FImpulse := ShortInt(AImpulse);
  FFlags := FFlags xor UCF_IMPULSE_SEQUENCE;
end;

procedure TD3TestUsercmds.Clear;
begin
  FButtons := 0;
end;

function TD3TestUsercmds.Execute(const AArgs: TIdCmdArgs): Boolean;
var
  LValue: Integer;
begin
  Result := True;
  if (AArgs.Argc = 3) and (TIdStrings.Icmp(AArgs.Argv(1), 'attack') = 0) and
    TryStrToInt(string(AArgs.Argv(2)), LValue) then
    SetButtons(BUTTON_ATTACK, LValue <> 0)
  else if (AArgs.Argc = 3) and (TIdStrings.Icmp(AArgs.Argv(1), 'impulse') = 0) and
    TryStrToInt(string(AArgs.Argv(2)), LValue) then
    SendImpulse(LValue)
  else if (AArgs.Argc = 3) and (TIdStrings.Icmp(AArgs.Argv(1), 'forward') = 0) and
    TryStrToInt(string(AArgs.Argv(2)), LValue) then
    SetMoves(LValue, FRightMove)
  else if (AArgs.Argc = 3) and (TIdStrings.Icmp(AArgs.Argv(1), 'right') = 0) and
    TryStrToInt(string(AArgs.Argv(2)), LValue) then
    SetMoves(FForwardMove, LValue)
  else if (AArgs.Argc = 3) and (TIdStrings.Icmp(AArgs.Argv(1), 'yaw') = 0) and
    TryStrToInt(string(AArgs.Argv(2)), LValue) then
    SetYaw(LValue)
  else if (AArgs.Argc = 2) and (TIdStrings.Icmp(AArgs.Argv(1), 'clear') = 0) then
    Clear
  else
    Result := False;
end;

end.

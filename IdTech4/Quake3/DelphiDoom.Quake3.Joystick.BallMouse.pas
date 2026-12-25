{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the mouse with the trackball of the         }
{  joystick added                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Joystick.BallMouse;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Quake3.Input.Intf, DelphiDoom.Quake3.Joystick.Intf;

type
  /// <summary>
  ///   The motion of the mouse of the window plus the SE_MOUSE of a joystick with a trackball (IN_JoyMove): in the C
  ///   both are mouse events of the same queue, so the one that reads the mouse (ui, cgame or the command) takes both
  /// </summary>
  TQ3BallMouseLook = class(TInterfacedObject, IQ3MouseLook)
  strict private
    FMouse: IQ3MouseLook;
    FBall: IQ3JoystickBall;
  public
    /// <summary>AMouse may be nil (a screen without a mouse); EArgumentNilException if ABall is nil</summary>
    constructor Create(const AMouse: IQ3MouseLook; const ABall: IQ3JoystickBall);
    /// <inheritdoc/>
    procedure Read(out ADeltaX, ADeltaY: Integer);
  end;

implementation

const
  SBallIsNil = 'TQ3BallMouseLook: the ball is nil';

{ TQ3BallMouseLook }

constructor TQ3BallMouseLook.Create(const AMouse: IQ3MouseLook; const ABall: IQ3JoystickBall);
begin
  inherited Create;
  if not Assigned(ABall) then
    raise EArgumentNilException.Create(SBallIsNil);
  FMouse := AMouse;
  FBall := ABall;
end;

procedure TQ3BallMouseLook.Read(out ADeltaX, ADeltaY: Integer);
var
  LBallX: Integer;
  LBallY: Integer;
begin
  ADeltaX := 0;
  ADeltaY := 0;
  if Assigned(FMouse) then
    FMouse.Read(ADeltaX, ADeltaY);
  FBall.TakeMotion(LBallX, LBallY);
  Inc(ADeltaX, LBallX);
  Inc(ADeltaY, LBallY);
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the mouse with the trackball   }
{  of the joystick added                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.BallMouse;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Quake3.Input.Intf, DelphiDoom.Quake3.Joystick.Intf;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3BallMouseLook = class
  strict private
    type
      // a mouse and a trackball that give a motion once
      TFixedMotion = class(TInterfacedObject, IQ3MouseLook, IQ3JoystickBall)
      strict private
        FDeltaX: Integer;
        FDeltaY: Integer;
      public
        constructor Create(ADeltaX, ADeltaY: Integer);
        procedure Read(out ADeltaX, ADeltaY: Integer);
        procedure TakeMotion(out ADeltaX, ADeltaY: Integer);
      end;
  public
    [Test]
    procedure SenzaTrackballDovrebbeSollevare;
    [Test]
    procedure DovrebbeSommareMouseETrackball;
    [Test]
    procedure SenzaMouseDovrebbeDareLaSolaTrackball;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Quake3.Joystick.BallMouse;

{ TTestQ3BallMouseLook.TFixedMotion }

constructor TTestQ3BallMouseLook.TFixedMotion.Create(ADeltaX, ADeltaY: Integer);
begin
  inherited Create;
  FDeltaX := ADeltaX;
  FDeltaY := ADeltaY;
end;

procedure TTestQ3BallMouseLook.TFixedMotion.Read(out ADeltaX, ADeltaY: Integer);
begin
  TakeMotion(ADeltaX, ADeltaY);
end;

procedure TTestQ3BallMouseLook.TFixedMotion.TakeMotion(out ADeltaX, ADeltaY: Integer);
begin
  ADeltaX := FDeltaX;
  ADeltaY := FDeltaY;
  FDeltaX := 0;
  FDeltaY := 0;
end;

{ TTestQ3BallMouseLook }

procedure TTestQ3BallMouseLook.SenzaTrackballDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3BallMouseLook.Create(TFixedMotion.Create(1, 1), nil).Free;
    end, EArgumentNilException);
end;

procedure TTestQ3BallMouseLook.DovrebbeSommareMouseETrackball;
var
  LMouse: IQ3MouseLook;
  LDeltaX: Integer;
  LDeltaY: Integer;
begin
  LMouse := TQ3BallMouseLook.Create(TFixedMotion.Create(3, -4), TFixedMotion.Create(10, 20));
  LMouse.Read(LDeltaX, LDeltaY);
  Assert.AreEqual(13, LDeltaX);
  Assert.AreEqual(16, LDeltaY);
  // both were taken
  LMouse.Read(LDeltaX, LDeltaY);
  Assert.AreEqual(0, LDeltaX);
  Assert.AreEqual(0, LDeltaY);
end;

procedure TTestQ3BallMouseLook.SenzaMouseDovrebbeDareLaSolaTrackball;
var
  LMouse: IQ3MouseLook;
  LDeltaX: Integer;
  LDeltaY: Integer;
begin
  LMouse := TQ3BallMouseLook.Create(nil, TFixedMotion.Create(-7, 2));
  LMouse.Read(LDeltaX, LDeltaY);
  Assert.AreEqual(-7, LDeltaX);
  Assert.AreEqual(2, LDeltaY);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3BallMouseLook);

end.

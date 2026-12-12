{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the buttons of the "+" and     }
{  "-" commands (IN_KeyDown and IN_KeyUp of cl_input.c)                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ButtonSet;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Quake3.Input.Intf, DelphiDoom.Tests.Quake3.InputRig;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3ButtonSet = class
  strict private
    FRig: TQ3InputRig;
    function State(AButton: TQ3Button): Double;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DueTastiDovrebberoTenereIlPulsanteFinoAllUltimo;
    [Test]
    procedure UnaRipetizioneNonDovrebbeContare;
    [Test]
    procedure UnRilascioSenzaPressioneNonDovrebbeFareNulla;
    [Test]
    procedure UnTerzoTastoDovrebbeEssereDetto;
    [Test]
    procedure AManoSenzaArgomentiDovrebbeRilasciareTutto;
    [Test]
    procedure DueRilasciNelloStessoFrameDovrebberoValereUnFrameIntero;
    [Test]
    procedure ButtonNDovrebbeEssereIlBitN;
    [Test]
    procedure NextFrameDovrebbeDimenticarePressioniERilasci;
  end;

implementation

procedure TTestQ3ButtonSet.Setup;
begin
  FRig := TQ3InputRig.Create;
end;

procedure TTestQ3ButtonSet.TearDown;
begin
  FRig.Free;
end;

function TTestQ3ButtonSet.State(AButton: TQ3Button): Double;
begin
  Result := FRig.Buttons.State(AButton);
end;

procedure TTestQ3ButtonSet.DueTastiDovrebberoTenereIlPulsanteFinoAllUltimo;
begin
  FRig.Command('+forward 119 0');
  FRig.Command('+forward 132 0');
  FRig.Command('-forward 119 0');
  Assert.IsTrue(FRig.Buttons.IsActive(qbForward));
  FRig.Command('-forward 132 0');
  Assert.IsFalse(FRig.Buttons.IsActive(qbForward));
  Assert.AreEqual(0.5, State(qbForward), 0.001);
end;

procedure TTestQ3ButtonSet.UnaRipetizioneNonDovrebbeContare;
begin
  FRig.Command('+forward 119 0');
  FRig.Command('+forward 119 0');
  FRig.Command('-forward 119 0');
  Assert.IsFalse(FRig.Buttons.IsActive(qbForward));
end;

procedure TTestQ3ButtonSet.UnRilascioSenzaPressioneNonDovrebbeFareNulla;
begin
  FRig.Command('-forward 119 0');
  Assert.AreEqual(0.0, State(qbForward), 0.001);
end;

procedure TTestQ3ButtonSet.UnTerzoTastoDovrebbeEssereDetto;
begin
  FRig.Command('+attack 1 0');
  FRig.Command('+attack 2 0');
  FRig.Command('+attack 3 0');
  Assert.AreEqual('Three keys down for a button!'#10, FRig.Host.Output);
end;

procedure TTestQ3ButtonSet.AManoSenzaArgomentiDovrebbeRilasciareTutto;
begin
  FRig.Command('+forward');
  Assert.IsTrue(FRig.Buttons.IsActive(qbForward));
  FRig.Command('+forward 119 0');
  FRig.Command('-forward');
  Assert.IsFalse(FRig.Buttons.IsActive(qbForward));
  Assert.AreEqual(0.0, State(qbForward), 0.001);
end;

procedure TTestQ3ButtonSet.DueRilasciNelloStessoFrameDovrebberoValereUnFrameIntero;
begin
  FRig.Command('+forward 119 0');
  FRig.Command('-forward 119 0');
  FRig.Command('+forward 119 0');
  FRig.Command('-forward 119 0');
  Assert.AreEqual(1.0, State(qbForward), 0.001);
end;

procedure TTestQ3ButtonSet.ButtonNDovrebbeEssereIlBitN;
begin
  FRig.Command('+button2 13 0');
  FRig.Command('+button14 14 0');
  FRig.Command('+attack 178 0');
  Assert.IsTrue(FRig.Buttons.IsActive(qbButton2));
  Assert.IsTrue(FRig.Buttons.IsActive(qbButton14));
  Assert.IsTrue(FRig.Buttons.IsActive(qbButton0));
  Assert.AreEqual('', FRig.Host.Unhandled);
end;

procedure TTestQ3ButtonSet.NextFrameDovrebbeDimenticarePressioniERilasci;
begin
  FRig.Command('+attack 137 0');
  FRig.Command('-attack 137 0');
  Assert.IsTrue(FRig.Buttons.WasPressed(qbButton0));
  FRig.Buttons.NextFrame;
  Assert.IsFalse(FRig.Buttons.WasPressed(qbButton0));
  Assert.AreEqual(0.0, State(qbButton0), 0.001);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ButtonSet);

end.

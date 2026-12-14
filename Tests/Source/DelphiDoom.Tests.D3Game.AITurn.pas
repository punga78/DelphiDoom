{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the turning of the AIs of the Doom 3 game library }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AITurn;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.AI.Turn;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAITurn = class
  strict private
    FTurn: TD3AITurn;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeNormalizzareSoloLImbardataIdeale;
    [Test]
    procedure DovrebbeAccelerareVersoLImbardataIdeale;
    [Test]
    procedure DovrebbeRaggiungereLImbardataIdealeSenzaSuperarla;
    [Test]
    procedure NonDovrebbeRuotareConVelocitaNulla;
    [Test]
    procedure DovrebbeGuardareUnaDirezioneIgnorandoLaQuota;
    [Test]
    procedure DovrebbeSeguireLaRotazioneDellAnimazione;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3;

const
  MSEC = 16;
  TOLERANCE = 0.0001;

procedure TTestD3GameAITurn.Setup;
begin
  FTurn := TD3AITurn.Create;
end;

procedure TTestD3GameAITurn.TearDown;
begin
  FTurn.Free;
end;

procedure TTestD3GameAITurn.DovrebbeNormalizzareSoloLImbardataIdeale;
begin
  FTurn.Reset(270, 360);
  Assert.AreEqual(Single(270), FTurn.CurrentYaw, Single(TOLERANCE));
  Assert.AreEqual(Single(-90), FTurn.IdealYaw, Single(TOLERANCE));
end;

procedure TTestD3GameAITurn.DovrebbeAccelerareVersoLImbardataIdeale;
begin
  FTurn.Reset(0, 360);
  Assert.IsFalse(FTurn.TurnToward(90));
  Assert.AreEqual(Single(90), FTurn.Delta, Single(TOLERANCE));
  // 60 * 90 * 0.016 = 86.4 degrees per second, over 0.016 seconds
  FTurn.Advance(MSEC);
  Assert.AreEqual(Single(1.3824), FTurn.CurrentYaw, Single(TOLERANCE));
end;

procedure TTestD3GameAITurn.DovrebbeRaggiungereLImbardataIdealeSenzaSuperarla;
var
  LFrame: Integer;
begin
  FTurn.Reset(0, 360);
  FTurn.TurnToward(90);
  for LFrame := 1 to 100 do
  begin
    FTurn.Advance(MSEC);
    Assert.IsTrue(FTurn.CurrentYaw <= 90);
  end;
  Assert.IsTrue(FTurn.FacingIdeal);
  Assert.AreEqual(Single(90), FTurn.CurrentYaw, Single(TOLERANCE));
end;

procedure TTestD3GameAITurn.NonDovrebbeRuotareConVelocitaNulla;
begin
  FTurn.Reset(0, 0);
  Assert.IsTrue(FTurn.TurnToward(90));
  Assert.AreEqual(Single(0), FTurn.Delta, Single(TOLERANCE));
  Assert.AreEqual(Single(0), FTurn.CurrentYaw, Single(TOLERANCE));
end;

procedure TTestD3GameAITurn.DovrebbeGuardareUnaDirezioneIgnorandoLaQuota;
var
  LDirection: TIdVec3;
begin
  FTurn.Reset(0, 360);
  LDirection.X := 0;
  LDirection.Y := 5;
  LDirection.Z := 70;
  FTurn.TurnTowardDirection(LDirection);
  Assert.AreEqual(Single(90), FTurn.IdealYaw, Single(TOLERANCE));
  // closer than 0.1 units: the ideal yaw stays
  LDirection.X := 0.05;
  LDirection.Y := 0;
  FTurn.TurnTowardDirection(LDirection);
  Assert.AreEqual(Single(90), FTurn.IdealYaw, Single(TOLERANCE));
end;

procedure TTestD3GameAITurn.DovrebbeSeguireLaRotazioneDellAnimazione;
begin
  FTurn.Reset(0, 360);
  FTurn.TurnToward(30);
  FTurn.BeginAnimTurn(90);
  Assert.AreEqual(Single(1 / 3), FTurn.AnimFraction, Single(TOLERANCE));
  FTurn.FollowAnim(45);
  Assert.AreEqual(Single(45), FTurn.CurrentYaw, Single(TOLERANCE));
  FTurn.BeginAnimTurn(0);
  Assert.AreEqual(Single(0), FTurn.AnimFraction, Single(TOLERANCE));
end;

end.

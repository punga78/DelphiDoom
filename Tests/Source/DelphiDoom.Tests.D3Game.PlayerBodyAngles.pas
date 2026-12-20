{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the body angles of idPlayer  }
{  (TD3PlayerBodyAngles, idPlayer::AdjustBodyAngles)                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerBodyAngles;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.PlayerAnimation.Types, DelphiDoom.D3Game.PlayerBodyAngles;

type
  /// <summary>TD3PlayerBodyAngles; the expected values are worked out by hand from Player.cpp</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerBodyAngles = class
  strict private
    FBody: TD3PlayerBodyAngles;
    class function Standing(const AYaw, APitch: Single): TD3PlayerBodyInput; static;
  public
    /// <summary>The angles of idPlayer::Init</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the angles</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnaPiccolaRotazioneDovrebbeSpostareLeGambeSenzaGirare;
    [Test]
    procedure UnaRotazioneOltre45GradiDovrebbeGirareLeGambe;
    [Test]
    procedure UnaRotazioneVersoDestraDovrebbeDareTurnLeft;
    [Test]
    procedure AvantiDiLatoDovrebbeOrientareLeGambeVersoIlPasso;
    [Test]
    procedure IndietroAccovacciatoDovrebbeTenereLeGambeAllIndietro;
    [Test]
    procedure SenzaContattoColPavimentoDovrebbeRaddrizzareLeGambe;
    [Test]
    procedure UnGiocatoreMortoNonDovrebbeCambiareNulla;
    [Test]
    procedure IlBeccheggioDovrebbePesareLeAnimazioniInBassoEInAlto;
    [Test]
    procedure DopoUnTeletrasportoLeGambeNonDovrebberoGirare;
  end;

implementation

const
  EPSILON = 1E-4;

class function TTestD3GamePlayerBodyAngles.Standing(const AYaw, APitch: Single): TD3PlayerBodyInput;
begin
  Result := Default(TD3PlayerBodyInput);
  Result.Health := 100;
  Result.HasGroundContacts := True;
  Result.ViewAngles.Pitch := APitch;
  Result.ViewAngles.Yaw := AYaw;
end;

procedure TTestD3GamePlayerBodyAngles.Setup;
begin
  FBody := TD3PlayerBodyAngles.Create;
end;

procedure TTestD3GamePlayerBodyAngles.TearDown;
begin
  FBody.Free;
end;

procedure TTestD3GamePlayerBodyAngles.UnaPiccolaRotazioneDovrebbeSpostareLeGambeSenzaGirare;
var
  LPose: TD3PlayerBodyPose;
begin
  FBody.Adjust(Standing(0, 0));
  LPose := FBody.Adjust(Standing(10, 0));
  // the legs were where they wanted to be: they snap to -10 and do not blend
  Assert.IsTrue(LPose.Adjusted);
  Assert.IsFalse(LPose.TurnLeft);
  Assert.IsFalse(LPose.TurnRight);
  Assert.AreEqual(Single(-10), LPose.LegsYaw, EPSILON);
  Assert.AreEqual(Single(10), FBody.OldViewYaw, EPSILON);
end;

procedure TTestD3GamePlayerBodyAngles.UnaRotazioneOltre45GradiDovrebbeGirareLeGambe;
var
  LPose: TD3PlayerBodyPose;
begin
  FBody.Adjust(Standing(0, 0));
  LPose := FBody.Adjust(Standing(90, 0));
  // ideal -90 < -45: AI_TURN_RIGHT, the ideal goes back to 0 and the legs blend 0.9 * -90
  Assert.IsTrue(LPose.TurnRight);
  Assert.IsFalse(LPose.TurnLeft);
  Assert.AreEqual(Single(0), FBody.IdealLegsYaw, EPSILON);
  Assert.AreEqual(Single(-81), LPose.LegsYaw, EPSILON);
  // the next frame, standing still, the legs keep blending towards 0
  LPose := FBody.Adjust(Standing(90, 0));
  Assert.IsFalse(LPose.TurnRight);
  Assert.AreEqual(Single(-72.9), LPose.LegsYaw, EPSILON);
end;

procedure TTestD3GamePlayerBodyAngles.DopoUnTeletrasportoLeGambeNonDovrebberoGirare;
var
  LPose: TD3PlayerBodyPose;
begin
  FBody.Adjust(Standing(0, 0));
  FBody.Adjust(Standing(90, 0));
  // idPlayer::Teleport to a yaw of 180: the legs straight, the old yaw the new one
  FBody.ResetLegsYaw(180);
  Assert.AreEqual(Single(0), FBody.LegsYaw);
  Assert.AreEqual(Single(0), FBody.IdealLegsYaw);
  Assert.AreEqual(Single(180), FBody.OldViewYaw);
  // without the reset the 90 degrees from the old yaw would turn the legs
  LPose := FBody.Adjust(Standing(180, 0));
  Assert.IsFalse(LPose.TurnLeft);
  Assert.IsFalse(LPose.TurnRight);
  Assert.AreEqual(Single(0), LPose.LegsYaw, EPSILON);
end;

procedure TTestD3GamePlayerBodyAngles.UnaRotazioneVersoDestraDovrebbeDareTurnLeft;
var
  LPose: TD3PlayerBodyPose;
begin
  FBody.Adjust(Standing(0, 0));
  LPose := FBody.Adjust(Standing(-60, 0));
  Assert.IsTrue(LPose.TurnLeft);
  Assert.IsFalse(LPose.TurnRight);
  Assert.AreEqual(Single(54), LPose.LegsYaw, EPSILON);
end;

procedure TTestD3GamePlayerBodyAngles.AvantiDiLatoDovrebbeOrientareLeGambeVersoIlPasso;
var
  LInput: TD3PlayerBodyInput;
  LPose: TD3PlayerBodyPose;
begin
  LInput := Standing(0, 0);
  LInput.ForwardMove := 127;
  LInput.RightMove := 64;
  LPose := FBody.Adjust(LInput);
  // idVec3( 127, -64, 0 ).ToYaw normalized: atan2( -64, 127 ) = -26.746 degrees, blended by 0.1
  Assert.AreEqual(Single(-26.7454), FBody.IdealLegsYaw, 1E-3);
  Assert.AreEqual(Single(-2.67454), LPose.LegsYaw, 1E-3);
  Assert.IsTrue(FBody.LegsForward);
  Assert.IsFalse(LPose.TurnLeft or LPose.TurnRight);
end;

procedure TTestD3GamePlayerBodyAngles.IndietroAccovacciatoDovrebbeTenereLeGambeAllIndietro;
var
  LInput: TD3PlayerBodyInput;
begin
  LInput := Standing(0, 0);
  LInput.ForwardMove := -127;
  LInput.IsCrouching := True;
  FBody.Adjust(LInput);
  Assert.IsFalse(FBody.LegsForward, 'crouched');
  LInput.IsCrouching := False;
  FBody.Adjust(LInput);
  Assert.IsTrue(FBody.LegsForward, 'standing: the legs always go forward');
end;

procedure TTestD3GamePlayerBodyAngles.SenzaContattoColPavimentoDovrebbeRaddrizzareLeGambe;
var
  LInput: TD3PlayerBodyInput;
begin
  FBody.Adjust(Standing(0, 0));
  FBody.Adjust(Standing(30, 0));
  Assert.AreEqual(Single(-30), FBody.IdealLegsYaw, EPSILON);
  LInput := Standing(30, 0);
  LInput.HasGroundContacts := False;
  FBody.Adjust(LInput);
  Assert.AreEqual(Single(0), FBody.IdealLegsYaw, EPSILON);
  Assert.AreEqual(Single(-27), FBody.LegsYaw, EPSILON);
end;

procedure TTestD3GamePlayerBodyAngles.UnGiocatoreMortoNonDovrebbeCambiareNulla;
var
  LInput: TD3PlayerBodyInput;
  LPose: TD3PlayerBodyPose;
begin
  LInput := Standing(90, 0);
  LInput.Health := -1;
  LPose := FBody.Adjust(LInput);
  Assert.IsFalse(LPose.Adjusted);
  Assert.AreEqual(Single(0), FBody.OldViewYaw, EPSILON);
  // health 0 is not below 0: it adjusts
  LInput.Health := 0;
  Assert.IsTrue(FBody.Adjust(LInput).Adjusted);
end;

procedure TTestD3GamePlayerBodyAngles.IlBeccheggioDovrebbePesareLeAnimazioniInBassoEInAlto;
var
  LPose: TD3PlayerBodyPose;
begin
  LPose := FBody.Adjust(Standing(0, 45));
  Assert.AreEqual(Single(0.5), LPose.DownBlend, EPSILON);
  Assert.AreEqual(Single(0.5), LPose.ForwardBlend, EPSILON);
  Assert.AreEqual(Single(0), LPose.UpBlend, EPSILON);
  LPose := FBody.Adjust(Standing(0, -30));
  Assert.AreEqual(Single(0), LPose.DownBlend, EPSILON);
  Assert.AreEqual(Single(2 / 3), LPose.ForwardBlend, EPSILON);
  Assert.AreEqual(Single(1 / 3), LPose.UpBlend, EPSILON);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerBodyAngles);

end.

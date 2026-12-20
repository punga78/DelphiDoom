{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the conditions of the player }
{  script (TD3PlayerConditionRules, idPlayer::UpdateConditions)               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerConditionRules;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.PlayerAnimation.Types;

type
  /// <summary>TD3PlayerConditionRules; the expected values are read from Player.cpp</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerConditionRules = class
  strict private
    class function Walking(const AForwardMove, ARightMove: Integer): TD3PlayerConditionInput; static;
  public
    [Test]
    procedure IlComandoAvantiDovrebbeDareAiForwardSeIlGiocatoreSiMuove;
    [Test]
    procedure IlComandoDiLatoDovrebbeDareLoStrafe;
    [Test]
    procedure FermoNonDovrebbeCamminareAncheConIlComando;
    [Test]
    procedure InAriaNonDovrebbeCamminare;
    [Test]
    procedure DopoUnDannoDovrebbeSeguireLaVelocita;
    [Test]
    procedure LaCorsaDovrebbeChiedereIlPulsanteELaStamina;
    [Test]
    procedure SottoUnInflussoNonDovrebbeCamminare;
    [Test]
    procedure SenzaSaluteDovrebbeEssereMorto;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Host.Input.Types,
  DelphiDoom.D3Game.PlayerConditions;

class function TTestD3GamePlayerConditionRules.Walking(const AForwardMove,
  ARightMove: Integer): TD3PlayerConditionInput;
begin
  Result := Default(TD3PlayerConditionInput);
  Result.ViewAxis := TIdMat3.Identity;
  Result.XySpeed := 140;
  Result.ForwardMove := AForwardMove;
  Result.RightMove := ARightMove;
  Result.OnGround := True;
  Result.Health := 100;
  // more than 500 ms after the damage
  Result.Time := 10000;
  Result.LastDamageTime := 0;
  // pm_stamina and pm_staminathreshold of player_doommarine
  Result.StaminaCVar := 24;
  Result.StaminaThreshold := 4;
  Result.Stamina := 24;
end;

procedure TTestD3GamePlayerConditionRules.IlComandoAvantiDovrebbeDareAiForwardSeIlGiocatoreSiMuove;
var
  LConditions: TD3PlayerConditions;
begin
  LConditions := TD3PlayerConditionRules.Evaluate(Walking(127, 0));
  Assert.IsTrue(LConditions.Forward);
  Assert.IsFalse(LConditions.Backward);
  Assert.IsFalse(LConditions.StrafeLeft or LConditions.StrafeRight);
  LConditions := TD3PlayerConditionRules.Evaluate(Walking(-127, 0));
  Assert.IsTrue(LConditions.Backward);
  Assert.IsFalse(LConditions.Forward);
end;

procedure TTestD3GamePlayerConditionRules.IlComandoDiLatoDovrebbeDareLoStrafe;
begin
  // rightmove < 0 is AI_STRAFE_LEFT
  Assert.IsTrue(TD3PlayerConditionRules.Evaluate(Walking(0, -127)).StrafeLeft);
  Assert.IsTrue(TD3PlayerConditionRules.Evaluate(Walking(0, 127)).StrafeRight);
end;

procedure TTestD3GamePlayerConditionRules.FermoNonDovrebbeCamminareAncheConIlComando;
var
  LInput: TD3PlayerConditionInput;
begin
  LInput := Walking(127, 0);
  // xyspeed must be more than MIN_BOB_SPEED (5)
  LInput.XySpeed := 5;
  Assert.IsFalse(TD3PlayerConditionRules.Evaluate(LInput).Forward);
end;

procedure TTestD3GamePlayerConditionRules.InAriaNonDovrebbeCamminare;
var
  LInput: TD3PlayerConditionInput;
begin
  LInput := Walking(127, 127);
  LInput.OnGround := False;
  Assert.IsFalse(TD3PlayerConditionRules.Evaluate(LInput).Forward);
  Assert.IsFalse(TD3PlayerConditionRules.Evaluate(LInput).StrafeRight);
end;

procedure TTestD3GamePlayerConditionRules.DopoUnDannoDovrebbeSeguireLaVelocita;
var
  LInput: TD3PlayerConditionInput;
  LConditions: TD3PlayerConditions;
begin
  // within 500 ms of the damage the usercmd does not count, the velocity along the view axis does
  LInput := Walking(127, 0);
  LInput.LastDamageTime := LInput.Time - 499;
  LInput.Velocity := TIdVec3.Create(0, -30, 0);
  LConditions := TD3PlayerConditionRules.Evaluate(LInput);
  Assert.IsFalse(LConditions.Forward);
  Assert.IsTrue(LConditions.StrafeRight);
  LInput.Velocity := TIdVec3.Create(20, 0, 0);
  Assert.IsFalse(TD3PlayerConditionRules.Evaluate(LInput).Forward, 'not more than 20.01');
  LInput.Velocity := TIdVec3.Create(21, 0, 0);
  Assert.IsTrue(TD3PlayerConditionRules.Evaluate(LInput).Forward);
end;

procedure TTestD3GamePlayerConditionRules.LaCorsaDovrebbeChiedereIlPulsanteELaStamina;
var
  LInput: TD3PlayerConditionInput;
begin
  LInput := Walking(127, 0);
  Assert.IsFalse(TD3PlayerConditionRules.Evaluate(LInput).Run, 'no button');
  LInput.Buttons := BUTTON_RUN;
  Assert.IsTrue(TD3PlayerConditionRules.Evaluate(LInput).Run);
  LInput.Stamina := 4;
  Assert.IsFalse(TD3PlayerConditionRules.Evaluate(LInput).Run, 'stamina not above the threshold');
  LInput.StaminaCVar := 0;
  Assert.IsTrue(TD3PlayerConditionRules.Evaluate(LInput).Run, 'no stamina on the level');
end;

procedure TTestD3GamePlayerConditionRules.SottoUnInflussoNonDovrebbeCamminare;
var
  LInput: TD3PlayerConditionInput;
begin
  LInput := Walking(127, 0);
  LInput.InfluenceActive := True;
  Assert.IsFalse(TD3PlayerConditionRules.Evaluate(LInput).Forward);
end;

procedure TTestD3GamePlayerConditionRules.SenzaSaluteDovrebbeEssereMorto;
var
  LInput: TD3PlayerConditionInput;
begin
  LInput := Walking(0, 0);
  Assert.IsFalse(TD3PlayerConditionRules.Evaluate(LInput).Dead);
  LInput.Health := 0;
  Assert.IsTrue(TD3PlayerConditionRules.Evaluate(LInput).Dead);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerConditionRules);

end.

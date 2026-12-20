{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the scenarios of the body    }
{  angles and of the conditions of the player                                  }
{                                                                              }
{  The driver of Tools\Verifica\255\harness_body.cpp written in Delphi: the    }
{  same commands and the same lines, on TD3PlayerBodyAngles and               }
{  TD3PlayerConditionRules, with the pose written as TD3PlayerAnimation does. }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.BodyScenario;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.PlayerAnimation.Types,
  DelphiDoom.D3Game.PlayerBodyAngles;

type
  /// <summary>The player of the harness and the commands of its scenarios</summary>
  TD3BodyScenarioRunner = class
  strict private
    FOut: TStringList;
    FBody: TD3PlayerBodyAngles;
    FBodyInput: TD3PlayerBodyInput;
    FConditionInput: TD3PlayerConditionInput;
    FTurnLeft: Boolean;
    FTurnRight: Boolean;
    FHipAxis: TIdMat3;
    FWeights: array[0..1, 0..2] of Single;
    FConditions: TD3PlayerConditions;
    procedure Adjust;
    procedure Command(const AWords: TArray<string>);
  public
    /// <summary>The state of the harness at the start: health 100, on the ground, the pm_stamina defaults</summary>
    constructor Create;
    /// <summary>Frees the angles and the lines</summary>
    destructor Destroy; override;
    /// <summary>Runs every line of the scenario</summary>
    procedure Run(const AScenario: TStrings);
    /// <summary>The lines written</summary>
    property Output: TStringList read FOut;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.Scanner.IdCNumbers, DelphiDoom.D3Game.PlayerConditions, DelphiDoom.Tests.D3Game.ViewScenario;

const
  SUnknownCommand = 'ERROR unknown command %s';

function F(const AText: string): Single;
begin
  Result := TIdCNumbers.Atof(AnsiString(AText));
end;

function I(const AText: string): Integer;
begin
  Result := TIdCNumbers.Atoi(AnsiString(AText));
end;

function V(const AWords: TArray<string>; const AIndex: Integer): TIdVec3;
begin
  Result := TIdVec3.Create(F(AWords[AIndex]), F(AWords[AIndex + 1]), F(AWords[AIndex + 2]));
end;

function B(const AValue: Boolean): string;
begin
  Result := IntToStr(Ord(AValue));
end;

constructor TD3BodyScenarioRunner.Create;
begin
  inherited Create;
  FOut := TStringList.Create;
  FBody := TD3PlayerBodyAngles.Create;
  FBodyInput := Default(TD3PlayerBodyInput);
  FBodyInput.Health := 100;
  FBodyInput.HasGroundContacts := True;
  FConditionInput := Default(TD3PlayerConditionInput);
  FConditionInput.Health := 100;
  FConditionInput.ViewAxis := TIdMat3.Identity;
  FConditionInput.Stamina := 24;
  FConditionInput.StaminaCVar := 24;
  FConditionInput.StaminaThreshold := 45;
  FHipAxis := TIdMat3.Identity;
end;

destructor TD3BodyScenarioRunner.Destroy;
begin
  FBody.Free;
  FOut.Free;
  inherited Destroy;
end;

procedure TD3BodyScenarioRunner.Run(const AScenario: TStrings);
var
  LLine: string;
  LWords: TArray<string>;
begin
  for LLine in AScenario do
  begin
    LWords := Trim(LLine).Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
    if (Length(LWords) = 0) or LWords[0].StartsWith('#') then
      Continue;
    FOut.Add('CMD ' + TrimRight(LLine));
    Command(LWords);
  end;
end;

procedure TD3BodyScenarioRunner.Adjust;
var
  LPose: TD3PlayerBodyPose;
  LText: string;
  LRow, LChannel: Integer;
begin
  LPose := FBody.Adjust(FBodyInput);
  // a dead player leaves the flags, the hips and the weights as they were (TD3PlayerAnimation.AdjustBodyAngles)
  if LPose.Adjusted then
  begin
    FTurnLeft := LPose.TurnLeft;
    FTurnRight := LPose.TurnRight;
    FHipAxis := TIdRotationConversions.AnglesToMat(TIdAngles.Create(0, LPose.LegsYaw, 0));
    for LChannel := 0 to 1 do
    begin
      FWeights[LChannel, 0] := LPose.DownBlend;
      FWeights[LChannel, 1] := LPose.ForwardBlend;
      FWeights[LChannel, 2] := LPose.UpBlend;
    end;
  end;
  LText := 'BODY ' + B(FTurnLeft) + ' ' + B(FTurnRight) + ' ' + ViewBits(FBody.IdealLegsYaw) + ' ' +
    ViewBits(FBody.LegsYaw) + ' ' + B(FBody.LegsForward) + ' ' + ViewBits(FBody.OldViewYaw);
  for LRow := 0 to 2 do
    LText := LText + ' ' + ViewBits(FHipAxis.Rows[LRow].X) + ' ' + ViewBits(FHipAxis.Rows[LRow].Y) + ' ' +
      ViewBits(FHipAxis.Rows[LRow].Z);
  for LChannel := 0 to 1 do
    for LRow := 0 to 2 do
      LText := LText + ' ' + ViewBits(FWeights[LChannel, LRow]);
  FOut.Add(LText);
end;

procedure TD3BodyScenarioRunner.Command(const AWords: TArray<string>);
var
  LCommand: string;
begin
  LCommand := AWords[0];
  if LCommand = 'health' then
  begin
    FBodyInput.Health := I(AWords[1]);
    FConditionInput.Health := FBodyInput.Health;
  end
  else if LCommand = 'physics' then
  begin
    FBodyInput.HasGroundContacts := I(AWords[1]) <> 0;
    FBodyInput.IsCrouching := I(AWords[2]) <> 0;
    // GetLinearVelocity() - GetPushedLinearVelocity()
    FConditionInput.Velocity := V(AWords, 3) - V(AWords, 6);
  end
  else if LCommand = 'cmd' then
  begin
    // signed char of the usercmd
    FBodyInput.ForwardMove := ShortInt(I(AWords[1]));
    FBodyInput.RightMove := ShortInt(I(AWords[2]));
    FConditionInput.ForwardMove := FBodyInput.ForwardMove;
    FConditionInput.RightMove := FBodyInput.RightMove;
    FConditionInput.Buttons := I(AWords[3]);
  end
  else if LCommand = 'view' then
  begin
    FBodyInput.ViewAngles.Pitch := F(AWords[1]);
    FBodyInput.ViewAngles.Yaw := F(AWords[2]);
  end
  else if LCommand = 'axis' then
    FConditionInput.ViewAxis := TIdRotationConversions.AnglesToMat(TIdAngles.Create(0, F(AWords[1]), 0))
  else if LCommand = 'xyspeed' then
    FConditionInput.XySpeed := F(AWords[1])
  else if LCommand = 'time' then
    FConditionInput.Time := I(AWords[1])
  else if LCommand = 'lastdmg' then
    FConditionInput.LastDamageTime := I(AWords[1])
  else if LCommand = 'influence' then
    FConditionInput.InfluenceActive := I(AWords[1]) <> 0
  else if LCommand = 'onground' then
    FConditionInput.OnGround := I(AWords[1]) <> 0
  else if LCommand = 'stamina' then
    FConditionInput.Stamina := F(AWords[1])
  else if LCommand = 'pmstamina' then
  begin
    FConditionInput.StaminaCVar := F(AWords[1]);
    FConditionInput.StaminaThreshold := F(AWords[2]);
  end
  else if LCommand = 'adjust' then
    Adjust
  else if LCommand = 'conditions' then
  begin
    FConditions := TD3PlayerConditionRules.Evaluate(FConditionInput);
    FOut.Add('COND ' + B(FConditions.Forward) + ' ' + B(FConditions.Backward) + ' ' + B(FConditions.StrafeLeft) + ' ' +
      B(FConditions.StrafeRight) + ' ' + B(FConditions.Run) + ' ' + B(FConditions.Dead));
  end
  else
    FOut.Add(Format(SUnknownCommand, [LCommand]));
end;

end.

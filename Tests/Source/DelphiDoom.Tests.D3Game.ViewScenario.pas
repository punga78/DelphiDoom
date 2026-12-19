{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the scenarios of the view    }
{  of the player                                                               }
{                                                                              }
{  The driver of Tools\Verifica\255\harness_view.cpp written in Delphi: the    }
{  same commands, the same order of the view part of idPlayer::Think and the   }
{  same lines, on TD3PlayerView and TD3WeaponMuzzleRise.                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.ViewScenario;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Random, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.PlayerView.Types, DelphiDoom.D3Game.PlayerView,
  DelphiDoom.D3Game.Weapon.MuzzleRise;

type
  /// <summary>The player, the weapon and the game of the harness, and the commands of its scenarios</summary>
  TD3ViewScenarioRunner = class
  strict private
    FOut: TStringList;
    FRandom: TIdRandom;
    FView: TD3PlayerView;
    FMuzzleRise: TD3WeaponMuzzleRise;
    FMotion: TD3PlayerMotion;
    FUsercmd: TD3ViewUsercmd;
    FNext: TD3ViewUsercmd;
    FOffsets: TD3WeaponViewOffsets;
    FHasWeapon: Boolean;
    FTime: Integer;
    FFrameNum: Integer;
    FMsec: Integer;
    FHealth: Integer;
    FSpectating: Boolean;
    FCinematic: Boolean;
    FCamera: Boolean;
    FSpawnAngles: TIdAngles;
    FSpawnAnglesSet: Boolean;
    FWeaponOrigin: TIdVec3;
    FWeaponAxis: TIdMat3;
    procedure Line(const AText: string);
    procedure Think;
    procedure Command(const AWords: TArray<string>);
  public
    /// <summary>The state of the harness at the start: seed 0, gravity 1066 down, a weapon with the defaults</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Runs every line of the scenario</summary>
    procedure Run(const AScenario: TStrings);
    /// <summary>The lines written</summary>
    property Output: TStringList read FOut;
  end;

/// <summary>The bits of a float, as %08X</summary>
function ViewBits(const AValue: Single): string;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.Scanner.IdCNumbers, DelphiDoom.D3Game.PlayerView.Bob,
  DelphiDoom.D3Game.PlayerView.Feedback;

const
  SUnknownCommand = 'ERROR unknown command %s';

function ViewBits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := IntToHex(PCardinal(@LValue)^, 8);
end;

function VectorBits(const AVector: TIdVec3): string;
begin
  Result := ' ' + ViewBits(AVector.X) + ' ' + ViewBits(AVector.Y) + ' ' + ViewBits(AVector.Z);
end;

function MatrixBits(const AMatrix: TIdMat3): string;
begin
  Result := VectorBits(AMatrix.Rows[0]) + VectorBits(AMatrix.Rows[1]) + VectorBits(AMatrix.Rows[2]);
end;

function AnglesBits(const AAngles: TIdAngles): string;
begin
  Result := ' ' + ViewBits(AAngles.Pitch) + ' ' + ViewBits(AAngles.Yaw) + ' ' + ViewBits(AAngles.Roll);
end;

// atof of the harness: the value as a float
function Value(const AText: string): Single;
begin
  Result := TIdCNumbers.Atof(AnsiString(AText));
end;

function Vector(const AWords: TArray<string>; const AIndex: Integer): TIdVec3;
begin
  Result := TIdVec3.Create(Value(AWords[AIndex]), Value(AWords[AIndex + 1]), Value(AWords[AIndex + 2]));
end;

function AnglesOf(const AWords: TArray<string>; const AIndex: Integer): TIdAngles;
begin
  Result := TIdAngles.Create(Value(AWords[AIndex]), Value(AWords[AIndex + 1]), Value(AWords[AIndex + 2]));
end;

constructor TD3ViewScenarioRunner.Create;
begin
  inherited Create;
  FOut := TStringList.Create;
  FRandom := TIdRandom.Create(0);
  FView := TD3PlayerView.Create(TD3PlayerViewSettings.Defaults,
    function: Integer
    begin
      // idRandom::RandomInt( void ): from 0 to MAX_RAND
      Result := FRandom.RandomInt(32768);
    end);
  FMuzzleRise := TD3WeaponMuzzleRise.Create;
  FMotion := TD3PlayerMotion.Standing(TIdVec3.Create(0, 0, 0), TIdVec3.Create(0, 0, -1066));
  FOffsets := TD3WeaponViewOffsets.Cleared;
  FOffsets.AngleOffsetAverages := 10;
  FOffsets.AngleOffsetScale := 0.25;
  FOffsets.AngleOffsetMax := 10;
  FOffsets.OffsetTime := 400;
  FOffsets.OffsetScale := 0.005;
  FOffsets.ZoomFov := 70;
  FMsec := 16;
  FHealth := 100;
  FSpawnAnglesSet := True;
  FWeaponAxis := TIdMat3.Identity;
end;

destructor TD3ViewScenarioRunner.Destroy;
begin
  FMuzzleRise.Free;
  FView.Free;
  FOut.Free;
  inherited Destroy;
end;

procedure TD3ViewScenarioRunner.Line(const AText: string);
begin
  FOut.Add(AText);
end;

procedure TD3ViewScenarioRunner.Run(const AScenario: TStrings);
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
    Line('RANDOM ' + IntToStr(FRandom.GetSeed));
  end;
end;

procedure TD3ViewScenarioRunner.Think;
var
  LOldCmd: TD3ViewUsercmd;
  LAngles: TIdAngles;
begin
  LOldCmd := FUsercmd;
  FUsercmd := FNext;
  if not FSpawnAnglesSet then
  begin
    FSpawnAnglesSet := True;
    FView.Angles.SetViewAngles(FSpawnAngles, FUsercmd);
  end;
  if FCinematic then
  begin
    FUsercmd.ForwardMove := 0;
    FUsercmd.RightMove := 0;
  end;
  FView.BeginThink(LOldCmd, FUsercmd, FHasWeapon, FOffsets.ZoomFov, FTime);
  if FView.Angles.Update(FUsercmd, FCinematic or FCamera, FHealth, FTime, FFrameNum) then
  begin
    LAngles := TIdAngles.Create(0, FView.Angles.ViewAngles.Yaw, 0);
    Line('SETANGLES' + AnglesBits(LAngles));
  end;
  FView.Move(FMotion, FUsercmd, FSpectating, FHealth, FTime, FMsec);
  FView.CalculateFirstPersonView(FMotion, FHealth, FTime);
end;

procedure TD3ViewScenarioRunner.Command(const AWords: TArray<string>);
var
  LCommand: string;
  LDef: TIdDict;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LIndex: Integer;
  LBlob: TD3ScreenBlob;
begin
  LCommand := AWords[0];
  if LCommand = 'seed' then
    FRandom.SetSeed(StrToInt(AWords[1]))
  else if LCommand = 'time' then
  begin
    FTime := StrToInt(AWords[1]);
    FFrameNum := StrToInt(AWords[2]);
    FMsec := StrToInt(AWords[3]);
  end
  else if LCommand = 'gravity' then
    FMotion.SetGravity(Vector(AWords, 1))
  else if LCommand = 'motion' then
  begin
    FMotion.LinearVelocity := Vector(AWords, 1);
    FMotion.PushedLinearVelocity := Vector(AWords, 4);
    FMotion.HasGroundContacts := StrToInt(AWords[7]) <> 0;
    FMotion.IsCrouching := StrToInt(AWords[8]) <> 0;
    FMotion.HasSteppedUp := StrToInt(AWords[9]) <> 0;
    FMotion.StepUp := Value(AWords[10]);
  end
  else if LCommand = 'origin' then
    FMotion.Origin := Vector(AWords, 1)
  else if LCommand = 'health' then
    FHealth := StrToInt(AWords[1])
  else if LCommand = 'spectating' then
    FSpectating := StrToInt(AWords[1]) <> 0
  else if LCommand = 'cinematic' then
    FCinematic := StrToInt(AWords[1]) <> 0
  else if LCommand = 'camera' then
    FCamera := StrToInt(AWords[1]) <> 0
  else if LCommand = 'bobfrac' then
    FView.Bob.BobFrac := Value(AWords[1])
  else if LCommand = 'land' then
    FView.Bob.Land(StrToInt(AWords[1]), StrToInt(AWords[2]))
  else if LCommand = 'spawn' then
  begin
    // the view part of idPlayer::SpawnToPoint
    FView.Angles.ClearViewAngles;
    FView.Angles.SetDeltaViewAngles(TIdAngles.Create(0, 0, 0));
    FView.Angles.SetViewAngles(AnglesOf(AWords, 1), FUsercmd);
    FSpawnAngles := AnglesOf(AWords, 1);
    FSpawnAnglesSet := False;
  end
  else if LCommand = 'cmd' then
  begin
    // usercmd_t: signed char moves, short angles
    FNext.ForwardMove := ShortInt(StrToInt(AWords[1]));
    FNext.RightMove := ShortInt(StrToInt(AWords[2]));
    for LIndex := 0 to 2 do
      FNext.Angles[LIndex] := SmallInt(StrToInt(AWords[3 + LIndex]));
    FNext.Buttons := StrToInt(AWords[6]);
  end
  else if LCommand = 'weapon' then
  begin
    FHasWeapon := StrToInt(AWords[1]) <> 0;
    if FHasWeapon then
    begin
      FOffsets.AngleOffsetAverages := StrToInt(AWords[1]);
      FOffsets.AngleOffsetScale := Value(AWords[2]);
      FOffsets.AngleOffsetMax := Value(AWords[3]);
      FOffsets.OffsetTime := Value(AWords[4]);
      FOffsets.OffsetScale := Value(AWords[5]);
      FOffsets.ZoomFov := StrToInt(AWords[6]);
    end;
  end
  else if LCommand = 'think' then
  begin
    Think;
    Line('VIEW ' + ViewBits(FView.Bob.EyeHeight) + AnglesBits(FView.Angles.ViewAngles) +
      AnglesBits(FView.Angles.DeltaViewAngles) + AnglesBits(FView.Angles.CmdAngles) +
      AnglesBits(FView.Bob.ViewBobAngles) + VectorBits(FView.Bob.ViewBob) +
      Format(' %s %d %d %s %d %s', [ViewBits(FView.Bob.XySpeed), FView.Bob.BobCycle, FView.Bob.BobFoot,
      ViewBits(FView.Bob.BobFracSin), FView.Bob.StepUpTime, ViewBits(FView.Bob.StepUpDelta)]) +
      VectorBits(FView.FirstPersonViewOrigin) + MatrixBits(FView.FirstPersonViewAxis));
  end
  else if LCommand = 'weaponpos' then
  begin
    FView.CalculateViewWeaponPos(FMotion, FTime, FFrameNum, FOffsets, FWeaponOrigin, FWeaponAxis);
    Line('WEAPON' + VectorBits(FWeaponOrigin) + MatrixBits(FWeaponAxis));
  end
  else if LCommand = 'muzzle' then
  begin
    FMuzzleRise.SetKick(StrToInt(AWords[2]), AnglesOf(AWords, 3), Vector(AWords, 6));
    LOrigin := FWeaponOrigin;
    LAxis := FWeaponAxis;
    FMuzzleRise.Apply(StrToInt(AWords[1]), FTime, LOrigin, LAxis);
    Line('MUZZLE' + VectorBits(LOrigin) + MatrixBits(LAxis));
  end
  else if LCommand = 'fov' then
    Line('FOV ' + ViewBits(FView.CalcFov(True, FUsercmd.Buttons, FHasWeapon, FOffsets.ZoomFov, FTime)))
  else if LCommand = 'damage' then
  begin
    LDef := TIdDict.Create;
    try
      LDef.SetValue('kick_time', AnsiString(AWords[4]));
      LDef.SetValue('kick_amplitude', AnsiString(AWords[5]));
      LDef.SetValue('dv_time', AnsiString(AWords[6]));
      LDef.SetValue('blob_time', AnsiString(AWords[7]));
      LDef.SetValue('blob_x', '10');
      LDef.SetValue('blob_y', '20');
      LDef.SetValue('blob_width', '100');
      LDef.SetValue('blob_height', '50');
      FView.Feedback.DamageImpulse(Vector(AWords, 1), LDef, FTime);
    finally
      LDef.Free;
    end;
    Line(Format('IMPULSE %d', [FView.Feedback.KickFinishTime]) + AnglesBits(FView.Feedback.KickAngles) +
      Format(' %d %s', [FView.Feedback.DvFinishTime, ViewBits(FView.Feedback.LastDamageTime)]));
    for LIndex := 0 to D3_MAX_SCREEN_BLOBS - 1 do
    begin
      LBlob := FView.Feedback.Blobs[LIndex];
      Line(Format('BLOB %s %s %s %s %d %d', [ViewBits(LBlob.X), ViewBits(LBlob.Y), ViewBits(LBlob.W),
        ViewBits(LBlob.H), LBlob.FinishTime, LBlob.StartFadeTime]));
    end;
  end
  else if LCommand = 'fire' then
  begin
    LDef := TIdDict.Create;
    try
      LDef.SetValue('recoilTime', AnsiString(AWords[1]));
      if Length(AWords) >= 5 then
        LDef.SetValue('recoilAngles', AnsiString(AWords[2] + ' ' + AWords[3] + ' ' + AWords[4]));
      FView.Feedback.WeaponFireFeedback(LDef, FTime);
    finally
      LDef.Free;
    end;
    Line(Format('IMPULSE %d', [FView.Feedback.KickFinishTime]) + AnglesBits(FView.Feedback.KickAngles));
  end
  else if LCommand = 'kick' then
    Line('KICK' + AnglesBits(FView.Feedback.AngleOffset(FTime)))
  else if LCommand = 'bobtable' then
  begin
    for LIndex := 0 to 127 do
      Line(Format('BOB %d %s', [LIndex, ViewBits(TD3PlayerViewBob.BobFracSinOf(LIndex))]));
  end
  else
    Line(Format(SUnknownCommand, [LCommand]));
end;

end.

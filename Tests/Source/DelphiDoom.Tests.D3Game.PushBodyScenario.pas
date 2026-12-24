{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the scenarios of the bodies  }
{  that the geometric push moves                                               }
{                                                                              }
{  The driver of Tools\Verifica\255\harness_pushbody.cpp written in Delphi:    }
{  the commands of a scenario run on TD3PhysicsRigidBody and                   }
{  TD3PhysicsMonster in the room of the map rig, and write the lines of the    }
{  golden format.                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PushBodyScenario;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Collision.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.PhysicsRigidBody, DelphiDoom.D3Game.Physics.Monster;

type
  /// <summary>
  ///   Runs the scenarios of the bodies of the push: a rigid body or the body of a monster, the master position the
  ///   host answers, and the state written after the command <c>state</c>
  /// </summary>
  TD3PushBodyScenarioRunner = class
  strict private
    FGame: ID3EntityGame;
    FCollision: ICollisionModelManager;
    FSelf: TD3Entity;
    FOut: TStringList;
    FMasterOrigin: TIdVec3;
    FMasterAxis: TIdMat3;
    FRigid: TD3PhysicsRigidBody;
    FMonster: TD3PhysicsMonster;
    FReference: ID3Physics;
    function CreateHost: TD3PhysicsHost;
    function CreateModel: TD3ClipModel;
    procedure NewBody(const AKind: string);
    procedure WriteState;
    procedure Command(const AWords: TArray<string>);
  public
    /// <summary>The bodies move <c>ASelf</c> in the clip of the game, with clip models of the manager</summary>
    constructor Create(const AGame: ID3EntityGame; const ACollision: ICollisionModelManager; const ASelf: TD3Entity);
    /// <summary>Frees the body and the lines</summary>
    destructor Destroy; override;
    /// <summary>Runs the commands of the scenario</summary>
    procedure Run(const AScenario: TStrings);
    /// <summary>The lines written</summary>
    property Output: TStringList read FOut;
  end;

implementation

uses
  DelphiDoom.MathCore.Float.Rotation, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.TraceModel, DelphiDoom.Scanner.IdCNumbers, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.D3Game.Push.Intf;

const
  SUnknownCommand = 'ERROR unknown command %s';
  SActive = 'ACTIVE';
  BOX_SIZE = 8.0;
  GRAVITY_Z = -1066.0;

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := ' ' + IntToHex(PCardinal(@LValue)^, 8);
end;

function VectorBits(const AVector: TIdVec3): string;
begin
  Result := Bits(AVector.X) + Bits(AVector.Y) + Bits(AVector.Z);
end;

function MatrixBits(const AMatrix: TIdMat3): string;
begin
  Result := VectorBits(AMatrix.Rows[0]) + VectorBits(AMatrix.Rows[1]) + VectorBits(AMatrix.Rows[2]);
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

function Matrix(const AWords: TArray<string>; const AIndex: Integer): TIdMat3;
begin
  Result := TIdMat3.Create(Vector(AWords, AIndex), Vector(AWords, AIndex + 3), Vector(AWords, AIndex + 6));
end;

constructor TD3PushBodyScenarioRunner.Create(const AGame: ID3EntityGame; const ACollision: ICollisionModelManager;
  const ASelf: TD3Entity);
begin
  inherited Create;
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  if not Assigned(ACollision) then
    raise EArgumentNilException.Create('ACollision');
  FGame := AGame;
  FCollision := ACollision;
  FSelf := ASelf;
  FOut := TStringList.Create;
  FMasterOrigin.Zero;
  FMasterAxis := TIdMat3.Identity;
end;

destructor TD3PushBodyScenarioRunner.Destroy;
begin
  FReference := nil;
  FOut.Free;
  inherited Destroy;
end;

function TD3PushBodyScenarioRunner.CreateHost: TD3PhysicsHost;
var
  LSelf: TD3PushBodyScenarioRunner;
begin
  LSelf := Self;
  Result := Default(TD3PhysicsHost);
  Result.GetTime :=
    function: Integer
    begin
      Result := 0;
    end;
  Result.BecomeActive :=
    procedure(AFlags: Integer)
    begin
      LSelf.FOut.Add(SActive);
    end;
  Result.BecomeInactive :=
    procedure(AFlags: Integer)
    begin
    end;
  Result.GetMasterPosition :=
    function(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean
    begin
      AOrigin := LSelf.FMasterOrigin;
      AAxis := LSelf.FMasterAxis;
      Result := True;
    end;
end;

function TD3PushBodyScenarioRunner.CreateModel: TD3ClipModel;
var
  LTraceModel: TTraceModel;
begin
  LTraceModel := TTraceModel.CreateBox(TGeoBounds.Make(TGeoVec3.Make(-BOX_SIZE, -BOX_SIZE, -BOX_SIZE),
    TGeoVec3.Make(BOX_SIZE, BOX_SIZE, BOX_SIZE)));
  try
    Result := TD3ClipModel.Create(FCollision, LTraceModel);
  finally
    LTraceModel.Free;
  end;
end;

procedure TD3PushBodyScenarioRunner.NewBody(const AKind: string);
begin
  FReference := nil;
  FRigid := nil;
  FMonster := nil;
  if AKind = 'rigid' then
  begin
    FRigid := TD3PhysicsRigidBody.Create(CreateHost, FGame, FGame.GetClip, FSelf);
    FReference := FRigid;
    FRigid.SetBody(CreateModel, 1.0);
    FRigid.SetGravity(TIdVec3.Create(0, 0, GRAVITY_Z));
  end
  else
  begin
    FMonster := TD3PhysicsMonster.Create(CreateHost, FGame, FGame.GetClip, FSelf);
    FReference := FMonster;
    FMonster.SetClipModel(CreateModel);
    FMonster.SetGravity(TIdVec3.Create(0, 0, GRAVITY_Z));
  end;
end;

procedure TD3PushBodyScenarioRunner.WriteState;
var
  LLine: string;
  LModel: TD3ClipModel;
begin
  if Assigned(FRigid) then
  begin
    LLine := 'RIGID ' + IntToStr(Ord(FRigid.IsAtRest)) + ' ' + IntToStr(Ord(FRigid.IsPushable)) +
      VectorBits(FRigid.GetOrigin) + MatrixBits(FRigid.GetAxis) + VectorBits(FRigid.GetLocalOrigin) +
      MatrixBits(FRigid.GetLocalAxis) + VectorBits(FRigid.GetPushedLinearVelocity) +
      VectorBits(FRigid.GetPushedAngularVelocity);
    LModel := FRigid.GetClipModel;
  end
  else
  begin
    LLine := 'MONSTER ' + IntToStr(Ord(FMonster.IsAtRest)) + ' ' + IntToStr(Ord(FMonster.IsPushable)) +
      VectorBits(FMonster.GetOrigin) + VectorBits(FMonster.GetLinearVelocity) + VectorBits(FMonster.GetLocalOrigin) +
      VectorBits(FMonster.GetPushedLinearVelocity);
    LModel := FMonster.GetClipModel;
  end;
  FOut.Add(LLine + ' clip ' + IntToStr(LModel.Id) + VectorBits(TD3ClipConvert.ToId(LModel.Origin)) +
    MatrixBits(TD3ClipConvert.ToId(LModel.Axis)));
end;

procedure TD3PushBodyScenarioRunner.Command(const AWords: TArray<string>);
var
  LCommand: string;
  LBody: ID3PushBody;
  LRotation: TIdRotation;
  LZero: TIdVec3;
begin
  LCommand := AWords[0];
  if LCommand = 'body' then
  begin
    NewBody(AWords[1]);
    Exit;
  end;
  if LCommand = 'masterpos' then
  begin
    FMasterOrigin := Vector(AWords, 1);
    FMasterAxis := Matrix(AWords, 4);
    Exit;
  end;
  if Assigned(FRigid) then
    LBody := FRigid
  else
    LBody := FMonster;
  if LCommand = 'master' then
    FReference.SetMaster(StrToInt(AWords[1]) <> 0, StrToInt(AWords[2]) <> 0)
  else if LCommand = 'origin' then
    LBody.SetOrigin(Vector(AWords, 1))
  else if LCommand = 'axis' then
    LBody.SetAxis(Matrix(AWords, 1))
  else if LCommand = 'translate' then
    LBody.Translate(Vector(AWords, 1))
  else if LCommand = 'rotate' then
  begin
    LRotation := TIdRotation.Create(Vector(AWords, 1), Vector(AWords, 4), Value(AWords[7]));
    LBody.Rotate(LRotation);
  end
  else if LCommand = 'save' then
    LBody.SaveState
  else if LCommand = 'restore' then
    LBody.RestoreState
  else if LCommand = 'pushed' then
    LBody.SetPushed(StrToInt(AWords[1]))
  else if LCommand = 'noimpact' then
  begin
    if Assigned(FRigid) then
    begin
      if StrToInt(AWords[1]) <> 0 then
        FRigid.DisableImpact
      else
        FRigid.EnableImpact;
    end
    else if StrToInt(AWords[1]) <> 0 then
      FMonster.DisableImpact
    else
      FMonster.EnableImpact;
  end
  else if LCommand = 'mass' then
    FMonster.SetMass(Value(AWords[1]))
  else if LCommand = 'impulse' then
  begin
    LZero.Zero;
    FMonster.ApplyImpulse(0, LZero, Vector(AWords, 1));
  end
  else if LCommand = 'state' then
    WriteState
  else
    FOut.Add(Format(SUnknownCommand, [LCommand]));
end;

procedure TD3PushBodyScenarioRunner.Run(const AScenario: TStrings);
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
  // the body goes before the rig: its clip model leaves the sectors of the clip
  FReference := nil;
  FRigid := nil;
  FMonster := nil;
end;

end.

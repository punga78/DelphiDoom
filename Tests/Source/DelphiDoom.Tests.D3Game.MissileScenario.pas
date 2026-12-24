{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the scenarios of the         }
{  missiles of idAI                                                            }
{                                                                              }
{  The fakes of Tools\Verifica\255\harness_missile.cpp written in Delphi: the  }
{  game (random numbers, entityDefs, the traces of the clip, the spawn of the  }
{  projectiles, the aim of the target), the monster that shoots and the        }
{  projectile. Every call writes the line of the golden format; the scenario   }
{  runs on TD3AIMissile and TD3AITrajectory.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MissileScenario;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Random,
  DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.AI.Missile, DelphiDoom.D3Game.AI.Melee.Intf,
  DelphiDoom.D3Game.AI.Melee;

type
  /// <summary>The clip model of the harness: its bounds and its axis</summary>
  TD3MissileFakeClipModel = class
  public
    /// <summary>The bounds</summary>
    Bounds: TGeoBounds;
    /// <summary>The axis</summary>
    Axis: TIdMat3;
  end;

  /// <summary>A projectile of the harness: writes CREATE, LAUNCH and DELETE</summary>
  // stile-ok: S05 i finti dell'harness stanno con il pilota che li usa
  TD3MissileFakeProjectile = class(TInterfacedObject, ID3MissileProjectile)
  strict private
    FOut: TStringList;
    FClipModel: TD3MissileFakeClipModel;
  public
    /// <summary>A projectile with that clip model (owned) that writes to that list</summary>
    constructor Create(const AOut: TStringList; const ABounds: TGeoBounds; const AAxis: TIdMat3);
    destructor Destroy; override;
    /// <inheritdoc/>
    function GetEntity: TObject;
    /// <inheritdoc/>
    procedure CreateAt(const AOwner: TObject; const AStart, ADir: TIdVec3);
    /// <inheritdoc/>
    procedure Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire, ALaunchPower,
      ADamagePower: Single);
    /// <inheritdoc/>
    function GetClipModel: TObject;
    /// <inheritdoc/>
    function GetBounds: TGeoBounds;
    /// <inheritdoc/>
    function GetClipModelAxis: TIdMat3;
    /// <inheritdoc/>
    function GetAxis: TIdMat3;
    /// <inheritdoc/>
    procedure Delete;
    /// <inheritdoc/>
    procedure PostRemove;
  end;

  /// <summary>The game and the monster of the harness, and the commands of its scenarios</summary>
  TD3MissileScenarioRunner = class(TInterfacedObject, ID3ShotWorld, ID3MissileShooter, ID3MeleeOwner)
  strict private
    FOut: TStringList;
    FRandom: TIdRandom;
    FTime: Integer;
    FEntityNumber: Integer;
    FName: AnsiString;
    FYaw: Single;
    FView: TIdMat3;
    FOrigin: TIdVec3;
    FBounds: TGeoBounds;
    FAbsBounds: TGeoBounds;
    FGravityNormal: TIdVec3;
    FGravityAxis: TIdMat3;
    FSpawnArgs: TIdDict;
    FDefs: TObjectDictionary<string, TIdDict>;
    FProjectileBounds: TGeoBounds;
    FProjectileAxis: TIdMat3;
    FJointNames: TList<AnsiString>;
    FJointOrigins: TList<TIdVec3>;
    FJointAxes: TList<TIdMat3>;
    FFractions: TList<Single>;
    FHits: TList<Integer>;
    FTargetKind: Integer;
    FTargetAbsBounds: TGeoBounds;
    FTargetHead: TIdVec3;
    FTargetChest: TIdVec3;
    FTargetOrigin: TIdVec3;
    FTargetRealAim: Boolean;
    FTargetEyeOffset: TIdVec3;
    FTargetBoundsCenter: TIdVec3;
    FEnemySet: Boolean;
    FLastSight: TIdVec3;
    FModelOffset: TIdVec3;
    FTimeOffset: Single;
    FDiversity: Single;
    FSelf: TObject;
    FTarget: TObject;
    FWorldEntity: TObject;
    FTeam: Integer;
    FEyeOffset: TIdVec3;
    FOtherAI: TObject;
    FOtherTeam: Integer;
    FHasOther: Boolean;
    FAnimNames: TList<AnsiString>;
    FAnimOffsets: TList<TIdVec3>;
    FMissile: TD3AIMissile;
    FMelee: TD3AIMelee;
    FTargetBounds: TGeoBounds;
    FTargetPlayer: Boolean;
    FVictimHealth: Integer;
    FVictimTakeDamage: Boolean;
    FCalcDamage: Integer;
    FSavingThrowTime: Integer;
    FSkill: Integer;
    FAttackName: AnsiString;
    FHitEnemy: Boolean;
    FLastAttackTime: Integer;
    function Target: TObject;
    function MeleeEnemy: TObject;
    function NextHit(out AFraction: Single): TObject;
    function MeleeCommand(const AWords: TArray<string>): Boolean;
    function MeleeAttackToJoint(const AJointName, ADefName: AnsiString): Boolean;
    function EntityName(const AEntity: TObject): string;
    procedure Command(const AWords: TArray<string>);
    function Action(const AWords: TArray<string>): Boolean;
    function CanHitEnemyFromJoint(const AJointName: AnsiString; const AVisible: Boolean): Boolean;
    function IsFoe: TD3FoeFunc;
    function CanHitEnemy(const AVisible: Boolean): Boolean;
    function CanHitEnemyFromAnim(const AAnimName: AnsiString; const AVisible: Boolean): Boolean;
  public
    /// <summary>A runner with the state of the harness at the start (seed 0, identity axes)</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Runs every line of the scenario</summary>
    procedure Run(const AScenario: TStrings);
    /// <summary>The lines written</summary>
    property Output: TStringList read FOut;
    { ID3ShotWorld }
    /// <inheritdoc/>
    function GetTime: Integer;
    /// <inheritdoc/>
    function RandomFloat: Single;
    /// <inheritdoc/>
    function CRandomFloat: Single;
    /// <inheritdoc/>
    function SpawnProjectile(const ADefName: AnsiString): ID3MissileProjectile;
    /// <inheritdoc/>
    function FindEntityDefDict(const ADefName: AnsiString): TIdDict;
    /// <inheritdoc/>
    function Translation(const AStart, AEnd: TIdVec3; const AModel: TObject; const AAxis: TIdMat3;
      const AContentMask: Integer; const APassEntity: TObject): TD3ShotTrace;
    /// <inheritdoc/>
    function CreateBoxModel(const ABounds: TGeoBounds): TObject;
    /// <inheritdoc/>
    function DescribeTarget(const AEntity: TObject): TD3AimTarget;
    /// <inheritdoc/>
    procedure Warning(const AText: AnsiString);
    /// <inheritdoc/>
    procedure Error(const AText: AnsiString);
    { ID3MissileShooter }
    /// <inheritdoc/>
    function GetEntity: TObject;
    /// <inheritdoc/>
    function GetEntityNumber: Integer;
    /// <inheritdoc/>
    function GetName: AnsiString;
    /// <inheritdoc/>
    function GetEntityDefName: AnsiString;
    /// <inheritdoc/>
    function GetSpawnArgs: TIdDict;
    /// <inheritdoc/>
    function GetOrigin: TIdVec3;
    /// <inheritdoc/>
    function GetBounds: TGeoBounds;
    /// <inheritdoc/>
    function GetAbsBounds: TGeoBounds;
    /// <inheritdoc/>
    function GetGravityNormal: TIdVec3;
    /// <inheritdoc/>
    function GetGravityAxis: TIdMat3;
    /// <inheritdoc/>
    function GetViewAxis: TIdMat3;
    /// <inheritdoc/>
    function GetCurrentYaw: Single;
    /// <inheritdoc/>
    function GetJointWorldTransform(const AJointName: AnsiString; out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean;
    /// <inheritdoc/>
    procedure SetMuzzleFlashParms(const ATimeOffset, ADiversity: Single);
    /// <inheritdoc/>
    procedure BindProjectile(const AProjectile: TObject; const AJointName: AnsiString);
    { ID3MeleeOwner }
    /// <inheritdoc/>
    function GetEyePosition: TIdVec3;
    /// <inheritdoc/>
    function GetSkill: Integer;
    /// <inheritdoc/>
    procedure StartDamageSound(const AShaderName: AnsiString);
    /// <inheritdoc/>
    procedure EndAttack;
    /// <inheritdoc/>
    procedure SetLastAttackTime(const ATime: Integer);
    /// <inheritdoc/>
    function DescribeVictim(const AEntity: TObject): TD3MeleeVictim;
    /// <inheritdoc/>
    procedure CalcPlayerDamagePoints(const APlayer: TObject; const ADef: TIdDict; out ADamage, AArmor: Integer);
    /// <inheritdoc/>
    function GetSavingThrowTime(const APlayer: TObject): Integer;
    /// <inheritdoc/>
    procedure SetSavingThrowTime(const APlayer: TObject; const ATime: Integer);
    /// <inheritdoc/>
    procedure Damage(const AVictim: TObject; const ADir: TIdVec3; const ADamageDefName: AnsiString);
    /// <inheritdoc/>
    procedure Printf(const AText: AnsiString);
    /// <inheritdoc/>
    function TranslationEntities(const AStart, AEnd: TIdVec3; const AContentMask: Integer): TD3ShotTrace;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.Scanner.IdCNumbers, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.D3Game.AI.Trajectory;

const
  TARGET_NONE = 0;
  TARGET_ENTITY = 1;
  TARGET_ACTOR = 2;
  HIT_NONE = -1;
  HIT_TARGET = 0;
  HIT_WORLD = 1;
  HIT_AI = 2;
  SUnknownCommand = 'ERROR unknown command %s';
  SDefaultDefName = 'monster_test';
  SUnknownJoint = 'Unknown joint ''%s'' on %s';

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := IntToHex(PCardinal(@LValue)^, 8);
end;

function VectorBits(const AVector: TIdVec3): string;
begin
  Result := ' ' + Bits(AVector.X) + ' ' + Bits(AVector.Y) + ' ' + Bits(AVector.Z);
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

function Box(const AWords: TArray<string>; const AIndex: Integer): TGeoBounds;
begin
  Result := TGeoBounds.Make(TD3ClipConvert.ToGeo(Vector(AWords, AIndex)), TD3ClipConvert.ToGeo(Vector(AWords, AIndex + 3)));
end;

function Joint(const AWord: string): AnsiString;
begin
  if AWord = '-' then
    Result := ''
  else
    Result := AnsiString(AWord);
end;

{ TD3MissileFakeProjectile }

constructor TD3MissileFakeProjectile.Create(const AOut: TStringList; const ABounds: TGeoBounds; const AAxis: TIdMat3);
begin
  inherited Create;
  FOut := AOut;
  FClipModel := TD3MissileFakeClipModel.Create;
  FClipModel.Bounds := ABounds;
  FClipModel.Axis := AAxis;
end;

destructor TD3MissileFakeProjectile.Destroy;
begin
  FClipModel.Free;
  inherited Destroy;
end;

function TD3MissileFakeProjectile.GetEntity: TObject;
begin
  Result := Self;
end;

procedure TD3MissileFakeProjectile.CreateAt(const AOwner: TObject; const AStart, ADir: TIdVec3);
begin
  FOut.Add('CREATE' + VectorBits(AStart) + VectorBits(ADir));
end;

procedure TD3MissileFakeProjectile.Launch(const AStart, ADir, APushVelocity: TIdVec3; const ATimeSinceFire,
  ALaunchPower, ADamagePower: Single);
begin
  FOut.Add('LAUNCH' + VectorBits(AStart) + VectorBits(ADir) + VectorBits(APushVelocity) + ' ' + Bits(ATimeSinceFire) +
    ' ' + Bits(ALaunchPower) + ' ' + Bits(ADamagePower));
end;

function TD3MissileFakeProjectile.GetClipModel: TObject;
begin
  Result := FClipModel;
end;

function TD3MissileFakeProjectile.GetBounds: TGeoBounds;
begin
  Result := FClipModel.Bounds;
end;

function TD3MissileFakeProjectile.GetClipModelAxis: TIdMat3;
begin
  Result := FClipModel.Axis;
end;

function TD3MissileFakeProjectile.GetAxis: TIdMat3;
begin
  Result := FClipModel.Axis;
end;

procedure TD3MissileFakeProjectile.Delete;
begin
  FOut.Add('DELETE');
end;

procedure TD3MissileFakeProjectile.PostRemove;
begin
end;

{ TD3MissileScenarioRunner }

constructor TD3MissileScenarioRunner.Create;
begin
  inherited Create;
  FOut := TStringList.Create;
  FRandom := TIdRandom.Create(0);
  FName := 'monster';
  FView := TIdMat3.Identity;
  FBounds := TGeoBounds.Make(TGeoVec3.Origin, TGeoVec3.Origin);
  FAbsBounds := FBounds;
  FTargetAbsBounds := FBounds;
  FProjectileBounds := FBounds;
  FProjectileAxis := TIdMat3.Identity;
  FGravityNormal := TIdVec3.Create(0, 0, -1);
  FGravityAxis := TIdMat3.Identity;
  FSpawnArgs := TIdDict.Create;
  FSpawnArgs.SetValue('classname', SDefaultDefName);
  FDefs := TObjectDictionary<string, TIdDict>.Create([doOwnsValues]);
  FJointNames := TList<AnsiString>.Create;
  FJointOrigins := TList<TIdVec3>.Create;
  FJointAxes := TList<TIdMat3>.Create;
  FFractions := TList<Single>.Create;
  FHits := TList<Integer>.Create;
  FSelf := TObject.Create;
  FTarget := TObject.Create;
  FWorldEntity := TObject.Create;
  FOtherAI := TObject.Create;
  FAnimNames := TList<AnsiString>.Create;
  FAnimOffsets := TList<TIdVec3>.Create;
  FTargetBounds := FBounds;
  FVictimHealth := 100;
  FVictimTakeDamage := True;
  FSkill := 1;
end;

destructor TD3MissileScenarioRunner.Destroy;
begin
  FreeAndNil(FMissile);
  FAnimOffsets.Free;
  FAnimNames.Free;
  FOtherAI.Free;
  FWorldEntity.Free;
  FTarget.Free;
  FSelf.Free;
  FHits.Free;
  FFractions.Free;
  FJointAxes.Free;
  FJointOrigins.Free;
  FJointNames.Free;
  FDefs.Free;
  FSpawnArgs.Free;
  FOut.Free;
  inherited Destroy;
end;

function TD3MissileScenarioRunner.Target: TObject;
begin
  if FTargetKind = TARGET_NONE then
    Result := nil
  else
    Result := FTarget;
end;

procedure TD3MissileScenarioRunner.Run(const AScenario: TStrings);
var
  LLine: string;
  LWords: TArray<string>;
begin
  // the missile holds the runner by its interfaces: it goes at the end of the run, so that the runner can go
  FMissile := TD3AIMissile.Create(Self, Self);
  FMissile.EnemySight :=
    function(out ALastVisiblePos: TIdVec3): TObject
    begin
      ALastVisiblePos := FLastSight;
      if FEnemySet then
        Result := FTarget
      else
        Result := nil;
    end;
  FMelee := TD3AIMelee.Create(Self, Self);
  FMelee.MeleeRange := 0;
  try
    try
      for LLine in AScenario do
      begin
        LWords := Trim(LLine).Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
        if (Length(LWords) = 0) or LWords[0].StartsWith('#') then
          Continue;
        FOut.Add('CMD ' + TrimRight(LLine));
        Command(LWords);
      end;
    except
      on EAbort do
        // an error of the game ends the scenario, as gameLocal.Error ends the harness
        ;
    end;
  finally
    FreeAndNil(FMelee);
    FreeAndNil(FMissile);
  end;
end;

procedure TD3MissileScenarioRunner.Command(const AWords: TArray<string>);
var
  LIndex: Integer;
  LDict: TIdDict;
  LCommand: string;
begin
  LCommand := AWords[0];
  if LCommand = 'seed' then
    FRandom.SetSeed(StrToInt(AWords[1]))
  else if LCommand = 'time' then
    FTime := StrToInt(AWords[1])
  else if LCommand = 'entnum' then
    FEntityNumber := StrToInt(AWords[1])
  else if LCommand = 'name' then
    FName := AnsiString(AWords[1])
  else if LCommand = 'yaw' then
    FYaw := Value(AWords[1])
  else if LCommand = 'view' then
    FView := Matrix(AWords, 1)
  else if LCommand = 'origin' then
    FOrigin := Vector(AWords, 1)
  else if LCommand = 'bounds' then
    FBounds := Box(AWords, 1)
  else if LCommand = 'abs' then
    FAbsBounds := Box(AWords, 1)
  else if LCommand = 'gravnormal' then
    FGravityNormal := Vector(AWords, 1)
  else if LCommand = 'gravaxis' then
    FGravityAxis := Matrix(AWords, 1)
  else if LCommand = 'key' then
    FSpawnArgs.SetValue(AnsiString(AWords[1]), AnsiString(AWords[2]))
  else if LCommand = 'def' then
  begin
    LDict := TIdDict.Create;
    LIndex := 2;
    while LIndex + 1 < Length(AWords) do
    begin
      // '_' in a value stands for a space (vectors)
      LDict.SetValue(AnsiString(AWords[LIndex]), AnsiString(StringReplace(AWords[LIndex + 1], '_', ' ', [rfReplaceAll])));
      Inc(LIndex, 2);
    end;
    FDefs.AddOrSetValue(LowerCase(AWords[1]), LDict);
  end
  else if LCommand = 'projbounds' then
    FProjectileBounds := Box(AWords, 1)
  else if LCommand = 'projaxis' then
    FProjectileAxis := Matrix(AWords, 1)
  else if LCommand = 'joint' then
  begin
    FJointNames.Add(AnsiString(AWords[1]));
    FJointOrigins.Add(Vector(AWords, 2));
    FJointAxes.Add(Matrix(AWords, 5));
  end
  else if LCommand = 'trace' then
  begin
    FFractions.Add(Value(AWords[1]));
    if AWords[2] = 'target' then
      FHits.Add(HIT_TARGET)
    else if AWords[2] = 'world' then
      FHits.Add(HIT_WORLD)
    else if AWords[2] = 'ai' then
      FHits.Add(HIT_AI)
    else
      FHits.Add(HIT_NONE);
  end
  else if LCommand = 'target' then
  begin
    if AWords[1] = 'entity' then
      FTargetKind := TARGET_ENTITY
    else if AWords[1] = 'actor' then
      FTargetKind := TARGET_ACTOR
    else
      FTargetKind := TARGET_NONE;
  end
  else if LCommand = 'targetabs' then
    FTargetAbsBounds := Box(AWords, 1)
  else if LCommand = 'targetaim' then
  begin
    FTargetHead := Vector(AWords, 1);
    FTargetChest := Vector(AWords, 4);
  end
  else if LCommand = 'targetorigin' then
    FTargetOrigin := Vector(AWords, 1)
  else if LCommand = 'targeteye' then
  begin
    FTargetRealAim := True;
    FTargetEyeOffset := Vector(AWords, 1);
    FTargetBounds := Box(AWords, 4);
    FTargetBoundsCenter := TD3ClipConvert.ToId(FTargetBounds.GetCenter);
  end
  else if LCommand = 'enemy' then
  begin
    FEnemySet := StrToInt(AWords[1]) <> 0;
    FLastSight := Vector(AWords, 2);
  end
  else if LCommand = 'modeloffset' then
    FModelOffset := Vector(AWords, 1)
  else if LCommand = 'team' then
    FTeam := StrToInt(AWords[1])
  else if LCommand = 'aieye' then
    FEyeOffset := Vector(AWords, 1)
  else if LCommand = 'other' then
  begin
    FOtherTeam := StrToInt(AWords[1]);
    FHasOther := True;
  end
  else if LCommand = 'anim' then
  begin
    FAnimNames.Add(AnsiString(AWords[1]));
    FAnimOffsets.Add(Vector(AWords, 2));
  end
  else if (not MeleeCommand(AWords)) and Action(AWords) then
  begin
    if (LCommand = 'launch') or (LCommand = 'missile') then
      FOut.Add('FLASH ' + Bits(FTimeOffset) + ' ' + Bits(FDiversity));
    FOut.Add('RANDOM ' + IntToStr(FRandom.GetSeed));
  end;
end;

function TD3MissileScenarioRunner.Action(const AWords: TArray<string>): Boolean;
var
  LCommand, LLine: string;
  LDir, LMuzzle: TIdVec3;
  LAxis: TIdMat3;
  LResult: Boolean;
  LProjectile: ID3MissileProjectile;
  LBallistics: TD3BallisticsPair;
  LCount, LIndex: Integer;
begin
  Result := True;
  LCommand := AWords[0];
  if LCommand = 'spawn' then
  begin
    FMissile.Spawn;
    FOut.Add('MEASURE ' + Bits(FMissile.ProjectileRadius) + ' ' + Bits(FMissile.ProjectileSpeed) +
      VectorBits(FMissile.ProjectileGravity));
  end
  else if LCommand = 'launch' then
  begin
    LProjectile := FMissile.LaunchProjectile(Joint(AWords[1]), Target, StrToInt(AWords[2]) <> 0);
    FOut.Add('RESULT ' + IntToStr(Ord(Assigned(LProjectile))));
  end
  else if LCommand = 'aim' then
  begin
    LResult := FMissile.GetAimDir(Vector(AWords, 1), Target, FSelf, LDir);
    FOut.Add('AIM ' + IntToStr(Ord(LResult)) + VectorBits(LDir));
  end
  else if LCommand = 'missile' then
  begin
    LProjectile := FMissile.LaunchMissile(Vector(AWords, 1), Vector(AWords, 4));
    FOut.Add('RETURN ' + IntToStr(Ord(Assigned(LProjectile))));
  end
  else if LCommand = 'canhit' then
    FOut.Add('RETURN ' + IntToStr(Ord(CanHitEnemyFromJoint(AnsiString(AWords[1]), StrToInt(AWords[2]) <> 0))))
  else if LCommand = 'canhitenemy' then
    FOut.Add('RETURN ' + IntToStr(Ord(CanHitEnemy(StrToInt(AWords[1]) <> 0))))
  else if LCommand = 'canhitanim' then
    FOut.Add('RETURN ' + IntToStr(Ord(CanHitEnemyFromAnim(AnsiString(AWords[1]), StrToInt(AWords[2]) <> 0))))
  else if LCommand = 'muzzle' then
  begin
    LMuzzle.Zero;
    LAxis := TIdMat3.Identity;
    FMissile.GetMuzzle(Joint(AWords[1]), LMuzzle, LAxis);
    FOut.Add('MUZZLE' + VectorBits(LMuzzle));
  end
  else if LCommand = 'ballistics' then
  begin
    LCount := TD3AITrajectory.Ballistics(Vector(AWords, 1), Vector(AWords, 4), Value(AWords[7]), Value(AWords[8]),
      LBallistics);
    LLine := 'BAL ' + IntToStr(LCount);
    for LIndex := 0 to LCount - 1 do
      LLine := LLine + ' ' + Bits(LBallistics[LIndex].Angle) + ' ' + Bits(LBallistics[LIndex].Time);
    FOut.Add(LLine);
  end
  else
  begin
    FOut.Add(Format(SUnknownCommand, [LCommand]));
    Result := False;
  end;
end;

// the part of idAI::Event_CanHitEnemyFromJoint of TD3AI.CanHitEnemyFromJoint, with the actor of the harness as the enemy
function TD3MissileScenarioRunner.CanHitEnemyFromJoint(const AJointName: AnsiString; const AVisible: Boolean): Boolean;
var
  LIndex: Integer;
begin
  if (not AVisible) or (not FEnemySet) then
    Exit(False);
  if FMissile.TryLastHitCheck(Result) then
    Exit;
  LIndex := FJointNames.IndexOf(AJointName);
  if LIndex < 0 then
    Error(AnsiString(Format(SUnknownJoint, [string(AJointName), string(GetEntityDefName)])));
  Result := FMissile.CanHitFromJoint(FJointOrigins[LIndex], FModelOffset, FTargetOrigin + FTargetEyeOffset, Target);
end;

// the hit AI of the harness is a foe when its team is not the one of the monster
function TD3MissileScenarioRunner.IsFoe: TD3FoeFunc;
var
  LOther: TObject;
  LFoe: Boolean;
begin
  LOther := FOtherAI;
  LFoe := FOtherTeam <> FTeam;
  Result :=
    function(const AEntity: TObject): Boolean
    begin
      Result := (AEntity = LOther) and LFoe;
    end;
end;

// the guards of TD3AI.CanHitEnemy, with the actor of the harness as the enemy: the eyes are origins plus offsets
function TD3MissileScenarioRunner.CanHitEnemy(const AVisible: Boolean): Boolean;
begin
  if (not AVisible) or (not FEnemySet) then
    Exit(False);
  Result := FMissile.CanHitEnemy(FOrigin + FEyeOffset, FTargetOrigin + FTargetEyeOffset, Target, IsFoe());
end;

// the guards of TD3AI.CanHitEnemyFromAnim: the animations of the harness are 1, 2... in order, 0 for an unknown one
function TD3MissileScenarioRunner.CanHitEnemyFromAnim(const AAnimName: AnsiString; const AVisible: Boolean): Boolean;
var
  LAnim: Integer;
begin
  if (not AVisible) or (not FEnemySet) then
    Exit(False);
  LAnim := FAnimNames.IndexOf(AAnimName) + 1;
  if LAnim = 0 then
    Exit(False);
  Result := FMissile.CanHitFromAnim(FAnimOffsets[LAnim - 1], FLastSight, FOrigin + FEyeOffset,
    FTargetOrigin + FTargetEyeOffset, Target, IsFoe());
end;

function TD3MissileScenarioRunner.GetTime: Integer;
begin
  Result := FTime;
end;

function TD3MissileScenarioRunner.RandomFloat: Single;
begin
  Result := FRandom.RandomFloat;
end;

function TD3MissileScenarioRunner.CRandomFloat: Single;
begin
  Result := FRandom.CRandomFloat;
end;

function TD3MissileScenarioRunner.SpawnProjectile(const ADefName: AnsiString): ID3MissileProjectile;
begin
  FOut.Add('SPAWN ' + string(ADefName));
  Result := TD3MissileFakeProjectile.Create(FOut, FProjectileBounds, FProjectileAxis);
end;

function TD3MissileScenarioRunner.FindEntityDefDict(const ADefName: AnsiString): TIdDict;
begin
  if not FDefs.TryGetValue(LowerCase(string(ADefName)), Result) then
    Result := nil;
end;

function TD3MissileScenarioRunner.Translation(const AStart, AEnd: TIdVec3; const AModel: TObject;
  const AAxis: TIdMat3; const AContentMask: Integer; const APassEntity: TObject): TD3ShotTrace;
var
  LLine: string;
begin
  LLine := 'TRACE' + VectorBits(AStart) + VectorBits(AEnd);
  if AModel is TD3MissileFakeClipModel then
    LLine := LLine + VectorBits(TD3ClipConvert.ToId(TD3MissileFakeClipModel(AModel).Bounds.Mins)) +
      VectorBits(TD3ClipConvert.ToId(TD3MissileFakeClipModel(AModel).Bounds.Maxs))
  else
    LLine := LLine + VectorBits(TIdVec3.Create(0, 0, 0)) + VectorBits(TIdVec3.Create(0, 0, 0));
  FOut.Add(LLine + MatrixBits(AAxis) + ' ' + IntToStr(AContentMask));
  Result.Entity := NextHit(Result.Fraction);
  Result.EndPos := AStart + (AEnd - AStart) * Result.Fraction;
end;

function TD3MissileScenarioRunner.CreateBoxModel(const ABounds: TGeoBounds): TObject;
var
  LModel: TD3MissileFakeClipModel;
begin
  LModel := TD3MissileFakeClipModel.Create;
  LModel.Bounds := ABounds;
  LModel.Axis := TIdMat3.Identity;
  Result := LModel;
end;

function TD3MissileScenarioRunner.DescribeTarget(const AEntity: TObject): TD3AimTarget;
begin
  Result := Default(TD3AimTarget);
  Result.Entity := AEntity;
  Result.AbsBounds := FTargetAbsBounds;
  Result.IsActor := FTargetKind = TARGET_ACTOR;
  Result.HeadPos := FTargetHead;
  Result.ChestPos := FTargetChest;
  Result.Origin := FTargetOrigin;
  if FTargetRealAim then
  begin
    // idActor::GetAIAimTargets from its origin, as TD3GameShotWorld
    Result.EyeOffset := FTargetEyeOffset;
    Result.BoundsCenter := FTargetBoundsCenter;
    Result.HeadPos := FTargetOrigin + FTargetEyeOffset;
    Result.ChestPos := (Result.HeadPos + FTargetOrigin + FTargetBoundsCenter) * 0.5;
  end;
end;

procedure TD3MissileScenarioRunner.Warning(const AText: AnsiString);
begin
  FOut.Add('WARNING ' + string(AText));
end;

procedure TD3MissileScenarioRunner.Error(const AText: AnsiString);
begin
  FOut.Add('ERROR ' + string(AText));
  Abort;
end;

function TD3MissileScenarioRunner.GetEntity: TObject;
begin
  Result := FSelf;
end;

function TD3MissileScenarioRunner.GetEntityNumber: Integer;
begin
  Result := FEntityNumber;
end;

function TD3MissileScenarioRunner.GetName: AnsiString;
begin
  Result := FName;
end;

function TD3MissileScenarioRunner.GetEntityDefName: AnsiString;
begin
  Result := FSpawnArgs.GetString('classname');
end;

function TD3MissileScenarioRunner.GetSpawnArgs: TIdDict;
begin
  Result := FSpawnArgs;
end;

function TD3MissileScenarioRunner.GetOrigin: TIdVec3;
begin
  Result := FOrigin;
end;

function TD3MissileScenarioRunner.GetBounds: TGeoBounds;
begin
  Result := FBounds;
end;

function TD3MissileScenarioRunner.GetAbsBounds: TGeoBounds;
begin
  Result := FAbsBounds;
end;

function TD3MissileScenarioRunner.GetGravityNormal: TIdVec3;
begin
  Result := FGravityNormal;
end;

function TD3MissileScenarioRunner.GetGravityAxis: TIdMat3;
begin
  Result := FGravityAxis;
end;

function TD3MissileScenarioRunner.GetViewAxis: TIdMat3;
begin
  Result := FView;
end;

function TD3MissileScenarioRunner.GetCurrentYaw: Single;
begin
  Result := FYaw;
end;

function TD3MissileScenarioRunner.GetJointWorldTransform(const AJointName: AnsiString; out AOrigin: TIdVec3;
  out AAxis: TIdMat3): Boolean;
var
  LIndex: Integer;
begin
  LIndex := FJointNames.IndexOf(AJointName);
  Result := LIndex >= 0;
  if Result then
  begin
    AOrigin := FJointOrigins[LIndex];
    AAxis := FJointAxes[LIndex];
  end;
end;

procedure TD3MissileScenarioRunner.SetMuzzleFlashParms(const ATimeOffset, ADiversity: Single);
begin
  FTimeOffset := ATimeOffset;
  FDiversity := ADiversity;
end;

procedure TD3MissileScenarioRunner.BindProjectile(const AProjectile: TObject; const AJointName: AnsiString);
begin
end;

function TD3MissileScenarioRunner.MeleeEnemy: TObject;
begin
  if FEnemySet then
    Result := FTarget
  else
    Result := nil;
end;

// the commands of the melee: true when the command is one of them (the actions write their lines and RANDOM)
function TD3MissileScenarioRunner.MeleeCommand(const AWords: TArray<string>): Boolean;
var
  LCommand: string;
  LResult: Integer;
  LDamage: Integer;
  LVictim, LInflictor: TObject;
begin
  Result := True;
  LCommand := AWords[0];
  if LCommand = 'melee' then
    FMelee.MeleeRange := Value(AWords[1])
  else if LCommand = 'meleeenemy' then
  begin
    FEnemySet := AWords[1] = 'actor';
    if FEnemySet then
      FTargetKind := TARGET_ACTOR
    else
      FTargetKind := TARGET_NONE;
  end
  else if LCommand = 'targetplayer' then
    FTargetPlayer := StrToInt(AWords[1]) <> 0
  else if LCommand = 'victim' then
  begin
    FVictimHealth := StrToInt(AWords[1]);
    FVictimTakeDamage := StrToInt(AWords[2]) <> 0;
  end
  else if LCommand = 'calc' then
    FCalcDamage := StrToInt(AWords[1])
  else if LCommand = 'savingthrow' then
    FSavingThrowTime := StrToInt(AWords[1])
  else if LCommand = 'skill' then
    FSkill := StrToInt(AWords[1])
  else if LCommand = 'attackname' then
    FAttackName := AnsiString(AWords[1])
  else if (LCommand = 'testmelee') or (LCommand = 'attackmelee') or (LCommand = 'directdamage') or
    (LCommand = 'meleejoint') then
  begin
    // the events answer after the call; directDamage answers nothing
    LResult := -1;
    if LCommand = 'testmelee' then
      LResult := Ord(FMelee.TestMelee(MeleeEnemy))
    else if LCommand = 'attackmelee' then
      LResult := Ord(FMelee.AttackMelee(MeleeEnemy, AnsiString(AWords[1])))
    else if LCommand = 'directdamage' then
    begin
      if AWords[2] = 'world' then
        FMelee.DirectDamage(AnsiString(AWords[1]), FWorldEntity)
      else
        FMelee.DirectDamage(AnsiString(AWords[1]), FTarget);
    end
    else
      LResult := Ord(MeleeAttackToJoint(AnsiString(AWords[1]), AnsiString(AWords[2])));
    FOut.Add('RETURN ' + IntToStr(LResult));
    if Length(FAttackName) = 0 then
      FOut.Add(Format('STATE %d %d %d -', [Ord(FHitEnemy), FLastAttackTime, FSavingThrowTime]))
    else
      FOut.Add(Format('STATE %d %d %d %s', [Ord(FHitEnemy), FLastAttackTime, FSavingThrowTime, string(FAttackName)]));
    FOut.Add('RANDOM ' + IntToStr(FRandom.GetSeed));
  end
  else if LCommand = 'feedback' then
  begin
    if AWords[1] = 'self' then
      LVictim := FSelf
    else if AWords[1] = 'enemy' then
      LVictim := FTarget
    else
      LVictim := nil;
    LInflictor := nil;
    if AWords[2] = 'projectile' then
      LInflictor := FSelf;
    LDamage := StrToInt(AWords[3]);
    if TD3AIMelee.DamageFeedback(LVictim = FSelf, Assigned(LInflictor), Assigned(LVictim) and (LVictim = MeleeEnemy),
      LDamage) then
      FHitEnemy := True;
    FOut.Add('FEEDBACK ' + IntToStr(LDamage) + ' ' + IntToStr(Ord(FHitEnemy)));
    FOut.Add('RANDOM ' + IntToStr(FRandom.GetSeed));
  end
  else
    Result := False;
end;

// the joint of idAI::Event_MeleeAttackToJoint as TD3AI finds it
function TD3MissileScenarioRunner.MeleeAttackToJoint(const AJointName, ADefName: AnsiString): Boolean;
var
  LIndex: Integer;
begin
  LIndex := FJointNames.IndexOf(AJointName);
  if LIndex < 0 then
    Error(AnsiString(Format(SUnknownJoint, [string(AJointName), string(GetEntityDefName)])));
  Result := FMelee.MeleeAttackToJoint(FJointOrigins[LIndex], FModelOffset, ADefName);
end;

function TD3MissileScenarioRunner.NextHit(out AFraction: Single): TObject;
var
  LHit: Integer;
begin
  AFraction := 1;
  LHit := HIT_NONE;
  if FFractions.Count > 0 then
  begin
    AFraction := FFractions[0];
    LHit := FHits[0];
    FFractions.Delete(0);
    FHits.Delete(0);
  end;
  case LHit of
    HIT_TARGET: Result := Target;
    HIT_WORLD: Result := FWorldEntity;
    HIT_AI:
      if FHasOther then
        Result := FOtherAI
      else
        Result := nil;
  else
    Result := nil;
  end;
end;

function TD3MissileScenarioRunner.EntityName(const AEntity: TObject): string;
begin
  if AEntity = FTarget then
    Result := 'actor'
  else if AEntity = FWorldEntity then
    Result := 'world'
  else
    Result := '';
end;

function TD3MissileScenarioRunner.GetEyePosition: TIdVec3;
begin
  Result := FOrigin + FEyeOffset;
end;

function TD3MissileScenarioRunner.GetSkill: Integer;
begin
  Result := FSkill;
end;

procedure TD3MissileScenarioRunner.StartDamageSound(const AShaderName: AnsiString);
begin
  // the diversity of idEntity::StartSoundShader
  FRandom.RandomFloat;
  FOut.Add('SOUND ' + string(AShaderName) + ' 13');
end;

procedure TD3MissileScenarioRunner.EndAttack;
begin
  FAttackName := '';
end;

procedure TD3MissileScenarioRunner.SetLastAttackTime(const ATime: Integer);
begin
  FLastAttackTime := ATime;
end;

function TD3MissileScenarioRunner.DescribeVictim(const AEntity: TObject): TD3MeleeVictim;
begin
  Result := Default(TD3MeleeVictim);
  Result.Entity := AEntity;
  Result.TakeDamage := True;
  Result.Health := 100;
  if AEntity = FTarget then
  begin
    Result.Origin := FTargetOrigin;
    Result.Bounds := FTargetBounds;
    Result.EyePosition := FTargetOrigin + FTargetEyeOffset;
    Result.IsActor := True;
    Result.IsPlayer := FTargetPlayer;
    Result.TakeDamage := FVictimTakeDamage;
    Result.Health := FVictimHealth;
  end
  else if AEntity = FOtherAI then
    Result.IsActor := True;
end;

procedure TD3MissileScenarioRunner.CalcPlayerDamagePoints(const APlayer: TObject; const ADef: TIdDict; out ADamage,
  AArmor: Integer);
begin
  // the damage of the scenario, given to the attacker as the real CalcDamagePoints does
  ADamage := FCalcDamage;
  FOut.Add('CALC ' + IntToStr(ADamage));
  if TD3AIMelee.DamageFeedback(APlayer = FSelf, False, APlayer = MeleeEnemy, ADamage) then
    FHitEnemy := True;
  AArmor := 0;
end;

function TD3MissileScenarioRunner.GetSavingThrowTime(const APlayer: TObject): Integer;
begin
  Result := FSavingThrowTime;
end;

procedure TD3MissileScenarioRunner.SetSavingThrowTime(const APlayer: TObject; const ATime: Integer);
begin
  FSavingThrowTime := ATime;
end;

procedure TD3MissileScenarioRunner.Damage(const AVictim: TObject; const ADir: TIdVec3;
  const ADamageDefName: AnsiString);
begin
  FOut.Add('DAMAGE ' + EntityName(AVictim) + VectorBits(ADir) + ' ' + string(ADamageDefName) + ' ' + Bits(1.0) + ' -1');
end;

procedure TD3MissileScenarioRunner.Printf(const AText: AnsiString);
begin
  FOut.Add('PRINT ' + TrimRight(string(AText)));
end;

function TD3MissileScenarioRunner.TranslationEntities(const AStart, AEnd: TIdVec3;
  const AContentMask: Integer): TD3ShotTrace;
begin
  FOut.Add('TRACEENT' + VectorBits(AStart) + VectorBits(AEnd) + ' 0 ' + IntToStr(AContentMask));
  Result.Entity := NextHit(Result.Fraction);
  Result.EndPos := AStart + (AEnd - AStart) * Result.Fraction;
end;

end.

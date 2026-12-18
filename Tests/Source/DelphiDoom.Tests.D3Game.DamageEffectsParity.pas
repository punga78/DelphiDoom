{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - parity of the damage         }
{  effects with the real C++                                                   }
{                                                                              }
{  Every scenario of Tests\Data\D3Game\damage\scenarios runs on               }
{  TD3DamageEffects (the decisions) and TD3DecalWinding (the geometry of the   }
{  decal and of the overlay) and must write the golden file that the real C++ }
{  wrote (Tools\Verifica\255\Build-Harness-Damage.ps1: the real bodies of      }
{  idEntity::AddDamageEffect, ProjectOverlay, idAnimatedEntity::              }
{  AddDamageEffect, AddLocalDamageEffect, idGameLocal::ProjectDecal,           }
{  BloodSplat and idProjectile::DefaultDamageEffect against traced fakes).     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.DamageEffectsParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.IdLib.Math.Random, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Scanner.IdDict,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.DamageEffect.Intf;

type
  /// <summary>
  ///   The fakes of the harness written in Delphi: the game (random numbers, entityDefs, the trace of the splat, the
  ///   decal with the winding of TD3DecalWinding) and the target (its keys, its joints and the overlay with the planes
  ///   of TD3DecalWinding). Each call writes the line of the golden format
  /// </summary>
  TD3DamageScenarioRunner = class(TInterfacedObject, ID3DamageEffectGame)
  strict private
    FOut: TStringList;
    FRandom: TIdRandom;
    FTime: Integer;
    FDefs: TObjectDictionary<string, TIdDict>;
    FTargetArgs: TIdDict;
    FKind: Integer;
    FMultiplayer: Boolean;
    FRenderOrigin: TIdVec3;
    FRenderAxis: TIdMat3;
    FJointOrigins: array[0..7] of TIdVec3;
    FJointAxes: array[0..7] of TIdMat3;
    FHasJoints: Boolean;
    FHandle: Integer;
    FCached: Boolean;
    FFraction: Single;
    FMaterial: TCollisionMaterial;
    FCollision: TCollisionTrace;
    function Target: TD3DamageEffectTarget;
    procedure Overlay(const AOrigin, ADir: TIdVec3; const ASize: Single; const AMaterial: AnsiString);
    procedure Command(const AWords: TArray<string>);
  public
    /// <summary>A runner with the state of the harness at the start (seed 0, identity joints, no handle)</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Runs every line of the scenario</summary>
    procedure Run(const AScenario: TStrings);
    /// <summary>The lines written</summary>
    property Output: TStringList read FOut;
    { ID3DamageEffectGame }
    /// <inheritdoc/>
    function FindDamageDef(const AName: AnsiString): TIdDict;
    /// <inheritdoc/>
    function RandomPrefix(const ADict: TIdDict; const APrefix: AnsiString): AnsiString;
    /// <inheritdoc/>
    function RandomFloat: Single;
    /// <summary>Writes the call (DECAL) and the winding of TD3DecalWinding (WINDING)</summary>
    procedure ProjectDecal(const AOrigin, ADir: TIdVec3; const ADepth: Single; const AParallel: Boolean;
      const ASize: Single; const AMaterial: AnsiString; const AAngle: Single);
    /// <summary>Writes the trace (TRACE) and gives the fraction of the scenario</summary>
    function TraceSplat(const AStart, AEnd: TIdVec3; const AHalfSize: Single): TIdVec3;
    /// <inheritdoc/>
    function IsMultiplayer: Boolean;
  end;

  [TestFixture]
  [Category('D3Game')]
  // stile-ok: S05 il pilota degli scenari sta con la sola fixture che lo usa
  TTestD3GameDamageEffectsParity = class
  public
    [Test]
    [TestCase('EffettoDiUnEntita', 'entity')]
    [TestCase('EffettoDiUnEntitaAnimataSulGiunto', 'animated')]
    [TestCase('EffettoDiDefaultDelProiettileESchizzi', 'default')]
    procedure LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Angles, DelphiDoom.IdLib.Math.Math, DelphiDoom.Scanner.IdCNumbers,
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.TexturedPoint, DelphiDoom.D3Render.Decal.Types,
  DelphiDoom.Decl.Material.Types, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.DecalWinding,
  DelphiDoom.D3Game.DamageEffects, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Golden;

const
  KIND_ENTITY = 0;
  KIND_ANIMATED = 1;
  KIND_ACTOR = 2;
  KIND_PLAYER = 3;
  SUnknownCommand = 'ERROR unknown command %s';

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := IntToHex(PCardinal(@LValue)^, 8);
end;

function VectorBits(const AVector: TIdVec3): string;
begin
  Result := Bits(AVector.X) + ' ' + Bits(AVector.Y) + ' ' + Bits(AVector.Z);
end;

function GeoBits(const AVector: TGeoVec3): string;
begin
  Result := Bits(AVector.X) + ' ' + Bits(AVector.Y) + ' ' + Bits(AVector.Z);
end;

function Number(const AText: string): Single;
begin
  Result := TIdCNumbers.Atof(AnsiString(AText));
end;

function Words(const ALine: string): TArray<string>;
var
  LParts: TArray<string>;
  LPart: string;
begin
  Result := nil;
  LParts := ALine.Replace(#9, ' ').Split([' ']);
  for LPart in LParts do
    if LPart <> '' then
      Result := Result + [LPart];
end;

function VectorOf(const AWords: TArray<string>; const AIndex: Integer): TIdVec3;
begin
  Result := TIdVec3.Create(Number(AWords[AIndex]), Number(AWords[AIndex + 1]), Number(AWords[AIndex + 2]));
end;

function MatrixOf(const AWords: TArray<string>; const AIndex: Integer): TIdMat3;
begin
  Result := TIdMat3.Create(VectorOf(AWords, AIndex), VectorOf(AWords, AIndex + 3), VectorOf(AWords, AIndex + 6));
end;

{ TD3DamageScenarioRunner }

constructor TD3DamageScenarioRunner.Create;
var
  LIndex: Integer;
begin
  inherited Create;
  FOut := TStringList.Create;
  FDefs := TObjectDictionary<string, TIdDict>.Create([doOwnsValues]);
  FTargetArgs := TIdDict.Create;
  FRandom := TIdRandom.Create(0);
  FRenderAxis := TIdMat3.Identity;
  for LIndex := Low(FJointAxes) to High(FJointAxes) do
  begin
    FJointOrigins[LIndex].Zero;
    FJointAxes[LIndex] := TIdMat3.Identity;
  end;
  FHasJoints := True;
  FHandle := -1;
  FFraction := 1;
  FCollision := Default(TCollisionTrace);
end;

destructor TD3DamageScenarioRunner.Destroy;
begin
  FMaterial.Free;
  FTargetArgs.Free;
  FDefs.Free;
  FOut.Free;
  inherited Destroy;
end;

function TD3DamageScenarioRunner.FindDamageDef(const AName: AnsiString): TIdDict;
begin
  if not FDefs.TryGetValue(LowerCase(string(AName)), Result) then
    Result := nil;
end;

function TD3DamageScenarioRunner.RandomPrefix(const ADict: TIdDict; const APrefix: AnsiString): AnsiString;
begin
  Result := ADict.RandomPrefix(APrefix, FRandom);
end;

function TD3DamageScenarioRunner.RandomFloat: Single;
begin
  Result := FRandom.RandomFloat;
end;

function TD3DamageScenarioRunner.IsMultiplayer: Boolean;
begin
  Result := FMultiplayer;
end;

procedure TD3DamageScenarioRunner.ProjectDecal(const AOrigin, ADir: TIdVec3; const ADepth: Single;
  const AParallel: Boolean; const ASize: Single; const AMaterial: AnsiString; const AAngle: Single);
var
  LAngle: Single;
  LProjection: TD3DecalProjection;
  LLine: string;
  LIndex: Integer;
begin
  FOut.Add(Format('DECAL %s %s %s %d %s %s %s', [VectorBits(AOrigin), VectorBits(ADir), Bits(ADepth), Ord(AParallel),
    Bits(ASize), string(AMaterial), Bits(AAngle)]));
  // idGameLocal::ProjectDecal as TD3GameLocal does it: the angle, then the winding
  if AAngle <> 0 then
    LAngle := AAngle
  else
    LAngle := FRandom.RandomFloat * ID_TWO_PI;
  LProjection := TD3DecalWinding.Decal(TD3ClipConvert.ToGeo(AOrigin), TD3ClipConvert.ToGeo(ADir), ADepth, AParallel,
    ASize, LAngle);
  LLine := 'WINDING';
  for LIndex := 0 to 3 do
    LLine := LLine + ' ' + GeoBits(LProjection.Winding[LIndex].Xyz) + ' ' + Bits(LProjection.Winding[LIndex].S) + ' ' +
      Bits(LProjection.Winding[LIndex].T);
  FOut.Add(Format('%s %s %d %s %s %d', [LLine, GeoBits(LProjection.ProjectionOrigin), Ord(AParallel),
    Bits(LProjection.FadeDepth), string(AMaterial), FTime]));
end;

function TD3DamageScenarioRunner.TraceSplat(const AStart, AEnd: TIdVec3; const AHalfSize: Single): TIdVec3;
var
  LHalf, LMinus: Single;
begin
  LHalf := AHalfSize;
  LMinus := -AHalfSize;
  FOut.Add(Format('TRACE %s %s 4 %s %s %s %s %s %s %s %s %s %s %s %s', [VectorBits(AStart), VectorBits(AEnd),
    Bits(0), Bits(LHalf), Bits(LHalf), Bits(0), Bits(LHalf), Bits(LMinus), Bits(0), Bits(LMinus), Bits(LMinus),
    Bits(0), Bits(LMinus), Bits(LHalf)]));
  Result := AStart + (AEnd - AStart) * FFraction;
end;

procedure TD3DamageScenarioRunner.Overlay(const AOrigin, ADir: TIdVec3; const ASize: Single;
  const AMaterial: AnsiString);
var
  LAxes: TD3OverlayAxes;
begin
  FOut.Add(Format('OVERLAY %s %s %s %s', [VectorBits(AOrigin), VectorBits(ADir), Bits(ASize), string(AMaterial)]));
  // idEntity::ProjectOverlay as TD3GameLocal does it
  if (FHandle < 0) or not FCached then
    Exit;
  LAxes := TD3DecalWinding.OverlayAxes(TD3ClipConvert.ToGeo(AOrigin), TD3ClipConvert.ToGeo(ADir), ASize,
    FRandom.RandomFloat * ID_TWO_PI, TD3ClipConvert.ToGeo(FRenderOrigin), TD3ClipConvert.ToGeo(FRenderAxis));
  FOut.Add(Format('PLANES %d %s %s %s %s %s %s %s %s %s', [FHandle, Bits(LAxes[0].A), Bits(LAxes[0].B),
    Bits(LAxes[0].C), Bits(LAxes[0].D), Bits(LAxes[1].A), Bits(LAxes[1].B), Bits(LAxes[1].C), Bits(LAxes[1].D),
    string(AMaterial)]));
end;

function TD3DamageScenarioRunner.Target: TD3DamageEffectTarget;
var
  LSelf: TD3DamageScenarioRunner;
begin
  LSelf := Self;
  Result := Default(TD3DamageEffectTarget);
  Result.SpawnArgs := FTargetArgs;
  Result.IsPlayer := FKind = KIND_PLAYER;
  if FKind >= KIND_ACTOR then
    Result.DefaultSurfaceType := SURFTYPE_FLESH
  else
    Result.DefaultSurfaceType := SURFTYPE_METAL;
  Result.RenderOrigin := FRenderOrigin;
  Result.RenderAxis := FRenderAxis;
  Result.StartSound :=
    procedure(const AShader: AnsiString)
    begin
      LSelf.FOut.Add('SOUND ' + string(AShader));
    end;
  Result.ProjectOverlay :=
    procedure(const AOrigin, ADir: TIdVec3; const ASize: Single; const AMaterial: AnsiString)
    begin
      LSelf.Overlay(AOrigin, ADir, ASize, AMaterial);
    end;
  if FHasJoints then
    Result.Joint :=
      function(const AJoint: Integer; out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean
      begin
        AOrigin := LSelf.FJointOrigins[AJoint];
        AAxis := LSelf.FJointAxes[AJoint];
        Result := True;
      end;
  Result.Bleed :=
    procedure(const AJoint: Integer; const ALocalOrigin, ALocalNormal: TIdVec3; const AParticle: AnsiString)
    begin
      LSelf.FOut.Add(Format('BLEED %d %s %s %s', [AJoint, VectorBits(ALocalOrigin), VectorBits(ALocalNormal),
        string(AParticle)]));
    end;
end;

procedure TD3DamageScenarioRunner.Command(const AWords: TArray<string>);
var
  LCommand: string;
  LDict: TIdDict;
  LIndex, LJoint, LFlags: Integer;
  LKind: string;
  LEffects: ID3DamageEffects;
begin
  LCommand := AWords[0];
  if LCommand = 'seed' then
    FRandom.SetSeed(StrToInt(AWords[1]))
  else if LCommand = 'time' then
    FTime := StrToInt(AWords[1])
  else if LCommand = 'def' then
  begin
    LDict := TIdDict.Create;
    LIndex := 2;
    while LIndex + 1 < Length(AWords) do
    begin
      LDict.SetValue(AnsiString(AWords[LIndex]), AnsiString(AWords[LIndex + 1]));
      Inc(LIndex, 2);
    end;
    FDefs.AddOrSetValue(LowerCase(AWords[1]), LDict);
  end
  else if LCommand = 'clear' then
    FTargetArgs.Clear
  else if LCommand = 'target' then
  begin
    LIndex := 1;
    while LIndex + 1 < Length(AWords) do
    begin
      FTargetArgs.SetValue(AnsiString(AWords[LIndex]), AnsiString(AWords[LIndex + 1]));
      Inc(LIndex, 2);
    end;
  end
  else if LCommand = 'kind' then
  begin
    LKind := AWords[1];
    if LKind = 'entity' then
      FKind := KIND_ENTITY
    else if LKind = 'animated' then
      FKind := KIND_ANIMATED
    else if LKind = 'actor' then
      FKind := KIND_ACTOR
    else
      FKind := KIND_PLAYER;
  end
  else if LCommand = 'mp' then
    FMultiplayer := StrToInt(AWords[1]) <> 0
  else if LCommand = 'render' then
  begin
    FRenderOrigin := VectorOf(AWords, 1);
    FRenderAxis := MatrixOf(AWords, 4);
  end
  else if LCommand = 'joint' then
  begin
    LJoint := StrToInt(AWords[1]);
    FJointOrigins[LJoint] := VectorOf(AWords, 2);
    FJointAxes[LJoint] := MatrixOf(AWords, 5);
  end
  else if LCommand = 'nojoints' then
    FHasJoints := False
  else if LCommand = 'model' then
  begin
    FHandle := StrToInt(AWords[1]);
    FCached := StrToInt(AWords[2]) <> 0;
  end
  else if LCommand = 'fraction' then
    FFraction := Number(AWords[1])
  else if LCommand = 'hit' then
  begin
    LFlags := StrToInt(AWords[1]);
    FreeAndNil(FMaterial);
    if LFlags >= 0 then
      FMaterial := TCollisionMaterial.Create('hitmat', 0, False, False, LFlags);
    FCollision.C.Material := FMaterial;
    FCollision.C.Id := StrToInt(AWords[2]);
    FCollision.C.Point := TD3ClipConvert.ToGeo(VectorOf(AWords, 3));
    FCollision.C.Normal := TD3ClipConvert.ToGeo(VectorOf(AWords, 6));
  end
  else
  begin
    // made for each call: the effects hold the runner as an interface, the runner does not hold them
    LEffects := TD3DamageEffects.Create(Self);
    if LCommand = 'effect' then
    begin
      if FKind = KIND_ENTITY then
        LEffects.EntityEffect(Target, FCollision, VectorOf(AWords, 2), AnsiString(AWords[1]))
      else
        LEffects.AnimatedEffect(Target, FCollision, VectorOf(AWords, 2), AnsiString(AWords[1]));
    end
    else if LCommand = 'default' then
    begin
      LDict := FindDamageDef(AnsiString(AWords[1]));
      if Assigned(LDict) then
        LEffects.DefaultEffect(Target, LDict, FCollision, VectorOf(AWords, 2))
      else
      begin
        LDict := TIdDict.Create;
        try
          LEffects.DefaultEffect(Target, LDict, FCollision, VectorOf(AWords, 2));
        finally
          LDict.Free;
        end;
      end;
    end
    else if LCommand = 'overlay' then
      Overlay(VectorOf(AWords, 1), VectorOf(AWords, 4), Number(AWords[7]), AnsiString(AWords[8]))
    else if LCommand = 'splat' then
      LEffects.BloodSplat(VectorOf(AWords, 1), VectorOf(AWords, 4), Number(AWords[7]), AnsiString(AWords[8]))
    else
      FOut.Add(Format(SUnknownCommand, [LCommand]));
    FOut.Add('RANDOM ' + IntToStr(FRandom.GetSeed));
  end;
end;

procedure TD3DamageScenarioRunner.Run(const AScenario: TStrings);
var
  LLine: string;
  LWords: TArray<string>;
begin
  for LLine in AScenario do
  begin
    LWords := Words(TrimRight(LLine));
    if (Length(LWords) = 0) or LWords[0].StartsWith('#') then
      Continue;
    FOut.Add('CMD ' + TrimRight(LLine));
    Command(LWords);
  end;
end;

{ TTestD3GameDamageEffectsParity }

procedure TTestD3GameDamageEffectsParity.LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
var
  LScenario, LGolden: TStringList;
  LRunner: TD3DamageScenarioRunner;
  LReference: ID3DamageEffectGame;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'damage\scenarios\' + AScenario + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'damage\golden\' + AScenario + '.golden.txt'));
  LRunner := TD3DamageScenarioRunner.Create;
  LReference := LRunner;
  try
    LRunner.Run(LScenario);
    TTestGolden.AssertSameLines(LGolden, LRunner.Output);
  finally
    LReference := nil;
    LGolden.Free;
    LScenario.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameDamageEffectsParity);

end.

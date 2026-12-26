{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the scenarios of the fire    }
{  of idWeapon                                                                 }
{                                                                              }
{  The fakes of Tools\Verifica\255\harness_weapon.cpp written in Delphi: the   }
{  game (random numbers, entityDefs, the traces of the clip, the spawn of the  }
{  projectiles), the weapon entity and its owner (the ammo is a real           }
{  TD3Inventory). Every call writes the line of the golden format; the         }
{  scenario runs on TD3WeaponFire.                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.WeaponScenario;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Random,
  DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.Inventory, DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.Weapon.Intf,
  DelphiDoom.D3Game.Weapon.Fire;

type
  /// <summary>The game, the weapon and its owner of the harness, and the commands of its scenarios</summary>
  TD3WeaponScenarioRunner = class(TInterfacedObject, ID3ShotWorld, ID3WeaponHost)
  strict private
    FOut: TStringList;
    FRandom: TIdRandom;
    FTime: Integer;
    FDefs: TObjectDictionary<string, TIdDict>;
    FWeaponDef: TIdDict;
    FPlayerArgs: TIdDict;
    FInventory: TD3Inventory;
    FFire: TD3WeaponFire;
    FAmmoType: Integer;
    FBarrel: Integer;
    FHidden: Boolean;
    FOwnerBounds: TGeoBounds;
    FProjectileBounds: TGeoBounds;
    FProjectileAxis: TIdMat3;
    FFractions: TList<Single>;
    FViewJoints: TDictionary<Integer, TPair<TIdVec3, TIdMat3>>;
    FWorldJoints: TDictionary<Integer, TPair<TIdVec3, TIdMat3>>;
    FHasWorldModel: Boolean;
    FWorldOrigin: TIdVec3;
    FWorldAxis: TIdMat3;
    FDiversity: Single;
    FTimeOffset: Single;
    FWorldDiversity: Single;
    FWorldTimeOffset: Single;
    FOwner: TObject;
    // the projectile of createProjectile (the command hold); nil for none
    FHeld: ID3MissileProjectile;
    procedure ReadDef(const AAmmoInClip: Integer);
    procedure Command(const AWords: TArray<string>);
    function Action(const AWords: TArray<string>): Boolean;
  public
    /// <summary>A runner with the state of the harness at the start (seed 0, no def, identity axes)</summary>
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
    { ID3WeaponHost }
    /// <inheritdoc/>
    function GetOwner: TObject;
    /// <inheritdoc/>
    function HasAmmo(const AAmmoType, AAmount: Integer): Integer;
    /// <inheritdoc/>
    function UseAmmo(const AAmmoType, AAmount: Integer): Boolean;
    /// <inheritdoc/>
    function GetOwnerAbsBounds: TGeoBounds;
    /// <inheritdoc/>
    procedure AddProjectilesFired(const ACount: Integer);
    /// <inheritdoc/>
    procedure AlertMonsters;
    /// <inheritdoc/>
    procedure WeaponFireFeedback;
    /// <inheritdoc/>
    function IsHidden: Boolean;
    /// <inheritdoc/>
    procedure SetFireShaderParms(const ADiversity, ATimeOffset: Single);
    /// <inheritdoc/>
    function GetViewJointTransform(const AJoint: Integer; var AOffset: TIdVec3; var AAxis: TIdMat3): Boolean;
    /// <inheritdoc/>
    function GetWorldJointTransform(const AJoint: Integer; var AOffset: TIdVec3; var AAxis: TIdMat3;
      out AModelOrigin: TIdVec3; out AModelAxis: TIdMat3): Boolean;
    /// <inheritdoc/>
    procedure PostEjectBrass(const ADelay: Integer);
    /// <inheritdoc/>
    procedure MuzzleFlashLight;
    /// <inheritdoc/>
    function TakeHeldProjectile: ID3MissileProjectile;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.Scanner.IdCNumbers, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.Tests.D3Game.MissileScenario;

const
  SUnknownCommand = 'ERROR unknown command %s';
  SWeaponClass = 'weapon_test';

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

constructor TD3WeaponScenarioRunner.Create;
begin
  inherited Create;
  FOut := TStringList.Create;
  FRandom := TIdRandom.Create(0);
  FDefs := TObjectDictionary<string, TIdDict>.Create([doOwnsValues]);
  FWeaponDef := TIdDict.Create;
  FPlayerArgs := TIdDict.Create;
  FInventory := TD3Inventory.Create(nil, FPlayerArgs);
  FOwnerBounds := TGeoBounds.Make(TGeoVec3.Origin, TGeoVec3.Origin);
  FProjectileBounds := FOwnerBounds;
  FProjectileAxis := TIdMat3.Identity;
  FFractions := TList<Single>.Create;
  FViewJoints := TDictionary<Integer, TPair<TIdVec3, TIdMat3>>.Create;
  FWorldJoints := TDictionary<Integer, TPair<TIdVec3, TIdMat3>>.Create;
  FWorldAxis := TIdMat3.Identity;
  FBarrel := -1;
  FOwner := TObject.Create;
end;

destructor TD3WeaponScenarioRunner.Destroy;
begin
  FHeld := nil;
  FreeAndNil(FFire);
  FOwner.Free;
  FWorldJoints.Free;
  FViewJoints.Free;
  FFractions.Free;
  FInventory.Free;
  FPlayerArgs.Free;
  FWeaponDef.Free;
  FDefs.Free;
  FOut.Free;
  inherited Destroy;
end;

procedure TD3WeaponScenarioRunner.ReadDef(const AAmmoInClip: Integer);
begin
  FFire.ReadWeaponDef(SWeaponClass, FWeaponDef, FAmmoType, FBarrel, AAmmoInClip);
end;

procedure TD3WeaponScenarioRunner.Run(const AScenario: TStrings);
var
  LLine: string;
  LWords: TArray<string>;
begin
  // the fire holds the runner by its interfaces: it goes at the end of the run, so that the runner can go
  FFire := TD3WeaponFire.Create(Self, Self);
  try
    ReadDef(0);
    for LLine in AScenario do
    begin
      LWords := Trim(LLine).Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
      if (Length(LWords) = 0) or LWords[0].StartsWith('#') then
        Continue;
      FOut.Add('CMD ' + TrimRight(LLine));
      Command(LWords);
    end;
  finally
    FreeAndNil(FFire);
  end;
end;

procedure TD3WeaponScenarioRunner.Command(const AWords: TArray<string>);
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
  else if LCommand = 'view' then
    FFire.SetPlayerView(Vector(AWords, 1), Matrix(AWords, 4))
  else if LCommand = 'viewweapon' then
    FFire.SetViewWeapon(Vector(AWords, 1), Matrix(AWords, 4))
  else if LCommand = 'def' then
  begin
    LDict := TIdDict.Create;
    LDict.SetValue('classname', AnsiString(AWords[1]));
    LIndex := 2;
    while LIndex + 1 < Length(AWords) do
    begin
      // '_' in a value stands for a space (vectors)
      LDict.SetValue(AnsiString(AWords[LIndex]), AnsiString(StringReplace(AWords[LIndex + 1], '_', ' ', [rfReplaceAll])));
      Inc(LIndex, 2);
    end;
    FDefs.AddOrSetValue(LowerCase(AWords[1]), LDict);
  end
  else if LCommand = 'projectile' then
  begin
    if AWords[1] = '-' then
      FWeaponDef.SetValue('def_projectile', '')
    else
      FWeaponDef.SetValue('def_projectile', AnsiString(AWords[1]));
    ReadDef(FFire.AmmoInClip);
  end
  else if LCommand = 'ammo' then
  begin
    FAmmoType := StrToInt(AWords[1]);
    FWeaponDef.SetValue('ammoRequired', AnsiString(AWords[2]));
    FWeaponDef.SetValue('clipSize', AnsiString(AWords[3]));
    FWeaponDef.SetValue('powerAmmo', AnsiString(AWords[4]));
    FWeaponDef.SetValue('silent_fire', AnsiString(AWords[5]));
    ReadDef(FFire.AmmoInClip);
  end
  else if LCommand = 'clip' then
    ReadDef(StrToInt(AWords[1]))
  else if LCommand = 'kick' then
  begin
    FWeaponDef.SetValue('muzzle_kick_time', AnsiString(AWords[1]));
    FWeaponDef.SetValue('muzzle_kick_maxtime', AnsiString(AWords[2]));
    ReadDef(FFire.AmmoInClip);
  end
  else if LCommand = 'brass' then
  begin
    FWeaponDef.SetValue('ejectBrassDelay', AnsiString(AWords[1]));
    ReadDef(FFire.AmmoInClip);
  end
  else if LCommand = 'push' then
    FFire.SetPushVelocity(Vector(AWords, 1))
  else if LCommand = 'hidden' then
    FHidden := StrToInt(AWords[1]) <> 0
  else if LCommand = 'light' then
    FFire.LightOn := StrToInt(AWords[1]) <> 0
  else if LCommand = 'barrel' then
  begin
    FBarrel := StrToInt(AWords[1]);
    ReadDef(FFire.AmmoInClip);
  end
  else if LCommand = 'vjoint' then
    FViewJoints.AddOrSetValue(StrToInt(AWords[1]), TPair<TIdVec3, TIdMat3>.Create(Vector(AWords, 2), Matrix(AWords, 5)))
  else if LCommand = 'worldmodel' then
  begin
    FHasWorldModel := True;
    FWorldOrigin := Vector(AWords, 1);
    FWorldAxis := Matrix(AWords, 4);
  end
  else if LCommand = 'wjoint' then
    FWorldJoints.AddOrSetValue(StrToInt(AWords[1]), TPair<TIdVec3, TIdMat3>.Create(Vector(AWords, 2), Matrix(AWords, 5)))
  else if LCommand = 'inv' then
    FInventory.SetAmmoCount(StrToInt(AWords[1]), StrToInt(AWords[2]))
  else if LCommand = 'owner' then
    FOwnerBounds := Box(AWords, 1)
  else if LCommand = 'projbounds' then
    FProjectileBounds := Box(AWords, 1)
  else if LCommand = 'projaxis' then
    FProjectileAxis := Matrix(AWords, 1)
  else if LCommand = 'trace' then
    FFractions.Add(Value(AWords[1]))
  else if Action(AWords) then
  begin
    FOut.Add('STATE ' + IntToStr(FFire.AmmoInClip) + ' ' + IntToStr(FInventory.AmmoCount(FAmmoType)) + ' ' +
      IntToStr(FFire.KickEndTime) + VectorBits(FFire.MuzzleOrigin) + MatrixBits(FFire.MuzzleAxis) + ' ' +
      IntToStr(FFire.WeaponSmokeStartTime));
    FOut.Add('RANDOM ' + IntToStr(FRandom.GetSeed));
  end;
end;

function TD3WeaponScenarioRunner.Action(const AWords: TArray<string>): Boolean;
var
  LCommand, LLine: string;
  LOffset: TIdVec3;
  LAxis: TIdMat3;
  LResult: Boolean;
begin
  Result := True;
  LCommand := AWords[0];
  if LCommand = 'launch' then
  begin
    FFire.LaunchProjectiles(StrToInt(AWords[1]), Value(AWords[2]), Value(AWords[3]), Value(AWords[4]),
      Value(AWords[5]));
    LLine := 'PARMS ' + Bits(FDiversity) + ' ' + Bits(FTimeOffset);
    if FHasWorldModel then
      LLine := LLine + ' ' + Bits(FWorldDiversity) + ' ' + Bits(FWorldTimeOffset);
    FOut.Add(LLine);
  end
  else if LCommand = 'hold' then
  begin
    // createProjectile: a projectile kept for the next launch (not a command of the harness)
    FOut.Add('HOLD');
    FHeld := TD3MissileFakeProjectile.Create(FOut, FProjectileBounds, FProjectileAxis);
  end
  else if LCommand = 'useammo' then
    FFire.UseAmmo(StrToInt(AWords[1]))
  else if LCommand = 'addtoclip' then
    FFire.AddToClip(StrToInt(AWords[1]))
  else if LCommand = 'query' then
    // the events answer the ammo as a float
    FOut.Add('QUERY ' + IntToStr(FFire.AmmoInClip) + ' ' + Bits(FFire.AmmoAvailable) + ' ' +
      Bits(FFire.TotalAmmoCount) + ' ' + IntToStr(FFire.ClipSize))
  else if LCommand = 'joint' then
  begin
    LResult := FFire.GetGlobalJointTransform(AWords[1] = 'view', StrToInt(AWords[2]), LOffset, LAxis);
    FOut.Add('JOINT ' + IntToStr(Ord(LResult)) + VectorBits(LOffset) + MatrixBits(LAxis));
  end
  else
  begin
    FOut.Add(Format(SUnknownCommand, [LCommand]));
    Result := False;
  end;
end;

function TD3WeaponScenarioRunner.GetTime: Integer;
begin
  Result := FTime;
end;

function TD3WeaponScenarioRunner.RandomFloat: Single;
begin
  Result := FRandom.RandomFloat;
end;

function TD3WeaponScenarioRunner.CRandomFloat: Single;
begin
  Result := FRandom.CRandomFloat;
end;

function TD3WeaponScenarioRunner.SpawnProjectile(const ADefName: AnsiString): ID3MissileProjectile;
begin
  FOut.Add('SPAWN ' + string(ADefName));
  Result := TD3MissileFakeProjectile.Create(FOut, FProjectileBounds, FProjectileAxis);
end;

function TD3WeaponScenarioRunner.FindEntityDefDict(const ADefName: AnsiString): TIdDict;
begin
  if not FDefs.TryGetValue(LowerCase(string(ADefName)), Result) then
    Result := nil;
end;

function TD3WeaponScenarioRunner.Translation(const AStart, AEnd: TIdVec3; const AModel: TObject;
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
  Result.Fraction := 1;
  if FFractions.Count > 0 then
  begin
    Result.Fraction := FFractions[0];
    FFractions.Delete(0);
  end;
  Result.EndPos := AStart + (AEnd - AStart) * Result.Fraction;
  Result.Entity := nil;
end;

function TD3WeaponScenarioRunner.CreateBoxModel(const ABounds: TGeoBounds): TObject;
begin
  Result := nil;
end;

function TD3WeaponScenarioRunner.DescribeTarget(const AEntity: TObject): TD3AimTarget;
begin
  Result := Default(TD3AimTarget);
end;

procedure TD3WeaponScenarioRunner.Warning(const AText: AnsiString);
begin
  FOut.Add('WARNING ' + string(AText));
end;

procedure TD3WeaponScenarioRunner.Error(const AText: AnsiString);
begin
  FOut.Add('ERROR ' + string(AText));
  Abort;
end;

function TD3WeaponScenarioRunner.GetOwner: TObject;
begin
  Result := FOwner;
end;

function TD3WeaponScenarioRunner.HasAmmo(const AAmmoType, AAmount: Integer): Integer;
begin
  Result := FInventory.HasAmmo(AAmmoType, AAmount);
end;

function TD3WeaponScenarioRunner.UseAmmo(const AAmmoType, AAmount: Integer): Boolean;
begin
  Result := FInventory.UseAmmo(AAmmoType, AAmount);
end;

function TD3WeaponScenarioRunner.GetOwnerAbsBounds: TGeoBounds;
begin
  Result := FOwnerBounds;
end;

procedure TD3WeaponScenarioRunner.AddProjectilesFired(const ACount: Integer);
begin
  FOut.Add('FIRED ' + IntToStr(ACount));
end;

procedure TD3WeaponScenarioRunner.AlertMonsters;
begin
  FOut.Add('ALERT');
end;

procedure TD3WeaponScenarioRunner.WeaponFireFeedback;
begin
  FOut.Add('FEEDBACK');
end;

function TD3WeaponScenarioRunner.IsHidden: Boolean;
begin
  Result := FHidden;
end;

procedure TD3WeaponScenarioRunner.SetFireShaderParms(const ADiversity, ATimeOffset: Single);
begin
  FDiversity := ADiversity;
  FTimeOffset := ATimeOffset;
  if FHasWorldModel then
  begin
    FWorldDiversity := ADiversity;
    FWorldTimeOffset := ATimeOffset;
  end;
end;

function TD3WeaponScenarioRunner.GetViewJointTransform(const AJoint: Integer; var AOffset: TIdVec3;
  var AAxis: TIdMat3): Boolean;
var
  LJoint: TPair<TIdVec3, TIdMat3>;
begin
  Result := FViewJoints.TryGetValue(AJoint, LJoint);
  if Result then
  begin
    AOffset := LJoint.Key;
    AAxis := LJoint.Value;
  end;
end;

function TD3WeaponScenarioRunner.GetWorldJointTransform(const AJoint: Integer; var AOffset: TIdVec3;
  var AAxis: TIdMat3; out AModelOrigin: TIdVec3; out AModelAxis: TIdMat3): Boolean;
var
  LJoint: TPair<TIdVec3, TIdMat3>;
begin
  AModelOrigin := FWorldOrigin;
  AModelAxis := FWorldAxis;
  Result := FHasWorldModel and FWorldJoints.TryGetValue(AJoint, LJoint);
  if Result then
  begin
    AOffset := LJoint.Key;
    AAxis := LJoint.Value;
  end;
end;

procedure TD3WeaponScenarioRunner.PostEjectBrass(const ADelay: Integer);
begin
  FOut.Add('BRASS ' + IntToStr(ADelay));
end;

procedure TD3WeaponScenarioRunner.MuzzleFlashLight;
begin
  FOut.Add('LIGHT');
end;

function TD3WeaponScenarioRunner.TakeHeldProjectile: ID3MissileProjectile;
begin
  Result := FHeld;
  FHeld := nil;
  if Assigned(Result) then
    FOut.Add('TAKE');
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idProjectile on a game that  }
{  loads a synthetic map (the floor of the rig at z = 0)                       }
{                                                                              }
{  The expected values come from Projectile.cpp read by hand: the decisions    }
{  of the damage effects have their parity in DamageEffectsParity.            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Projectile;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Projectile, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameProjectile = class
  strict private
    FRig: TD3MapRig;
    function Spawn(const AKeys: array of AnsiString): TD3Projectile;
    procedure Fire(const AProjectile: TD3Projectile);
  public
    /// <summary>Loads the map of the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A projectile thrown down that detonates on the world: explodes on the floor and projects its decal</summary>
    [Test]
    procedure DovrebbeEsplodereSulPavimentoEProiettareLaDecalcomania;
    /// <summary>Without <c>impact_damage_effect</c> the explosion leaves no decal</summary>
    [Test]
    procedure NonDovrebbeProiettareSenzaImpactDamageEffect;
    /// <summary>Without <c>detonate_on_world</c> the projectile bounces and stays launched</summary>
    [Test]
    procedure DovrebbeRimbalzareSenzaDetonateOnWorld;
    /// <summary><c>detonate_on_fuse</c>: the fuse explodes it where it is, with the decal of the default effect</summary>
    [Test]
    procedure DovrebbeEsplodereAllaFineDellaMiccia;
    /// <summary>A fuse without <c>detonate_on_fuse</c> fizzles: hidden, no decal</summary>
    [Test]
    procedure DovrebbeSpegnersiAllaFineDellaMiccia;
    /// <summary><c>Killed</c> with <c>detonate_on_death</c> explodes, without fizzles</summary>
    [Test]
    procedure DovrebbeEsplodereOSpegnersiQuandoMuore;
    /// <summary>A mass of zero is an error of the game</summary>
    [Test]
    procedure UnaMassaNullaDovrebbeEssereUnErrore;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Types;

const
  SMapName = 'pr';
  SNoScript = 'void main() {}'#10;
  SDecal = 'textures/decals/bullet';
  FRAMES_TO_HIT = 20;
  START_HEIGHT = 40.0;
  // half the size, plus the box and the clip epsilons
  REST_HEIGHT = 2.25;
  DETONATION_OFFSET = 2.0;

procedure TTestD3GameProjectile.Setup;
begin
  FRig := TD3MapRig.Create;
  FRig.AddMap(SMapName, SNoScript);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(2);
end;

procedure TTestD3GameProjectile.TearDown;
begin
  FreeAndNil(FRig);
end;

function TTestD3GameProjectile.Spawn(const AKeys: array of AnsiString): TD3Projectile;
var
  LArgs: TIdDict;
  LEntity: TD3Entity;
  LIndex: Integer;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', 'projectile_test');
    LArgs.SetValue('origin', '0 0 40');
    LIndex := 0;
    while LIndex + 1 <= High(AKeys) do
    begin
      LArgs.SetValue(AKeys[LIndex], AKeys[LIndex + 1]);
      Inc(LIndex, 2);
    end;
    Assert.IsTrue(FRig.Game.SpawnEntityDef(LArgs, LEntity), 'spawn');
  finally
    LArgs.Free;
  end;
  Assert.IsTrue(LEntity is TD3Projectile, 'class');
  Result := TD3Projectile(LEntity);
  Assert.IsNotNull(Result.Body, 'body');
end;

procedure TTestD3GameProjectile.Fire(const AProjectile: TD3Projectile);
var
  LStart, LDown: TIdVec3;
begin
  LStart := TIdVec3.Create(0, 0, START_HEIGHT);
  LDown := TIdVec3.Create(0, 0, -1);
  AProjectile.CreateProjectile(nil, LStart, LDown);
  Assert.IsTrue(AProjectile.State = TD3ProjectileState.Created, 'created');
  AProjectile.Launch(LStart, LDown, TIdVec3.Create(0, 0, 0), 0);
end;

procedure TTestD3GameProjectile.DovrebbeEsplodereSulPavimentoEProiettareLaDecalcomania;
var
  LProjectile: TD3Projectile;
  LDecals: Integer;
begin
  LProjectile := Spawn(['velocity', '600 0 0', 'gravity', '0', 'detonate_on_world', '1', 'impact_damage_effect', '1',
    'mtr_detonate', SDecal, 'fuse', '0', 'remove_time', '5000']);
  LDecals := FRig.Game.ProjectedDecals;
  Fire(LProjectile);
  Assert.IsTrue(LProjectile.State = TD3ProjectileState.Launched, 'launched');
  FRig.Frames(FRAMES_TO_HIT);
  Assert.IsTrue(LProjectile.State = TD3ProjectileState.Exploded, 'exploded');
  Assert.AreEqual(LDecals + 1, FRig.Game.ProjectedDecals, 'decal');
  Assert.IsTrue(LProjectile.IsHidden, 'hidden');
  Assert.IsFalse(LProjectile.TakeDamage);
  // two units off the surface: the box of size 2 grows by CM_BOX_EPSILON (1) and stops CM_CLIP_EPSILON (0.25) away
  Assert.AreEqual(REST_HEIGHT + DETONATION_OFFSET, Double(LProjectile.GetPhysics.GetOrigin.Z), 0.01);
end;

procedure TTestD3GameProjectile.NonDovrebbeProiettareSenzaImpactDamageEffect;
var
  LProjectile: TD3Projectile;
  LDecals: Integer;
begin
  LProjectile := Spawn(['velocity', '600 0 0', 'gravity', '0', 'detonate_on_world', '1', 'mtr_detonate', SDecal,
    'fuse', '0', 'remove_time', '5000']);
  LDecals := FRig.Game.ProjectedDecals;
  Fire(LProjectile);
  FRig.Frames(FRAMES_TO_HIT);
  Assert.IsTrue(LProjectile.State = TD3ProjectileState.Exploded, 'exploded');
  Assert.AreEqual(LDecals, FRig.Game.ProjectedDecals);
end;

procedure TTestD3GameProjectile.DovrebbeRimbalzareSenzaDetonateOnWorld;
var
  LProjectile: TD3Projectile;
  LDecals: Integer;
begin
  LProjectile := Spawn(['velocity', '600 0 0', 'gravity', '0', 'bounce', '0.5', 'impact_damage_effect', '1',
    'mtr_detonate', SDecal, 'fuse', '0', 'remove_time', '5000']);
  LDecals := FRig.Game.ProjectedDecals;
  Fire(LProjectile);
  FRig.Frames(FRAMES_TO_HIT);
  Assert.IsTrue(LProjectile.State = TD3ProjectileState.Launched, 'still launched');
  Assert.AreEqual(LDecals, FRig.Game.ProjectedDecals);
  Assert.IsFalse(LProjectile.IsHidden);
end;

procedure TTestD3GameProjectile.DovrebbeEsplodereAllaFineDellaMiccia;
var
  LProjectile: TD3Projectile;
  LDecals: Integer;
begin
  LProjectile := Spawn(['gravity', '0', 'fuse', '0.1', 'detonate_on_fuse', '1', 'mtr_detonate', SDecal]);
  LDecals := FRig.Game.ProjectedDecals;
  Fire(LProjectile);
  FRig.Frames(2);
  Assert.IsTrue(LProjectile.State = TD3ProjectileState.Launched, 'before the fuse');
  FRig.Frames(10);
  Assert.IsTrue(LProjectile.State = TD3ProjectileState.Exploded, 'after the fuse');
  // Event_Explode: AddDefaultDamageEffect with no material (metal), then Explode
  Assert.AreEqual(LDecals + 1, FRig.Game.ProjectedDecals);
end;

procedure TTestD3GameProjectile.DovrebbeSpegnersiAllaFineDellaMiccia;
var
  LProjectile: TD3Projectile;
  LDecals: Integer;
begin
  LProjectile := Spawn(['gravity', '0', 'fuse', '0.1', 'mtr_detonate', SDecal]);
  LDecals := FRig.Game.ProjectedDecals;
  Fire(LProjectile);
  FRig.Frames(12);
  Assert.IsTrue(LProjectile.State = TD3ProjectileState.Fizzled, 'fizzled');
  Assert.IsTrue(LProjectile.IsHidden, 'hidden');
  Assert.AreEqual(LDecals, FRig.Game.ProjectedDecals);
end;

procedure TTestD3GameProjectile.DovrebbeEsplodereOSpegnersiQuandoMuore;
var
  LExploding, LFizzling: TD3Projectile;
begin
  LExploding := Spawn(['gravity', '0', 'fuse', '10', 'detonate_on_death', '1']);
  LFizzling := Spawn(['gravity', '0', 'fuse', '10']);
  Fire(LExploding);
  Fire(LFizzling);
  LExploding.Killed(10);
  LFizzling.Killed(10);
  Assert.IsTrue(LExploding.State = TD3ProjectileState.Exploded, 'exploded');
  Assert.IsTrue(LFizzling.State = TD3ProjectileState.Fizzled, 'fizzled');
end;

procedure TTestD3GameProjectile.UnaMassaNullaDovrebbeEssereUnErrore;
var
  LProjectile: TD3Projectile;
begin
  LProjectile := Spawn(['mass', '0']);
  Assert.WillRaise(
    procedure
    begin
      Fire(LProjectile);
    end, ED3GameException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameProjectile);

end.

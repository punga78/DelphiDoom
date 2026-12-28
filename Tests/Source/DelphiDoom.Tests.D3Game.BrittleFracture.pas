{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idBrittleFracture without    }
{  the shards                                                                  }
{                                                                              }
{  Expected values worked out by hand from BrittleFracture.cpp: no C++        }
{  parity. mars_city2 has one (func_fracture_2); before the port the class     }
{  was missing and the entity did not spawn.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.BrittleFracture;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.BrittleFracture, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>A <c>func_fracture</c> that targets a light, on a synthetic map</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameBrittleFracture = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AKeys: AnsiString);
    function Pane: TD3BrittleFracture;
    procedure Touch;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Spawn: health 40, it takes damage, <c>bleed</c>, the settings clamped</summary>
    [Test]
    procedure DovrebbeNascereIntegraEColpibile;
    /// <summary>Killed: the targets, then broken (no more damage, a trigger that is not solid)</summary>
    [Test]
    procedure UccisaDovrebbeRompersiEAttivareIBersagli;
    /// <summary><c>disableFracture</c>: killed it does not break; <c>activate</c> breaks the dead pane</summary>
    [Test]
    procedure ConLaFratturaSpentaDovrebbeRompersiSoloConActivate;
    /// <summary>Touched once broken it shatters: not solid, removed after SHARD_ALIVE_TIME</summary>
    [Test]
    procedure ToccataRottaDovrebbeAndareInPezziESparire;
    /// <summary>Touched whole nothing happens</summary>
    [Test]
    procedure ToccataIntegraNonDovrebbeAndareInPezzi;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Light;

const
  SMapName = 'fracture';
  // 5000 ms of frames of 16 ms and a margin
  SHATTER_FRAMES = 330;
  // damage_generic gives 10
  WEAK_HEALTH = '5';

procedure TTestD3GameBrittleFracture.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameBrittleFracture.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameBrittleFracture.Load(const AKeys: AnsiString);
begin
  FRig.AddMap(SMapName, 'void main() { }'#10);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "func_fracture"'#10'"name" "pane"'#10'"origin" "0 0 32"'#10'"size" "4 32 32"'#10 +
    '"target" "lamp"'#10 + AKeys + '}'#10 +
    '{'#10'"classname" "light"'#10'"name" "lamp"'#10'"origin" "0 64 32"'#10'"light_radius" "100 100 100"'#10'}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  // the targets are found after the spawn of the map
  FRig.Frames(1);
end;

function TTestD3GameBrittleFracture.Pane: TD3BrittleFracture;
begin
  Assert.IsTrue(FRig.Game.FindEntity('pane') is TD3BrittleFracture, 'pane spawned');
  Result := TD3BrittleFracture(FRig.Game.FindEntity('pane'));
end;

procedure TTestD3GameBrittleFracture.Touch;
begin
  Assert.IsTrue(Pane.ProcessEntityEvent(FRig.Game.GetEvents.Touch, nil));
end;

procedure TTestD3GameBrittleFracture.DovrebbeNascereIntegraEColpibile;
begin
  Load('"maxShardArea" "50"'#10'"shardMass" "5000"'#10);
  Assert.AreEqual(40, Pane.Health);
  Assert.IsTrue(Pane.TakeDamage, 'it takes damage');
  Assert.IsFalse(Pane.IsBroken);
  Assert.IsTrue(Pane.SpawnArgs.GetBool('bleed'), 'bleed');
  Assert.AreEqual(Single(100), Pane.MaxShardArea, 'maxShardArea clamped');
  Assert.AreEqual(Single(1000), Pane.ShardMass, 'shardMass clamped');
end;

procedure TTestD3GameBrittleFracture.UccisaDovrebbeRompersiEAttivareIBersagli;
begin
  Load('"health" "' + WEAK_HEALTH + '"'#10);
  Pane.Damage('damage_generic', 1.0);
  Assert.IsTrue(Pane.IsBroken, 'broken');
  Assert.AreEqual(CONTENTS_RENDERMODEL or CONTENTS_TRIGGER, Pane.GetPhysics.GetContents, 'the contents of the break');
  Assert.AreEqual(0, (FRig.Game.FindEntity('lamp') as TD3Light).CurrentLevel, 'the light switched by the targets');
  Assert.IsFalse(Pane.Shattered, 'not yet in pieces');
end;

procedure TTestD3GameBrittleFracture.ConLaFratturaSpentaDovrebbeRompersiSoloConActivate;
begin
  Load('"health" "' + WEAK_HEALTH + '"'#10'"disableFracture" "1"'#10);
  Pane.Damage('damage_generic', 1.0);
  Assert.IsFalse(Pane.IsBroken, 'the fracture is disabled');
  Assert.IsTrue(Pane.ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil));
  Assert.IsFalse(Pane.DisableFracture);
  Assert.IsTrue(Pane.IsBroken, 'activate breaks the dead pane');
end;

procedure TTestD3GameBrittleFracture.ToccataRottaDovrebbeAndareInPezziESparire;
begin
  Load('"health" "' + WEAK_HEALTH + '"'#10);
  Pane.Damage('damage_generic', 1.0);
  Touch;
  Assert.IsTrue(Pane.Shattered, 'in pieces');
  Assert.AreEqual(0, Pane.GetPhysics.GetContents, 'nothing left to touch');
  FRig.Frames(SHATTER_FRAMES);
  Assert.IsNull(FRig.Game.FindEntity('pane'), 'removed after the shards');
end;

procedure TTestD3GameBrittleFracture.ToccataIntegraNonDovrebbeAndareInPezzi;
begin
  Load('');
  Touch;
  Assert.IsFalse(Pane.Shattered);
  Assert.IsFalse(Pane.IsBroken);
end;

end.

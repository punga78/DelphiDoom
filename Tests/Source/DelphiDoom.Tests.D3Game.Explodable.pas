{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idExplodable                 }
{                                                                              }
{  Expected values worked out by hand from Misc.cpp (idExplodable): no C++     }
{  parity. mars_city2 has one (func_explosion_1); before the port the class    }
{  was missing and the entity did not spawn.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Explodable;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Entity, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>A <c>func_explosion</c> next to the light that it targets, on a synthetic map</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameExplodable = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AExplosionKeys: AnsiString);
    function Find(const AName: AnsiString): TD3Entity;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>idExplodable::Spawn hides it</summary>
    [Test]
    procedure DovrebbeNascereNascosta;
    /// <summary>
    ///   <c>activate</c> shows it, sets the shader parms from the time of the explosion, activates its targets and
    ///   removes it two seconds later
    /// </summary>
    [Test]
    procedure DovrebbeEsplodereAttivareIBersagliEPoiSparire;
    /// <summary>The radius damage of <c>def_damage</c> runs (RadiusDamage with a def that exists)</summary>
    [Test]
    procedure DovrebbeDanneggiareCioCheEVicino;
    /// <summary>An empty <c>def_damage</c> is a def that does not exist: a warning and no damage</summary>
    [Test]
    procedure SenzaDannoNonDovrebbeDanneggiare;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Light;

const
  SMapName = 'explodable';
  // two seconds of frames of 16 ms and a margin
  REMOVE_FRAMES = 130;
  FLOAT_TOLERANCE = 1e-6;

procedure TTestD3GameExplodable.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameExplodable.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameExplodable.Load(const AExplosionKeys: AnsiString);
begin
  FRig.AddMap(SMapName, 'void main() { }'#10);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "func_explosion"'#10'"name" "boom"'#10'"origin" "0 0 32"'#10'"target" "lamp"'#10 +
    AExplosionKeys + '}'#10 +
    '{'#10'"classname" "light"'#10'"name" "lamp"'#10'"origin" "0 32 32"'#10'"light_radius" "100 100 100"'#10'}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  // the targets are found after the spawn of the map
  FRig.Frames(1);
end;

function TTestD3GameExplodable.Find(const AName: AnsiString): TD3Entity;
begin
  Result := FRig.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName) + ' spawned');
end;

procedure TTestD3GameExplodable.DovrebbeNascereNascosta;
begin
  Load('');
  Assert.IsTrue(Find('boom').IsHidden, 'hidden at the spawn');
end;

procedure TTestD3GameExplodable.DovrebbeEsplodereAttivareIBersagliEPoiSparire;
var
  LBoom: TD3Entity;
  LTime: Integer;
begin
  Load('');
  LBoom := Find('boom');
  LTime := FRig.Game.Time;
  Assert.IsTrue(LBoom.ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil));
  Assert.IsFalse(LBoom.IsHidden, 'shown by the explosion');
  Assert.AreEqual(Single(1.0), LBoom.GetShaderParm(D3_SHADERPARM_ALPHA), FLOAT_TOLERANCE);
  Assert.AreEqual(Single(-(LTime * D3_MS2SEC)), LBoom.GetShaderParm(D3_SHADERPARM_TIMEOFFSET), FLOAT_TOLERANCE);
  // ActivateTargets: the light of one level goes off
  Assert.AreEqual(0, (Find('lamp') as TD3Light).CurrentLevel, 'the light switched off by the explosion');
  FRig.Frames(REMOVE_FRAMES);
  Assert.IsNull(FRig.Game.FindEntity('boom'), 'removed two seconds later');
end;

procedure TTestD3GameExplodable.DovrebbeDanneggiareCioCheEVicino;
begin
  Load('');
  Assert.IsTrue(Find('boom').ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil));
  Assert.AreEqual(1, FRig.Game.GetDamageStats.GetRadiusDamages, 'the radius damage of damage_splash_test');
end;

procedure TTestD3GameExplodable.SenzaDannoNonDovrebbeDanneggiare;
begin
  Load('"def_damage" ""'#10);
  Assert.IsTrue(Find('boom').ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil));
  Assert.AreEqual(0, FRig.Game.GetDamageStats.GetRadiusDamages, 'no radius damage');
end;

end.

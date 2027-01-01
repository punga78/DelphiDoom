{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idDamagable                  }
{                                                                              }
{  Expected values worked out by hand from Misc.cpp (idDamagable): no C++      }
{  parity. alphalabs2 has one (func_damagable_1); before the port the class    }
{  was missing and the entity did not spawn.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Damagable;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Damagable, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>A <c>func_damagable</c> that targets a light, on a synthetic map with a player</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameDamagable = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AKeys: AnsiString);
    function Glass: TD3Damagable;
    function LampLevel: Integer;
    procedure Hurt;
    procedure Activate;
    procedure RunUntil(const ATime: Integer);
  public
    /// <summary>The rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The damage that takes its health breaks it: the targets, then no more damage (count 1)</summary>
    [Test]
    procedure DovrebbeRompersiConIlDannoEAttivareIBersagli;
    /// <summary>count 2: whole again after the first time; before <c>wait</c> is over the damage is given back</summary>
    [Test]
    procedure DovrebbeRompersiDueVolteSoloDopoLAttesa;
    /// <summary>hideWhenBroken: it hides and comes back after <c>wait</c>, with its health</summary>
    [Test]
    procedure DovrebbeNascondersiETornareDopoLAttesa;
    /// <summary>cycle, forcestate and the random state of the shader parm</summary>
    [Test]
    procedure DovrebbeCambiareLoStatoDelMateriale;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Light;

const
  SMapName = 'glass';
  // entityDef of the rig: 10 of damage
  SDamage = 'damage_generic';
  // levels of the lamp of the map
  LAMP_LEVELS = 9;

procedure TTestD3GameDamagable.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameDamagable.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameDamagable.Load(const AKeys: AnsiString);
begin
  FRig.AddMap(SMapName, 'void main() { }'#10);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(True) +
    '{'#10'"classname" "func_damagable"'#10'"name" "glass"'#10'"origin" "0 0 32"'#10'"size" "16 16 16"'#10 +
    '"target" "lamp"'#10 + AKeys + '}'#10 +
    '{'#10'"classname" "light"'#10'"name" "lamp"'#10'"origin" "0 32 32"'#10'"levels" "9"'#10 +
    '"light_radius" "100 100 100"'#10'}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Game.SpawnPlayer(0);
  // the targets are found after the spawn of the map
  FRig.Frames(1);
end;

function TTestD3GameDamagable.Glass: TD3Damagable;
begin
  Assert.IsNotNull(FRig.Game.FindEntity('glass'), 'the glass spawned');
  Result := FRig.Game.FindEntity('glass') as TD3Damagable;
end;

function TTestD3GameDamagable.LampLevel: Integer;
begin
  // each activation takes one level away
  Result := (FRig.Game.FindEntity('lamp') as TD3Light).CurrentLevel;
end;

procedure TTestD3GameDamagable.Hurt;
begin
  Glass.Damage(FRig.Game.GetLocalPlayer, FRig.Game.GetLocalPlayer, TIdVec3.Create(1, 0, 0), SDamage, 1, 0);
end;

procedure TTestD3GameDamagable.Activate;
begin
  Assert.IsTrue(Glass.ProcessEntityEvent(FRig.Game.GetEvents.Activate, FRig.Game.GetLocalPlayer));
end;

procedure TTestD3GameDamagable.RunUntil(const ATime: Integer);
begin
  while FRig.Game.Time < ATime do
    FRig.Frames(1);
end;

procedure TTestD3GameDamagable.DovrebbeRompersiConIlDannoEAttivareIBersagli;
begin
  Load('"health" "15"'#10);
  Assert.IsTrue(Glass.TakeDamage, 'it takes damage from the spawn');
  Hurt;
  Assert.AreEqual(5, Glass.Health, 'hurt');
  Assert.AreEqual(LAMP_LEVELS, LampLevel, 'not broken yet');
  Hurt;
  Assert.AreEqual(LAMP_LEVELS - 1, LampLevel, 'broken: the targets activated');
  Assert.AreEqual(0, Glass.Count, 'no more times');
  Assert.IsFalse(Glass.TakeDamage, 'and no more damage');
  RunUntil(Glass.NextTriggerTime);
  Hurt;
  Assert.AreEqual(LAMP_LEVELS - 1, LampLevel, 'nothing happens any more');
end;

procedure TTestD3GameDamagable.DovrebbeRompersiDueVolteSoloDopoLAttesa;
var
  LTime: Integer;
begin
  Load('"health" "10"'#10'"count" "2"'#10'"wait" "0.5"'#10);
  LTime := FRig.Game.Time;
  Hurt;
  Assert.AreEqual(LAMP_LEVELS - 1, LampLevel, 'broken once');
  Assert.AreEqual(LTime + 500, Glass.NextTriggerTime, 'the wait');
  Assert.AreEqual(10, Glass.Health, 'whole again');
  Hurt;
  Assert.AreEqual(10, Glass.Health, 'the damage before the wait is over is given back');
  Assert.AreEqual(LAMP_LEVELS - 1, LampLevel, 'and breaks nothing');
  RunUntil(Glass.NextTriggerTime);
  Hurt;
  Assert.AreEqual(LAMP_LEVELS - 2, LampLevel, 'broken twice');
  Assert.IsFalse(Glass.TakeDamage, 'the last time');
end;

procedure TTestD3GameDamagable.DovrebbeNascondersiETornareDopoLAttesa;
begin
  Load('"health" "10"'#10'"count" "0"'#10'"wait" "0.5"'#10'"hideWhenBroken" "1"'#10);
  Hurt;
  Assert.IsTrue(Glass.IsHidden, 'hidden');
  Assert.IsTrue(Glass.Health <= 0, 'count 0 does not give the health back at once');
  RunUntil(Glass.NextTriggerTime);
  FRig.Frames(1);
  Assert.IsFalse(Glass.IsHidden, 'shown again');
  Assert.AreEqual(10, Glass.Health, 'with its health');
  Hurt;
  Assert.AreEqual(LAMP_LEVELS - 2, LampLevel, 'it breaks for ever');
end;

procedure TTestD3GameDamagable.DovrebbeCambiareLoStatoDelMateriale;
const
  CYCLE: array [0 .. 3] of Single = (1, 2, 0, 1);
var
  LState: Single;
begin
  Load('"count" "0"'#10'"cycle" "1"'#10'"numstates" "2"'#10);
  for LState in CYCLE do
  begin
    Activate;
    Assert.AreEqual(LState, Glass.GetShaderParm(D3_SHADERPARM_MODE), 'cycle');
    Assert.AreEqual(Single(-(FRig.Game.Time * D3_MS2SEC)), Glass.GetShaderParm(D3_SHADERPARM_TIMEOFFSET), 0.0001,
      'the time of the shader');
    RunUntil(Glass.NextTriggerTime);
  end;
  FRig.Runner.UnloadMap;
  Load('"forcestate" "3"'#10);
  Activate;
  Assert.AreEqual(Single(3), Glass.GetShaderParm(D3_SHADERPARM_MODE), 'forcestate');
  FRig.Runner.UnloadMap;
  Load('');
  Activate;
  Assert.AreEqual(Single(1), Glass.GetShaderParm(D3_SHADERPARM_MODE), 'one state only');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameDamagable);

end.

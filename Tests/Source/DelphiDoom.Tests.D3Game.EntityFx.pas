{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idEntityFx                   }
{                                                                              }
{  Synthetic maps and effects; the expected numbers are worked out by hand     }
{  from Fx.cpp, no C++ parity.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.EntityFx;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.EntityFx, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameEntityFx = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AKeys: AnsiString);
    function Fx: TD3EntityFx;
    procedure AssertDraws(const ACount: Integer);
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A random delay is drawn when the effect is set up, at the spawn</summary>
    [Test]
    procedure DovrebbeEstrarreIlRitardoAlloSpawn;
    /// <summary>A triggered effect draws nothing until it is activated</summary>
    [Test]
    procedure NonDovrebbeEstrarreSeTriggered;
    /// <summary>The decal of an action draws once, when the delay is over</summary>
    [Test]
    procedure DovrebbeEstrarrePerLaDecalcomania;
    /// <summary>The sound of an action draws once</summary>
    [Test]
    procedure DovrebbeSuonareUnaVolta;
    /// <summary>With no restart the effect removes itself when it is over</summary>
    [Test]
    procedure DovrebbeRimuoversiAllaFine;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Random;

const
  SMapName = 'f';
  SNoScript = 'void main() {}'#10;
  SName = 'fx1';
  FRAMES_OF_FIVE_SECONDS = 320;
  FLOAT_TOLERANCE = 0.000001;

procedure TTestD3GameEntityFx.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameEntityFx.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameEntityFx.Load(const AKeys: AnsiString);
begin
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + '{'#10 +
    '"classname" "func_fx"'#10 + '"name" "' + SName + '"'#10 + '"origin" "0 -200 16"'#10 + AKeys + '}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
end;

function TTestD3GameEntityFx.Fx: TD3EntityFx;
begin
  Assert.IsTrue(FRig.Game.FindEntity(SName) is TD3EntityFx, SName);
  Result := TD3EntityFx(FRig.Game.FindEntity(SName));
end;

// the next number of the game is the one after ACount draws from the seed of a new map
procedure TTestD3GameEntityFx.AssertDraws(const ACount: Integer);
var
  LRandom: TIdRandom;
  LIndex: Integer;
begin
  LRandom := TIdRandom.Create(0);
  for LIndex := 1 to ACount do
    LRandom.RandomFloat;
  Assert.AreEqual(Double(LRandom.RandomFloat), Double(FRig.Game.RandomFloat), FLOAT_TOLERANCE);
end;

procedure TTestD3GameEntityFx.DovrebbeEstrarreIlRitardoAlloSpawn;
begin
  Load('"fx" "rig_random"'#10);
  Assert.AreEqual(0, Fx.Started);
  AssertDraws(1);
end;

procedure TTestD3GameEntityFx.NonDovrebbeEstrarreSeTriggered;
begin
  Load('"fx" "rig_random"'#10'"triggered" "1"'#10);
  Assert.AreEqual(-1, Fx.Started);
  AssertDraws(0);
end;

procedure TTestD3GameEntityFx.DovrebbeEstrarrePerLaDecalcomania;
begin
  // the delay at the spawn, then the decal
  Load('"fx" "rig_random"'#10'"start" "1"'#10);
  FRig.Frames(FRAMES_OF_FIVE_SECONDS);
  AssertDraws(2);
end;

procedure TTestD3GameEntityFx.DovrebbeSuonareUnaVolta;
begin
  Load('"fx" "rig_shot_fx"'#10'"start" "1"'#10);
  FRig.Frames(FRAMES_OF_FIVE_SECONDS);
  AssertDraws(1);
end;

procedure TTestD3GameEntityFx.DovrebbeRimuoversiAllaFine;
begin
  Load('"fx" "rig_shot_fx"'#10'"start" "1"'#10);
  FRig.Frames(FRAMES_OF_FIVE_SECONDS);
  Assert.IsNull(FRig.Game.FindEntity(SName));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameEntityFx);

end.

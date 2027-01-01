{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idPhantomObjects             }
{                                                                              }
{  Expected values worked out by hand from Misc.cpp (idPhantomObjects): no     }
{  C++ parity. alphalabs1 has one (func_phantom_objects_1); before the port    }
{  the class was missing and the entity did not spawn.                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PhantomObjects;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Moveable, DelphiDoom.D3Game.PhantomObjects,
  DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>A <c>func_phantom_objects</c> that targets a box, on a synthetic map with a player</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePhantomObjects = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AKeys: AnsiString);
    function Phantom: TD3PhantomObjects;
    function Box: TD3Moveable;
    procedure Activate;
    function SpeedToPlayer: Single;
  public
    /// <summary>The rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The box shakes for <c>shake_time</c>, then flies at the player with <c>speed</c></summary>
    [Test]
    procedure DovrebbeScuotereLOggettoEPoiLanciarloAlGiocatore;
    /// <summary>A second activation stops it: nothing is thrown</summary>
    [Test]
    procedure LaSecondaAttivazioneDovrebbeFermarlo;
    /// <summary>A hidden target is not thrown, and with no object left it stops to think</summary>
    [Test]
    procedure NonDovrebbeLanciareUnOggettoNascosto;
    /// <summary>It stops at <c>end_time</c></summary>
    [Test]
    procedure DovrebbeFermarsiAllaFine;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Types, DelphiDoom.Tests.D3Game.AseCube;

const
  SMapName = 'phantom';
  // time and shake_time of the tests: one object, thrown 0.3 seconds after the activation
  SKeys: AnsiString = '"time" "0.3"'#10'"shake_time" "0.3"'#10'"speed" "1000"'#10;
  SHAKE_FRAMES = 10;
  // 0.3 seconds of frames of 16 ms
  THROW_FRAMES = 19;

procedure TTestD3GamePhantomObjects.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GamePhantomObjects.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GamePhantomObjects.Load(const AKeys: AnsiString);
begin
  FRig.AddMap(SMapName, 'void main() { }'#10);
  FRig.Scripts.Files.SetFile('models/cube.ase', TD3AseCube.Text);
  // the player stands at 100 0 20
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(True) +
    '{'#10'"classname" "func_phantom_objects"'#10'"name" "phantom"'#10'"origin" "0 0 32"'#10'"target" "box"'#10 +
    SKeys + AKeys + '}'#10 +
    '{'#10'"classname" "moveable_box"'#10'"name" "box"'#10'"model" "models/cube.ase"'#10'"origin" "100 -300 8.25"'#10 +
    '"density" "0.5"'#10'}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Game.SpawnPlayer(0);
  // the targets are found after the spawn of the map
  FRig.Frames(1);
end;

function TTestD3GamePhantomObjects.Phantom: TD3PhantomObjects;
begin
  Assert.IsNotNull(FRig.Game.FindEntity('phantom'), 'the phantom objects spawned');
  Result := FRig.Game.FindEntity('phantom') as TD3PhantomObjects;
end;

function TTestD3GamePhantomObjects.Box: TD3Moveable;
begin
  Result := FRig.Game.FindEntity('box') as TD3Moveable;
  Assert.IsNotNull(Result.Body, FRig.Scripts.Warnings);
end;

procedure TTestD3GamePhantomObjects.Activate;
begin
  Assert.IsTrue(Phantom.ProcessEntityEvent(FRig.Game.GetEvents.Activate, FRig.Game.GetLocalPlayer));
end;

function TTestD3GamePhantomObjects.SpeedToPlayer: Single;
begin
  // the player is along y
  Result := Box.Body.GetLinearVelocity.Y;
end;

procedure TTestD3GamePhantomObjects.DovrebbeScuotereLOggettoEPoiLanciarloAlGiocatore;
var
  LAngular: TIdVec3;
begin
  Load('"end_time" "3"'#10);
  Assert.IsTrue(Phantom.IsHidden, 'hidden at the spawn');
  Assert.AreEqual(0, Phantom.GetPhysics.GetContents, 'and not solid');
  Activate;
  FRig.Frames(SHAKE_FRAMES);
  LAngular := Box.Body.GetAngularVelocity;
  Assert.IsTrue(LAngular.Length > 0, 'the box shakes');
  Assert.IsTrue(Abs(SpeedToPlayer) < 100, 'and is not thrown yet');
  FRig.Frames(THROW_FRAMES - SHAKE_FRAMES + 2);
  Assert.IsTrue(SpeedToPlayer > 800, 'thrown at the player: ' + FloatToStr(SpeedToPlayer));
  Assert.IsTrue(Phantom.TargetTimes[0] >= FRig.Game.Time + 900, 'and again after min_wait');
end;

procedure TTestD3GamePhantomObjects.LaSecondaAttivazioneDovrebbeFermarlo;
begin
  Load('"end_time" "3"'#10);
  Activate;
  FRig.Frames(1);
  Assert.AreNotEqual(0, Phantom.ThinkFlags and D3_TH_THINK, 'it thinks');
  Activate;
  Assert.AreEqual(0, Phantom.ThinkFlags and D3_TH_THINK, 'stopped');
  FRig.Frames(THROW_FRAMES * 2);
  Assert.IsTrue(Abs(SpeedToPlayer) < 100, 'nothing thrown');
end;

procedure TTestD3GamePhantomObjects.NonDovrebbeLanciareUnOggettoNascosto;
begin
  Load('"end_time" "3"'#10);
  Box.Hide;
  Activate;
  FRig.Frames(2);
  Assert.AreEqual(0, Phantom.ThinkFlags and D3_TH_THINK, 'no object: it stops');
end;

procedure TTestD3GamePhantomObjects.DovrebbeFermarsiAllaFine;
begin
  Load('"end_time" "0.1"'#10);
  Activate;
  FRig.Frames(3);
  Assert.AreNotEqual(0, Phantom.ThinkFlags and D3_TH_THINK, 'before the end');
  FRig.Frames(5);
  Assert.AreEqual(0, Phantom.ThinkFlags and D3_TH_THINK, 'after the end');
  FRig.Frames(THROW_FRAMES);
  Assert.IsTrue(Abs(SpeedToPlayer) < 100, 'nothing thrown');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePhantomObjects);

end.

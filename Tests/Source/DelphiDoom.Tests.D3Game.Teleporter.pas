{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idTeleporter                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Teleporter;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>idTeleporter; expected values read from Fx.cpp</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameTeleporter = class
  strict private
    FRig: TD3MapRig;
  public
    /// <summary>A map with a teleporter and a rock</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>Who activates it goes to its origin with its angle, after the delay of the action</summary>
    [Test]
    procedure DovrebbePortareChiLoAttivaDopoIlRitardo;
    /// <summary>Activated by nobody it moves nothing (the original dereferences nil)</summary>
    [Test]
    procedure SenzaChiLoAttivaNonDovrebbeFareNulla;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Teleporter;

const
  SMapName = 'maps/teleport';
  SPlaces: AnsiString =
    '{'#10'"classname" "func_static"'#10'"name" "rock"'#10'"origin" "0 200 16"'#10'"size" "8 8 8"'#10'}'#10 +
    '{'#10'"classname" "func_teleporter"'#10'"name" "tele"'#10'"origin" "0 -200 16"'#10'"angle" "90"'#10 +
    '"fx" "rig_model"'#10'"triggered" "1"'#10'"fxActionDelay" "0.5"'#10'}'#10;
  // 0.5 s are 32 frames of 16 ms
  FRAMES_BEFORE = 20;
  FRAMES_AFTER = 20;
  TOLERANCE = 0.001;

procedure TTestD3GameTeleporter.Setup;
begin
  FRig := TD3MapRig.Create;
  FRig.Scripts.Files.SetFile(SMapName + '.map', TD3MapRig.MapText(False) + SPlaces);
  FRig.Scripts.Files.SetFile(SMapName + '.script', 'void main() { }'#10);
  FRig.Runner.LoadMap(SMapName);
  FRig.Frames(1);
  Assert.IsTrue(FRig.Game.FindEntity('tele') is TD3Teleporter);
end;

procedure TTestD3GameTeleporter.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameTeleporter.DovrebbePortareChiLoAttivaDopoIlRitardo;
var
  LRock: TD3Entity;
begin
  LRock := FRig.Game.FindEntity('rock');
  FRig.Game.FindEntity('tele').ProcessEntityEvent(FRig.Game.GetEvents.Activate, LRock);
  FRig.Frames(FRAMES_BEFORE);
  Assert.AreEqual(Single(200), LRock.GetPhysics.GetOrigin.Y, 'before the action');
  FRig.Frames(FRAMES_AFTER);
  Assert.AreEqual(Single(-200), LRock.GetPhysics.GetOrigin.Y, 'at the teleporter');
  // the forward axis looks along y
  Assert.AreEqual(Double(1), Double(LRock.GetPhysics.GetAxis.Rows[0].Y), TOLERANCE);
end;

procedure TTestD3GameTeleporter.SenzaChiLoAttivaNonDovrebbeFareNulla;
begin
  FRig.Game.FindEntity('tele').ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil);
  FRig.Frames(FRAMES_BEFORE + FRAMES_AFTER);
  Assert.AreEqual(Single(200), FRig.Game.FindEntity('rock').GetPhysics.GetOrigin.Y);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameTeleporter);

end.

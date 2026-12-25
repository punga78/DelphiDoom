{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idTarget_LockDoor            }
{                                                                              }
{  Expected values worked out by hand from Target.cpp (idTarget_LockDoor): no  }
{  C++ parity.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.TargetLockDoor;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Game.Door, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameTargetLockDoor = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const ALockKeys: AnsiString);
    function Door(const AName: AnsiString): TD3Door;
    procedure Activate;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>A locked target door is unlocked, an unlocked one is locked with <c>locked</c></summary>
    [Test]
    procedure DovrebbeInvertireLaChiusuraDellePorte;
    /// <summary>Without <c>locked</c> the lock is 1</summary>
    [Test]
    procedure DovrebbeChiudereConUnoSenzaLaChiave;
    /// <summary>A target that is not a door is left alone</summary>
    [Test]
    procedure DovrebbeIgnorareIBersagliCheNonSonoPorte;
  end;

implementation

uses
  DelphiDoom.D3Game.Entity;

const
  SMapName = 'maps/lock';

procedure TTestD3GameTargetLockDoor.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameTargetLockDoor.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameTargetLockDoor.Load(const ALockKeys: AnsiString);
begin
  FRig.Scripts.Files.SetFile(SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "func_door"'#10'"name" "dl"'#10'"origin" "200 0 64"'#10'"size" "8 64 128"'#10 +
    '"locked" "1"'#10'}'#10 +
    '{'#10'"classname" "func_door"'#10'"name" "du"'#10'"origin" "-200 0 64"'#10'"size" "8 64 128"'#10'}'#10 +
    '{'#10'"classname" "func_static"'#10'"name" "rock"'#10'"origin" "0 200 16"'#10'"size" "8 8 8"'#10'}'#10 +
    '{'#10'"classname" "target_lock"'#10'"name" "lock1"'#10'"origin" "0 -200 16"'#10 +
    '"target" "dl"'#10'"target1" "du"'#10'"target2" "rock"'#10 + ALockKeys + '}'#10);
  FRig.Scripts.Files.SetFile(SMapName + '.script', 'void main() { }'#10);
  FRig.Runner.LoadMap(SMapName + '.map');
  // the targets are found after the spawn of the map
  FRig.Frames(1);
end;

function TTestD3GameTargetLockDoor.Door(const AName: AnsiString): TD3Door;
begin
  Assert.IsTrue(FRig.Game.FindEntity(AName) is TD3Door, string(AName));
  Result := TD3Door(FRig.Game.FindEntity(AName));
end;

procedure TTestD3GameTargetLockDoor.Activate;
begin
  Assert.IsTrue(FRig.Game.FindEntity('lock1').ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil));
end;

procedure TTestD3GameTargetLockDoor.DovrebbeInvertireLaChiusuraDellePorte;
begin
  Load('"locked" "2"'#10);
  Assert.AreEqual(1, Door('dl').IsLocked);
  Assert.AreEqual(0, Door('du').IsLocked);
  Activate;
  Assert.AreEqual(0, Door('dl').IsLocked, 'unlocked');
  Assert.AreEqual(2, Door('du').IsLocked, 'locked with the value of the target');
  Activate;
  Assert.AreEqual(2, Door('dl').IsLocked);
  Assert.AreEqual(0, Door('du').IsLocked);
end;

procedure TTestD3GameTargetLockDoor.DovrebbeChiudereConUnoSenzaLaChiave;
begin
  Load('');
  Activate;
  Assert.AreEqual(1, Door('du').IsLocked);
end;

procedure TTestD3GameTargetLockDoor.DovrebbeIgnorareIBersagliCheNonSonoPorte;
begin
  Load('');
  Activate;
  Assert.IsNotNull(FRig.Game.FindEntity('rock'));
  Assert.IsFalse(FRig.Game.FindEntity('rock') is TD3Door);
  Assert.AreEqual(0, Door('dl').IsLocked);
end;

end.

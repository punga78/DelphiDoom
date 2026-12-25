{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library -                              }
{  idTarget_EnableLevelWeapons                                                 }
{                                                                              }
{  Expected values worked out by hand from Target.cpp                          }
{  (idTarget_EnableLevelWeapons): no C++ parity.                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.TargetEnableLevelWeapons;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameTargetEnableLevelWeapons = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const ATargetKeys: AnsiString);
    function NoWeapons: Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>With <c>disable</c> the world gets <c>no_Weapons</c> 1</summary>
    [Test]
    procedure DovrebbeTogliereLeArmiAlLivelloConDisable;
    /// <summary>Without <c>disable</c> the world gets <c>no_Weapons</c> 0</summary>
    [Test]
    procedure DovrebbeRidareLeArmiAlLivelloSenzaDisable;
  end;

implementation

uses
  DelphiDoom.D3Game.Entity;

const
  SMapName = 'maps/weapons';

procedure TTestD3GameTargetEnableLevelWeapons.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameTargetEnableLevelWeapons.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameTargetEnableLevelWeapons.Load(const ATargetKeys: AnsiString);
var
  LMap: AnsiString;
begin
  // the world of the rig, with no_Weapons 1 as mars_city1
  LMap := TD3MapRig.MapText(False);
  Insert('"no_Weapons" "1"'#10, LMap, Pos(AnsiString('"classname" "worldspawn"'), LMap));
  FRig.Scripts.Files.SetFile(SMapName + '.map', LMap +
    '{'#10'"classname" "target_enableweapons"'#10'"name" "enable1"'#10'"origin" "0 -200 16"'#10 + ATargetKeys +
    '}'#10);
  FRig.Scripts.Files.SetFile(SMapName + '.script', 'void main() { }'#10);
  FRig.Runner.LoadMap(SMapName + '.map');
  Assert.IsTrue(NoWeapons, 'the map starts with no weapons');
  Assert.IsTrue(FRig.Game.FindEntity('enable1').ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil));
end;

function TTestD3GameTargetEnableLevelWeapons.NoWeapons: Boolean;
begin
  Result := FRig.Game.GetWorldEntity.SpawnArgs.GetBool('no_Weapons');
end;

procedure TTestD3GameTargetEnableLevelWeapons.DovrebbeTogliereLeArmiAlLivelloConDisable;
begin
  Load('"disable" "1"'#10);
  Assert.IsTrue(NoWeapons);
  Assert.AreEqual('1', string(FRig.Game.GetWorldEntity.SpawnArgs.GetString('no_Weapons')));
end;

procedure TTestD3GameTargetEnableLevelWeapons.DovrebbeRidareLeArmiAlLivelloSenzaDisable;
begin
  Load('"weapon" "weapon_pistol"'#10);
  Assert.IsFalse(NoWeapons);
  Assert.AreEqual('0', string(FRig.Game.GetWorldEntity.SpawnArgs.GetString('no_Weapons')));
end;

end.

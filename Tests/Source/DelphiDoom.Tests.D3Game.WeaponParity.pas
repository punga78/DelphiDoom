{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - parity of the fire of        }
{  idWeapon with the real C++                                                  }
{                                                                              }
{  Every scenario of Tests\Data\D3Game\weapon\scenarios runs on TD3WeaponFire  }
{  and TD3Inventory and must write the golden file that the real C++ wrote     }
{  (Tools\Verifica\255\Build-Harness-Weapon.ps1: the real bodies of            }
{  idWeapon::Event_LaunchProjectiles, GetGlobalJointTransform, the ammo        }
{  events and idInventory::HasAmmo and UseAmmo against traced fakes).          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.WeaponParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameWeaponParity = class
  public
    [Test]
    [TestCase('PistolaConCaricatoreEMunizioni', 'pistol')]
    [TestCase('FucileAPompaConDispersione', 'shotgun')]
    [TestCase('RazzoDallaCannaEBfg', 'rocket')]
    procedure LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
  end;

implementation

uses
  System.Classes, DelphiDoom.D3Game.Missile.Intf, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Game.WeaponScenario;

procedure TTestD3GameWeaponParity.LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
var
  LScenario, LGolden: TStringList;
  LRunner: TD3WeaponScenarioRunner;
  LReference: ID3ShotWorld;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'weapon\scenarios\' + AScenario + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'weapon\golden\' + AScenario + '.golden.txt'));
  LRunner := TD3WeaponScenarioRunner.Create;
  LReference := LRunner;
  try
    LRunner.Run(LScenario);
    TTestGolden.AssertSameLines(LGolden, LRunner.Output);
  finally
    LReference := nil;
    LGolden.Free;
    LScenario.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameWeaponParity);

end.

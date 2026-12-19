{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - parity of the view of the    }
{  player with the real C++                                                    }
{                                                                              }
{  Every scenario of Tests\Data\D3Game\view\scenarios runs on TD3PlayerView    }
{  and TD3WeaponMuzzleRise and must write the golden file that the real C++    }
{  wrote (Tools\Verifica\255\Build-Harness-View.ps1: the real bodies of        }
{  idPlayer::BobCycle, the view angles, the gun offsets,                       }
{  CalculateViewWeaponPos, GetViewPos, CalcFov, of the kicks of idPlayerView   }
{  and of idWeapon::MuzzleRise).                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.ViewParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameViewParity = class
  public
    [Test]
    [TestCase('CamminaCorreSaleAtterraSiAccovaccia', 'walk')]
    [TestCase('ColpiRinculoSalitaDellaCannaCinematica', 'kick')]
    [TestCase('GiraCentraZoomGravitaInclinata', 'turn')]
    procedure LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
  end;

implementation

uses
  System.Classes, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Game.ViewScenario;

procedure TTestD3GameViewParity.LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
var
  LScenario, LGolden: TStringList;
  LRunner: TD3ViewScenarioRunner;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'view\scenarios\' + AScenario + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'view\golden\' + AScenario + '.golden.txt'));
  LRunner := TD3ViewScenarioRunner.Create;
  try
    LRunner.Run(LScenario);
    TTestGolden.AssertSameLines(LGolden, LRunner.Output);
  finally
    LRunner.Free;
    LGolden.Free;
    LScenario.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameViewParity);

end.

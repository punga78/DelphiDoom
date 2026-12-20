{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - parity of the physics of the }
{  player with the real C++                                                    }
{                                                                              }
{  Every scenario of Tests\Data\D3Game\physplayer\scenarios runs on            }
{  TD3PhysicsPlayer, TD3PlayerSpeed and TD3PlayerCrashLand in a world of       }
{  planes and must write the golden file that the real C++ wrote               }
{  (Tools\Verifica\255\Build-Harness-PhysPlayer.ps1: the real bodies of        }
{  idPhysics_Player, idPlayer::CrashLand and idPlayer::AdjustSpeed).           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PhysPlayerParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePhysPlayerParity = class
  public
    [Test]
    [TestCase('CamminaCorreSiFermaInPiano', 'walk')]
    [TestCase('SaltaTenendoIlTastoEControUnSoffitto', 'jump')]
    [TestCase('SaleUnGradinoUnaScalaEUnoTroppoAlto', 'step')]
    [TestCase('CadeDaCinqueAltezzeESuUnPavimentoSenzaDanno', 'fall')]
    [TestCase('SiAccovacciaSottoUnSoffittoBasso', 'crouch')]
    [TestCase('SaleUnPendioEScivolaSuQuelloRipido', 'slope')]
    [TestCase('GuadaNuotaAffondaEEsceDallAcqua', 'water')]
    [TestCase('SaleEScendeDaUnaScala', 'ladder')]
    [TestCase('ContraccolpoGhiaccioStaminaMorteNoclipSpettatore', 'modes')]
    [TestCase('ScivolaNegliAngoliENeiCunei', 'corner')]
    procedure LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
  end;

implementation

uses
  System.Classes, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Game.PhysPlayerScenario;

procedure TTestD3GamePhysPlayerParity.LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
var
  LScenario, LGolden: TStringList;
  LRunner: TD3PhysPlayerScenarioRunner;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'physplayer\scenarios\' + AScenario + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'physplayer\golden\' + AScenario + '.golden.txt'));
  LRunner := TD3PhysPlayerScenarioRunner.Create;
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
  TDUnitX.RegisterTestFixture(TTestD3GamePhysPlayerParity);

end.

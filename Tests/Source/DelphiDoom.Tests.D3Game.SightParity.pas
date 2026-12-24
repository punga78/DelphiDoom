{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - parity of the sight and of   }
{  the enemy of idAI with the real C++                                         }
{                                                                              }
{  Every scenario of Tests\Data\D3Game\sight\scenarios runs on TD3AISight and  }
{  TD3AIEnemy and must write the golden file that the real C++ wrote          }
{  (Tools\Verifica\255\Build-Harness-Sight.ps1: the real bodies of            }
{  idActor::CheckFOV, CanSee, EyeOffset, GetEyePosition, GetAASLocation,      }
{  idEntity::GetFloorPos, idAI::ReactionTo, SetEnemy, ClearEnemy, EnemyDead,  }
{  UpdateEnemyPosition, SetEnemyPosition, EnemyPositionValid,                 }
{  PointReachableAreaNum and of the events FindEnemy, FindEnemyAI,            }
{  CanSeeEntity, EnemyRange and EnemyRange2D against traced fakes).           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SightParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSightParity = class
  public
    [Test]
    [TestCase('CampoVisivoLineaDiVistaEReazioni', 'sight')]
    [TestCase('SceltaDelNemicoTraClientEAttori', 'findenemy')]
    [TestCase('PosizioneDelNemicoSenzaAas', 'enemy')]
    [TestCase('UditoAllarmeENemicoDelDolore', 'alert')]
    [TestCase('ListaDeiNemiciOrdineNascostiEDormienza', 'enemylist')]
    [TestCase('NemicoRaggiungibilePiuVicinoDiUnCompagno', 'reachable')]
    procedure LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
  end;

implementation

uses
  System.Classes, DelphiDoom.D3Game.AI.Sight.Intf, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Game.SightScenario;

procedure TTestD3GameSightParity.LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
var
  LScenario, LGolden: TStringList;
  LRunner: TD3SightScenarioRunner;
  LReference: ID3SightWorld;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'sight\scenarios\' + AScenario + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'sight\golden\' + AScenario + '.golden.txt'));
  LRunner := TD3SightScenarioRunner.Create;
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
  TDUnitX.RegisterTestFixture(TTestD3GameSightParity);

end.

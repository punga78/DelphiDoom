{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - parity of the moves of idAI  }
{  toward the enemy on the real navigation with the real C++                  }
{                                                                              }
{  Every scenario of Tests\Data\D3Game\aimove\scenarios runs on TD3AIMovement, }
{  TD3AIEnemy, TD3AIAttackPosition and the TAasNavigator of a .aas file of     }
{  Tests\Data\AasD3, and must write the golden file that the real C++ wrote    }
{  (Tools\Verifica\255\Build-Harness-AIMove.ps1: the real idAASLocal and the   }
{  real bodies of idAI::MoveToEnemy, MoveToAttackPosition, SetEnemy,           }
{  SetEnemyPosition, GetMovePos, Event_CanReachEnemy, idAASFindAttackPosition  }
{  and idActor::GetAASLocation against fakes of the actors, the PVS and the    }
{  aim).                                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AIMoveParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAIMoveParity = class
  public
    [Test]
    [TestCase('IlMovimentoVersoIlNemicoELaRaggiungibilita', 'movetoenemy')]
    [TestCase('LaPosizioneDaCuiAttaccare', 'attackposition')]
    [TestCase('LaRaggiungibilitaDiUnEntita', 'reachentity')]
    [TestCase('LaPosizioneRaggiungibileDiUnEntita', 'reachablepos')]
    procedure LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
  end;

implementation

uses
  System.Classes, DelphiDoom.D3Game.AI.Sight.Intf, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Game.AIMoveScenario;

procedure TTestD3GameAIMoveParity.LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
var
  LScenario, LGolden: TStringList;
  LRunner: TD3AIMoveScenarioRunner;
  LReference: ID3SightWorld;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'aimove\scenarios\' + AScenario + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'aimove\golden\' + AScenario + '.golden.txt'));
  LRunner := TD3AIMoveScenarioRunner.Create;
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
  TDUnitX.RegisterTestFixture(TTestD3GameAIMoveParity);

end.

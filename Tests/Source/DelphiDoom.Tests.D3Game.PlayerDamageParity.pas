{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - parity of the damage and of  }
{  the death of the player with the C++ (golden of                             }
{  Tools\Verifica\255\Build-Harness-PlayerDamage.ps1)                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerDamageParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   idPlayer::CalcDamagePoints, Damage, Killed, LookAtKiller, idActor::Pain and the blocks of Think,
  ///   EvaluateControls and Spawn of the real source against TD3PlayerDamageScenarioRunner
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerDamageParity = class
  public
    [Test]
    [TestCase('ArmaturaSpintaSuoniAbilita', 'armor')]
    [TestCase('ProtezioneDinamicaMorteRinascita', 'death')]
    [TestCase('MorteDalMondoTempoMassimoAbilitaAllaNascita', 'respawn')]
    [TestCase('SuoniDiDoloreSogliaAnimazione', 'pain')]
    procedure LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
  end;

implementation

uses
  System.Classes, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Game.PlayerDamageScenario;

procedure TTestD3GamePlayerDamageParity.LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
var
  LScenario, LGolden: TStringList;
  LRunner: TD3PlayerDamageScenarioRunner;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'playerdamage\scenarios\' + AScenario + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'playerdamage\golden\' + AScenario + '.golden.txt'));
  LRunner := TD3PlayerDamageScenarioRunner.Create;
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
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerDamageParity);

end.

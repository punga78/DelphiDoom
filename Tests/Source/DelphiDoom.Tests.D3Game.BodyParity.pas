{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - parity of the body angles   }
{  and of the conditions of the player with the C++ (golden of                }
{  Tools\Verifica\255\Build-Harness-Body.ps1)                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.BodyParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>idPlayer::AdjustBodyAngles and UpdateConditions of the real source against TD3BodyScenarioRunner</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameBodyParity = class
  public
    [Test]
    [TestCase('RotazioniPassiAccovacciatoInAriaMorto', 'turn')]
    [TestCase('PassiVelocitaDopoIlDannoCorsaStamina', 'conditions')]
    procedure LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
  end;

implementation

uses
  System.Classes, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Game.BodyScenario;

procedure TTestD3GameBodyParity.LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
var
  LScenario, LGolden: TStringList;
  LRunner: TD3BodyScenarioRunner;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'body\scenarios\' + AScenario + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'body\golden\' + AScenario + '.golden.txt'));
  LRunner := TD3BodyScenarioRunner.Create;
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
  TDUnitX.RegisterTestFixture(TTestD3GameBodyParity);

end.

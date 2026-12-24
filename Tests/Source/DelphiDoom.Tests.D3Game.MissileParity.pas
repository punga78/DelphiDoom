{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - parity of the missiles of    }
{  idAI with the real C++                                                      }
{                                                                              }
{  Every scenario of Tests\Data\D3Game\missile\scenarios runs on TD3AIMissile  }
{  and TD3AITrajectory and must write the golden file that the real C++ wrote  }
{  (Tools\Verifica\255\Build-Harness-Missile.ps1: the real bodies of           }
{  idAI::LaunchProjectile, GetAimDir, CreateProjectile, GetMuzzle,             }
{  TriggerWeaponEffects, Event_LaunchMissile, PredictTrajectory,               }
{  TestTrajectory, Ballistics and of the projectile block of idAI::Spawn       }
{  against traced fakes; for the melee TD3AIMelee and the real TestMelee,      }
{  AttackMelee, DirectDamage, DamageFeedback, Event_MeleeAttackToJoint).       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MissileParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameMissileParity = class
  public
    [Test]
    [TestCase('LancioLungoLaVista', 'launch_view')]
    [TestCase('LancioVersoUnBersaglioConLaTraiettoria', 'launch_target')]
    [TestCase('LaunchMissileDegliScript', 'missile')]
    [TestCase('IlNemicoDoveEStatoVistoEIlColpoDalGiunto', 'enemy')]
    [TestCase('IlColpoDallAnimazioneEIlRaggioOltreIlNemico', 'canhitanim')]
    [TestCase('IlCorpoACorpoIlTiroSalvatoreEIlDannoDiretto', 'melee')]
    [TestCase('UnGiuntoSconosciutoDelCorpoACorpoEUnErrore', 'meleejoint_error')]
    procedure LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
  end;

implementation

uses
  System.Classes, DelphiDoom.D3Game.Missile.Intf, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Game.MissileScenario;

procedure TTestD3GameMissileParity.LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
var
  LScenario, LGolden: TStringList;
  LRunner: TD3MissileScenarioRunner;
  LReference: ID3ShotWorld;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'missile\scenarios\' + AScenario + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'missile\golden\' + AScenario + '.golden.txt'));
  LRunner := TD3MissileScenarioRunner.Create;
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
  TDUnitX.RegisterTestFixture(TTestD3GameMissileParity);

end.

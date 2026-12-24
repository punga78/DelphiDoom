{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the bodies that the push     }
{  moves against the C++ of Doom 3                                             }
{                                                                              }
{  Every scenario of Tests\Data\D3Game\pushbody runs on TD3PhysicsRigidBody    }
{  and TD3PhysicsMonster (TD3PushBodyScenarioRunner) and must give the golden  }
{  that the REAL idPhysics_RigidBody and idPhysics_Monster wrote               }
{  (Tools\Verifica\255\Build-Harness-PushBody.ps1), line by line.              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PushBodyParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePushBodyParity = class
  strict private
    FRig: TD3MapRig;
  public
    /// <summary>Loads the room of the map rig with the entity the bodies move</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    [TestCase('CorpoRigidoSalvataggioTraslazioneRotazioneSpintaEPadre', 'rigid')]
    [TestCase('FisicaDeiMostriSalvataggioTraslazioneRotazioneSpintaImpulsoEPadre', 'monster')]
    [TestCase('FiguraArticolataSalvataggioTraslazioneRotazioneSpintaGiuntiEClip', 'af')]
    procedure LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.D3Game.Entity, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Golden, DelphiDoom.Tests.D3Game.PushBodyScenario;

const
  SMapName = 'pushbody';
  SNoScript = 'void main() {}'#10;
  SBodyName = 'pushed';

procedure TTestD3GamePushBodyParity.Setup;
begin
  FRig := TD3MapRig.Create;
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "func_static"'#10'"name" "' + SBodyName + '"'#10'"origin" "0 200 40"'#10'}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
end;

procedure TTestD3GamePushBodyParity.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GamePushBodyParity.LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
var
  LScenario, LGolden: TStringList;
  LRunner: TD3PushBodyScenarioRunner;
  LSelf: TD3Entity;
begin
  LSelf := FRig.Game.FindEntity(SBodyName);
  Assert.IsNotNull(LSelf, SBodyName);
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'pushbody\scenarios\' + AScenario + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'pushbody\golden\' + AScenario + '.golden.txt'));
  LRunner := TD3PushBodyScenarioRunner.Create(FRig.Game, FRig.Collision, LSelf);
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
  TDUnitX.RegisterTestFixture(TTestD3GamePushBodyParity);

end.

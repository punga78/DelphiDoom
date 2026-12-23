{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the geometric push against   }
{  the C++ of Doom 3                                                           }
{                                                                              }
{  Every scenario of Tests\Data\D3Game\push runs on TD3Push with the fakes of  }
{  TD3PushScenarioRunner and must give the golden that the REAL idPush wrote   }
{  (Tools\Verifica\255\Build-Harness-Push.ps1), line by line.                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PushParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePushParity = class
  public
    [Test]
    [TestCase('TraslazioneSpintaBloccataSchiacciataEClip', 'translate')]
    [TestCase('RotazioneSpintaVistaEAsseRiportatoDritto', 'rotate')]
    [TestCase('ClipPushTraslazionePoiRotazione', 'clippush')]
    procedure LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
  end;

implementation

uses
  System.Classes, DelphiDoom.D3Game.Push.Intf, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Game.PushScenario;

procedure TTestD3GamePushParity.LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
var
  LScenario, LGolden: TStringList;
  LRunner: TD3PushScenarioRunner;
  LReference: ID3PushWorld;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'push\scenarios\' + AScenario + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'push\golden\' + AScenario + '.golden.txt'));
  LRunner := TD3PushScenarioRunner.Create;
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
  TDUnitX.RegisterTestFixture(TTestD3GamePushParity);

end.

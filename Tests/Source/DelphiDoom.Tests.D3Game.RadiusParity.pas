{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - parity of the damage and of  }
{  the splash damage with the real C++ (idEntity::Damage, idActor::Damage and  }
{  Pain, idAFAttachment::Damage, idGameLocal::RadiusDamage, RadiusPush,        }
{  idEntity::CanDamage)                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.RadiusParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   Every scenario of Tests\Data\D3Game\radius\scenarios runs on the Delphi classes and must write the golden file
  ///   that the real C++ wrote (Tools\Verifica\255\Build-Harness-Radius.ps1: the real Clip.cpp, the real collision model
  ///   manager and the real bodies of the damage). Every line, floats included, is compared bit for bit.
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameRadiusParity = class
  public
    [Test]
    [TestCase('DannoDiretto', 'damage')]
    [TestCase('DannoAdArea', 'radius')]
    [TestCase('GruppiDiDanno', 'groups')]
    procedure LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Local,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.D3Game.WorldRig, DelphiDoom.Tests.D3Game.ClipRig,
  DelphiDoom.Tests.D3Game.RadiusScenario;

procedure TTestD3GameRadiusParity.LoScenarioDovrebbeDareLeRigheDelC(const AScenario: string);
var
  LWorld: TD3ClipWorld;
  LRig: TD3WorldRig;
  LRunner: TD3RadiusScenarioRunner;
  LScenario, LGolden: TStringList;
  LTraceFolder: string;
  LSink: TProc<string>;
  LIndex: Integer;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'radius\scenarios\' + AScenario + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile('D3Game', 'radius\golden\' + AScenario + '.golden.txt'));
  LWorld := TD3ClipWorld.Create;
  LRig := nil;
  try
    LRig := TD3WorldRig.Create(LWorld.Clip, nil, nil,
      procedure(AClasses: TD3ClassSystem; AGame: TD3GameLocal)
      begin
        LSink :=
          procedure(AText: string)
          begin
            LRig.World.Line(AText);
          end;
        TD3RadiusScenarioRunner.DeclareClasses(AClasses, AGame,
          procedure(AText: string)
          begin
            LSink(AText);
          end);
      end);
    LRunner := TD3RadiusScenarioRunner.Create(LWorld, LRig);
    try
      LRunner.Run(LScenario);
      // DD_D3GAME_TRACE=<folder>: keeps the whole trace of the run, to compare it with the golden by hand
      LTraceFolder := GetEnvironmentVariable('DD_D3GAME_TRACE');
      if LTraceFolder <> '' then
        LRig.World.Trace.SaveToFile(IncludeTrailingPathDelimiter(LTraceFolder) + AScenario + '.radius.trace.txt');
      for LIndex := 0 to LGolden.Count - 1 do
      begin
        Assert.IsTrue(LIndex < LRig.World.Trace.Count, Format('line %d: missing "%s"', [LIndex + 1, LGolden[LIndex]]));
        Assert.AreEqual<string>(LGolden[LIndex], LRig.World.Trace[LIndex], Format('line %d', [LIndex + 1]));
      end;
      Assert.AreEqual<Integer>(LGolden.Count, LRig.World.Trace.Count, 'number of lines');
    finally
      LRunner.Free;
    end;
  finally
    LRig.Free;
    LWorld.Free;
    LGolden.Free;
    LScenario.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameRadiusParity);

end.

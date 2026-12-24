{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - parity of the hud with the   }
{  real C++                                                                    }
{                                                                              }
{  The golden files were written by the real hud part of idPlayer, compiled by }
{  Tools\Verifica\255\Build-Harness-Hud.ps1 (Tests\Data\D3Game\hud).           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerHudParity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   Every scenario of Tests\Data\D3Game\hud\scenarios run by TD3PlayerHud gives the lines the real C++ wrote,
  ///   line by line, with no tolerance
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlayerHudParity = class
  public
    [Test]
    [TestCase('stats', 'stats')]
    [TestCase('pickups', 'pickups')]
    [TestCase('events', 'events')]
    procedure DovrebbeDareLeRigheDelCpp(const AName: string);
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, DelphiDoom.Tests.D3Game.PlayerHudScenario;

const
  DATA_PATH = '..\..\..\..\Tests\Data\D3Game\hud';

function DataFolder: string;
begin
  Result := TPath.GetFullPath(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)), DATA_PATH));
end;

procedure TTestD3GamePlayerHudParity.DovrebbeDareLeRigheDelCpp(const AName: string);
var
  LExpected, LActual: TStringList;
  LRunner: TD3PlayerHudScenarioRunner;
  LIndex: Integer;
begin
  LExpected := TStringList.Create;
  LActual := TStringList.Create;
  try
    LExpected.LoadFromFile(TPath.Combine(DataFolder, 'golden\' + AName + '.golden.txt'));
    LRunner := TD3PlayerHudScenarioRunner.Create;
    try
      LRunner.Run(TPath.Combine(DataFolder, 'scenarios\' + AName + '.scn'), LActual);
    finally
      LRunner.Free;
    end;
    for LIndex := 0 to LExpected.Count - 1 do
    begin
      Assert.IsTrue(LIndex < LActual.Count, Format('riga %d mancante: %s', [LIndex + 1, LExpected[LIndex]]));
      Assert.AreEqual(LExpected[LIndex], LActual[LIndex], Format('riga %d', [LIndex + 1]));
    end;
    Assert.AreEqual(LExpected.Count, LActual.Count, 'numero di righe');
    System.Writeln(Format('%s: %d righe uguali', [AName, LExpected.Count]));
  finally
    LActual.Free;
    LExpected.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlayerHudParity);

end.

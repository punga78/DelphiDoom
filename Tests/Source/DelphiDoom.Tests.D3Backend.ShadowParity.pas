{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the shadows against the original  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ShadowParity;

{$I DelphiDoom.D3Backend.inc}

// The golden files are the calls that the REAL RB_ARB2_DrawInteractions, RB_StencilShadowPass, RB_T_Shadow,
// RB_RenderDrawSurfChainWithFunction and R_Create*ShadowCache make on the same scenarios:
// Tools\Verifica\255\Build-Harness-StencilShadow.ps1 compiles them with bcc32c and qgl* stubs that write the lines of
// TGlCallEncoder (with the hashes of the shadow vertices of every glDrawElements and of the light origin).

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendShadowParity = class(TObject)
  public
    [Test]
    [TestCase('scelta dei tappi e del precarico', 'external')]
    [TestCase('spazi, catena e trucchi della profondita', 'spaces')]
    [TestCase('stencil, limiti di profondita e cvar', 'stencil')]
    [TestCase('ombre visibili per il debug', 'show')]
    [TestCase('ciclo delle luci', 'lights')]
    procedure DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
    [Test]
    procedure DovrebbeIgnorareIlDoppioStencilComeLOriginale;
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Backend.ShadowScenario;

const
  DATA_AREA = 'D3Backend\shadow';

function RunScenario(const AName: string): TStringList;
var
  LScenario: TStringList;
  LRunner: TTestD3BackendShadowScenario;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'scenarios\' + AName + '.scn'));
  Result := TStringList.Create;
  LRunner := TTestD3BackendShadowScenario.Create(Result);
  try
    LRunner.ExecuteScenario(LScenario);
  finally
    LRunner.Free;
    LScenario.Free;
  end;
end;

{ TTestD3BackendShadowParity }

procedure TTestD3BackendShadowParity.DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
var
  LGolden: TStringList;
  LActual: TStringList;
begin
  LGolden := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'golden\' + AName + '.golden.txt'));
  LActual := RunScenario(AName);
  try
    TTestGolden.AssertSameLines(LGolden, LActual);
  finally
    LActual.Free;
    LGolden.Free;
  end;
end;

procedure TTestD3BackendShadowParity.DovrebbeIgnorareIlDoppioStencilComeLOriginale;
const
  // r_useTwoSidedStencil 0 is the sixth draw of stencil.scn, 1 the seventh
  TWO_SIDED_OFF_DRAW = 5;
var
  LGolden: TStringList;
  LDraws: TArray<Integer>;
  LIndex: Integer;
  LFirst, LSecond, LNext: Integer;
begin
  // the golden of the real code has the same lines for the two draws: RB_T_Shadow never reads the cvar
  LGolden := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'golden\stencil.golden.txt'));
  try
    LDraws := nil;
    for LIndex := 0 to LGolden.Count - 1 do
      if LGolden[LIndex] = '> draw' then
        LDraws := LDraws + [LIndex];
    Assert.IsTrue(Length(LDraws) > TWO_SIDED_OFF_DRAW + 2, 'disegni del doppio stencil non trovati');
    LFirst := LDraws[TWO_SIDED_OFF_DRAW];
    LSecond := LDraws[TWO_SIDED_OFF_DRAW + 1];
    LNext := LDraws[TWO_SIDED_OFF_DRAW + 2];
    Assert.AreEqual(LSecond - LFirst, LNext - LSecond, 'righe dei due disegni');
    for LIndex := 1 to LSecond - LFirst - 1 do
      Assert.AreEqual(LGolden[LFirst + LIndex], LGolden[LSecond + LIndex], Format('riga %d', [LIndex]));
  finally
    LGolden.Free;
  end;
end;

end.

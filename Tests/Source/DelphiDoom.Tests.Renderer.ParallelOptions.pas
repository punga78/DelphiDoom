{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the renderer library - option of the parallel work of  }
{  the software renderer                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Renderer.ParallelOptions;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   TRendererParallelOptions: the number of threads of -renderparallel (issue #269)
  /// </summary>
  [TestFixture]
  [Category('renderer')]
  TTestRendererParallelOptions = class(TObject)
  public
    [Test]
    [TestCase('due', '2,2')]
    [TestCase('quattro', '4,4')]
    [TestCase('otto', '8,8')]
    [TestCase('sedici', '16,16')]
    [TestCase('con spazi', ' 6 ,6')]
    procedure DovrebbeLeggereUnNumeroValido(const AText: string; const AExpected: Integer);
    [Test]
    [TestCase('diciassette', '17')]
    [TestCase('mille', '1000')]
    [TestCase('nove cifre', '999999999')]
    procedure DovrebbeLimitareAlMassimo(const AText: string);
    [Test]
    [TestCase('vuoto', '')]
    [TestCase('zero', '0')]
    [TestCase('uno', '1')]
    [TestCase('negativo', '-4')]
    [TestCase('esadecimale', '$10')]
    [TestCase('parola', 'quattro')]
    [TestCase('decimale', '4.5')]
    [TestCase('dieci cifre', '1000000000')]
    [TestCase('opzione dopo', '-nosound')]
    procedure DovrebbeRifiutareUnTestoNonValido(const AText: string);
  end;

implementation

uses
  DelphiDoom.Renderer.ParallelOptions;

//==============================================================================
//
// TTestRendererParallelOptions.DovrebbeLeggereUnNumeroValido
//
//==============================================================================
procedure TTestRendererParallelOptions.DovrebbeLeggereUnNumeroValido(const AText: string; const AExpected: Integer);
var
  LCount: Integer;
begin
  Assert.IsTrue(TRendererParallelOptions.TryParseThreadCount(AText, LCount));
  Assert.AreEqual(AExpected, LCount);
end;

//==============================================================================
//
// TTestRendererParallelOptions.DovrebbeLimitareAlMassimo
//
//==============================================================================
procedure TTestRendererParallelOptions.DovrebbeLimitareAlMassimo(const AText: string);
var
  LCount: Integer;
begin
  Assert.IsTrue(TRendererParallelOptions.TryParseThreadCount(AText, LCount));
  Assert.AreEqual(TRendererParallelOptions.MaxThreadCount, LCount);
end;

//==============================================================================
//
// TTestRendererParallelOptions.DovrebbeRifiutareUnTestoNonValido
//
//==============================================================================
procedure TTestRendererParallelOptions.DovrebbeRifiutareUnTestoNonValido(const AText: string);
var
  LCount: Integer;
begin
  LCount := 99;
  Assert.IsFalse(TRendererParallelOptions.TryParseThreadCount(AText, LCount));
  Assert.AreEqual(0, LCount);
end;

end.

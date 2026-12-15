{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - the names of the .map file          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.AppMapSymbols;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.War.App.MapSymbols;

type
  [TestFixture]
  [Category('war')]
  TTestWarMapSymbols = class(TObject)
  strict private
    FSymbols: TWarMapSymbols;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLeggereSoloIPubbliciDelSegmentoDelCodice;
    [Test]
    procedure DovrebbeTrovareLaRoutineCheContieneLIndirizzo;
    [Test]
    procedure DovrebbeNonTrovareNullaPrimaDelPrimoPubblico;
    [Test]
    procedure DovrebbeEssereVuotoSenzaLaSezioneDeiPubblici;
  end;

/// <summary>The lines of a small .map file: two sections of publics, three publics of the code</summary>
function SampleMapLines: TArray<string>;

implementation

const
  MAP_LINES: array[0..12] of string = (
    ' Start         Length     Name                   Class',
    ' 0001:00401000 001B97E4H .text                   CODE',
    '',
    '  Address             Publics by Name',
    ' 0001:00000100       Wrong.ByName',
    '',
    '  Address             Publics by Value',
    '',
    ' 0001:00000724       System..TObject',
    ' 0001:00163CAC       DelphiDoom.War.Path.FlowField.TWarFlowField.Sample',
    ' 0003:00000010       DelphiDoom.War.Data.NotCode',
    ' 0001:00001000       System.Move',
    'Bound resource files');

function SampleMapLines: TArray<string>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(MAP_LINES));
  for LIndex := 0 to High(MAP_LINES) do
    Result[LIndex] := MAP_LINES[LIndex];
end;

{ TTestWarMapSymbols }

procedure TTestWarMapSymbols.Setup;
begin
  FSymbols := TWarMapSymbols.Create;
end;

procedure TTestWarMapSymbols.TearDown;
begin
  FSymbols.Free;
end;

procedure TTestWarMapSymbols.DovrebbeLeggereSoloIPubbliciDelSegmentoDelCodice;
begin
  FSymbols.Load(SampleMapLines);
  Assert.AreEqual(3, FSymbols.Count);
end;

procedure TTestWarMapSymbols.DovrebbeTrovareLaRoutineCheContieneLIndirizzo;
var
  LName: string;
  LDisplacement: NativeUInt;
begin
  FSymbols.Load(SampleMapLines);
  Assert.IsTrue(FSymbols.TryResolve($163D28, LName, LDisplacement));
  Assert.AreEqual('DelphiDoom.War.Path.FlowField.TWarFlowField.Sample', LName);
  Assert.AreEqual<NativeUInt>($7C, LDisplacement);
  Assert.IsTrue(FSymbols.TryResolve($1000, LName, LDisplacement));
  Assert.AreEqual('System.Move', LName);
  Assert.AreEqual<NativeUInt>(0, LDisplacement);
  Assert.IsTrue(FSymbols.TryResolve($FFF, LName, LDisplacement));
  Assert.AreEqual('System..TObject', LName);
end;

procedure TTestWarMapSymbols.DovrebbeNonTrovareNullaPrimaDelPrimoPubblico;
var
  LName: string;
  LDisplacement: NativeUInt;
begin
  FSymbols.Load(SampleMapLines);
  Assert.IsFalse(FSymbols.TryResolve($100, LName, LDisplacement));
  Assert.AreEqual('', LName);
end;

procedure TTestWarMapSymbols.DovrebbeEssereVuotoSenzaLaSezioneDeiPubblici;
var
  LName: string;
  LDisplacement: NativeUInt;
begin
  FSymbols.Load(TArray<string>.Create(' 0001:00000724       System..TObject'));
  Assert.AreEqual(0, FSymbols.Count);
  Assert.IsFalse(FSymbols.TryResolve($800, LName, LDisplacement));
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the TableExport library - the DDTABLES text            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.TableExport.DataFormat;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('tableexport')]
  TTestTableExportDataFormat = class(TObject)
  public
    [Test]
    procedure TestDovrebbeTogliereIlPrefissoDaiNomiDelleColonne;
    [Test]
    procedure TestDovrebbeCodificareTabACapoEBarraRovescia;
    [Test]
    procedure TestDovrebbeRileggereOgniCarattereCodificato;
    [Test]
    procedure TestDovrebbeRifiutareUnaSequenzaSconosciuta;
    [Test]
    procedure TestDovrebbeRifiutareUnaBarraRovesciaInFondo;
    [Test]
    procedure TestDovrebbeTenereICampiVuotiNelDividere;
    [Test]
    procedure TestDovrebbeScrivereIBooleaniComeUnoEZero;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.TableExport.Types, DelphiDoom.TableExport.DataFormat;

{ TTestTableExportDataFormat }

procedure TTestTableExportDataFormat.TestDovrebbeTogliereIlPrefissoDaiNomiDelleColonne;
begin
  Assert.AreEqual('SpawnState', TExportDataFormat.ThingFieldName(tfSpawnState));
  Assert.AreEqual('MeleeThreshold', TExportDataFormat.ThingFieldName(tfMeleeThreshold));
  Assert.AreEqual('HitObituary', TExportDataFormat.ThingTextName(ttHitObituary));
  Assert.AreEqual('NextState', TExportDataFormat.StateFieldName(sfNextState));
  Assert.AreEqual('Mbf21Bits', TExportDataFormat.StateFieldName(sfMbf21Bits));
end;

procedure TTestTableExportDataFormat.TestDovrebbeCodificareTabACapoEBarraRovescia;
begin
  Assert.AreEqual('a\tb\nc\rd\\e', TExportDataFormat.Encode('a'#9'b'#10'c'#13'd\e'));
  Assert.AreEqual('', TExportDataFormat.Encode(''));
end;

procedure TTestTableExportDataFormat.TestDovrebbeRileggereOgniCarattereCodificato;
var
  LText: string;
  LValue: string;
  LCode: Integer;
begin
  LText := '';
  for LCode := 1 to 400 do
    LText := LText + Char(LCode);
  Assert.IsTrue(TExportDataFormat.TryDecode(TExportDataFormat.Encode(LText), LValue));
  Assert.AreEqual(LText, LValue);
  Assert.IsFalse(TExportDataFormat.Encode(LText).Contains(#9));
  Assert.IsFalse(TExportDataFormat.Encode(LText).Contains(#10));
end;

procedure TTestTableExportDataFormat.TestDovrebbeRifiutareUnaSequenzaSconosciuta;
var
  LValue: string;
begin
  Assert.IsFalse(TExportDataFormat.TryDecode('a\xb', LValue));
end;

procedure TTestTableExportDataFormat.TestDovrebbeRifiutareUnaBarraRovesciaInFondo;
var
  LValue: string;
begin
  Assert.IsFalse(TExportDataFormat.TryDecode('abc\', LValue));
end;

procedure TTestTableExportDataFormat.TestDovrebbeTenereICampiVuotiNelDividere;
var
  LFields: TArray<string>;
begin
  LFields := TExportDataFormat.SplitFields(#9'a'#9#9'b'#9);
  Assert.AreEqual(5, Integer(Length(LFields)));
  Assert.AreEqual('', LFields[0]);
  Assert.AreEqual('a', LFields[1]);
  Assert.AreEqual('', LFields[2]);
  Assert.AreEqual('b', LFields[3]);
  Assert.AreEqual('', LFields[4]);
  Assert.AreEqual(1, Integer(Length(TExportDataFormat.SplitFields(''))));
end;

procedure TTestTableExportDataFormat.TestDovrebbeScrivereIBooleaniComeUnoEZero;
begin
  Assert.AreEqual('1', TExportDataFormat.BooleanText(True));
  Assert.AreEqual('0', TExportDataFormat.BooleanText(False));
end;

end.

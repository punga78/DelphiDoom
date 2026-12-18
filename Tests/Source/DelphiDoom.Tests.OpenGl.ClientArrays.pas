{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the OpenGL call recorder - the client arrays           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.OpenGl.ClientArrays;

{$I DelphiDoom.OpenGl.Recorder.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.OpenGl.Recorder.ClientArrays;

type
  [TestFixture]
  [Category('opengl')]
  TTestOpenGlClientArrays = class(TObject)
  strict private
    FArrays: TGlClientArrays;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareVuotoSeLArrayNonEAbilitato;
    [Test]
    procedure DovrebbeDareSconosciutoSeNonCEUnPuntatore;
    [Test]
    procedure DovrebbeDareSconosciutoSeIlTipoNonEUnoDiOpenGl;
    [Test]
    procedure DovrebbeFareLImpronteDeiSoliElementiDisegnati;
    [Test]
    procedure DovrebbeSaltareIlPaddingTraGliElementi;
    [Test]
    procedure DovrebbeUsareLaDimensioneDellElementoSeLoStrideEZero;
    [Test]
    procedure DovrebbePartireDalPrimoElementoIndicato;
    [Test]
    procedure DovrebbeTenereSeparatiVerticiECoordinateDiTexture;
    [Test]
    procedure DovrebbeSpegnereUnArrayConDisableClientState;
    [Test]
    procedure DovrebbeIgnorareUnaCapacitaNonSeguita;
    [Test]
    procedure DovrebbeDareSconosciutoSeIlConteggioENegativo;
    [Test]
    procedure DovrebbeDescrivereGliArrayAbilitatiNellOrdineConColoreENormale;
    [Test]
    procedure DovrebbeDescrivereGliElementiDiUnaListaDiIndici;
    [Test]
    procedure DovrebbeIgnorareUnAttributoOUnaUnitaFuoriIntervallo;
  end;

implementation

uses
  DelphiDoom.OpenGl.Recorder.Fnv, DelphiDoom.OpenGl.Recorder.Types;

const
  GL_FLOAT = $1406;

{ TTestOpenGlClientArrays }

procedure TTestOpenGlClientArrays.Setup;
begin
  FArrays := TGlClientArrays.Create;
end;

procedure TTestOpenGlClientArrays.TearDown;
begin
  FArrays.Free;
end;

procedure TTestOpenGlClientArrays.DovrebbeDareVuotoSeLArrayNonEAbilitato;
var
  LData: array[0..5] of Single;
begin
  FArrays.SetPointer(cakVertex, 3, GL_FLOAT, 0, @LData[0]);
  Assert.AreEqual('', FArrays.Describe(cakVertex, 0, 2));
end;

procedure TTestOpenGlClientArrays.DovrebbeDareSconosciutoSeNonCEUnPuntatore;
begin
  FArrays.SetCapability(GLR_VERTEX_ARRAY, True);
  Assert.AreEqual('unknown', FArrays.Describe(cakVertex, 0, 2));
end;

procedure TTestOpenGlClientArrays.DovrebbeDareSconosciutoSeIlTipoNonEUnoDiOpenGl;
var
  LData: array[0..5] of Single;
begin
  FArrays.SetCapability(GLR_VERTEX_ARRAY, True);
  FArrays.SetPointer(cakVertex, 3, $8033, 0, @LData[0]);
  Assert.AreEqual('unknown', FArrays.Describe(cakVertex, 0, 2));
end;

procedure TTestOpenGlClientArrays.DovrebbeFareLImpronteDeiSoliElementiDisegnati;
var
  LData: array[0..8] of Single;
  LIndex: Integer;
  LExpected: string;
begin
  for LIndex := 0 to 8 do
    LData[LIndex] := LIndex;
  FArrays.SetCapability(GLR_VERTEX_ARRAY, True);
  FArrays.SetPointer(cakVertex, 3, GL_FLOAT, 0, @LData[0]);
  // due elementi di 12 byte: i primi sei Single
  LExpected := 'h:' + TGlFnv.ToHex(TGlFnv.UpdateBuffer(TGlFnv.Start, @LData[0], 24)) + '/24';
  Assert.AreEqual(LExpected, FArrays.Describe(cakVertex, 0, 2));
end;

procedure TTestOpenGlClientArrays.DovrebbeSaltareIlPaddingTraGliElementi;
var
  LFirst: array[0..7] of Single;
  LSecond: array[0..7] of Single;
  LIndex: Integer;
  LOne: string;
begin
  // due elementi con stride 16 e 3 float: il quarto float di ogni elemento e padding
  for LIndex := 0 to 7 do
  begin
    LFirst[LIndex] := LIndex;
    LSecond[LIndex] := LIndex;
  end;
  LFirst[3] := 111;
  LSecond[3] := 222;
  LFirst[7] := 333;
  LSecond[7] := 444;
  FArrays.SetCapability(GLR_VERTEX_ARRAY, True);
  FArrays.SetPointer(cakVertex, 3, GL_FLOAT, 16, @LFirst[0]);
  LOne := FArrays.Describe(cakVertex, 0, 2);
  FArrays.SetPointer(cakVertex, 3, GL_FLOAT, 16, @LSecond[0]);
  Assert.AreEqual(LOne, FArrays.Describe(cakVertex, 0, 2));
  Assert.IsTrue(LOne.EndsWith('/24'));
end;

procedure TTestOpenGlClientArrays.DovrebbeUsareLaDimensioneDellElementoSeLoStrideEZero;
var
  LData: array[0..5] of Single;
  LWithStride: string;
begin
  FillChar(LData, SizeOf(LData), 1);
  FArrays.SetCapability(GLR_VERTEX_ARRAY, True);
  FArrays.SetPointer(cakVertex, 3, GL_FLOAT, 0, @LData[0]);
  LWithStride := FArrays.Describe(cakVertex, 0, 2);
  FArrays.SetPointer(cakVertex, 3, GL_FLOAT, 12, @LData[0]);
  Assert.AreEqual(LWithStride, FArrays.Describe(cakVertex, 0, 2));
end;

procedure TTestOpenGlClientArrays.DovrebbePartireDalPrimoElementoIndicato;
var
  LData: array[0..8] of Single;
  LIndex: Integer;
  LExpected: string;
begin
  for LIndex := 0 to 8 do
    LData[LIndex] := LIndex;
  FArrays.SetCapability(GLR_VERTEX_ARRAY, True);
  FArrays.SetPointer(cakVertex, 3, GL_FLOAT, 0, @LData[0]);
  // l'ultimo elemento: gli ultimi tre Single
  LExpected := 'h:' + TGlFnv.ToHex(TGlFnv.UpdateBuffer(TGlFnv.Start, @LData[6], 12)) + '/12';
  Assert.AreEqual(LExpected, FArrays.Describe(cakVertex, 2, 1));
end;

procedure TTestOpenGlClientArrays.DovrebbeTenereSeparatiVerticiECoordinateDiTexture;
var
  LVertices: array[0..5] of Single;
  LCoordinates: array[0..3] of Single;
begin
  FillChar(LVertices, SizeOf(LVertices), 1);
  FillChar(LCoordinates, SizeOf(LCoordinates), 2);
  FArrays.SetCapability(GLR_VERTEX_ARRAY, True);
  FArrays.SetCapability(GLR_TEXTURE_COORD_ARRAY, True);
  FArrays.SetPointer(cakVertex, 3, GL_FLOAT, 0, @LVertices[0]);
  FArrays.SetPointer(cakTexCoord, 2, GL_FLOAT, 0, @LCoordinates[0]);
  Assert.IsTrue(FArrays.Describe(cakVertex, 0, 2).EndsWith('/24'));
  Assert.IsTrue(FArrays.Describe(cakTexCoord, 0, 2).EndsWith('/16'));
end;

procedure TTestOpenGlClientArrays.DovrebbeSpegnereUnArrayConDisableClientState;
var
  LData: array[0..5] of Single;
begin
  FillChar(LData, SizeOf(LData), 1);
  FArrays.SetPointer(cakVertex, 3, GL_FLOAT, 0, @LData[0]);
  FArrays.SetCapability(GLR_VERTEX_ARRAY, True);
  FArrays.SetCapability(GLR_VERTEX_ARRAY, False);
  Assert.AreEqual('', FArrays.Describe(cakVertex, 0, 2));
end;

procedure TTestOpenGlClientArrays.DovrebbeIgnorareUnaCapacitaNonSeguita;
var
  LData: array[0..5] of Single;
begin
  FillChar(LData, SizeOf(LData), 1);
  FArrays.SetPointer(cakVertex, 3, GL_FLOAT, 0, @LData[0]);
  FArrays.SetCapability($8077, True);  // GL_INDEX_ARRAY
  Assert.AreEqual('', FArrays.Describe(cakVertex, 0, 2));
end;

procedure TTestOpenGlClientArrays.DovrebbeDareSconosciutoSeIlConteggioENegativo;
var
  LData: array[0..5] of Single;
begin
  FillChar(LData, SizeOf(LData), 1);
  FArrays.SetPointer(cakVertex, 3, GL_FLOAT, 0, @LData[0]);
  FArrays.SetCapability(GLR_VERTEX_ARRAY, True);
  Assert.AreEqual('unknown', FArrays.Describe(cakVertex, 0, -1));
end;

procedure TTestOpenGlClientArrays.DovrebbeDescrivereGliArrayAbilitatiNellOrdineConColoreENormale;
var
  LVertices, LNormals: array[0..5] of Single;
  LColors: array[0..7] of Byte;
  LResult: TArray<string>;
begin
  FillChar(LVertices, SizeOf(LVertices), 1);
  FillChar(LNormals, SizeOf(LNormals), 2);
  FillChar(LColors, SizeOf(LColors), 3);
  FArrays.SetPointer(cakNormal, 3, GL_FLOAT, 0, @LNormals[0]);
  FArrays.SetPointer(cakColor, 4, $1401, 0, @LColors[0]);
  FArrays.SetPointer(cakVertex, 3, GL_FLOAT, 0, @LVertices[0]);
  FArrays.SetCapability(GLR_NORMAL_ARRAY, True);
  FArrays.SetCapability(GLR_COLOR_ARRAY, True);
  FArrays.SetCapability(GLR_VERTEX_ARRAY, True);
  LResult := FArrays.DescribeEnabled(0, 2);
  Assert.AreEqual<Integer>(3, Length(LResult));
  Assert.IsTrue(LResult[0].StartsWith('vertex=h:'), LResult[0]);
  Assert.IsTrue(LResult[1].StartsWith('color=h:') and LResult[1].EndsWith('/8'), LResult[1]);
  Assert.IsTrue(LResult[2].StartsWith('normal=h:') and LResult[2].EndsWith('/24'), LResult[2]);
end;

procedure TTestOpenGlClientArrays.DovrebbeDescrivereGliElementiDiUnaListaDiIndici;
var
  LVertices: array[0..8] of Single;
  LIndex: Integer;
begin
  for LIndex := 0 to 8 do
    LVertices[LIndex] := LIndex;
  FArrays.SetPointer(cakVertex, 3, GL_FLOAT, 0, @LVertices[0]);
  FArrays.SetCapability(GLR_VERTEX_ARRAY, True);
  // the element 2 alone is the last three floats
  Assert.AreEqual('vertex=h:' + TGlFnv.ToHex(TGlFnv.UpdateBuffer(TGlFnv.Start, @LVertices[6], 12)) + '/12',
    FArrays.DescribeEnabledIndexed([2])[0]);
  Assert.AreEqual('vertex=unknown', FArrays.DescribeEnabledIndexed([-1])[0]);
end;

procedure TTestOpenGlClientArrays.DovrebbeIgnorareUnAttributoOUnaUnitaFuoriIntervallo;
var
  LData: array[0..3] of Single;
begin
  FillChar(LData, SizeOf(LData), 1);
  FArrays.SetAttribPointer(GLR_VERTEX_ATTRIBS, 4, GL_FLOAT, 0, @LData[0]);
  FArrays.SetAttribEnabled(GLR_VERTEX_ATTRIBS, True);
  FArrays.SetClientActiveTexture(GLR_TEXTURE0 + GLR_CLIENT_TEXTURE_UNITS);
  FArrays.SetPointer(cakTexCoord, 2, GL_FLOAT, 0, @LData[0]);
  FArrays.SetCapability(GLR_TEXTURE_COORD_ARRAY, True);
  // the unit stayed 0
  Assert.AreEqual<Integer>(1, Length(FArrays.DescribeEnabled(0, 1)));
  Assert.IsTrue(FArrays.DescribeEnabled(0, 1)[0].StartsWith('texcoord=h:'));
end;

end.
{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library (phase R2) - the sink   }
{  of a GL context, the default state and the real GL without a context. No    }
{  window and no context is ever made                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.GlDispatch;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Q3Render.Backend.Gl, DelphiDoom.Tests.Q3Render.GlApiFake;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3GlDispatch = class
  strict private
    FApi: TQ3FakeGlApi;
    FApiKeeper: IInterface;
    FSink: IQ3GlSink;
    procedure DrawArrays(AFirstTexCoord, ASecondTexCoord, AColor: Cardinal);
    procedure AssertLines(const AExpected: array of string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeTradurreLeChiamateDiStato;
    [Test]
    procedure DovrebbeDareIPuntatoriAlMomentoDelDisegno;
    [Test]
    procedure DovrebbeTornareAllUnitaDiTexturaCheIlBackendCrede;
    [Test]
    procedure DovrebbeSpegnerePerUnDisegnoGliArrayAccesiSenzaDati;
    [Test]
    procedure DovrebbeLasciarCadereIPuntatoriSimboliciEIBlocchiDegliArray;
    [Test]
    procedure DovrebbeNonDisegnareZeroIndici;
    [Test]
    procedure DovrebbeRifiutareUnaChiamataSconosciuta;
    [Test]
    procedure DovrebbeRifiutareArgomentiDiAltroTipo;
    [Test]
    procedure DovrebbeRifiutareUnaMatriceCorta;
    [Test]
    procedure DovrebbeLasciareLoStatoDiGlSetDefaultState;
    [Test]
    procedure DovrebbeRifiutarsiSenzaUnContestoGl;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Backend.Gl.Api,
  DelphiDoom.Q3Render.Backend.Gl.DispatchSink, DelphiDoom.Q3Render.Backend.Gl.DefaultState,
  DelphiDoom.Q3Render.Backend.Gl.OpenGlApi;

function Block(AValue: Cardinal): TBytes;
begin
  // 64 bytes that start with the value, or no block for zero
  if AValue = 0 then
    Exit(nil);
  SetLength(Result, 64);
  PCardinal(@Result[0])^ := AValue;
end;

procedure TTestQ3GlDispatch.Setup;
begin
  FApi := TQ3FakeGlApi.Create;
  FApiKeeper := FApi;
  FSink := TQ3GlDispatchSink.Create(FApi);
end;

procedure TTestQ3GlDispatch.TearDown;
begin
  FSink := nil;
  FApiKeeper := nil;
end;

procedure TTestQ3GlDispatch.DrawArrays(AFirstTexCoord, ASecondTexCoord, AColor: Cardinal);
begin
  FSink.Call('glDrawElements', [TQ3GlArg.FromEnum(GL_TRIANGLES), TQ3GlArg.FromInt(3),
    TQ3GlArg.FromEnum(GL_UNSIGNED_INT), TQ3GlArg.FromBytes(Block($11)), TQ3GlArg.FromBytes(Block($22)),
    TQ3GlArg.FromBytes(Block(AFirstTexCoord)), TQ3GlArg.FromBytes(Block(ASecondTexCoord)),
    TQ3GlArg.FromBytes(Block(AColor))]);
end;

procedure TTestQ3GlDispatch.AssertLines(const AExpected: array of string);
var
  LIndex: Integer;
begin
  Assert.AreEqual<Integer>(Length(AExpected), FApi.Lines.Count, FApi.Lines.Text);
  for LIndex := 0 to High(AExpected) do
    Assert.AreEqual(AExpected[LIndex], FApi.Lines[LIndex], Format('call %d', [LIndex]));
end;

procedure TTestQ3GlDispatch.DovrebbeTradurreLeChiamateDiStato;
begin
  FSink.Call('glBindTexture', [TQ3GlArg.FromEnum(GL_TEXTURE_2D), TQ3GlArg.FromInt(7)]);
  FSink.Call('glAlphaFunc', [TQ3GlArg.FromEnum(GL_GEQUAL), TQ3GlArg.FromSingle(0.5)]);
  FSink.Call('glDepthMask', [TQ3GlArg.FromInt(0)]);
  FSink.Call('glDepthRange', [TQ3GlArg.FromDouble(0), TQ3GlArg.FromDouble(1)]);
  FSink.Call('glTexEnvf', [TQ3GlArg.FromEnum(GL_TEXTURE_ENV), TQ3GlArg.FromEnum(GL_TEXTURE_ENV_MODE),
    TQ3GlArg.FromSingle(GL_MODULATE)]);
  FSink.Call('glViewport', [TQ3GlArg.FromInt(1), TQ3GlArg.FromInt(2), TQ3GlArg.FromInt(640),
    TQ3GlArg.FromInt(480)]);
  FSink.Call('glFinish', []);
  AssertLines(['BindTexture 0DE1 7', 'AlphaFunc 0206 3F000000', 'DepthMask 0', 'DepthRange 00000000 3F800000',
    'TexEnv 2300 2200 46040000', 'Viewport 1 2 640 480', 'Finish']);
end;

procedure TTestQ3GlDispatch.DovrebbeDareIPuntatoriAlMomentoDelDisegno;
begin
  DrawArrays($33, 0, $55);
  // tightly packed: the stride is 0 whatever the symbolic pointer calls said
  AssertLines(['VertexPointer 3 1406 0 00000022', 'TexCoordPointer 2 1406 0 00000033',
    'ColorPointer 4 1401 0 00000055', 'DrawElements 0004 3 1405 00000011']);
end;

procedure TTestQ3GlDispatch.DovrebbeTornareAllUnitaDiTexturaCheIlBackendCrede;
begin
  FSink.Call('glClientActiveTextureARB', [TQ3GlArg.FromEnum(GL_TEXTURE1_ARB)]);
  DrawArrays($33, $44, 0);
  AssertLines(['ClientActiveTexture 84C1', 'VertexPointer 3 1406 0 00000022', 'ClientActiveTexture 84C0',
    'TexCoordPointer 2 1406 0 00000033', 'ClientActiveTexture 84C1', 'TexCoordPointer 2 1406 0 00000044',
    'DrawElements 0004 3 1405 00000011']);
end;

procedure TTestQ3GlDispatch.DovrebbeSpegnerePerUnDisegnoGliArrayAccesiSenzaDati;
begin
  FSink.Call('glEnableClientState', [TQ3GlArg.FromEnum(GL_COLOR_ARRAY)]);
  FSink.Call('glClientActiveTextureARB', [TQ3GlArg.FromEnum(GL_TEXTURE1_ARB)]);
  FSink.Call('glEnableClientState', [TQ3GlArg.FromEnum(GL_TEXTURE_COORD_ARRAY)]);
  FSink.Call('glClientActiveTextureARB', [TQ3GlArg.FromEnum(GL_TEXTURE0_ARB)]);
  FApi.Lines.Clear;
  DrawArrays($33, 0, 0);
  AssertLines(['VertexPointer 3 1406 0 00000022', 'TexCoordPointer 2 1406 0 00000033', 'ClientActiveTexture 84C1',
    'DisableClientState 8078', 'DisableClientState 8076', 'DrawElements 0004 3 1405 00000011',
    'EnableClientState 8076', 'EnableClientState 8078', 'ClientActiveTexture 84C0']);
end;

procedure TTestQ3GlDispatch.DovrebbeLasciarCadereIPuntatoriSimboliciEIBlocchiDegliArray;
begin
  FSink.Call('glVertexPointer', [TQ3GlArg.FromInt(3), TQ3GlArg.FromEnum(GL_FLOAT), TQ3GlArg.FromInt(16),
    TQ3GlArg.FromInt(1)]);
  FSink.Call('glColorPointer', [TQ3GlArg.FromInt(4), TQ3GlArg.FromEnum(GL_UNSIGNED_BYTE), TQ3GlArg.FromInt(0),
    TQ3GlArg.FromInt(6)]);
  FSink.Call('glTexCoordPointer', [TQ3GlArg.FromInt(2), TQ3GlArg.FromEnum(GL_FLOAT), TQ3GlArg.FromInt(0),
    TQ3GlArg.FromInt(4)]);
  FSink.Call('glLockArraysEXT', [TQ3GlArg.FromInt(0), TQ3GlArg.FromInt(3)]);
  FSink.Call('glUnlockArraysEXT', []);
  AssertLines([]);
end;

procedure TTestQ3GlDispatch.DovrebbeNonDisegnareZeroIndici;
begin
  FSink.Call('glDrawElements', [TQ3GlArg.FromEnum(GL_TRIANGLES), TQ3GlArg.FromInt(0),
    TQ3GlArg.FromEnum(GL_UNSIGNED_INT), TQ3GlArg.FromBytes(nil), TQ3GlArg.FromBytes(nil), TQ3GlArg.FromBytes(nil),
    TQ3GlArg.FromBytes(nil), TQ3GlArg.FromBytes(nil)]);
  AssertLines([]);
end;

procedure TTestQ3GlDispatch.DovrebbeRifiutareUnaChiamataSconosciuta;
begin
  Assert.WillRaise(
    procedure
    begin
      FSink.Call('glFrobnicate', []);
    end, EQ3RenderException);
end;

procedure TTestQ3GlDispatch.DovrebbeRifiutareArgomentiDiAltroTipo;
begin
  Assert.WillRaise(
    procedure
    begin
      // an integer where GL wants an enum
      FSink.Call('glEnable', [TQ3GlArg.FromInt(GL_BLEND)]);
    end, EQ3RenderException);
  Assert.WillRaise(
    procedure
    begin
      FSink.Call('glEnable', []);
    end, EQ3RenderException);
end;

procedure TTestQ3GlDispatch.DovrebbeRifiutareUnaMatriceCorta;
begin
  Assert.WillRaise(
    procedure
    begin
      FSink.Call('glLoadMatrixf', [TQ3GlArg.FromBytes(TBytes.Create(1, 2, 3, 4))]);
    end, EQ3RenderException);
end;

procedure TTestQ3GlDispatch.DovrebbeLasciareLoStatoDiGlSetDefaultState;
begin
  TQ3GlDefaultState.Apply(FApi);
  AssertLines(['ClearDepth 3F800000', 'CullFace 0404', 'Color4 3F800000 3F800000 3F800000 3F800000',
    'ActiveTexture 84C1', 'ClientActiveTexture 84C1', 'TexEnv 2300 2200 46040000', 'Disable 0DE1',
    'ActiveTexture 84C0', 'ClientActiveTexture 84C0', 'Enable 0DE1', 'TexEnv 2300 2200 46040000',
    'ShadeModel 1D01', 'DepthFunc 0203', 'EnableClientState 8074', 'PolygonMode 0408 1B02', 'DepthMask 1',
    'Disable 0B71', 'Enable 0C11', 'Disable 0B44', 'Disable 0BE2']);
end;

procedure TTestQ3GlDispatch.DovrebbeRifiutarsiSenzaUnContestoGl;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3OpenGlApi.Create;
    end, EQ3RenderException);
  // linking dglOpenGL must not leave the floating point exceptions masked
  Assert.IsFalse(exZeroDivide in GetExceptionMask);
  Assert.IsFalse(exInvalidOp in GetExceptionMask);
end;

end.

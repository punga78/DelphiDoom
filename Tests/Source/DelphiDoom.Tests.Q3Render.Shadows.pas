{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the stencil shadows   }
{  (TQ3StencilShadows) on their own, with a sink that keeps the lines           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.Shadows;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Collision.Q3.Types,
  DelphiDoom.Decl.Q3Shader.Calc.Types, DelphiDoom.Q3Render.Backend.Gl, DelphiDoom.Q3Render.Backend.Shadows;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3StencilShadows = class
  strict private
    FLines: TStringList;
    FSink: IQ3GlSink;
    FShadows: TQ3StencilShadows;
    function Triangle(AVertexes: Integer): TQ3ShaderTess;
    function IndexOf(const ALine: string; AFrom: Integer = 0): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareDipendenzeNulle;
    [Test]
    procedure DovrebbeSaltareUnBatchDiCinquecentoVertici;
    [Test]
    procedure DovrebbeSaltareConMenoDiQuattroBitDiStencil;
    [Test]
    procedure DovrebbeProiettareIVerticiLontanoDallaLuce;
    [Test]
    procedure DovrebbeInvertireLeFacceInUnoSpecchio;
    [Test]
    procedure DovrebbeScartareGliSpigoliOltreIlMassimoPerVertice;
    [Test]
    procedure DovrebbeScurireSoloConCgShadows2;
    [Test]
    procedure DovrebbeDareIlSuoIngressoAllEvento;
  end;

implementation

uses
  DelphiDoom.Tests.Q3Render.ShadowCases;

type
  /// <summary>A sink that keeps the name of every call</summary>
  TNameSink = class(TInterfacedObject, IQ3GlSink)
  strict private
    FLines: TStringList;
  public
    constructor Create(ALines: TStringList);
    procedure Call(const AName: string; const AArguments: array of TQ3GlArg);
    function ReadDepth(AX, AY: Integer): Single;
  end;

function TNameSink.ReadDepth(AX, AY: Integer): Single;
begin
  Result := 1;
end;

constructor TNameSink.Create(ALines: TStringList);
begin
  inherited Create;
  FLines := ALines;
end;

procedure TNameSink.Call(const AName: string; const AArguments: array of TQ3GlArg);
var
  LLine: string;
  LIndex: Integer;
begin
  LLine := AName;
  for LIndex := 0 to High(AArguments) do
    if AArguments[LIndex].Kind in [gaInteger, gaEnum] then
      LLine := LLine + ' ' + IntToStr(AArguments[LIndex].IntValue)
    else if AArguments[LIndex].Kind = gaFloat then
      LLine := LLine + ' ' + FloatToStr(AArguments[LIndex].FloatValue, TFormatSettings.Invariant);
  FLines.Add(LLine);
end;

procedure TTestQ3StencilShadows.Setup;
begin
  FLines := TStringList.Create;
  FSink := TNameSink.Create(FLines);
  FShadows := TQ3StencilShadows.Create(FSink,
    procedure
    begin
      FLines.Add('bind');
    end,
    procedure(AState: Cardinal)
    begin
      FLines.Add('state ' + UIntToStr(AState));
    end);
end;

procedure TTestQ3StencilShadows.TearDown;
begin
  FShadows.Free;
  FSink := nil;
  FLines.Free;
end;

function TTestQ3StencilShadows.Triangle(AVertexes: Integer): TQ3ShaderTess;
var
  LIndex: Integer;
begin
  // one triangle facing up (counter clockwise seen from above), and as many vertexes as asked
  Result := TQ3ShadowCases.EmptyTess;
  Result.NumVertexes := AVertexes;
  for LIndex := 0 to AVertexes - 1 do
  begin
    Result.Xyz[LIndex * 4] := LIndex mod 2;
    Result.Xyz[LIndex * 4 + 1] := LIndex div 2;
    Result.Xyz[LIndex * 4 + 2] := 0;
  end;
  Result.Xyz[0] := 0;
  Result.Xyz[1] := 0;
  Result.Xyz[4] := 1;
  Result.Xyz[5] := 0;
  Result.Xyz[8] := 0;
  Result.Xyz[9] := 1;
  Result.Indexes[0] := 0;
  Result.Indexes[1] := 1;
  Result.Indexes[2] := 2;
  Result.NumIndexes := 3;
end;

function TTestQ3StencilShadows.IndexOf(const ALine: string; AFrom: Integer): Integer;
var
  LIndex: Integer;
begin
  for LIndex := AFrom to FLines.Count - 1 do
    if FLines[LIndex] = ALine then
      Exit(LIndex);
  Result := -1;
end;

function Up: TQ3Vec3;
begin
  Result[0] := 0;
  Result[1] := 0;
  Result[2] := 1;
end;

procedure TTestQ3StencilShadows.DovrebbeRifiutareDipendenzeNulle;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3StencilShadows.Create(nil,
        procedure
        begin
        end,
        procedure(AState: Cardinal)
        begin
        end).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TQ3StencilShadows.Create(FSink, nil,
        procedure(AState: Cardinal)
        begin
        end).Free;
    end, EArgumentNilException);
end;

procedure TTestQ3StencilShadows.DovrebbeSaltareUnBatchDiCinquecentoVertici;
var
  LTess: TQ3ShaderTess;
begin
  // SHADER_MAX_VERTEXES / 2: the projected vertexes would not fit
  LTess := Triangle(500);
  FShadows.TessEnd(LTess, Up, False, 8);
  Assert.AreEqual<Integer>(0, FLines.Count, FLines.Text);
  Assert.AreEqual<Integer>(1, FShadows.Stats.SkippedVertexes);
  LTess := Triangle(499);
  FShadows.TessEnd(LTess, Up, False, 8);
  Assert.IsTrue(FLines.Count > 0, 'one vertex less is drawn');
end;

procedure TTestQ3StencilShadows.DovrebbeSaltareConMenoDiQuattroBitDiStencil;
var
  LTess: TQ3ShaderTess;
begin
  LTess := Triangle(3);
  FShadows.TessEnd(LTess, Up, False, 3);
  Assert.AreEqual<Integer>(0, FLines.Count, FLines.Text);
  Assert.AreEqual<Integer>(1, FShadows.Stats.SkippedStencil);
  FShadows.TessEnd(LTess, Up, False, 4);
  Assert.IsTrue(FLines.Count > 0, 'four bits are enough');
end;

procedure TTestQ3StencilShadows.DovrebbeProiettareIVerticiLontanoDallaLuce;
var
  LTess: TQ3ShaderTess;
  LStrips: Integer;
  LLine: string;
begin
  LTess := Triangle(3);
  FShadows.TessEnd(LTess, Up, False, 8);
  // the copies of the vertexes 512 units down, after the vertexes of the batch
  Assert.AreEqual<Single>(-512, LTess.Xyz[3 * 4 + 2]);
  Assert.AreEqual<Single>(1, LTess.Xyz[4 * 4]);
  // a single triangle facing the light: its three edges are the silhouette, drawn on both sides
  Assert.AreEqual<Integer>(6, FShadows.Stats.SilhouetteEdges);
  Assert.AreEqual<Integer>(0, FShadows.Stats.RejectedEdges);
  LStrips := 0;
  for LLine in FLines do
    if LLine = Format('glBegin %d', [GL_TRIANGLE_STRIP]) then
      Inc(LStrips);
  Assert.AreEqual<Integer>(6, LStrips, FLines.Text);
end;

procedure TTestQ3StencilShadows.DovrebbeInvertireLeFacceInUnoSpecchio;
var
  LTess: TQ3ShaderTess;
  LIncrement, LDecrement: Integer;
begin
  LTess := Triangle(3);
  FShadows.TessEnd(LTess, Up, False, 8);
  // GL_BACK and GL_INCR first, then GL_FRONT and GL_DECR
  LIncrement := IndexOf(Format('glStencilOp %d %d %d', [GL_KEEP, GL_KEEP, GL_INCR]));
  LDecrement := IndexOf(Format('glStencilOp %d %d %d', [GL_KEEP, GL_KEEP, GL_DECR]));
  Assert.AreEqual(Format('glCullFace %d', [GL_BACK]), FLines[LIncrement - 1]);
  Assert.AreEqual(Format('glCullFace %d', [GL_FRONT]), FLines[LDecrement - 1]);
  Assert.IsTrue(LIncrement < LDecrement);
  FLines.Clear;
  FShadows.TessEnd(LTess, Up, True, 8);
  LIncrement := IndexOf(Format('glStencilOp %d %d %d', [GL_KEEP, GL_KEEP, GL_INCR]));
  LDecrement := IndexOf(Format('glStencilOp %d %d %d', [GL_KEEP, GL_KEEP, GL_DECR]));
  Assert.AreEqual(Format('glCullFace %d', [GL_FRONT]), FLines[LIncrement - 1]);
  Assert.AreEqual(Format('glCullFace %d', [GL_BACK]), FLines[LDecrement - 1]);
  // the colour buffer is off while the volume is drawn, then on again
  Assert.AreEqual('glColorMask 0 0 0 0', FLines[IndexOf('glColorMask 0 0 0 0')]);
  Assert.AreEqual('glColorMask 1 1 1 1', FLines[FLines.Count - 1]);
end;

procedure TTestQ3StencilShadows.DovrebbeScartareGliSpigoliOltreIlMassimoPerVertice;
var
  LTess: TQ3ShaderTess;
  LIndex: Integer;
begin
  // 40 triangles around vertex 0: MAX_EDGE_DEFS (32) keeps the first 32 edges of the centre
  LTess := TQ3ShadowCases.EmptyTess;
  LTess.NumVertexes := 42;
  for LIndex := 1 to 41 do
  begin
    LTess.Xyz[LIndex * 4] := LIndex;
    LTess.Xyz[LIndex * 4 + 1] := (LIndex * LIndex) mod 7;
  end;
  for LIndex := 0 to 39 do
  begin
    LTess.Indexes[LIndex * 3] := 0;
    LTess.Indexes[LIndex * 3 + 1] := LIndex + 1;
    LTess.Indexes[LIndex * 3 + 2] := LIndex + 2;
  end;
  LTess.NumIndexes := 120;
  FShadows.TessEnd(LTess, Up, False, 8);
  Assert.AreEqual<Integer>(8, FShadows.Stats.OverflowEdges);
end;

procedure TTestQ3StencilShadows.DovrebbeScurireSoloConCgShadows2;
begin
  FShadows.Finish(1, 8);
  FShadows.Finish(3, 8);
  FShadows.Finish(2, 3);
  Assert.AreEqual<Integer>(0, FLines.Count, FLines.Text);
  FShadows.Finish(2, 8);
  Assert.AreEqual<Integer>(1, FShadows.Stats.Finishes);
  Assert.AreEqual(Format('glEnable %d', [GL_STENCIL_TEST]), FLines[0]);
  Assert.AreEqual(Format('glStencilFunc %d 0 255', [GL_NOTEQUAL]), FLines[1]);
  Assert.IsTrue(IndexOf(Format('glBegin %d', [GL_QUADS])) > 0, FLines.Text);
  Assert.AreEqual(Format('glDisable %d', [GL_STENCIL_TEST]), FLines[FLines.Count - 1]);
end;

procedure TTestQ3StencilShadows.DovrebbeDareIlSuoIngressoAllEvento;
var
  LTess: TQ3ShaderTess;
  LSeen: Integer;
begin
  LSeen := 0;
  FShadows.OnTessEnd :=
    procedure(const ATess: TQ3ShaderTess; const ALightDirection: TQ3Vec3; AIsMirror: Boolean)
    begin
      Inc(LSeen);
      Assert.AreEqual<Integer>(3, ATess.NumVertexes);
      Assert.AreEqual<Single>(1, ALightDirection[2]);
      Assert.IsTrue(AIsMirror);
    end;
  LTess := Triangle(3);
  FShadows.TessEnd(LTess, Up, True, 8);
  Assert.AreEqual<Integer>(1, LSeen);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3StencilShadows);

end.

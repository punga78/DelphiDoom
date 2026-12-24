{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - GL_State on every      }
{  blend factor, the depth function, the polygon mode and the alpha test,       }
{  with a sink that keeps the calls; the state sends only what changes          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.GlStateBits;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.Decl.Q3Shader.Types,
  DelphiDoom.Q3Render.Scene.Types,
  DelphiDoom.Q3Render.Backend.Gl,
  DelphiDoom.Q3Render.Backend.State;

type
  // stile-ok: S05 il finto sta con la fixture che lo usa
  /// <summary>A sink that keeps each call as name(argument,...): enums in hexadecimal</summary>
  TStateSink = class(TInterfacedObject, IQ3GlSink)
  strict private
    FLines: TStringList;
  public
    /// <summary>An empty sink</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Keeps the call as a line</summary>
    procedure Call(const AName: string; const AArguments: array of TQ3GlArg);
    /// <summary>The cleared depth buffer</summary>
    function ReadDepth(AX, AY: Integer): Single;
    /// <summary>The calls, one for each line</summary>
    property Lines: TStringList read FLines;
  end;

  [TestFixture]
  [Category('Q3Render')]
  // stile-ok: S05 il finto sta con la fixture che lo usa
  TTestQ3GlStateBits = class
  strict private
    FSink: TStateSink;
    FKeeper: IQ3GlSink;
    FState: TQ3GlState;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    [TestCase('zero', '1,0')]
    [TestCase('uno', '2,1')]
    [TestCase('colore della destinazione', '3,774')]
    [TestCase('uno meno colore della destinazione', '4,775')]
    [TestCase('alfa della sorgente', '5,770')]
    [TestCase('uno meno alfa della sorgente', '6,771')]
    [TestCase('alfa della destinazione', '7,772')]
    [TestCase('uno meno alfa della destinazione', '8,773')]
    [TestCase('alfa saturato', '9,776')]
    procedure DovrebbeTradurreOgniFattoreDellaSorgente(ASourceBits: Cardinal; AExpectedEnum: Integer);
    [Test]
    [TestCase('zero', '16,0')]
    [TestCase('uno', '32,1')]
    [TestCase('colore della sorgente', '48,768')]
    [TestCase('uno meno colore della sorgente', '64,769')]
    [TestCase('alfa della sorgente', '80,770')]
    [TestCase('uno meno alfa della sorgente', '96,771')]
    [TestCase('alfa della destinazione', '112,772')]
    [TestCase('uno meno alfa della destinazione', '128,773')]
    procedure DovrebbeTradurreOgniFattoreDellaDestinazione(ADestinationBits: Cardinal; AExpectedEnum: Integer);
    [Test]
    procedure DovrebbeRifiutareUnFattoreDiDestinazioneNonValido;
    [Test]
    procedure DovrebbeSpegnereIlBlendQuandoNonCeNeSono;
    [Test]
    procedure DovrebbeCambiareLaFunzioneDiProfondita;
    [Test]
    procedure DovrebbeCambiareLaModalitaDeiPoligoni;
    [Test]
    procedure DovrebbeAccendereESpegnereLaProva;
    [Test]
    procedure DovrebbeUsareLaSogliaDellaProvaAlfa;
    [Test]
    procedure DovrebbeInoltrareLeChiamateDirette;
    [Test]
    procedure DovrebbeRicordareLeBitDelloStato;
  end;

implementation


{ TStateSink }

function TStateSink.ReadDepth(AX, AY: Integer): Single;
begin
  Result := 1;
end;

constructor TStateSink.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
end;

destructor TStateSink.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

procedure TStateSink.Call(const AName: string; const AArguments: array of TQ3GlArg);
var
  LText: string;
  LIndex: Integer;
begin
  LText := AName;
  for LIndex := 0 to High(AArguments) do
    case AArguments[LIndex].Kind of
      gaEnum, gaInteger:
        LText := LText + ' ' + IntToStr(AArguments[LIndex].IntValue);
      gaFloat:
        LText := LText + ' ' + FormatFloat('0.0#', AArguments[LIndex].FloatValue, TFormatSettings.Invariant);
    else
      LText := LText + ' ?';
    end;
  FLines.Add(LText);
end;

{ TTestQ3GlStateBits }

procedure TTestQ3GlStateBits.Setup;
begin
  FSink := TStateSink.Create;
  FKeeper := FSink;
  FState := TQ3GlState.Create(FKeeper);
end;

procedure TTestQ3GlStateBits.TearDown;
begin
  FreeAndNil(FState);
  FKeeper := nil;
end;

procedure TTestQ3GlStateBits.DovrebbeTradurreOgniFattoreDellaSorgente(ASourceBits: Cardinal; AExpectedEnum: Integer);
begin
  // the destination factor one: the blend function has the source the test asks for
  FState.State(ASourceBits or $20);
  Assert.IsTrue(FSink.Lines.IndexOf('glEnable ' + IntToStr($0BE2)) >= 0, 'blend on');
  Assert.IsTrue(FSink.Lines.IndexOf('glBlendFunc ' + IntToStr(AExpectedEnum) + ' 1') >= 0,
    'the source factor ' + IntToStr(AExpectedEnum));
end;

procedure TTestQ3GlStateBits.DovrebbeTradurreOgniFattoreDellaDestinazione(ADestinationBits: Cardinal;
  AExpectedEnum: Integer);
begin
  // the source factor one: the blend function has the destination the test asks for
  FState.State(ADestinationBits or $2);
  Assert.IsTrue(FSink.Lines.IndexOf('glBlendFunc 1 ' + IntToStr(AExpectedEnum)) >= 0,
    'the destination factor ' + IntToStr(AExpectedEnum));
end;

procedure TTestQ3GlStateBits.DovrebbeRifiutareUnFattoreDiDestinazioneNonValido;
begin
  Assert.WillRaise(
    procedure
    begin
      // the destination factor 9 is not one of the eight
      FState.State($2 or $90);
    end, EArgumentException);
end;

procedure TTestQ3GlStateBits.DovrebbeSpegnereIlBlendQuandoNonCeNeSono;
begin
  FState.State($2 or $20);
  FSink.Lines.Clear;
  FState.State(0);
  Assert.IsTrue(FSink.Lines.IndexOf('glDisable ' + IntToStr($0BE2)) >= 0);
  Assert.AreEqual(-1, FSink.Lines.IndexOf('glBlendFunc 1 1'));
end;

procedure TTestQ3GlStateBits.DovrebbeCambiareLaFunzioneDiProfondita;
begin
  FState.State(GLS_DEPTHFUNC_EQUAL);
  Assert.AreEqual('glDepthFunc ' + IntToStr(GL_EQUAL), FSink.Lines[0]);
  FSink.Lines.Clear;
  FState.State(0);
  Assert.AreEqual('glDepthFunc ' + IntToStr(GL_LEQUAL), FSink.Lines[0]);
end;

procedure TTestQ3GlStateBits.DovrebbeCambiareLaModalitaDeiPoligoni;
begin
  FState.State(GLS_POLYMODE_LINE);
  Assert.IsTrue(FSink.Lines.IndexOf('glPolygonMode ' + IntToStr(GL_FRONT_AND_BACK) + ' ' + IntToStr(GL_LINE)) >= 0);
  FSink.Lines.Clear;
  FState.State(0);
  Assert.IsTrue(FSink.Lines.IndexOf('glPolygonMode ' + IntToStr(GL_FRONT_AND_BACK) + ' ' + IntToStr(GL_FILL)) >= 0);
end;

procedure TTestQ3GlStateBits.DovrebbeAccendereESpegnereLaProva;
begin
  // the state starts with the depth test disabled
  FState.State(0);
  Assert.IsTrue(FSink.Lines.IndexOf('glEnable ' + IntToStr($0B71)) >= 0);
  FSink.Lines.Clear;
  FState.State(GLS_DEPTHTEST_DISABLE);
  Assert.IsTrue(FSink.Lines.IndexOf('glDisable ' + IntToStr($0B71)) >= 0);
end;

procedure TTestQ3GlStateBits.DovrebbeUsareLaSogliaDellaProvaAlfa;
begin
  FState.State($10000000);
  Assert.IsTrue(FSink.Lines.IndexOf('glEnable ' + IntToStr(GL_ALPHA_TEST)) >= 0);
  Assert.IsTrue(FSink.Lines.IndexOf('glAlphaFunc ' + IntToStr(GL_GREATER) + ' 0.0') >= 0);
  FSink.Lines.Clear;
  FState.State($20000000);
  Assert.IsTrue(FSink.Lines.IndexOf('glAlphaFunc ' + IntToStr(GL_LESS) + ' 0.5') >= 0);
  FSink.Lines.Clear;
  FState.State($40000000);
  Assert.IsTrue(FSink.Lines.IndexOf('glAlphaFunc ' + IntToStr(GL_GEQUAL) + ' 0.5') >= 0);
  FSink.Lines.Clear;
  FState.State(0);
  Assert.IsTrue(FSink.Lines.IndexOf('glDisable ' + IntToStr(GL_ALPHA_TEST)) >= 0);
end;

procedure TTestQ3GlStateBits.DovrebbeInoltrareLeChiamateDirette;
begin
  FState.Call('glClear', [TQ3GlArg.FromEnum($4000)]);
  Assert.AreEqual('glClear ' + IntToStr($4000), FSink.Lines[0]);
end;

procedure TTestQ3GlStateBits.DovrebbeRicordareLeBitDelloStato;
begin
  FState.State($2 or $20);
  Assert.AreEqual(Cardinal($22), FState.StateBits);
  // the same bits again: nothing is sent
  FSink.Lines.Clear;
  FState.State($22);
  Assert.AreEqual(0, FSink.Lines.Count);
end;

end.

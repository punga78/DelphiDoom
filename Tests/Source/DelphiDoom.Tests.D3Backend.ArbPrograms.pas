{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the table of the ARB programs     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ArbPrograms;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.GlDriverAnswers,
  DelphiDoom.D3Backend.ArbPrograms,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.FakeProgramSource;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendArbPrograms = class(TObject)
  strict private
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FAnswers: TD3GlDriverAnswers;
    FAnswersReference: IInterface;
    FSource: TTestD3FakeProgramSource;
    FSourceReference: IInterface;
    FConsole: TStringList;
    function CreatePrograms: TD3ArbPrograms;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareLeDipendenzeNil;
    [Test]
    procedure DovrebbeAvereIDiciottoProgrammiDellOriginale;
    [Test]
    procedure DovrebbeTrovareUnProgrammaDellOriginaleSenzaLeggerlo;
    [Test]
    procedure DovrebbeDareAUnProgrammaNuovoProgUserPiuIndice;
    [Test]
    procedure DovrebbeDareZeroSeIlFileManca;
    [Test]
    procedure DovrebbeDareAGlIlTestoDallIntestazioneAlPrimoEnd;
    [Test]
    procedure DovrebbeFermareIlTestoAlPrimoZero;
    [Test]
    procedure DovrebbeRifiutareUnTargetCheNonEDiProgramma;
    [Test]
    procedure DovrebbeLasciareIlNomeSullaRigaSenzaContesto;
    [Test]
    procedure DovrebbeScegliereIlPercorsoArb2SoloConEntrambeLeEstensioni;
    [Test]
    procedure DovrebbeDareErroreConLaTabellaPiena;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Programs.Types,
  DelphiDoom.D3Backend.Shadow.Types,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.LineLog;

{ TTestD3BackendArbPrograms }

procedure TTestD3BackendArbPrograms.Setup;
begin
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FAnswers := TD3GlDriverAnswers.Create;
  FAnswersReference := FAnswers;
  FSource := TTestD3FakeProgramSource.Create;
  FSourceReference := FSource;
  FConsole := TStringList.Create;
end;

procedure TTestD3BackendArbPrograms.TearDown;
begin
  FConsole.Free;
  FSourceReference := nil;
  FAnswersReference := nil;
  FRecorderReference := nil;
end;

function TTestD3BackendArbPrograms.CreatePrograms: TD3ArbPrograms;
begin
  Result := TD3ArbPrograms.Create(TD3RecordingGlDevice.Create(FRecorder, FAnswers), FSource,
    TTestD3BackendLineLog.Create(FConsole), TD3ProgramConfig.Make);
end;

procedure TTestD3BackendArbPrograms.DovrebbeRifiutareLeDipendenzeNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3ArbPrograms.Create(nil, FSource, TTestD3BackendLineLog.Create(FConsole), TD3ProgramConfig.Make);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3ArbPrograms.Create(TD3RecordingGlDevice.Create(FRecorder), nil, TTestD3BackendLineLog.Create(FConsole),
        TD3ProgramConfig.Make);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3ArbPrograms.Create(TD3RecordingGlDevice.Create(FRecorder), FSource, nil, TD3ProgramConfig.Make);
    end, EArgumentNilException);
end;

procedure TTestD3BackendArbPrograms.DovrebbeAvereIDiciottoProgrammiDellOriginale;
var
  LPrograms: TD3ArbPrograms;
begin
  LPrograms := CreatePrograms;
  try
    Assert.AreEqual(18, LPrograms.Count);
    Assert.AreEqual(D3_GL_VERTEX_PROGRAM, LPrograms.Entry(8).Target);
    // VPROG_STENCIL_SHADOW of the slice 3 is the ident of shadow.vp in progs[]
    Assert.AreEqual(Cardinal(D3_VPROG_STENCIL_SHADOW), LPrograms.Entry(8).Ident);
    Assert.AreEqual(AnsiString('shadow.vp'), LPrograms.Entry(8).Name);
    Assert.AreEqual(Cardinal(D3_FPROG_GLASSWARP), LPrograms.Entry(17).Ident);
    Assert.WillRaise(
      procedure
      begin
        LPrograms.Entry(18);
      end, EArgumentOutOfRangeException);
  finally
    LPrograms.Free;
  end;
end;

procedure TTestD3BackendArbPrograms.DovrebbeTrovareUnProgrammaDellOriginaleSenzaLeggerlo;
var
  LPrograms: TD3ArbPrograms;
begin
  LPrograms := CreatePrograms;
  try
    // the name without extension and the case are ignored: interaction.vp is interaction.vfp
    Assert.AreEqual(Cardinal(D3_VPROG_INTERACTION), LPrograms.FindProgram(D3_GL_VERTEX_PROGRAM, 'INTERACTION.vp'));
    Assert.AreEqual(Cardinal(D3_FPROG_INTERACTION), LPrograms.FindProgram(D3_GL_FRAGMENT_PROGRAM, 'interaction'));
    Assert.AreEqual(0, FSource.Reads);
    Assert.AreEqual(0, FRecorder.Lines.Count);
    Assert.AreEqual(18, LPrograms.Count);
  finally
    LPrograms.Free;
  end;
end;

procedure TTestD3BackendArbPrograms.DovrebbeDareAUnProgrammaNuovoProgUserPiuIndice;
var
  LPrograms: TD3ArbPrograms;
begin
  FSource.Add('glprogs/heatHaze.vfp', '!!ARBfp1.0'#10'END');
  LPrograms := CreatePrograms;
  try
    Assert.AreEqual(Cardinal(D3_PROG_USER + 18), LPrograms.FindProgram(D3_GL_FRAGMENT_PROGRAM, 'heatHaze.vfp'));
    Assert.AreEqual(19, LPrograms.Count);
    // the second time it is found in the table
    Assert.AreEqual(Cardinal(D3_PROG_USER + 18), LPrograms.FindProgram(D3_GL_FRAGMENT_PROGRAM, 'HEATHAZE.vp'));
    Assert.AreEqual(1, FSource.Reads);
  finally
    LPrograms.Free;
  end;
end;

procedure TTestD3BackendArbPrograms.DovrebbeDareZeroSeIlFileManca;
var
  LPrograms: TD3ArbPrograms;
begin
  LPrograms := CreatePrograms;
  try
    Assert.AreEqual(Cardinal(0), LPrograms.FindProgram(D3_GL_FRAGMENT_PROGRAM, 'missing.vfp'));
    LPrograms.FlushConsole;
    Assert.AreEqual('PRINTF glprogs/missing.vfp: File not found', FConsole.Text.Trim);
    Assert.AreEqual(0, FRecorder.Lines.Count);
  finally
    LPrograms.Free;
  end;
end;

procedure TTestD3BackendArbPrograms.DovrebbeDareAGlIlTestoDallIntestazioneAlPrimoEnd;
var
  LPrograms: TD3ArbPrograms;
begin
  // the vertex program of the file starts at its header and stops at the END of the word BLENDING
  FSource.Add('glprogs/test.vfp', '# x'#13#10'!!ARBvp1.0'#13#10'# BLENDING'#13#10'END'#13#10'!!ARBfp1.0'#13#10'END');
  LPrograms := CreatePrograms;
  try
    LPrograms.LoadProgram(0);
    Assert.AreEqual(5, FRecorder.Lines.Count, FRecorder.Lines.Text);
    Assert.AreEqual('glBindProgramARB($8620,10)', FRecorder.Lines[0]);
    Assert.StartsWith('glProgramStringARB($8620,$8875,19,h:', FRecorder.Lines[2]);
    FRecorder.Lines.Clear;
    LPrograms.LoadProgram(1);
    Assert.StartsWith('glProgramStringARB($8804,$8875,15,h:', FRecorder.Lines[2]);
  finally
    LPrograms.Free;
  end;
end;

procedure TTestD3BackendArbPrograms.DovrebbeFermareIlTestoAlPrimoZero;
var
  LPrograms: TD3ArbPrograms;
begin
  FSource.Add('glprogs/shadow.vp', '!!ARBvp1.0'#10#0'END');
  LPrograms := CreatePrograms;
  try
    LPrograms.LoadProgram(8);
    LPrograms.FlushConsole;
    Assert.AreEqual('PRINTF glprogs/shadow.vp: END not found', FConsole.Text.Trim);
    Assert.AreEqual(0, FRecorder.Lines.Count);
  finally
    LPrograms.Free;
  end;
end;

procedure TTestD3BackendArbPrograms.DovrebbeRifiutareUnTargetCheNonEDiProgramma;
var
  LPrograms: TD3ArbPrograms;
begin
  LPrograms := CreatePrograms;
  try
    Assert.WillRaise(
      procedure
      begin
        LPrograms.FindProgram($0DE1, 'interaction.vfp');
      end, ED3BackendException);
  finally
    LPrograms.Free;
  end;
end;

procedure TTestD3BackendArbPrograms.DovrebbeLasciareIlNomeSullaRigaSenzaContesto;
var
  LConfig: TD3ProgramConfig;
  LPrograms: TD3ArbPrograms;
begin
  FSource.Add('glprogs/a.vfp', '!!ARBfp1.0 END');
  FSource.Add('glprogs/b.vfp', '!!ARBfp1.0 END');
  LConfig := TD3ProgramConfig.Make;
  LConfig.IsInitialized := False;
  LPrograms := TD3ArbPrograms.Create(TD3RecordingGlDevice.Create(FRecorder, FAnswers), FSource,
    TTestD3BackendLineLog.Create(FConsole), LConfig);
  try
    // the file is read and nothing else: no ident, no GL call, no line feed after the name
    Assert.AreEqual(Cardinal(0), LPrograms.FindProgram(D3_GL_FRAGMENT_PROGRAM, 'a.vfp'));
    Assert.AreEqual(Cardinal(0), LPrograms.FindProgram(D3_GL_FRAGMENT_PROGRAM, 'b.vfp'));
    Assert.AreEqual(0, FConsole.Count);
    LPrograms.FlushConsole;
    Assert.AreEqual('PRINTF glprogs/a.vfpglprogs/b.vfp', FConsole.Text.Trim);
    Assert.AreEqual(0, FRecorder.Lines.Count);
  finally
    LPrograms.Free;
  end;
end;

procedure TTestD3BackendArbPrograms.DovrebbeScegliereIlPercorsoArb2SoloConEntrambeLeEstensioni;
var
  LConfig: TD3ProgramConfig;
  LPrograms: TD3ArbPrograms;
begin
  LPrograms := CreatePrograms;
  try
    Assert.IsFalse(LPrograms.AllowArb2Path);
    Assert.IsTrue(LPrograms.InitArb2Path);
    Assert.IsTrue(LPrograms.AllowArb2Path);
    LConfig := TD3ProgramConfig.Make;
    LConfig.FragmentProgramAvailable := False;
    LPrograms.SetConfig(LConfig);
    Assert.IsFalse(LPrograms.InitArb2Path);
    Assert.IsFalse(LPrograms.AllowArb2Path);
  finally
    LPrograms.Free;
  end;
end;

procedure TTestD3BackendArbPrograms.DovrebbeDareErroreConLaTabellaPiena;
var
  LPrograms: TD3ArbPrograms;
  LIndex: Integer;
begin
  // the original reads progs[200] before it compares the index with MAX_GLPROGS (out of the array: in the harness it
  // went on and wrote after it); here the 183rd program of the materials is the common->Error of the source
  LPrograms := CreatePrograms;
  try
    for LIndex := 1 to D3_MAX_GLPROGS - 18 do
      LPrograms.FindProgram(D3_GL_FRAGMENT_PROGRAM, AnsiString('p' + IntToStr(LIndex)));
    Assert.AreEqual(D3_MAX_GLPROGS, LPrograms.Count);
    Assert.WillRaise(
      procedure
      begin
        LPrograms.FindProgram(D3_GL_FRAGMENT_PROGRAM, 'one more');
      end, ED3BackendException);
  finally
    LPrograms.Free;
  end;
end;

end.

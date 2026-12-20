{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the GL functions of slice 4 on    }
{  the binding                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.GlDeviceResources;

{$I DelphiDoom.D3Backend.inc}

// As TTestD3BackendGlDevice for the functions of slice 4 (programs and textures): fake functions in the variables of
// dglOpenGL, the recording thunks over them, and the lines of TD3GlDevice compared with those of TD3RecordingGlDevice;
// the values the fakes give back must reach the caller of TD3GlDevice.

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.OpenGl.Recorder.Installer,
  DelphiDoom.D3Backend.GlDevice.Intf;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendGlDeviceResources = class(TObject)
  strict private
    type
      TDeviceProcedure = reference to procedure(const ADevice: ID3GlDevice);
  strict private
    FSlots: TArray<PPointer>;
    FSaved: TArray<Pointer>;
    FInstaller: TGlHookInstaller;
    procedure AddFake(const ASlot: PPointer; const AFake: Pointer);
    function RecordThroughThunks(const AProcedure: TDeviceProcedure): string;
    function RecordDirectly(const AProcedure: TDeviceProcedure): string;
    class procedure CallEveryMethod(const ADevice: ID3GlDevice); static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAgganciareOgniFunzioneNuova;
    [Test]
    procedure DovrebbeScrivereLeStesseRigheDelDispositivoCheRegistra;
    [Test]
    procedure DovrebbeDareAlChiamanteLeRisposteDelDriver;
    [Test]
    procedure DovrebbeRispondereConIlDriverDelDispositivoCheRegistra;
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  dglOpenGL,
  DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.OpenGl.Recorder.CallRecorder,
  DelphiDoom.OpenGl.Recorder.Session,
  DelphiDoom.OpenGl.Recorder.Thunks,
  DelphiDoom.D3Backend.Programs.Types,
  DelphiDoom.D3Backend.GlDriverAnswers,
  DelphiDoom.D3Backend.GlDevice,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.FakeRecorder;

const
  // the functions of slice 4 that TD3GlDevice calls, with glBindProgramARB of slice 3
  RESOURCE_FUNCTION_COUNT = 11;
  GProgram: AnsiString = '!!ARBvp1.0 MOV result.color, vertex.color; END';
  GFakeErrorText: AnsiString = 'fake driver';
  GBorder: array[0..3] of Single = (0, 0, 0, 0);

var
  GFakeCalls: Integer;
  GPixels: array[0..15] of Byte = (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15);
  GTextures: array[0..1] of Cardinal;

function FakeGetError: GLenum; stdcall;
begin
  Inc(GFakeCalls);
  Result := GL_INVALID_OPERATION;
end;

procedure FakeGetIntegerv(AName: GLenum; AValues: PGLint); stdcall;
begin
  Inc(GFakeCalls);
  AValues^ := 42;
end;

function FakeGetString(AName: GLenum): PAnsiChar; stdcall;
begin
  Inc(GFakeCalls);
  Result := PAnsiChar(GFakeErrorText);
end;

procedure FakeProgramStringARB(ATarget: GLenum; AFormat: GLenum; ALength: GLsizei; const AText: PGLvoid); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeGenTextures(ACount: GLsizei; ATextures: PGLuint); stdcall;
var
  LIndex: Integer;
begin
  Inc(GFakeCalls);
  for LIndex := 0 to ACount - 1 do
    PGLuint(PByte(ATextures) + LIndex * SizeOf(GLuint))^ := 700 + LIndex;
end;

procedure FakeDeleteTextures(ACount: GLsizei; const ATextures: PGLuint); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeTexImage2D(ATarget: GLenum; ALevel: GLint; AInternalFormat: GLint; AWidth: GLsizei; AHeight: GLsizei;
  ABorder: GLint; AFormat: GLenum; AType: GLenum; const APixels: PGLvoid); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeTexParameterf(ATarget: GLenum; AName: GLenum; AParameter: GLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeTexParameteri(ATarget: GLenum; AName: GLenum; AParameter: GLint); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeTexParameterfv(ATarget: GLenum; AName: GLenum; const AParameters: PGLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeBindProgramARB(ATarget: GLenum; AProgram: GLuint); stdcall;
begin
  Inc(GFakeCalls);
end;

{ TTestD3BackendGlDeviceResources }

procedure TTestD3BackendGlDeviceResources.AddFake(const ASlot: PPointer; const AFake: Pointer);
begin
  FSlots := FSlots + [ASlot];
  FSaved := FSaved + [ASlot^];
  ASlot^ := AFake;
end;

procedure TTestD3BackendGlDeviceResources.Setup;
begin
  GFakeCalls := 0;
  AddFake(@@glGetError, @FakeGetError);
  AddFake(@@glGetIntegerv, @FakeGetIntegerv);
  AddFake(@@glGetString, @FakeGetString);
  AddFake(@@glProgramStringARB, @FakeProgramStringARB);
  AddFake(@@glGenTextures, @FakeGenTextures);
  AddFake(@@glDeleteTextures, @FakeDeleteTextures);
  AddFake(@@glTexImage2D, @FakeTexImage2D);
  AddFake(@@glTexParameterf, @FakeTexParameterf);
  AddFake(@@glTexParameteri, @FakeTexParameteri);
  AddFake(@@glBindProgramARB, @FakeBindProgramARB);
  AddFake(@@glTexParameterfv, @FakeTexParameterfv);
  FInstaller := TGlHookInstaller.Create(CreateGlHookTable);
end;

procedure TTestD3BackendGlDeviceResources.TearDown;
var
  LIndex: Integer;
begin
  if FInstaller.Installed then
    FInstaller.Uninstall;
  FreeAndNil(FInstaller);
  GlSessionStop;
  for LIndex := High(FSlots) downto 0 do
    FSlots[LIndex]^ := FSaved[LIndex];
  FSlots := nil;
  FSaved := nil;
end;

function TTestD3BackendGlDeviceResources.RecordThroughThunks(const AProcedure: TDeviceProcedure): string;
var
  LStream: TStringStream;
  LRecorder: IGlCallRecorder;
  LDevice: ID3GlDevice;
begin
  LStream := TStringStream.Create('', TEncoding.ASCII);
  try
    LRecorder := TGlCallRecorder.Create(LStream);
    GlSessionStart(LRecorder);
    FInstaller.Install;
    try
      LDevice := TD3GlDevice.Create;
      LRecorder.BeginFrame;
      AProcedure(LDevice);
      LRecorder.EndFrame('device');
      LDevice := nil;
    finally
      FInstaller.Uninstall;
      GlSessionStop;
    end;
    LRecorder := nil;
    Result := LStream.DataString;
  finally
    LStream.Free;
  end;
end;

function TTestD3BackendGlDeviceResources.RecordDirectly(const AProcedure: TDeviceProcedure): string;
var
  LStream: TStringStream;
  LRecorder: IGlCallRecorder;
  LDevice: ID3GlDevice;
begin
  LStream := TStringStream.Create('', TEncoding.ASCII);
  try
    LRecorder := TGlCallRecorder.Create(LStream);
    LDevice := TD3RecordingGlDevice.Create(LRecorder);
    LRecorder.BeginFrame;
    AProcedure(LDevice);
    LRecorder.EndFrame('device');
    LDevice := nil;
    LRecorder := nil;
    Result := LStream.DataString;
  finally
    LStream.Free;
  end;
end;

class procedure TTestD3BackendGlDeviceResources.CallEveryMethod(const ADevice: ID3GlDevice);
var
  LPosition: Integer;
begin
  ADevice.BindProgram(GL_VERTEX_PROGRAM_ARB, 19);
  ADevice.GetError;
  ADevice.ProgramString(GL_VERTEX_PROGRAM_ARB, GL_PROGRAM_FORMAT_ASCII_ARB, Length(GProgram), PAnsiChar(GProgram));
  ADevice.GetIntegerv(GL_PROGRAM_ERROR_POSITION_ARB, @LPosition);
  ADevice.GetString(GL_PROGRAM_ERROR_STRING_ARB);
  ADevice.GenTextures(2, @GTextures[0]);
  // the pixels and the names are hashed by the encoder: the recording device writes the same hashes
  ADevice.TexImage2D(GL_TEXTURE_2D, 1, GL_RGBA8, 2, 2, 0, GL_RGBA, GL_UNSIGNED_BYTE, @GPixels[0]);
  ADevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR);
  ADevice.TexParameteri(GL_TEXTURE_CUBE_MAP_ARB, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
  ADevice.TexParameterfv(GL_TEXTURE_2D, GL_TEXTURE_BORDER_COLOR, @GBorder[0]);
  // the fake binding and the quiet driver give other names: the same names are deleted on both sides
  GTextures[0] := 30;
  GTextures[1] := 31;
  ADevice.DeleteTextures(2, @GTextures[0]);
end;

procedure TTestD3BackendGlDeviceResources.DovrebbeAgganciareOgniFunzioneNuova;
begin
  // l'installatore aggancia solo le variabili non nil: senza contesto sono soltanto i finti del test
  Assert.AreEqual(RESOURCE_FUNCTION_COUNT, FInstaller.Install);
  FInstaller.Uninstall;
end;

procedure TTestD3BackendGlDeviceResources.DovrebbeScrivereLeStesseRigheDelDispositivoCheRegistra;
var
  LThunks: string;
begin
  LThunks := RecordThroughThunks(CallEveryMethod);
  Assert.AreEqual(RESOURCE_FUNCTION_COUNT, GFakeCalls, 'chiamate arrivate ai finti');
  Assert.AreEqual(RecordDirectly(CallEveryMethod), LThunks);
  Assert.Contains(LThunks, 'glGetError()');
  Assert.Contains(LThunks, 'glProgramStringARB($8620,$8875,46,h:');
  Assert.Contains(LThunks, 'glTexImage2D($0DE1,1,32856,2,2,0,$1908,$1401,h:');
  Assert.Contains(LThunks, 'glDeleteTextures(2,h:');
  Assert.Contains(LThunks, 'glTexParameterfv($0DE1,$1004,ptr)');
end;

procedure TTestD3BackendGlDeviceResources.DovrebbeDareAlChiamanteLeRisposteDelDriver;
var
  LDevice: ID3GlDevice;
  LPosition: Integer;
begin
  LDevice := TD3GlDevice.Create;
  Assert.AreEqual(Cardinal(GL_INVALID_OPERATION), LDevice.GetError);
  LPosition := 0;
  LDevice.GetIntegerv(GL_PROGRAM_ERROR_POSITION_ARB, @LPosition);
  Assert.AreEqual(42, LPosition);
  Assert.AreEqual(GFakeErrorText, LDevice.GetString(GL_PROGRAM_ERROR_STRING_ARB));
  LDevice.GenTextures(2, @GTextures[0]);
  Assert.AreEqual(Cardinal(700), GTextures[0]);
  Assert.AreEqual(Cardinal(701), GTextures[1]);
end;

procedure TTestD3BackendGlDeviceResources.DovrebbeRispondereConIlDriverDelDispositivoCheRegistra;
var
  LRecorder: TTestD3BackendRecorder;
  LRecorderReference: IInterface;
  LAnswers: TD3GlDriverAnswers;
  LDevice: ID3GlDevice;
  LPosition: Integer;
begin
  LRecorder := TTestD3BackendRecorder.Create;
  LRecorderReference := LRecorder;
  LAnswers := TD3GlDriverAnswers.Create;
  LDevice := TD3RecordingGlDevice.Create(LRecorder, LAnswers);
  LAnswers.QueueError(GL_OUT_OF_MEMORY);
  LAnswers.QueueInteger(D3_GL_PROGRAM_ERROR_POSITION, 5);
  LAnswers.QueueString(D3_GL_PROGRAM_ERROR_STRING, 'bad');
  Assert.AreEqual(Cardinal(GL_OUT_OF_MEMORY), LDevice.GetError);
  Assert.AreEqual(Cardinal(GL_NO_ERROR), LDevice.GetError);
  LDevice.GetIntegerv(GL_PROGRAM_ERROR_POSITION_ARB, @LPosition);
  Assert.AreEqual(5, LPosition);
  Assert.AreEqual(AnsiString('bad'), LDevice.GetString(GL_PROGRAM_ERROR_STRING_ARB));
  LDevice.GenTextures(2, @GTextures[0]);
  Assert.AreEqual(Cardinal(1), GTextures[0]);
  Assert.AreEqual(Cardinal(2), GTextures[1]);
  Assert.AreEqual('glGetError()', LRecorder.Lines[0]);
  Assert.AreEqual('glGenTextures(2,ptr)', LRecorder.Lines[LRecorder.Lines.Count - 1]);
  Assert.WillRaise(
    procedure
    begin
      TD3RecordingGlDevice.Create(LRecorder, nil);
    end, EArgumentNilException);
end;

end.

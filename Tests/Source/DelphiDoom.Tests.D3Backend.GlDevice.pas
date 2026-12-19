{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the device over the binding       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.GlDevice;

{$I DelphiDoom.D3Backend.inc}

// No context: the variables of dglOpenGL that TD3GlDevice calls hold fake functions of the test, and the
// recording thunks of Framework\Sistema\OpenGlBinding\Recorder are installed over them. TD3GlDevice under the
// thunks must write exactly the lines that TD3RecordingGlDevice writes for the same calls: the recording device
// is then a faithful stand-in of the real one in the parity tests.

interface

uses
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.OpenGl.Recorder.Installer,
  DelphiDoom.D3Backend.GlDevice.Intf;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendGlDevice = class(TObject)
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
    class procedure DriveTheState(const ADevice: ID3GlDevice); static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAgganciareOgniFunzioneDelDispositivo;
    [Test]
    procedure DovrebbeScrivereLeStesseRigheDelDispositivoCheRegistra;
    [Test]
    procedure DovrebbeScrivereLeStesseRigheConLoStato;
    [Test]
    procedure DovrebbePassareGlTrueComeUno;
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL,
  DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.OpenGl.Recorder.CallRecorder,
  DelphiDoom.OpenGl.Recorder.Session,
  DelphiDoom.OpenGl.Recorder.Thunks,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.GlState,
  DelphiDoom.D3Backend.GlDevice,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.FakeLog;

const
  // the functions that TD3GlDevice calls
  DEVICE_FUNCTION_COUNT = 23;

var
  GFakeCalls: Integer;
  GColorMaskBytes: array[0..3] of Byte;
  GDepthMaskByte: Byte;

procedure FakeClearDepth(ADepth: GLclampd); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeColor4f(ARed: GLfloat; AGreen: GLfloat; ABlue: GLfloat; AAlpha: GLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeEnableClientState(AArray: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeDisableClientState(AArray: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeColorMask(ARed: GLboolean; AGreen: GLboolean; ABlue: GLboolean; AAlpha: GLboolean); stdcall;
begin
  Inc(GFakeCalls);
  GColorMaskBytes[0] := Byte(ARed);
  GColorMaskBytes[1] := Byte(AGreen);
  GColorMaskBytes[2] := Byte(ABlue);
  GColorMaskBytes[3] := Byte(AAlpha);
end;

procedure FakeEnable(ACapability: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeDisable(ACapability: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakePolygonMode(AFace: GLenum; AMode: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeDepthMask(AFlag: GLboolean); stdcall;
begin
  Inc(GFakeCalls);
  GDepthMaskByte := Byte(AFlag);
end;

procedure FakeDepthFunc(AFunction: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeCullFace(AMode: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeShadeModel(AMode: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeScissor(AX: GLint; AY: GLint; AWidth: GLsizei; AHeight: GLsizei); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeViewport(AX: GLint; AY: GLint; AWidth: GLsizei; AHeight: GLsizei); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeActiveTextureARB(ATexture: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeClientActiveTextureARB(ATexture: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeTexGenf(ACoordinate: GLenum; AName: GLenum; AParameter: GLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeTexEnvi(ATarget: GLenum; AName: GLenum; AParameter: GLint); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeBlendFunc(ASourceFactor: GLenum; ADestinationFactor: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeAlphaFunc(AFunction: GLenum; AReference: GLclampf); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeMatrixMode(AMode: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeLoadIdentity; stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeOrtho(ALeft: GLdouble; ARight: GLdouble; ABottom: GLdouble; ATop: GLdouble; ANear: GLdouble;
  AFar: GLdouble); stdcall;
begin
  Inc(GFakeCalls);
end;

{ TTestD3BackendGlDevice }

procedure TTestD3BackendGlDevice.AddFake(const ASlot: PPointer; const AFake: Pointer);
begin
  FSlots := FSlots + [ASlot];
  FSaved := FSaved + [ASlot^];
  ASlot^ := AFake;
end;

procedure TTestD3BackendGlDevice.Setup;
begin
  GFakeCalls := 0;
  AddFake(@@glClearDepth, @FakeClearDepth);
  AddFake(@@glColor4f, @FakeColor4f);
  AddFake(@@glEnableClientState, @FakeEnableClientState);
  AddFake(@@glDisableClientState, @FakeDisableClientState);
  AddFake(@@glColorMask, @FakeColorMask);
  AddFake(@@glEnable, @FakeEnable);
  AddFake(@@glDisable, @FakeDisable);
  AddFake(@@glPolygonMode, @FakePolygonMode);
  AddFake(@@glDepthMask, @FakeDepthMask);
  AddFake(@@glDepthFunc, @FakeDepthFunc);
  AddFake(@@glCullFace, @FakeCullFace);
  AddFake(@@glShadeModel, @FakeShadeModel);
  AddFake(@@glScissor, @FakeScissor);
  AddFake(@@glViewport, @FakeViewport);
  AddFake(@@glActiveTextureARB, @FakeActiveTextureARB);
  AddFake(@@glClientActiveTextureARB, @FakeClientActiveTextureARB);
  AddFake(@@glTexGenf, @FakeTexGenf);
  AddFake(@@glTexEnvi, @FakeTexEnvi);
  AddFake(@@glBlendFunc, @FakeBlendFunc);
  AddFake(@@glAlphaFunc, @FakeAlphaFunc);
  AddFake(@@glMatrixMode, @FakeMatrixMode);
  AddFake(@@glLoadIdentity, @FakeLoadIdentity);
  AddFake(@@glOrtho, @FakeOrtho);
  FInstaller := TGlHookInstaller.Create(CreateGlHookTable);
end;

procedure TTestD3BackendGlDevice.TearDown;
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

function TTestD3BackendGlDevice.RecordThroughThunks(const AProcedure: TDeviceProcedure): string;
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
      // a local reference: an object made in the argument of a const interface parameter is never released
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

function TTestD3BackendGlDevice.RecordDirectly(const AProcedure: TDeviceProcedure): string;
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

class procedure TTestD3BackendGlDevice.CallEveryMethod(const ADevice: ID3GlDevice);
begin
  ADevice.ClearDepth(0.25);
  ADevice.Color4f(1, -0.5, 0.125, 3);
  ADevice.EnableClientState(GL_VERTEX_ARRAY);
  ADevice.DisableClientState(GL_COLOR_ARRAY);
  ADevice.ColorMask(True, False, False, True);
  ADevice.Enable(GL_BLEND);
  ADevice.Disable(GL_TEXTURE_CUBE_MAP_ARB);
  ADevice.PolygonMode(GL_FRONT_AND_BACK, GL_LINE);
  ADevice.DepthMask(True);
  ADevice.DepthFunc(GL_EQUAL);
  ADevice.CullFace(GL_FRONT);
  ADevice.ShadeModel(GL_SMOOTH);
  ADevice.Scissor(-3, 7, 1920, 1080);
  ADevice.Viewport(1, 2, 3, 4);
  ADevice.ActiveTexture(GL_TEXTURE0_ARB + 5);
  ADevice.ClientActiveTexture(GL_TEXTURE0_ARB + 5);
  ADevice.TexGenf(GL_Q, GL_TEXTURE_GEN_MODE, GL_OBJECT_LINEAR);
  ADevice.TexEnvi(GL_TEXTURE_ENV, GL_TEXTURE_ENV_MODE, GL_COMBINE_EXT);
  ADevice.BlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
  ADevice.AlphaFunc(GL_GEQUAL, 0.5);
  ADevice.MatrixMode(GL_PROJECTION);
  ADevice.LoadIdentity;
  ADevice.Ortho(0, 640, 480, 0, -1, 1);
end;

class procedure TTestD3BackendGlDevice.DriveTheState(const ADevice: ID3GlDevice);
var
  LLog: ILog;
  LSettings: ID3BackendSettings;
  LState: TD3GlState;
begin
  LLog := TTestD3BackendLog.Create;
  LSettings := TD3BackendSettings.Create;
  LState := TD3GlState.Create(ADevice, LSettings, LLog, TD3GlConfig.Make(800, 600, 4, 16));
  try
    LState.SetDefaultState;
    LState.State($00010165);
    LState.State($40003F00);
    LState.SelectTexture(2);
    LState.TexEnv(GL_ADD);
    LState.SetMirrorView(True);
    LState.Cull(TMaterialCullType.BackSided);
    LState.SetGl2D;
  finally
    LState.Free;
  end;
end;

procedure TTestD3BackendGlDevice.DovrebbeAgganciareOgniFunzioneDelDispositivo;
begin
  // l'installatore aggancia solo le variabili non nil: senza contesto sono soltanto i finti del test
  Assert.AreEqual(DEVICE_FUNCTION_COUNT, FInstaller.Install);
  FInstaller.Uninstall;
end;

procedure TTestD3BackendGlDevice.DovrebbeScrivereLeStesseRigheDelDispositivoCheRegistra;
var
  LThunks: string;
begin
  LThunks := RecordThroughThunks(CallEveryMethod);
  Assert.AreEqual(DEVICE_FUNCTION_COUNT, GFakeCalls, 'chiamate arrivate ai finti');
  Assert.AreEqual(RecordDirectly(CallEveryMethod), LThunks);
end;

procedure TTestD3BackendGlDevice.DovrebbeScrivereLeStesseRigheConLoStato;
var
  LThunks: string;
begin
  LThunks := RecordThroughThunks(DriveTheState);
  Assert.IsTrue(GFakeCalls > 50, 'chiamate: ' + IntToStr(GFakeCalls));
  Assert.AreEqual(RecordDirectly(DriveTheState), LThunks);
end;

procedure TTestD3BackendGlDevice.DovrebbePassareGlTrueComeUno;
var
  LDevice: ID3GlDevice;
begin
  LDevice := TD3GlDevice.Create;
  LDevice.ColorMask(True, False, True, False);
  LDevice.DepthMask(True);
  Assert.AreEqual(1, Integer(GColorMaskBytes[0]));
  Assert.AreEqual(0, Integer(GColorMaskBytes[1]));
  Assert.AreEqual(1, Integer(GColorMaskBytes[2]));
  Assert.AreEqual(0, Integer(GColorMaskBytes[3]));
  Assert.AreEqual(1, Integer(GDepthMaskByte));
end;

end.

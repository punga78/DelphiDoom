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
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.GlState,
  DelphiDoom.D3Backend.GlDevice,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.FakeLog;

const
  // the functions that TD3GlDevice calls (23 of slice 1, 17 of slice 2, 5 of slice 3, 13 of slice 6, 4 of slice 8)
  DEVICE_FUNCTION_COUNT = 63;
  // the data the pointers of CallEveryMethod point to
  GMatrix: array[0..15] of Single = (1, 2, 3, 4, 0.5, 0.25, 0.125, 1, -1, 0, 0, 64.5, 0, 0, -2, 0);
  GIndexes: array[0..2] of Integer = (2, 0, 1);

var
  GFakeCalls: Integer;
  GVertices: array[0..2] of TD3DrawVert;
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

procedure FakeLoadMatrixf(const AMatrix: PGLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeDepthRange(ANear: GLclampd; AFar: GLclampd); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeVertexPointer(ASize: GLint; AType: GLenum; AStride: GLsizei; const APointer: PGLvoid); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeTexCoordPointer(ASize: GLint; AType: GLenum; AStride: GLsizei; const APointer: PGLvoid); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeDrawElements(AMode: GLenum; ACount: GLsizei; AType: GLenum; const AIndexes: PGLvoid); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakePolygonOffset(AFactor: GLfloat; AUnits: GLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeStencilFunc(AFunction: GLenum; AReference: GLint; AMask: GLuint); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeStencilMask(AMask: GLuint); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeClearStencil(AValue: GLint); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeClear(AMask: GLbitfield); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeClearColor(ARed: GLclampf; AGreen: GLclampf; ABlue: GLclampf; AAlpha: GLclampf); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeColor4fv(const AColor: PGLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeTexGenfv(ACoordinate: GLenum; AName: GLenum; const AParameters: PGLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeTexCoord2f(ASCoordinate: GLfloat; ATCoordinate: GLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeBindTexture(ATarget: GLenum; ATexture: GLuint); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeDrawBuffer(AMode: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeFinish; stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeStencilOp(AFail: GLenum; ADepthFail: GLenum; ADepthPass: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeBindProgramARB(ATarget: GLenum; AProgram: GLuint); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeProgramEnvParameter4fvARB(ATarget: GLenum; AIndex: GLuint; const AParameters: PGLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeDepthBoundsEXT(AMinimum: GLclampd; AMaximum: GLclampd); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeColor3f(ARed: GLfloat; AGreen: GLfloat; ABlue: GLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeColorPointer(ASize: GLint; AType: GLenum; AStride: GLsizei; const APointer: PGLvoid); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeNormalPointer(AType: GLenum; AStride: GLsizei; const APointer: PGLvoid); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeVertexAttribPointerARB(AIndex: GLuint; ASize: GLint; AType: GLenum; ANormalized: GLboolean;
  AStride: GLsizei; const APointer: PGLvoid); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeEnableVertexAttribArrayARB(AIndex: GLuint); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeDisableVertexAttribArrayARB(AIndex: GLuint); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeProgramLocalParameter4fvARB(ATarget: GLenum; AIndex: GLuint; const AParameters: PGLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeTexEnvfv(ATarget: GLenum; AName: GLenum; const AParameters: PGLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeColor3fv(const AColor: PGLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakePushMatrix; stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakePopMatrix; stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeBegin(AMode: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeEnd; stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeVertex2f(AX: GLfloat; AY: GLfloat); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeReadBuffer(AMode: GLenum); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeCopyTexImage2D(ATarget: GLenum; ALevel: GLint; AInternalFormat: GLenum; AX: GLint; AY: GLint;
  AWidth: GLsizei; AHeight: GLsizei; ABorder: GLint); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeCopyTexSubImage2D(ATarget: GLenum; ALevel: GLint; AXoffset: GLint; AYoffset: GLint; AX: GLint; AY: GLint;
  AWidth: GLsizei; AHeight: GLsizei); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeTexSubImage2D(ATarget: GLenum; ALevel: GLint; AXoffset: GLint; AYoffset: GLint; AWidth: GLsizei;
  AHeight: GLsizei; AFormat: GLenum; AType: GLenum; const APixels: PGLvoid); stdcall;
begin
  Inc(GFakeCalls);
end;

procedure FakeReadPixels(AX: GLint; AY: GLint; AWidth: GLsizei; AHeight: GLsizei; AFormat: GLenum; AType: GLenum;
  APixels: PGLvoid); stdcall;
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
var
  LIndex: Integer;
begin
  GFakeCalls := 0;
  for LIndex := 0 to High(GVertices) do
  begin
    GVertices[LIndex] := Default(TD3DrawVert);
    GVertices[LIndex].Xyz[0] := LIndex * 8;
    GVertices[LIndex].Xyz[2] := -LIndex;
    GVertices[LIndex].St[1] := LIndex * 0.25;
  end;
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
  AddFake(@@glLoadMatrixf, @FakeLoadMatrixf);
  AddFake(@@glDepthRange, @FakeDepthRange);
  AddFake(@@glVertexPointer, @FakeVertexPointer);
  AddFake(@@glTexCoordPointer, @FakeTexCoordPointer);
  AddFake(@@glDrawElements, @FakeDrawElements);
  AddFake(@@glPolygonOffset, @FakePolygonOffset);
  AddFake(@@glStencilFunc, @FakeStencilFunc);
  AddFake(@@glStencilMask, @FakeStencilMask);
  AddFake(@@glClearStencil, @FakeClearStencil);
  AddFake(@@glClear, @FakeClear);
  AddFake(@@glClearColor, @FakeClearColor);
  AddFake(@@glColor4fv, @FakeColor4fv);
  AddFake(@@glTexGenfv, @FakeTexGenfv);
  AddFake(@@glTexCoord2f, @FakeTexCoord2f);
  AddFake(@@glBindTexture, @FakeBindTexture);
  AddFake(@@glDrawBuffer, @FakeDrawBuffer);
  AddFake(@@glFinish, @FakeFinish);
  AddFake(@@glStencilOp, @FakeStencilOp);
  AddFake(@@glBindProgramARB, @FakeBindProgramARB);
  AddFake(@@glProgramEnvParameter4fvARB, @FakeProgramEnvParameter4fvARB);
  AddFake(@@glDepthBoundsEXT, @FakeDepthBoundsEXT);
  AddFake(@@glColor3f, @FakeColor3f);
  AddFake(@@glColorPointer, @FakeColorPointer);
  AddFake(@@glNormalPointer, @FakeNormalPointer);
  AddFake(@@glVertexAttribPointerARB, @FakeVertexAttribPointerARB);
  AddFake(@@glEnableVertexAttribArrayARB, @FakeEnableVertexAttribArrayARB);
  AddFake(@@glDisableVertexAttribArrayARB, @FakeDisableVertexAttribArrayARB);
  AddFake(@@glProgramLocalParameter4fvARB, @FakeProgramLocalParameter4fvARB);
  AddFake(@@glTexEnvfv, @FakeTexEnvfv);
  AddFake(@@glColor3fv, @FakeColor3fv);
  AddFake(@@glPushMatrix, @FakePushMatrix);
  AddFake(@@glPopMatrix, @FakePopMatrix);
  AddFake(@@glBegin, @FakeBegin);
  AddFake(@@glEnd, @FakeEnd);
  AddFake(@@glVertex2f, @FakeVertex2f);
  AddFake(@@glReadBuffer, @FakeReadBuffer);
  AddFake(@@glCopyTexImage2D, @FakeCopyTexImage2D);
  AddFake(@@glCopyTexSubImage2D, @FakeCopyTexSubImage2D);
  AddFake(@@glTexSubImage2D, @FakeTexSubImage2D);
  AddFake(@@glReadPixels, @FakeReadPixels);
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
  // slice 2: the pointers are read by the encoder (hashes of the matrix, the color, the plane and the elements)
  ADevice.LoadMatrixf(@GMatrix[0]);
  ADevice.DepthRange(0, 0.5);
  ADevice.VertexPointer(3, GL_FLOAT, SizeOf(TD3DrawVert), @GVertices[0].Xyz[0]);
  ADevice.TexCoordPointer(2, GL_FLOAT, SizeOf(TD3DrawVert), @GVertices[0].St[0]);
  ADevice.DrawElements(GL_TRIANGLES, 3, GL_UNSIGNED_INT, @GIndexes[0]);
  ADevice.PolygonOffset(0, -600);
  ADevice.StencilFunc(GL_ALWAYS, 128, 255);
  ADevice.StencilMask($FF);
  ADevice.ClearStencil(128);
  ADevice.Clear(GL_DEPTH_BUFFER_BIT or GL_STENCIL_BUFFER_BIT);
  ADevice.ClearColor(0.4, 0, 0.25, 1);
  ADevice.Color4fv(@GMatrix[4]);
  ADevice.TexGenfv(GL_S, GL_OBJECT_PLANE, @GMatrix[8]);
  ADevice.TexCoord2f(1, 0.5);
  ADevice.BindTexture(GL_TEXTURE_CUBE_MAP_ARB, 30);
  ADevice.DrawBuffer(GL_BACK);
  ADevice.Finish;
  // slice 3: the stencil shadows (the hash of the 4 floats of the program parameter)
  ADevice.StencilOp(GL_KEEP, GL_INCR_WRAP_EXT, GL_DECR);
  ADevice.BindProgram(GL_VERTEX_PROGRAM_ARB, 5);
  ADevice.ProgramEnvParameter4fv(GL_VERTEX_PROGRAM_ARB, 4, @GMatrix[12]);
  ADevice.DepthBounds(0.25, 1);
  ADevice.Color3f(0.1, 1, 0.6);
  // slice 6: the shader passes (the encoder follows the arrays and hashes the vectors)
  ADevice.ColorPointer(4, GL_UNSIGNED_BYTE, SizeOf(TD3DrawVert), @GVertices[0].Color[0]);
  ADevice.NormalPointer(GL_FLOAT, SizeOf(TD3DrawVert), @GVertices[0].Normal[0]);
  ADevice.VertexAttribPointer(9, 3, GL_FLOAT, False, SizeOf(TD3DrawVert), @GVertices[0].Tangents[0, 0]);
  ADevice.EnableVertexAttribArray(9);
  ADevice.DisableVertexAttribArray(10);
  ADevice.ProgramLocalParameter4fv(GL_VERTEX_PROGRAM_ARB, 2, @GMatrix[4]);
  ADevice.TexEnvfv(GL_TEXTURE_ENV, GL_TEXTURE_ENV_COLOR, @GMatrix[8]);
  ADevice.Color3fv(@GMatrix[1]);
  ADevice.PushMatrix;
  ADevice.PopMatrix;
  ADevice.BeginPrimitives(GL_QUADS);
  ADevice.Vertex2f(0, 1);
  ADevice.EndPrimitives;
  // slice 8: the copies of the frame buffer and the uploads of the cinematics
  ADevice.ReadBuffer(GL_BACK);
  ADevice.CopyTexImage2D(GL_TEXTURE_2D, 0, GL_RGB8, 1, 2, 64, 32, 0);
  ADevice.CopyTexSubImage2D(GL_TEXTURE_2D, 0, 63, 0, 64, 2, 1, 32);
  ADevice.TexSubImage2D(GL_TEXTURE_2D, 0, 0, 0, 2, 2, GL_RGBA, GL_UNSIGNED_BYTE, @GMatrix[0]);
  // #297: the screenshot of a save
  ADevice.ReadPixels(0, 0, 320, 240, GL_RGB, GL_UNSIGNED_BYTE, @GMatrix[0]);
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
  // the hashes are made from the data, not from the addresses: a call that kept 'ptr' would hide a difference
  Assert.Contains(LThunks, 'glDrawElements($0004,3,$1405,h:');
  Assert.Contains(LThunks, ',vertex=h:');
  Assert.Contains(LThunks, 'glLoadMatrixf(h:');
  Assert.Contains(LThunks, 'glTexGenfv($2000,$2501,h:');
  Assert.Contains(LThunks, 'glProgramEnvParameter4fvARB($8620,4,h:');
  Assert.Contains(LThunks, 'glTexSubImage2D($0DE1,0,0,0,2,2,$1908,$1401,h:');
  Assert.Contains(LThunks, 'glCopyTexImage2D($0DE1,0,$8051,1,2,64,32,0)');
  Assert.Contains(LThunks, 'glReadPixels(0,0,320,240,$1907,$1401,');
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

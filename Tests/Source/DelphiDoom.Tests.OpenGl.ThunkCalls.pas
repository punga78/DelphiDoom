{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the OpenGL call recorder - every generated thunk       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.OpenGl.ThunkCalls;

{$I DelphiDoom.OpenGl.Recorder.inc}

// One test for each of the 110 functions of the table: the variable of dglOpenGL holds a fake of the
// test (no driver, no context), the thunk is installed over it, and the call must reach the fake with
// the same arguments and be written with the values that the types of the parameters require.

interface

uses
  System.Classes, System.SysUtils, DUnitX.TestFramework, DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.OpenGl.Recorder.Types, DelphiDoom.OpenGl.Recorder.Installer,
  DelphiDoom.Tests.OpenGl.FakeLineRecorder;

type
  [TestFixture]
  [Category('opengl')]
  TTestOpenGlThunkCalls = class(TObject)
  strict private
    FRecorder: TFakeLineRecorder;
    FRecorderReference: IGlCallRecorder;
    FTable: IGlHookTable;
    FInstaller: TGlHookInstaller;
    FSaved: TArray<Pointer>;
    procedure AssignFakes;
    procedure CheckForwarded(const AExpected: array of string);
    procedure CheckRecorded(const AName: string; const AValues: array of TGlValue);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeSostituireTutteLeFunzioniDellaTabella;
    [Test]
    procedure DovrebbeInoltrareSenzaScrivereFuoriDallaSessione;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glActiveTextureARB;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glAlphaFunc;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glBegin;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glBindTexture;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glBlendEquation;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glBlendFunc;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glCallList;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glClear;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glClearColor;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glClearDepth;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glColor3f;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glColor4f;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glColor4fv;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glColorMask;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glColorTableEXT;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glDeleteLists;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glDeleteTextures;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glDepthFunc;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glDepthMask;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glDisable;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glDisableClientState;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glDrawArrays;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glEnable;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glEnableClientState;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glEnd;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glEndList;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glFinish;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glFlush;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glFogf;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glFogfv;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glFogi;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glGenLists;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glGenTextures;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glGetIntegerv;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glGetString;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glGetTexParameteriv;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glHint;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glLoadIdentity;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glMatrixMode;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glMultMatrixd;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glMultMatrixf;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glNewList;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glNormal3f;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glOrtho;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glPixelStorei;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glPolygonMode;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glPopAttrib;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glPopMatrix;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glPushAttrib;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glPushMatrix;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glReadPixels;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glRotatef;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glScalef;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glScissor;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glShadeModel;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glStencilFunc;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glStencilOp;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexCoord2f;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexCoord2fv;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexCoordPointer;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexEnvf;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexEnvi;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexGenf;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexGenfv;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexGeni;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexImage2D;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexImage3D;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexParameterf;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexParameteri;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexSubImage2D;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexSubImage3D;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTranslatef;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_gluBuild2DMipmaps;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_gluPerspective;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glVertex2f;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glVertex2i;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glVertex3f;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glVertex3fv;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glVertexPointer;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glViewport;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glActiveStencilFaceEXT;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glBindProgramARB;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glClearStencil;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glClientActiveTextureARB;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glColor3fv;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glColorPointer;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glCompressedTexImage2DARB;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glCopyTexImage2D;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glCopyTexSubImage2D;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glCullFace;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glDeleteProgramsARB;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glDepthBoundsEXT;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glDepthRange;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glDisableVertexAttribArrayARB;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glDrawBuffer;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glDrawElements;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glEnableVertexAttribArrayARB;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glGenProgramsARB;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glGetError;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glLoadMatrixf;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glNormalPointer;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glPolygonOffset;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glProgramEnvParameter4fvARB;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glProgramLocalParameter4fvARB;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glProgramStringARB;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glReadBuffer;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glStencilMask;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexEnvfv;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glTexParameterfv;
    [Test]
    procedure DovrebbeRegistrareEInoltrare_glVertexAttribPointerARB;
  end;

implementation

uses
  dglOpenGL, DelphiDoom.OpenGl.Recorder.Encoder, DelphiDoom.OpenGl.Recorder.Session,
  DelphiDoom.OpenGl.Recorder.Thunks;

const
  FAKE_RESULT = 77;

var
  GCalls: Integer;
  GForwarded: TArray<string>;
  // every pointer argument points here: zeroed, large enough for what the encoder reads
  GData: array[0..65535] of Byte;

procedure Forward(const AValue: Int64);
begin
  GForwarded := GForwarded + [IntToStr(AValue)];
end;

procedure ForwardReal(const AValue: Double);
begin
  GForwarded := GForwarded + [FloatToStr(AValue)];
end;

procedure FakeGlActiveTextureARB(ATexture: GLenum); stdcall;
begin
  Forward(Int64(ATexture));
  Inc(GCalls);
end;

procedure FakeGlAlphaFunc(AFunc: GLenum; ARef: GLclampf); stdcall;
begin
  Forward(Int64(AFunc));
  ForwardReal(ARef);
  Inc(GCalls);
end;

procedure FakeGlBegin(AMode: GLenum); stdcall;
begin
  Forward(Int64(AMode));
  Inc(GCalls);
end;

procedure FakeGlBindTexture(ATarget: GLenum; ATexture: GLuint); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(ATexture));
  Inc(GCalls);
end;

procedure FakeGlBlendEquation(AMode: GLenum); stdcall;
begin
  Forward(Int64(AMode));
  Inc(GCalls);
end;

procedure FakeGlBlendFunc(ASfactor: GLenum; ADfactor: GLenum); stdcall;
begin
  Forward(Int64(ASfactor));
  Forward(Int64(ADfactor));
  Inc(GCalls);
end;

procedure FakeGlCallList(AList: GLuint); stdcall;
begin
  Forward(Int64(AList));
  Inc(GCalls);
end;

procedure FakeGlClear(AMask: GLbitfield); stdcall;
begin
  Forward(Int64(AMask));
  Inc(GCalls);
end;

procedure FakeGlClearColor(ARed: GLclampf; AGreen: GLclampf; ABlue: GLclampf; AAlpha: GLclampf); stdcall;
begin
  ForwardReal(ARed);
  ForwardReal(AGreen);
  ForwardReal(ABlue);
  ForwardReal(AAlpha);
  Inc(GCalls);
end;

procedure FakeGlClearDepth(ADepth: GLclampd); stdcall;
begin
  ForwardReal(ADepth);
  Inc(GCalls);
end;

procedure FakeGlColor3f(ARed: GLfloat; AGreen: GLfloat; ABlue: GLfloat); stdcall;
begin
  ForwardReal(ARed);
  ForwardReal(AGreen);
  ForwardReal(ABlue);
  Inc(GCalls);
end;

procedure FakeGlColor4f(ARed: GLfloat; AGreen: GLfloat; ABlue: GLfloat; AAlpha: GLfloat); stdcall;
begin
  ForwardReal(ARed);
  ForwardReal(AGreen);
  ForwardReal(ABlue);
  ForwardReal(AAlpha);
  Inc(GCalls);
end;

procedure FakeGlColor4fv(const AV: PGLfloat); stdcall;
begin
  Forward(NativeInt(AV));
  Inc(GCalls);
end;

procedure FakeGlColorMask(ARed: GLboolean; AGreen: GLboolean; ABlue: GLboolean; AAlpha: GLboolean); stdcall;
begin
  Forward(Int64(ARed));
  Forward(Int64(AGreen));
  Forward(Int64(ABlue));
  Forward(Int64(AAlpha));
  Inc(GCalls);
end;

procedure FakeGlColorTableEXT(ATarget: GLenum; AInternalFormat: GLenum; AWidth: GLsizei; AFormat: GLenum; AType: GLenum; const ATable: PGLvoid); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(AInternalFormat));
  Forward(Int64(AWidth));
  Forward(Int64(AFormat));
  Forward(Int64(AType));
  Forward(NativeInt(ATable));
  Inc(GCalls);
end;

procedure FakeGlDeleteLists(AList: GLuint; ARange: GLsizei); stdcall;
begin
  Forward(Int64(AList));
  Forward(Int64(ARange));
  Inc(GCalls);
end;

procedure FakeGlDeleteTextures(AN: GLsizei; const ATextures: PGLuint); stdcall;
begin
  Forward(Int64(AN));
  Forward(NativeInt(ATextures));
  Inc(GCalls);
end;

procedure FakeGlDepthFunc(AFunc: GLenum); stdcall;
begin
  Forward(Int64(AFunc));
  Inc(GCalls);
end;

procedure FakeGlDepthMask(AFlag: GLboolean); stdcall;
begin
  Forward(Int64(AFlag));
  Inc(GCalls);
end;

procedure FakeGlDisable(ACap: GLenum); stdcall;
begin
  Forward(Int64(ACap));
  Inc(GCalls);
end;

procedure FakeGlDisableClientState(AArray: GLenum); stdcall;
begin
  Forward(Int64(AArray));
  Inc(GCalls);
end;

procedure FakeGlDrawArrays(AMode: GLenum; AFirst: GLint; ACount: GLsizei); stdcall;
begin
  Forward(Int64(AMode));
  Forward(Int64(AFirst));
  Forward(Int64(ACount));
  Inc(GCalls);
end;

procedure FakeGlEnable(ACap: GLenum); stdcall;
begin
  Forward(Int64(ACap));
  Inc(GCalls);
end;

procedure FakeGlEnableClientState(AArray: GLenum); stdcall;
begin
  Forward(Int64(AArray));
  Inc(GCalls);
end;

procedure FakeGlEnd; stdcall;
begin
  Inc(GCalls);
end;

procedure FakeGlEndList; stdcall;
begin
  Inc(GCalls);
end;

procedure FakeGlFinish; stdcall;
begin
  Inc(GCalls);
end;

procedure FakeGlFlush; stdcall;
begin
  Inc(GCalls);
end;

procedure FakeGlFogf(APname: GLenum; AParam: GLfloat); stdcall;
begin
  Forward(Int64(APname));
  ForwardReal(AParam);
  Inc(GCalls);
end;

procedure FakeGlFogfv(APname: GLenum; const AParams: PGLfloat); stdcall;
begin
  Forward(Int64(APname));
  Forward(NativeInt(AParams));
  Inc(GCalls);
end;

procedure FakeGlFogi(APname: GLenum; AParam: GLint); stdcall;
begin
  Forward(Int64(APname));
  Forward(Int64(AParam));
  Inc(GCalls);
end;

function FakeGlGenLists(ARange: GLsizei): GLuint; stdcall;
begin
  Forward(Int64(ARange));
  Inc(GCalls);
  Result := FAKE_RESULT;
end;

procedure FakeGlGenTextures(AN: GLsizei; ATextures: PGLuint); stdcall;
begin
  Forward(Int64(AN));
  Forward(NativeInt(ATextures));
  Inc(GCalls);
end;

procedure FakeGlGetIntegerv(APname: GLenum; AParams: PGLint); stdcall;
begin
  Forward(Int64(APname));
  Forward(NativeInt(AParams));
  Inc(GCalls);
end;

function FakeGlGetString(AName: GLenum): PAnsiChar; stdcall;
begin
  Forward(Int64(AName));
  Inc(GCalls);
  Result := 'finto';
end;

procedure FakeGlGetTexParameteriv(ATarget: GLenum; APname: GLenum; AParams: PGLint); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(APname));
  Forward(NativeInt(AParams));
  Inc(GCalls);
end;

procedure FakeGlHint(ATarget: GLenum; AMode: GLenum); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(AMode));
  Inc(GCalls);
end;

procedure FakeGlLoadIdentity; stdcall;
begin
  Inc(GCalls);
end;

procedure FakeGlMatrixMode(AMode: GLenum); stdcall;
begin
  Forward(Int64(AMode));
  Inc(GCalls);
end;

procedure FakeGlMultMatrixd(const AM: PGLdouble); stdcall;
begin
  Forward(NativeInt(AM));
  Inc(GCalls);
end;

procedure FakeGlMultMatrixf(const AM: PGLfloat); stdcall;
begin
  Forward(NativeInt(AM));
  Inc(GCalls);
end;

procedure FakeGlNewList(AList: GLuint; AMode: GLenum); stdcall;
begin
  Forward(Int64(AList));
  Forward(Int64(AMode));
  Inc(GCalls);
end;

procedure FakeGlNormal3f(ANx: GLfloat; ANy: GLfloat; ANz: GLfloat); stdcall;
begin
  ForwardReal(ANx);
  ForwardReal(ANy);
  ForwardReal(ANz);
  Inc(GCalls);
end;

procedure FakeGlOrtho(ALeft: GLdouble; ARight: GLdouble; ABottom: GLdouble; ATop: GLdouble; AZNear: GLdouble; AZFar: GLdouble); stdcall;
begin
  ForwardReal(ALeft);
  ForwardReal(ARight);
  ForwardReal(ABottom);
  ForwardReal(ATop);
  ForwardReal(AZNear);
  ForwardReal(AZFar);
  Inc(GCalls);
end;

procedure FakeGlPixelStorei(APname: GLenum; AParam: GLint); stdcall;
begin
  Forward(Int64(APname));
  Forward(Int64(AParam));
  Inc(GCalls);
end;

procedure FakeGlPolygonMode(AFace: GLenum; AMode: GLenum); stdcall;
begin
  Forward(Int64(AFace));
  Forward(Int64(AMode));
  Inc(GCalls);
end;

procedure FakeGlPopAttrib; stdcall;
begin
  Inc(GCalls);
end;

procedure FakeGlPopMatrix; stdcall;
begin
  Inc(GCalls);
end;

procedure FakeGlPushAttrib(AMask: GLbitfield); stdcall;
begin
  Forward(Int64(AMask));
  Inc(GCalls);
end;

procedure FakeGlPushMatrix; stdcall;
begin
  Inc(GCalls);
end;

procedure FakeGlReadPixels(AX: GLint; AY: GLint; AWidth: GLsizei; AHeight: GLsizei; AFormat: GLenum; AType: GLenum; APixels: PGLvoid); stdcall;
begin
  Forward(Int64(AX));
  Forward(Int64(AY));
  Forward(Int64(AWidth));
  Forward(Int64(AHeight));
  Forward(Int64(AFormat));
  Forward(Int64(AType));
  Forward(NativeInt(APixels));
  Inc(GCalls);
end;

procedure FakeGlRotatef(AAngle: GLfloat; AX: GLfloat; AY: GLfloat; AZ: GLfloat); stdcall;
begin
  ForwardReal(AAngle);
  ForwardReal(AX);
  ForwardReal(AY);
  ForwardReal(AZ);
  Inc(GCalls);
end;

procedure FakeGlScalef(AX: GLfloat; AY: GLfloat; AZ: GLfloat); stdcall;
begin
  ForwardReal(AX);
  ForwardReal(AY);
  ForwardReal(AZ);
  Inc(GCalls);
end;

procedure FakeGlScissor(AX: GLint; AY: GLint; AWidth: GLsizei; AHeight: GLsizei); stdcall;
begin
  Forward(Int64(AX));
  Forward(Int64(AY));
  Forward(Int64(AWidth));
  Forward(Int64(AHeight));
  Inc(GCalls);
end;

procedure FakeGlShadeModel(AMode: GLenum); stdcall;
begin
  Forward(Int64(AMode));
  Inc(GCalls);
end;

procedure FakeGlStencilFunc(AFunc: GLenum; ARef: GLint; AMask: GLuint); stdcall;
begin
  Forward(Int64(AFunc));
  Forward(Int64(ARef));
  Forward(Int64(AMask));
  Inc(GCalls);
end;

procedure FakeGlStencilOp(AFail: GLenum; AZfail: GLenum; AZpass: GLenum); stdcall;
begin
  Forward(Int64(AFail));
  Forward(Int64(AZfail));
  Forward(Int64(AZpass));
  Inc(GCalls);
end;

procedure FakeGlTexCoord2f(ASValue: GLfloat; AT: GLfloat); stdcall;
begin
  ForwardReal(ASValue);
  ForwardReal(AT);
  Inc(GCalls);
end;

procedure FakeGlTexCoord2fv(const AV: PGLfloat); stdcall;
begin
  Forward(NativeInt(AV));
  Inc(GCalls);
end;

procedure FakeGlTexCoordPointer(ASize: GLint; AType: GLenum; AStride: GLsizei; const APointer: PGLvoid); stdcall;
begin
  Forward(Int64(ASize));
  Forward(Int64(AType));
  Forward(Int64(AStride));
  Forward(NativeInt(APointer));
  Inc(GCalls);
end;

procedure FakeGlTexEnvf(ATarget: GLenum; APname: GLenum; AParam: GLfloat); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(APname));
  ForwardReal(AParam);
  Inc(GCalls);
end;

procedure FakeGlTexEnvi(ATarget: GLenum; APname: GLenum; AParam: GLint); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(APname));
  Forward(Int64(AParam));
  Inc(GCalls);
end;

procedure FakeGlTexGenf(ACoord: GLenum; APname: GLenum; AParam: GLfloat); stdcall;
begin
  Forward(Int64(ACoord));
  Forward(Int64(APname));
  ForwardReal(AParam);
  Inc(GCalls);
end;

procedure FakeGlTexGenfv(ACoord: GLenum; APname: GLenum; const AParams: PGLfloat); stdcall;
begin
  Forward(Int64(ACoord));
  Forward(Int64(APname));
  Forward(NativeInt(AParams));
  Inc(GCalls);
end;

procedure FakeGlTexGeni(ACoord: GLenum; APname: GLenum; AParam: GLint); stdcall;
begin
  Forward(Int64(ACoord));
  Forward(Int64(APname));
  Forward(Int64(AParam));
  Inc(GCalls);
end;

procedure FakeGlTexImage2D(ATarget: GLenum; ALevel: GLint; AInternalformat: GLint; AWidth: GLsizei; AHeight: GLsizei; ABorder: GLint; AFormat: GLenum; AType: GLenum; const APixels: PGLvoid); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(ALevel));
  Forward(Int64(AInternalformat));
  Forward(Int64(AWidth));
  Forward(Int64(AHeight));
  Forward(Int64(ABorder));
  Forward(Int64(AFormat));
  Forward(Int64(AType));
  Forward(NativeInt(APixels));
  Inc(GCalls);
end;

procedure FakeGlTexImage3D(ATarget: GLenum; ALevel: GLint; AInternalformat: GLint; AWidth: GLsizei; AHeight: GLsizei; ADepth: GLsizei; ABorder: GLint; AFormat: GLenum; AType: GLenum; const APixels: PGLvoid); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(ALevel));
  Forward(Int64(AInternalformat));
  Forward(Int64(AWidth));
  Forward(Int64(AHeight));
  Forward(Int64(ADepth));
  Forward(Int64(ABorder));
  Forward(Int64(AFormat));
  Forward(Int64(AType));
  Forward(NativeInt(APixels));
  Inc(GCalls);
end;

procedure FakeGlTexParameterf(ATarget: GLenum; APname: GLenum; AParam: GLfloat); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(APname));
  ForwardReal(AParam);
  Inc(GCalls);
end;

procedure FakeGlTexParameteri(ATarget: GLenum; APname: GLenum; AParam: GLint); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(APname));
  Forward(Int64(AParam));
  Inc(GCalls);
end;

procedure FakeGlTexSubImage2D(ATarget: GLenum; ALevel: GLint; AXoffset: GLint; AYoffset: GLint; AWidth: GLsizei; AHeight: GLsizei; AFormat: GLenum; AType: GLenum; const APixels: PGLvoid); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(ALevel));
  Forward(Int64(AXoffset));
  Forward(Int64(AYoffset));
  Forward(Int64(AWidth));
  Forward(Int64(AHeight));
  Forward(Int64(AFormat));
  Forward(Int64(AType));
  Forward(NativeInt(APixels));
  Inc(GCalls);
end;

procedure FakeGlTexSubImage3D(ATarget: GLenum; ALevel: GLint; AXoffset: GLint; AYoffset: GLint; AZoffset: GLint; AWidth: GLsizei; AHeight: GLsizei; ADepth: GLsizei; AFormat: GLenum; AType: GLenum; const APixels: PGLvoid); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(ALevel));
  Forward(Int64(AXoffset));
  Forward(Int64(AYoffset));
  Forward(Int64(AZoffset));
  Forward(Int64(AWidth));
  Forward(Int64(AHeight));
  Forward(Int64(ADepth));
  Forward(Int64(AFormat));
  Forward(Int64(AType));
  Forward(NativeInt(APixels));
  Inc(GCalls);
end;

procedure FakeGlTranslatef(AX: GLfloat; AY: GLfloat; AZ: GLfloat); stdcall;
begin
  ForwardReal(AX);
  ForwardReal(AY);
  ForwardReal(AZ);
  Inc(GCalls);
end;

function FakeGluBuild2DMipmaps(ATarget: GLEnum; AComponents: GLint; AWidth: GLint; AHeight: GLint; AFormat: GLEnum; AAtype: GLEnum; const AData: Pointer): GLint; stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(AComponents));
  Forward(Int64(AWidth));
  Forward(Int64(AHeight));
  Forward(Int64(AFormat));
  Forward(Int64(AAtype));
  Forward(NativeInt(AData));
  Inc(GCalls);
  Result := FAKE_RESULT;
end;

procedure FakeGluPerspective(AFovy: GLdouble; AAspect: GLdouble; AZNear: GLdouble; AZFar: GLdouble); stdcall;
begin
  ForwardReal(AFovy);
  ForwardReal(AAspect);
  ForwardReal(AZNear);
  ForwardReal(AZFar);
  Inc(GCalls);
end;

procedure FakeGlVertex2f(AX: GLfloat; AY: GLfloat); stdcall;
begin
  ForwardReal(AX);
  ForwardReal(AY);
  Inc(GCalls);
end;

procedure FakeGlVertex2i(AX: GLint; AY: GLint); stdcall;
begin
  Forward(Int64(AX));
  Forward(Int64(AY));
  Inc(GCalls);
end;

procedure FakeGlVertex3f(AX: GLfloat; AY: GLfloat; AZ: GLfloat); stdcall;
begin
  ForwardReal(AX);
  ForwardReal(AY);
  ForwardReal(AZ);
  Inc(GCalls);
end;

procedure FakeGlVertex3fv(const AV: PGLfloat); stdcall;
begin
  Forward(NativeInt(AV));
  Inc(GCalls);
end;

procedure FakeGlVertexPointer(ASize: GLint; AType: GLenum; AStride: GLsizei; const APointer: PGLvoid); stdcall;
begin
  Forward(Int64(ASize));
  Forward(Int64(AType));
  Forward(Int64(AStride));
  Forward(NativeInt(APointer));
  Inc(GCalls);
end;

procedure FakeGlViewport(AX: GLint; AY: GLint; AWidth: GLsizei; AHeight: GLsizei); stdcall;
begin
  Forward(Int64(AX));
  Forward(Int64(AY));
  Forward(Int64(AWidth));
  Forward(Int64(AHeight));
  Inc(GCalls);
end;

procedure FakeGlActiveStencilFaceEXT(AFace: GLenum); stdcall;
begin
  Forward(Int64(AFace));
  Inc(GCalls);
end;

procedure FakeGlBindProgramARB(ATarget: GLenum; AProgram: GLuint); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(AProgram));
  Inc(GCalls);
end;

procedure FakeGlClearStencil(ASValue: GLint); stdcall;
begin
  Forward(Int64(ASValue));
  Inc(GCalls);
end;

procedure FakeGlClientActiveTextureARB(ATexture: GLenum); stdcall;
begin
  Forward(Int64(ATexture));
  Inc(GCalls);
end;

procedure FakeGlColor3fv(const AV: PGLfloat); stdcall;
begin
  Forward(NativeInt(AV));
  Inc(GCalls);
end;

procedure FakeGlColorPointer(ASize: GLint; AType: GLenum; AStride: GLsizei; const APointer: PGLvoid); stdcall;
begin
  Forward(Int64(ASize));
  Forward(Int64(AType));
  Forward(Int64(AStride));
  Forward(NativeInt(APointer));
  Inc(GCalls);
end;

procedure FakeGlCompressedTexImage2DARB(ATarget: GLenum; ALevel: GLint; AInternalformat: GLenum; AWidth: GLsizei; AHeight: GLsizei; ABorder: GLint; AImageSize: GLsizei; const AData: PGLvoid); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(ALevel));
  Forward(Int64(AInternalformat));
  Forward(Int64(AWidth));
  Forward(Int64(AHeight));
  Forward(Int64(ABorder));
  Forward(Int64(AImageSize));
  Forward(NativeInt(AData));
  Inc(GCalls);
end;

procedure FakeGlCopyTexImage2D(ATarget: GLenum; ALevel: GLint; AInternalFormat: GLenum; AX: GLint; AY: GLint; AWidth: GLsizei; AHeight: GLsizei; ABorder: GLint); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(ALevel));
  Forward(Int64(AInternalFormat));
  Forward(Int64(AX));
  Forward(Int64(AY));
  Forward(Int64(AWidth));
  Forward(Int64(AHeight));
  Forward(Int64(ABorder));
  Inc(GCalls);
end;

procedure FakeGlCopyTexSubImage2D(ATarget: GLenum; ALevel: GLint; AXoffset: GLint; AYoffset: GLint; AX: GLint; AY: GLint; AWidth: GLsizei; AHeight: GLsizei); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(ALevel));
  Forward(Int64(AXoffset));
  Forward(Int64(AYoffset));
  Forward(Int64(AX));
  Forward(Int64(AY));
  Forward(Int64(AWidth));
  Forward(Int64(AHeight));
  Inc(GCalls);
end;

procedure FakeGlCullFace(AMode: GLenum); stdcall;
begin
  Forward(Int64(AMode));
  Inc(GCalls);
end;

procedure FakeGlDeleteProgramsARB(AN: GLsizei; const APrograms: PGLuint); stdcall;
begin
  Forward(Int64(AN));
  Forward(NativeInt(APrograms));
  Inc(GCalls);
end;

procedure FakeGlDepthBoundsEXT(AZmin: GLclampd; AZmax: GLclampd); stdcall;
begin
  ForwardReal(AZmin);
  ForwardReal(AZmax);
  Inc(GCalls);
end;

procedure FakeGlDepthRange(AZNear: GLclampd; AZFar: GLclampd); stdcall;
begin
  ForwardReal(AZNear);
  ForwardReal(AZFar);
  Inc(GCalls);
end;

procedure FakeGlDisableVertexAttribArrayARB(AIndex: GLuint); stdcall;
begin
  Forward(Int64(AIndex));
  Inc(GCalls);
end;

procedure FakeGlDrawBuffer(AMode: GLenum); stdcall;
begin
  Forward(Int64(AMode));
  Inc(GCalls);
end;

procedure FakeGlDrawElements(AMode: GLenum; ACount: GLsizei; AType: GLenum; const AIndices: PGLvoid); stdcall;
begin
  Forward(Int64(AMode));
  Forward(Int64(ACount));
  Forward(Int64(AType));
  Forward(NativeInt(AIndices));
  Inc(GCalls);
end;

procedure FakeGlEnableVertexAttribArrayARB(AIndex: GLuint); stdcall;
begin
  Forward(Int64(AIndex));
  Inc(GCalls);
end;

procedure FakeGlGenProgramsARB(AN: GLsizei; APrograms: PGLuint); stdcall;
begin
  Forward(Int64(AN));
  Forward(NativeInt(APrograms));
  Inc(GCalls);
end;

function FakeGlGetError: GLenum; stdcall;
begin
  Inc(GCalls);
  Result := FAKE_RESULT;
end;

procedure FakeGlLoadMatrixf(const AM: PGLfloat); stdcall;
begin
  Forward(NativeInt(AM));
  Inc(GCalls);
end;

procedure FakeGlNormalPointer(AType: GLenum; AStride: GLsizei; const APointer: PGLvoid); stdcall;
begin
  Forward(Int64(AType));
  Forward(Int64(AStride));
  Forward(NativeInt(APointer));
  Inc(GCalls);
end;

procedure FakeGlPolygonOffset(AFactor: GLfloat; AUnits: GLfloat); stdcall;
begin
  ForwardReal(AFactor);
  ForwardReal(AUnits);
  Inc(GCalls);
end;

procedure FakeGlProgramEnvParameter4fvARB(ATarget: GLenum; AIndex: GLuint; const AParams: PGLfloat); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(AIndex));
  Forward(NativeInt(AParams));
  Inc(GCalls);
end;

procedure FakeGlProgramLocalParameter4fvARB(ATarget: GLenum; AIndex: GLuint; const AParams: PGLfloat); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(AIndex));
  Forward(NativeInt(AParams));
  Inc(GCalls);
end;

procedure FakeGlProgramStringARB(ATarget: GLenum; AFormat: GLenum; ALen: GLsizei; const AString: PGLvoid); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(AFormat));
  Forward(Int64(ALen));
  Forward(NativeInt(AString));
  Inc(GCalls);
end;

procedure FakeGlReadBuffer(AMode: GLenum); stdcall;
begin
  Forward(Int64(AMode));
  Inc(GCalls);
end;

procedure FakeGlStencilMask(AMask: GLuint); stdcall;
begin
  Forward(Int64(AMask));
  Inc(GCalls);
end;

procedure FakeGlTexEnvfv(ATarget: GLenum; APname: GLenum; const AParams: PGLfloat); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(APname));
  Forward(NativeInt(AParams));
  Inc(GCalls);
end;

procedure FakeGlTexParameterfv(ATarget: GLenum; APname: GLenum; const AParams: PGLfloat); stdcall;
begin
  Forward(Int64(ATarget));
  Forward(Int64(APname));
  Forward(NativeInt(AParams));
  Inc(GCalls);
end;

procedure FakeGlVertexAttribPointerARB(AIndex: GLuint; ASize: GLint; AType: GLenum; ANormalized: GLboolean; AStride: GLsizei; const APointer: PGLvoid); stdcall;
begin
  Forward(Int64(AIndex));
  Forward(Int64(ASize));
  Forward(Int64(AType));
  Forward(Int64(ANormalized));
  Forward(Int64(AStride));
  Forward(NativeInt(APointer));
  Inc(GCalls);
end;

{ TTestOpenGlThunkCalls }

procedure TTestOpenGlThunkCalls.AssignFakes;
begin
  glActiveTextureARB := FakeGlActiveTextureARB;
  glAlphaFunc := FakeGlAlphaFunc;
  glBegin := FakeGlBegin;
  glBindTexture := FakeGlBindTexture;
  glBlendEquation := FakeGlBlendEquation;
  glBlendFunc := FakeGlBlendFunc;
  glCallList := FakeGlCallList;
  glClear := FakeGlClear;
  glClearColor := FakeGlClearColor;
  glClearDepth := FakeGlClearDepth;
  glColor3f := FakeGlColor3f;
  glColor4f := FakeGlColor4f;
  glColor4fv := FakeGlColor4fv;
  glColorMask := FakeGlColorMask;
  glColorTableEXT := FakeGlColorTableEXT;
  glDeleteLists := FakeGlDeleteLists;
  glDeleteTextures := FakeGlDeleteTextures;
  glDepthFunc := FakeGlDepthFunc;
  glDepthMask := FakeGlDepthMask;
  glDisable := FakeGlDisable;
  glDisableClientState := FakeGlDisableClientState;
  glDrawArrays := FakeGlDrawArrays;
  glEnable := FakeGlEnable;
  glEnableClientState := FakeGlEnableClientState;
  glEnd := FakeGlEnd;
  glEndList := FakeGlEndList;
  glFinish := FakeGlFinish;
  glFlush := FakeGlFlush;
  glFogf := FakeGlFogf;
  glFogfv := FakeGlFogfv;
  glFogi := FakeGlFogi;
  glGenLists := FakeGlGenLists;
  glGenTextures := FakeGlGenTextures;
  glGetIntegerv := FakeGlGetIntegerv;
  glGetString := FakeGlGetString;
  glGetTexParameteriv := FakeGlGetTexParameteriv;
  glHint := FakeGlHint;
  glLoadIdentity := FakeGlLoadIdentity;
  glMatrixMode := FakeGlMatrixMode;
  glMultMatrixd := FakeGlMultMatrixd;
  glMultMatrixf := FakeGlMultMatrixf;
  glNewList := FakeGlNewList;
  glNormal3f := FakeGlNormal3f;
  glOrtho := FakeGlOrtho;
  glPixelStorei := FakeGlPixelStorei;
  glPolygonMode := FakeGlPolygonMode;
  glPopAttrib := FakeGlPopAttrib;
  glPopMatrix := FakeGlPopMatrix;
  glPushAttrib := FakeGlPushAttrib;
  glPushMatrix := FakeGlPushMatrix;
  glReadPixels := FakeGlReadPixels;
  glRotatef := FakeGlRotatef;
  glScalef := FakeGlScalef;
  glScissor := FakeGlScissor;
  glShadeModel := FakeGlShadeModel;
  glStencilFunc := FakeGlStencilFunc;
  glStencilOp := FakeGlStencilOp;
  glTexCoord2f := FakeGlTexCoord2f;
  glTexCoord2fv := FakeGlTexCoord2fv;
  glTexCoordPointer := FakeGlTexCoordPointer;
  glTexEnvf := FakeGlTexEnvf;
  glTexEnvi := FakeGlTexEnvi;
  glTexGenf := FakeGlTexGenf;
  glTexGenfv := FakeGlTexGenfv;
  glTexGeni := FakeGlTexGeni;
  glTexImage2D := FakeGlTexImage2D;
  glTexImage3D := FakeGlTexImage3D;
  glTexParameterf := FakeGlTexParameterf;
  glTexParameteri := FakeGlTexParameteri;
  glTexSubImage2D := FakeGlTexSubImage2D;
  glTexSubImage3D := FakeGlTexSubImage3D;
  glTranslatef := FakeGlTranslatef;
  gluBuild2DMipmaps := FakeGluBuild2DMipmaps;
  gluPerspective := FakeGluPerspective;
  glVertex2f := FakeGlVertex2f;
  glVertex2i := FakeGlVertex2i;
  glVertex3f := FakeGlVertex3f;
  glVertex3fv := FakeGlVertex3fv;
  glVertexPointer := FakeGlVertexPointer;
  glViewport := FakeGlViewport;
  glActiveStencilFaceEXT := FakeGlActiveStencilFaceEXT;
  glBindProgramARB := FakeGlBindProgramARB;
  glClearStencil := FakeGlClearStencil;
  glClientActiveTextureARB := FakeGlClientActiveTextureARB;
  glColor3fv := FakeGlColor3fv;
  glColorPointer := FakeGlColorPointer;
  glCompressedTexImage2DARB := FakeGlCompressedTexImage2DARB;
  glCopyTexImage2D := FakeGlCopyTexImage2D;
  glCopyTexSubImage2D := FakeGlCopyTexSubImage2D;
  glCullFace := FakeGlCullFace;
  glDeleteProgramsARB := FakeGlDeleteProgramsARB;
  glDepthBoundsEXT := FakeGlDepthBoundsEXT;
  glDepthRange := FakeGlDepthRange;
  glDisableVertexAttribArrayARB := FakeGlDisableVertexAttribArrayARB;
  glDrawBuffer := FakeGlDrawBuffer;
  glDrawElements := FakeGlDrawElements;
  glEnableVertexAttribArrayARB := FakeGlEnableVertexAttribArrayARB;
  glGenProgramsARB := FakeGlGenProgramsARB;
  glGetError := FakeGlGetError;
  glLoadMatrixf := FakeGlLoadMatrixf;
  glNormalPointer := FakeGlNormalPointer;
  glPolygonOffset := FakeGlPolygonOffset;
  glProgramEnvParameter4fvARB := FakeGlProgramEnvParameter4fvARB;
  glProgramLocalParameter4fvARB := FakeGlProgramLocalParameter4fvARB;
  glProgramStringARB := FakeGlProgramStringARB;
  glReadBuffer := FakeGlReadBuffer;
  glStencilMask := FakeGlStencilMask;
  glTexEnvfv := FakeGlTexEnvfv;
  glTexParameterfv := FakeGlTexParameterfv;
  glVertexAttribPointerARB := FakeGlVertexAttribPointerARB;
end;

procedure TTestOpenGlThunkCalls.Setup;
var
  LIndex: Integer;
begin
  GCalls := 0;
  GForwarded := nil;
  FTable := CreateGlHookTable;
  SetLength(FSaved, FTable.Count);
  for LIndex := 0 to FTable.Count - 1 do
    FSaved[LIndex] := FTable.Slot(LIndex)^;
  AssignFakes;
  FRecorder := TFakeLineRecorder.Create;
  FRecorderReference := FRecorder;
  GlSessionStart(FRecorderReference);
  FInstaller := TGlHookInstaller.Create(FTable);
  FInstaller.Install;
end;

procedure TTestOpenGlThunkCalls.TearDown;
var
  LIndex: Integer;
begin
  FInstaller.Uninstall;
  FreeAndNil(FInstaller);
  GlSessionStop;
  for LIndex := 0 to FTable.Count - 1 do
    FTable.Slot(LIndex)^ := FSaved[LIndex];
  FTable := nil;
  FRecorder := nil;
  FRecorderReference := nil;
end;

procedure TTestOpenGlThunkCalls.CheckForwarded(const AExpected: array of string);
var
  LIndex: Integer;
begin
  Assert.AreEqual(1, GCalls, 'chiamate alla funzione originale');
  Assert.AreEqual(Integer(Length(AExpected)), Integer(Length(GForwarded)), 'argomenti inoltrati');
  for LIndex := 0 to High(AExpected) do
    Assert.AreEqual(AExpected[LIndex], GForwarded[LIndex], 'argomento ' + IntToStr(LIndex));
end;

procedure TTestOpenGlThunkCalls.CheckRecorded(const AName: string; const AValues: array of TGlValue);
var
  LEncoder: TGlCallEncoder;
begin
  Assert.AreEqual(1, Integer(FRecorder.Lines.Count), 'righe scritte');
  LEncoder := TGlCallEncoder.Create;
  try
    Assert.AreEqual(LEncoder.Encode(AName, AValues), FRecorder.Lines[0]);
  finally
    LEncoder.Free;
  end;
end;

procedure TTestOpenGlThunkCalls.DovrebbeSostituireTutteLeFunzioniDellaTabella;
var
  LIndex: Integer;
begin
  Assert.AreEqual(0, Integer(Length(FInstaller.Missing)));
  for LIndex := 0 to FTable.Count - 1 do
    Assert.IsTrue(FTable.Slot(LIndex)^ = FTable.Thunk(LIndex), FTable.Name(LIndex));
end;

procedure TTestOpenGlThunkCalls.DovrebbeInoltrareSenzaScrivereFuoriDallaSessione;
begin
  GlSessionStop;
  glBegin(4);
  Assert.AreEqual(1, GCalls);
  Assert.AreEqual(0, Integer(FRecorder.Lines.Count));
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glActiveTextureARB;
begin
  glActiveTextureARB(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glActiveTextureARB', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glAlphaFunc;
begin
  glAlphaFunc(4097, 2.5);
  CheckForwarded(['4097',
    FloatToStr(2.5)]);
  CheckRecorded('glAlphaFunc', [TGlValue.FromEnum(4097),
    TGlValue.FromSingle(2.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glBegin;
begin
  glBegin(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glBegin', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glBindTexture;
begin
  glBindTexture(4097, 3);
  CheckForwarded(['4097',
    '3']);
  CheckRecorded('glBindTexture', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glBlendEquation;
begin
  glBlendEquation(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glBlendEquation', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glBlendFunc;
begin
  glBlendFunc(4097, 4098);
  CheckForwarded(['4097',
    '4098']);
  CheckRecorded('glBlendFunc', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glCallList;
begin
  glCallList(2);
  CheckForwarded(['2']);
  CheckRecorded('glCallList', [TGlValue.FromInteger(2)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glClear;
begin
  glClear(2);
  CheckForwarded(['2']);
  CheckRecorded('glClear', [TGlValue.FromInteger(2)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glClearColor;
begin
  glClearColor(1.5, 2.5, 3.5, 4.5);
  CheckForwarded([FloatToStr(1.5),
    FloatToStr(2.5),
    FloatToStr(3.5),
    FloatToStr(4.5)]);
  CheckRecorded('glClearColor', [TGlValue.FromSingle(1.5),
    TGlValue.FromSingle(2.5),
    TGlValue.FromSingle(3.5),
    TGlValue.FromSingle(4.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glClearDepth;
begin
  glClearDepth(1.25);
  CheckForwarded([FloatToStr(1.25)]);
  CheckRecorded('glClearDepth', [TGlValue.FromDouble(1.25)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glColor3f;
begin
  glColor3f(1.5, 2.5, 3.5);
  CheckForwarded([FloatToStr(1.5),
    FloatToStr(2.5),
    FloatToStr(3.5)]);
  CheckRecorded('glColor3f', [TGlValue.FromSingle(1.5),
    TGlValue.FromSingle(2.5),
    TGlValue.FromSingle(3.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glColor4f;
begin
  glColor4f(1.5, 2.5, 3.5, 4.5);
  CheckForwarded([FloatToStr(1.5),
    FloatToStr(2.5),
    FloatToStr(3.5),
    FloatToStr(4.5)]);
  CheckRecorded('glColor4f', [TGlValue.FromSingle(1.5),
    TGlValue.FromSingle(2.5),
    TGlValue.FromSingle(3.5),
    TGlValue.FromSingle(4.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glColor4fv;
begin
  glColor4fv(PGLfloat(@GData[8]));
  CheckForwarded([IntToStr(NativeInt(@GData[8]))]);
  CheckRecorded('glColor4fv', [TGlValue.FromPointer(@GData[8])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glColorMask;
begin
  glColorMask(GLboolean(1), GLboolean(0), GLboolean(1), GLboolean(0));
  CheckForwarded([IntToStr(Int64(GLboolean(1))),
    IntToStr(Int64(GLboolean(0))),
    IntToStr(Int64(GLboolean(1))),
    IntToStr(Int64(GLboolean(0)))]);
  CheckRecorded('glColorMask', [TGlValue.FromInteger(Int64(GLboolean(1))),
    TGlValue.FromInteger(Int64(GLboolean(0))),
    TGlValue.FromInteger(Int64(GLboolean(1))),
    TGlValue.FromInteger(Int64(GLboolean(0)))]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glColorTableEXT;
begin
  glColorTableEXT(4097, 4098, 4, 4100, 4101, PGLvoid(@GData[48]));
  CheckForwarded(['4097',
    '4098',
    '4',
    '4100',
    '4101',
    IntToStr(NativeInt(@GData[48]))]);
  CheckRecorded('glColorTableEXT', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098),
    TGlValue.FromInteger(4),
    TGlValue.FromEnum(4100),
    TGlValue.FromEnum(4101),
    TGlValue.FromPointer(@GData[48])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glDeleteLists;
begin
  glDeleteLists(2, 3);
  CheckForwarded(['2',
    '3']);
  CheckRecorded('glDeleteLists', [TGlValue.FromInteger(2),
    TGlValue.FromInteger(3)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glDeleteTextures;
begin
  glDeleteTextures(2, PGLuint(@GData[16]));
  CheckForwarded(['2',
    IntToStr(NativeInt(@GData[16]))]);
  CheckRecorded('glDeleteTextures', [TGlValue.FromInteger(2),
    TGlValue.FromPointer(@GData[16])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glDepthFunc;
begin
  glDepthFunc(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glDepthFunc', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glDepthMask;
begin
  glDepthMask(GLboolean(1));
  CheckForwarded([IntToStr(Int64(GLboolean(1)))]);
  CheckRecorded('glDepthMask', [TGlValue.FromInteger(Int64(GLboolean(1)))]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glDisable;
begin
  glDisable(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glDisable', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glDisableClientState;
begin
  glDisableClientState(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glDisableClientState', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glDrawArrays;
begin
  glDrawArrays(4097, 3, 4);
  CheckForwarded(['4097',
    '3',
    '4']);
  CheckRecorded('glDrawArrays', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3),
    TGlValue.FromInteger(4)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glEnable;
begin
  glEnable(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glEnable', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glEnableClientState;
begin
  glEnableClientState(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glEnableClientState', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glEnd;
begin
  glEnd;
  CheckForwarded([]);
  CheckRecorded('glEnd', []);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glEndList;
begin
  glEndList;
  CheckForwarded([]);
  CheckRecorded('glEndList', []);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glFinish;
begin
  glFinish;
  CheckForwarded([]);
  CheckRecorded('glFinish', []);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glFlush;
begin
  glFlush;
  CheckForwarded([]);
  CheckRecorded('glFlush', []);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glFogf;
begin
  glFogf(4097, 2.5);
  CheckForwarded(['4097',
    FloatToStr(2.5)]);
  CheckRecorded('glFogf', [TGlValue.FromEnum(4097),
    TGlValue.FromSingle(2.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glFogfv;
begin
  glFogfv(4097, PGLfloat(@GData[16]));
  CheckForwarded(['4097',
    IntToStr(NativeInt(@GData[16]))]);
  CheckRecorded('glFogfv', [TGlValue.FromEnum(4097),
    TGlValue.FromPointer(@GData[16])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glFogi;
begin
  glFogi(4097, 3);
  CheckForwarded(['4097',
    '3']);
  CheckRecorded('glFogi', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glGenLists;
begin
  Assert.AreEqual(Int64(FAKE_RESULT), Int64(glGenLists(2)));
  CheckForwarded(['2']);
  CheckRecorded('glGenLists', [TGlValue.FromInteger(2)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glGenTextures;
begin
  glGenTextures(2, PGLuint(@GData[16]));
  CheckForwarded(['2',
    IntToStr(NativeInt(@GData[16]))]);
  CheckRecorded('glGenTextures', [TGlValue.FromInteger(2),
    TGlValue.FromPointer(@GData[16])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glGetIntegerv;
begin
  glGetIntegerv(4097, PGLint(@GData[16]));
  CheckForwarded(['4097',
    IntToStr(NativeInt(@GData[16]))]);
  CheckRecorded('glGetIntegerv', [TGlValue.FromEnum(4097),
    TGlValue.FromPointer(@GData[16])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glGetString;
begin
  Assert.AreEqual('finto', string(AnsiString(glGetString(4097))));
  CheckForwarded(['4097']);
  CheckRecorded('glGetString', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glGetTexParameteriv;
begin
  glGetTexParameteriv(4097, 4098, PGLint(@GData[24]));
  CheckForwarded(['4097',
    '4098',
    IntToStr(NativeInt(@GData[24]))]);
  CheckRecorded('glGetTexParameteriv', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098),
    TGlValue.FromPointer(@GData[24])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glHint;
begin
  glHint(4097, 4098);
  CheckForwarded(['4097',
    '4098']);
  CheckRecorded('glHint', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glLoadIdentity;
begin
  glLoadIdentity;
  CheckForwarded([]);
  CheckRecorded('glLoadIdentity', []);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glMatrixMode;
begin
  glMatrixMode(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glMatrixMode', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glMultMatrixd;
begin
  glMultMatrixd(PGLdouble(@GData[8]));
  CheckForwarded([IntToStr(NativeInt(@GData[8]))]);
  CheckRecorded('glMultMatrixd', [TGlValue.FromPointer(@GData[8])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glMultMatrixf;
begin
  glMultMatrixf(PGLfloat(@GData[8]));
  CheckForwarded([IntToStr(NativeInt(@GData[8]))]);
  CheckRecorded('glMultMatrixf', [TGlValue.FromPointer(@GData[8])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glNewList;
begin
  glNewList(2, 4098);
  CheckForwarded(['2',
    '4098']);
  CheckRecorded('glNewList', [TGlValue.FromInteger(2),
    TGlValue.FromEnum(4098)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glNormal3f;
begin
  glNormal3f(1.5, 2.5, 3.5);
  CheckForwarded([FloatToStr(1.5),
    FloatToStr(2.5),
    FloatToStr(3.5)]);
  CheckRecorded('glNormal3f', [TGlValue.FromSingle(1.5),
    TGlValue.FromSingle(2.5),
    TGlValue.FromSingle(3.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glOrtho;
begin
  glOrtho(1.25, 2.25, 3.25, 4.25, 5.25, 6.25);
  CheckForwarded([FloatToStr(1.25),
    FloatToStr(2.25),
    FloatToStr(3.25),
    FloatToStr(4.25),
    FloatToStr(5.25),
    FloatToStr(6.25)]);
  CheckRecorded('glOrtho', [TGlValue.FromDouble(1.25),
    TGlValue.FromDouble(2.25),
    TGlValue.FromDouble(3.25),
    TGlValue.FromDouble(4.25),
    TGlValue.FromDouble(5.25),
    TGlValue.FromDouble(6.25)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glPixelStorei;
begin
  glPixelStorei(4097, 3);
  CheckForwarded(['4097',
    '3']);
  CheckRecorded('glPixelStorei', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glPolygonMode;
begin
  glPolygonMode(4097, 4098);
  CheckForwarded(['4097',
    '4098']);
  CheckRecorded('glPolygonMode', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glPopAttrib;
begin
  glPopAttrib;
  CheckForwarded([]);
  CheckRecorded('glPopAttrib', []);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glPopMatrix;
begin
  glPopMatrix;
  CheckForwarded([]);
  CheckRecorded('glPopMatrix', []);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glPushAttrib;
begin
  glPushAttrib(2);
  CheckForwarded(['2']);
  CheckRecorded('glPushAttrib', [TGlValue.FromInteger(2)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glPushMatrix;
begin
  glPushMatrix;
  CheckForwarded([]);
  CheckRecorded('glPushMatrix', []);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glReadPixels;
begin
  glReadPixels(2, 3, 4, 5, 4101, 4102, PGLvoid(@GData[56]));
  CheckForwarded(['2',
    '3',
    '4',
    '5',
    '4101',
    '4102',
    IntToStr(NativeInt(@GData[56]))]);
  CheckRecorded('glReadPixels', [TGlValue.FromInteger(2),
    TGlValue.FromInteger(3),
    TGlValue.FromInteger(4),
    TGlValue.FromInteger(5),
    TGlValue.FromEnum(4101),
    TGlValue.FromEnum(4102),
    TGlValue.FromPointer(@GData[56])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glRotatef;
begin
  glRotatef(1.5, 2.5, 3.5, 4.5);
  CheckForwarded([FloatToStr(1.5),
    FloatToStr(2.5),
    FloatToStr(3.5),
    FloatToStr(4.5)]);
  CheckRecorded('glRotatef', [TGlValue.FromSingle(1.5),
    TGlValue.FromSingle(2.5),
    TGlValue.FromSingle(3.5),
    TGlValue.FromSingle(4.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glScalef;
begin
  glScalef(1.5, 2.5, 3.5);
  CheckForwarded([FloatToStr(1.5),
    FloatToStr(2.5),
    FloatToStr(3.5)]);
  CheckRecorded('glScalef', [TGlValue.FromSingle(1.5),
    TGlValue.FromSingle(2.5),
    TGlValue.FromSingle(3.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glScissor;
begin
  glScissor(2, 3, 4, 5);
  CheckForwarded(['2',
    '3',
    '4',
    '5']);
  CheckRecorded('glScissor', [TGlValue.FromInteger(2),
    TGlValue.FromInteger(3),
    TGlValue.FromInteger(4),
    TGlValue.FromInteger(5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glShadeModel;
begin
  glShadeModel(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glShadeModel', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glStencilFunc;
begin
  glStencilFunc(4097, 3, 4);
  CheckForwarded(['4097',
    '3',
    '4']);
  CheckRecorded('glStencilFunc', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3),
    TGlValue.FromInteger(4)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glStencilOp;
begin
  glStencilOp(4097, 4098, 4099);
  CheckForwarded(['4097',
    '4098',
    '4099']);
  CheckRecorded('glStencilOp', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098),
    TGlValue.FromEnum(4099)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexCoord2f;
begin
  glTexCoord2f(1.5, 2.5);
  CheckForwarded([FloatToStr(1.5),
    FloatToStr(2.5)]);
  CheckRecorded('glTexCoord2f', [TGlValue.FromSingle(1.5),
    TGlValue.FromSingle(2.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexCoord2fv;
begin
  glTexCoord2fv(PGLfloat(@GData[8]));
  CheckForwarded([IntToStr(NativeInt(@GData[8]))]);
  CheckRecorded('glTexCoord2fv', [TGlValue.FromPointer(@GData[8])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexCoordPointer;
begin
  glTexCoordPointer(2, 4098, 4, PGLvoid(@GData[32]));
  CheckForwarded(['2',
    '4098',
    '4',
    IntToStr(NativeInt(@GData[32]))]);
  CheckRecorded('glTexCoordPointer', [TGlValue.FromInteger(2),
    TGlValue.FromEnum(4098),
    TGlValue.FromInteger(4),
    TGlValue.FromPointer(@GData[32])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexEnvf;
begin
  glTexEnvf(4097, 4098, 3.5);
  CheckForwarded(['4097',
    '4098',
    FloatToStr(3.5)]);
  CheckRecorded('glTexEnvf', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098),
    TGlValue.FromSingle(3.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexEnvi;
begin
  glTexEnvi(4097, 4098, 4);
  CheckForwarded(['4097',
    '4098',
    '4']);
  CheckRecorded('glTexEnvi', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098),
    TGlValue.FromInteger(4)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexGenf;
begin
  glTexGenf(4097, 4098, 3.5);
  CheckForwarded(['4097',
    '4098',
    FloatToStr(3.5)]);
  CheckRecorded('glTexGenf', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098),
    TGlValue.FromSingle(3.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexGenfv;
begin
  glTexGenfv(4097, 4098, PGLfloat(@GData[24]));
  CheckForwarded(['4097',
    '4098',
    IntToStr(NativeInt(@GData[24]))]);
  CheckRecorded('glTexGenfv', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098),
    TGlValue.FromPointer(@GData[24])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexGeni;
begin
  glTexGeni(4097, 4098, 4);
  CheckForwarded(['4097',
    '4098',
    '4']);
  CheckRecorded('glTexGeni', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098),
    TGlValue.FromInteger(4)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexImage2D;
begin
  glTexImage2D(4097, 3, 4, 5, 6, 7, 4103, 4104, PGLvoid(@GData[72]));
  CheckForwarded(['4097',
    '3',
    '4',
    '5',
    '6',
    '7',
    '4103',
    '4104',
    IntToStr(NativeInt(@GData[72]))]);
  CheckRecorded('glTexImage2D', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3),
    TGlValue.FromInteger(4),
    TGlValue.FromInteger(5),
    TGlValue.FromInteger(6),
    TGlValue.FromInteger(7),
    TGlValue.FromEnum(4103),
    TGlValue.FromEnum(4104),
    TGlValue.FromPointer(@GData[72])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexImage3D;
begin
  glTexImage3D(4097, 3, 4, 5, 6, 7, 8, 4104, 4105, PGLvoid(@GData[80]));
  CheckForwarded(['4097',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '4104',
    '4105',
    IntToStr(NativeInt(@GData[80]))]);
  CheckRecorded('glTexImage3D', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3),
    TGlValue.FromInteger(4),
    TGlValue.FromInteger(5),
    TGlValue.FromInteger(6),
    TGlValue.FromInteger(7),
    TGlValue.FromInteger(8),
    TGlValue.FromEnum(4104),
    TGlValue.FromEnum(4105),
    TGlValue.FromPointer(@GData[80])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexParameterf;
begin
  glTexParameterf(4097, 4098, 3.5);
  CheckForwarded(['4097',
    '4098',
    FloatToStr(3.5)]);
  CheckRecorded('glTexParameterf', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098),
    TGlValue.FromSingle(3.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexParameteri;
begin
  glTexParameteri(4097, 4098, 4);
  CheckForwarded(['4097',
    '4098',
    '4']);
  CheckRecorded('glTexParameteri', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098),
    TGlValue.FromInteger(4)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexSubImage2D;
begin
  glTexSubImage2D(4097, 3, 4, 5, 6, 7, 4103, 4104, PGLvoid(@GData[72]));
  CheckForwarded(['4097',
    '3',
    '4',
    '5',
    '6',
    '7',
    '4103',
    '4104',
    IntToStr(NativeInt(@GData[72]))]);
  CheckRecorded('glTexSubImage2D', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3),
    TGlValue.FromInteger(4),
    TGlValue.FromInteger(5),
    TGlValue.FromInteger(6),
    TGlValue.FromInteger(7),
    TGlValue.FromEnum(4103),
    TGlValue.FromEnum(4104),
    TGlValue.FromPointer(@GData[72])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexSubImage3D;
begin
  glTexSubImage3D(4097, 3, 4, 5, 6, 7, 8, 9, 4105, 4106, PGLvoid(@GData[88]));
  CheckForwarded(['4097',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '4105',
    '4106',
    IntToStr(NativeInt(@GData[88]))]);
  CheckRecorded('glTexSubImage3D', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3),
    TGlValue.FromInteger(4),
    TGlValue.FromInteger(5),
    TGlValue.FromInteger(6),
    TGlValue.FromInteger(7),
    TGlValue.FromInteger(8),
    TGlValue.FromInteger(9),
    TGlValue.FromEnum(4105),
    TGlValue.FromEnum(4106),
    TGlValue.FromPointer(@GData[88])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTranslatef;
begin
  glTranslatef(1.5, 2.5, 3.5);
  CheckForwarded([FloatToStr(1.5),
    FloatToStr(2.5),
    FloatToStr(3.5)]);
  CheckRecorded('glTranslatef', [TGlValue.FromSingle(1.5),
    TGlValue.FromSingle(2.5),
    TGlValue.FromSingle(3.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_gluBuild2DMipmaps;
begin
  Assert.AreEqual(Int64(FAKE_RESULT), Int64(gluBuild2DMipmaps(4097, 3, 4, 5, 4101, 4102, Pointer(@GData[56]))));
  CheckForwarded(['4097',
    '3',
    '4',
    '5',
    '4101',
    '4102',
    IntToStr(NativeInt(@GData[56]))]);
  CheckRecorded('gluBuild2DMipmaps', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3),
    TGlValue.FromInteger(4),
    TGlValue.FromInteger(5),
    TGlValue.FromEnum(4101),
    TGlValue.FromEnum(4102),
    TGlValue.FromPointer(@GData[56])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_gluPerspective;
begin
  gluPerspective(1.25, 2.25, 3.25, 4.25);
  CheckForwarded([FloatToStr(1.25),
    FloatToStr(2.25),
    FloatToStr(3.25),
    FloatToStr(4.25)]);
  CheckRecorded('gluPerspective', [TGlValue.FromDouble(1.25),
    TGlValue.FromDouble(2.25),
    TGlValue.FromDouble(3.25),
    TGlValue.FromDouble(4.25)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glVertex2f;
begin
  glVertex2f(1.5, 2.5);
  CheckForwarded([FloatToStr(1.5),
    FloatToStr(2.5)]);
  CheckRecorded('glVertex2f', [TGlValue.FromSingle(1.5),
    TGlValue.FromSingle(2.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glVertex2i;
begin
  glVertex2i(2, 3);
  CheckForwarded(['2',
    '3']);
  CheckRecorded('glVertex2i', [TGlValue.FromInteger(2),
    TGlValue.FromInteger(3)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glVertex3f;
begin
  glVertex3f(1.5, 2.5, 3.5);
  CheckForwarded([FloatToStr(1.5),
    FloatToStr(2.5),
    FloatToStr(3.5)]);
  CheckRecorded('glVertex3f', [TGlValue.FromSingle(1.5),
    TGlValue.FromSingle(2.5),
    TGlValue.FromSingle(3.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glVertex3fv;
begin
  glVertex3fv(PGLfloat(@GData[8]));
  CheckForwarded([IntToStr(NativeInt(@GData[8]))]);
  CheckRecorded('glVertex3fv', [TGlValue.FromPointer(@GData[8])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glVertexPointer;
begin
  glVertexPointer(2, 4098, 4, PGLvoid(@GData[32]));
  CheckForwarded(['2',
    '4098',
    '4',
    IntToStr(NativeInt(@GData[32]))]);
  CheckRecorded('glVertexPointer', [TGlValue.FromInteger(2),
    TGlValue.FromEnum(4098),
    TGlValue.FromInteger(4),
    TGlValue.FromPointer(@GData[32])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glViewport;
begin
  glViewport(2, 3, 4, 5);
  CheckForwarded(['2',
    '3',
    '4',
    '5']);
  CheckRecorded('glViewport', [TGlValue.FromInteger(2),
    TGlValue.FromInteger(3),
    TGlValue.FromInteger(4),
    TGlValue.FromInteger(5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glActiveStencilFaceEXT;
begin
  glActiveStencilFaceEXT(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glActiveStencilFaceEXT', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glBindProgramARB;
begin
  glBindProgramARB(4097, 3);
  CheckForwarded(['4097',
    '3']);
  CheckRecorded('glBindProgramARB', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glClearStencil;
begin
  glClearStencil(2);
  CheckForwarded(['2']);
  CheckRecorded('glClearStencil', [TGlValue.FromInteger(2)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glClientActiveTextureARB;
begin
  glClientActiveTextureARB(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glClientActiveTextureARB', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glColor3fv;
begin
  glColor3fv(PGLfloat(@GData[8]));
  CheckForwarded([IntToStr(NativeInt(@GData[8]))]);
  CheckRecorded('glColor3fv', [TGlValue.FromPointer(@GData[8])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glColorPointer;
begin
  glColorPointer(2, 4098, 4, PGLvoid(@GData[32]));
  CheckForwarded(['2',
    '4098',
    '4',
    IntToStr(NativeInt(@GData[32]))]);
  CheckRecorded('glColorPointer', [TGlValue.FromInteger(2),
    TGlValue.FromEnum(4098),
    TGlValue.FromInteger(4),
    TGlValue.FromPointer(@GData[32])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glCompressedTexImage2DARB;
begin
  glCompressedTexImage2DARB(4097, 3, 4099, 5, 6, 7, 8, PGLvoid(@GData[64]));
  CheckForwarded(['4097',
    '3',
    '4099',
    '5',
    '6',
    '7',
    '8',
    IntToStr(NativeInt(@GData[64]))]);
  CheckRecorded('glCompressedTexImage2DARB', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3),
    TGlValue.FromEnum(4099),
    TGlValue.FromInteger(5),
    TGlValue.FromInteger(6),
    TGlValue.FromInteger(7),
    TGlValue.FromInteger(8),
    TGlValue.FromPointer(@GData[64])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glCopyTexImage2D;
begin
  glCopyTexImage2D(4097, 3, 4099, 5, 6, 7, 8, 9);
  CheckForwarded(['4097',
    '3',
    '4099',
    '5',
    '6',
    '7',
    '8',
    '9']);
  CheckRecorded('glCopyTexImage2D', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3),
    TGlValue.FromEnum(4099),
    TGlValue.FromInteger(5),
    TGlValue.FromInteger(6),
    TGlValue.FromInteger(7),
    TGlValue.FromInteger(8),
    TGlValue.FromInteger(9)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glCopyTexSubImage2D;
begin
  glCopyTexSubImage2D(4097, 3, 4, 5, 6, 7, 8, 9);
  CheckForwarded(['4097',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9']);
  CheckRecorded('glCopyTexSubImage2D', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3),
    TGlValue.FromInteger(4),
    TGlValue.FromInteger(5),
    TGlValue.FromInteger(6),
    TGlValue.FromInteger(7),
    TGlValue.FromInteger(8),
    TGlValue.FromInteger(9)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glCullFace;
begin
  glCullFace(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glCullFace', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glDeleteProgramsARB;
begin
  glDeleteProgramsARB(2, PGLuint(@GData[16]));
  CheckForwarded(['2',
    IntToStr(NativeInt(@GData[16]))]);
  CheckRecorded('glDeleteProgramsARB', [TGlValue.FromInteger(2),
    TGlValue.FromPointer(@GData[16])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glDepthBoundsEXT;
begin
  glDepthBoundsEXT(1.25, 2.25);
  CheckForwarded([FloatToStr(1.25),
    FloatToStr(2.25)]);
  CheckRecorded('glDepthBoundsEXT', [TGlValue.FromDouble(1.25),
    TGlValue.FromDouble(2.25)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glDepthRange;
begin
  glDepthRange(1.25, 2.25);
  CheckForwarded([FloatToStr(1.25),
    FloatToStr(2.25)]);
  CheckRecorded('glDepthRange', [TGlValue.FromDouble(1.25),
    TGlValue.FromDouble(2.25)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glDisableVertexAttribArrayARB;
begin
  glDisableVertexAttribArrayARB(2);
  CheckForwarded(['2']);
  CheckRecorded('glDisableVertexAttribArrayARB', [TGlValue.FromInteger(2)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glDrawBuffer;
begin
  glDrawBuffer(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glDrawBuffer', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glDrawElements;
begin
  glDrawElements(4097, 3, 4099, PGLvoid(@GData[32]));
  CheckForwarded(['4097',
    '3',
    '4099',
    IntToStr(NativeInt(@GData[32]))]);
  CheckRecorded('glDrawElements', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3),
    TGlValue.FromEnum(4099),
    TGlValue.FromPointer(@GData[32])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glEnableVertexAttribArrayARB;
begin
  glEnableVertexAttribArrayARB(2);
  CheckForwarded(['2']);
  CheckRecorded('glEnableVertexAttribArrayARB', [TGlValue.FromInteger(2)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glGenProgramsARB;
begin
  glGenProgramsARB(2, PGLuint(@GData[16]));
  CheckForwarded(['2',
    IntToStr(NativeInt(@GData[16]))]);
  CheckRecorded('glGenProgramsARB', [TGlValue.FromInteger(2),
    TGlValue.FromPointer(@GData[16])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glGetError;
begin
  Assert.AreEqual(Int64(FAKE_RESULT), Int64(glGetError));
  CheckForwarded([]);
  CheckRecorded('glGetError', []);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glLoadMatrixf;
begin
  glLoadMatrixf(PGLfloat(@GData[8]));
  CheckForwarded([IntToStr(NativeInt(@GData[8]))]);
  CheckRecorded('glLoadMatrixf', [TGlValue.FromPointer(@GData[8])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glNormalPointer;
begin
  glNormalPointer(4097, 3, PGLvoid(@GData[24]));
  CheckForwarded(['4097',
    '3',
    IntToStr(NativeInt(@GData[24]))]);
  CheckRecorded('glNormalPointer', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3),
    TGlValue.FromPointer(@GData[24])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glPolygonOffset;
begin
  glPolygonOffset(1.5, 2.5);
  CheckForwarded([FloatToStr(1.5),
    FloatToStr(2.5)]);
  CheckRecorded('glPolygonOffset', [TGlValue.FromSingle(1.5),
    TGlValue.FromSingle(2.5)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glProgramEnvParameter4fvARB;
begin
  glProgramEnvParameter4fvARB(4097, 3, PGLfloat(@GData[24]));
  CheckForwarded(['4097',
    '3',
    IntToStr(NativeInt(@GData[24]))]);
  CheckRecorded('glProgramEnvParameter4fvARB', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3),
    TGlValue.FromPointer(@GData[24])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glProgramLocalParameter4fvARB;
begin
  glProgramLocalParameter4fvARB(4097, 3, PGLfloat(@GData[24]));
  CheckForwarded(['4097',
    '3',
    IntToStr(NativeInt(@GData[24]))]);
  CheckRecorded('glProgramLocalParameter4fvARB', [TGlValue.FromEnum(4097),
    TGlValue.FromInteger(3),
    TGlValue.FromPointer(@GData[24])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glProgramStringARB;
begin
  glProgramStringARB(4097, 4098, 4, PGLvoid(@GData[32]));
  CheckForwarded(['4097',
    '4098',
    '4',
    IntToStr(NativeInt(@GData[32]))]);
  CheckRecorded('glProgramStringARB', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098),
    TGlValue.FromInteger(4),
    TGlValue.FromPointer(@GData[32])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glReadBuffer;
begin
  glReadBuffer(4097);
  CheckForwarded(['4097']);
  CheckRecorded('glReadBuffer', [TGlValue.FromEnum(4097)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glStencilMask;
begin
  glStencilMask(2);
  CheckForwarded(['2']);
  CheckRecorded('glStencilMask', [TGlValue.FromInteger(2)]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexEnvfv;
begin
  glTexEnvfv(4097, 4098, PGLfloat(@GData[24]));
  CheckForwarded(['4097',
    '4098',
    IntToStr(NativeInt(@GData[24]))]);
  CheckRecorded('glTexEnvfv', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098),
    TGlValue.FromPointer(@GData[24])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glTexParameterfv;
begin
  glTexParameterfv(4097, 4098, PGLfloat(@GData[24]));
  CheckForwarded(['4097',
    '4098',
    IntToStr(NativeInt(@GData[24]))]);
  CheckRecorded('glTexParameterfv', [TGlValue.FromEnum(4097),
    TGlValue.FromEnum(4098),
    TGlValue.FromPointer(@GData[24])]);
end;

procedure TTestOpenGlThunkCalls.DovrebbeRegistrareEInoltrare_glVertexAttribPointerARB;
begin
  glVertexAttribPointerARB(2, 3, 4099, GLboolean(0), 6, PGLvoid(@GData[48]));
  CheckForwarded(['2',
    '3',
    '4099',
    IntToStr(Int64(GLboolean(0))),
    '6',
    IntToStr(NativeInt(@GData[48]))]);
  CheckRecorded('glVertexAttribPointerARB', [TGlValue.FromInteger(2),
    TGlValue.FromInteger(3),
    TGlValue.FromEnum(4099),
    TGlValue.FromInteger(Int64(GLboolean(0))),
    TGlValue.FromInteger(6),
    TGlValue.FromPointer(@GData[48])]);
end;

end.

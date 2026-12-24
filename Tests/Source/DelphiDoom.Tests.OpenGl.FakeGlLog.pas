{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the OpenGL scene - fake OpenGL functions that log      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.OpenGl.FakeGlLog;

interface

uses
  System.Classes;

type
  /// <summary>
  ///   Puts in the function variables of dglOpenGL the few calls that the light painter makes, each one
  ///   writing a line in a list (floats as the hexadecimal bits, so a difference of one bit is seen), and
  ///   gives the real variables back: no context, no window, no driver
  /// </summary>
  TFakeGlLog = class(TObject)
  strict private
    FSavedPushMatrix: Pointer;
    FSavedPopMatrix: Pointer;
    FSavedTranslatef: Pointer;
    FSavedRotatef: Pointer;
    FSavedBegin: Pointer;
    FSavedEnd: Pointer;
    FSavedColor4f: Pointer;
    FSavedVertex3f: Pointer;
    FSavedMatrixMode: Pointer;
    FSavedDepthMask: Pointer;
    FSavedEnable: Pointer;
    FSavedDisable: Pointer;
    FSavedBlendFunc: Pointer;
    FSavedLoadIdentity: Pointer;
    FSavedOrtho: Pointer;
    FSavedGetIntegerv: Pointer;
    FSavedFinish: Pointer;
    FSavedFlush: Pointer;
    FInstalled: Boolean;
    FHookTargets: array of PPointer;
    FHookSaved: array of Pointer;
    /// <summary>Puts a fake in a function variable, remembering the real one for Restore</summary>
    procedure Hook(const ATarget: PPointer; const AFake: Pointer);
  public
    /// <summary>The lines written by the calls since the last Clear</summary>
    class var Lines: TStringList;
    /// <summary>The four values glGetIntegerv(GL_VIEWPORT) gives</summary>
    class var Viewport: array[0..3] of Integer;
    /// <summary>What glGetIntegerv(GL_MAX_TEXTURE_SIZE) and (GL_MAX_3D_TEXTURE_SIZE) give</summary>
    class var MaxTextureSize: Integer;
    class var MaxTexture3DSize: Integer;
    /// <summary>What glGetString(GL_VENDOR), (GL_RENDERER), (GL_VERSION) and (GL_EXTENSIONS) give</summary>
    class var Vendor: AnsiString;
    class var Renderer: AnsiString;
    class var Version: AnsiString;
    class var Extensions: AnsiString;
    /// <summary>What wglGetProcAddress gives for every name (nil: the extension function is missing)</summary>
    class var ExtensionProc: Pointer;
    /// <summary>Installs the fakes; the calls go to Lines</summary>
    procedure Install;
    /// <summary>Gives the real variables back</summary>
    procedure Restore;
    /// <summary>Empties Lines</summary>
    class procedure Clear; static;
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL;

type
  TFloatQuad = array[0..3] of Single;
  PFloatQuad = ^TFloatQuad;

function Bits(const AValue: Single): string;
begin
  Result := IntToHex(PCardinal(@AValue)^, 8);
end;

function BitsD(const AValue: Double): string;
begin
  Result := IntToHex(PInt64(@AValue)^, 16);
end;

procedure FakePushMatrix; stdcall;
begin
  TFakeGlLog.Lines.Add('glPushMatrix');
end;

procedure FakePopMatrix; stdcall;
begin
  TFakeGlLog.Lines.Add('glPopMatrix');
end;

procedure FakeTranslatef(AX, AY, AZ: GLfloat); stdcall;
begin
  TFakeGlLog.Lines.Add('glTranslatef ' + Bits(AX) + ' ' + Bits(AY) + ' ' + Bits(AZ));
end;

procedure FakeRotatef(AAngle, AX, AY, AZ: GLfloat); stdcall;
begin
  TFakeGlLog.Lines.Add('glRotatef ' + Bits(AAngle) + ' ' + Bits(AX) + ' ' + Bits(AY) + ' ' + Bits(AZ));
end;

procedure FakeBegin(AMode: GLenum); stdcall;
begin
  TFakeGlLog.Lines.Add('glBegin ' + IntToHex(AMode, 4));
end;

procedure FakeEnd; stdcall;
begin
  TFakeGlLog.Lines.Add('glEnd');
end;

procedure FakeColor4f(ARed, AGreen, ABlue, AAlpha: GLfloat); stdcall;
begin
  TFakeGlLog.Lines.Add('glColor4f ' + Bits(ARed) + ' ' + Bits(AGreen) + ' ' + Bits(ABlue) + ' ' + Bits(AAlpha));
end;

procedure FakeVertex3f(AX, AY, AZ: GLfloat); stdcall;
begin
  TFakeGlLog.Lines.Add('glVertex3f ' + Bits(AX) + ' ' + Bits(AY) + ' ' + Bits(AZ));
end;

procedure FakeMatrixMode(AMode: GLenum); stdcall;
begin
  TFakeGlLog.Lines.Add('glMatrixMode ' + IntToHex(AMode, 4));
end;

procedure FakeDepthMask(AFlag: GLboolean); stdcall;
begin
  TFakeGlLog.Lines.Add('glDepthMask ' + IntToStr(Ord(AFlag <> False)));
end;

procedure FakeEnable(ACap: GLenum); stdcall;
begin
  TFakeGlLog.Lines.Add('glEnable ' + IntToHex(ACap, 4));
end;

procedure FakeDisable(ACap: GLenum); stdcall;
begin
  TFakeGlLog.Lines.Add('glDisable ' + IntToHex(ACap, 4));
end;

procedure FakeBlendFunc(ASfactor, ADfactor: GLenum); stdcall;
begin
  TFakeGlLog.Lines.Add('glBlendFunc ' + IntToHex(ASfactor, 4) + ' ' + IntToHex(ADfactor, 4));
end;

procedure FakeLoadIdentity; stdcall;
begin
  TFakeGlLog.Lines.Add('glLoadIdentity');
end;

procedure FakeOrtho(ALeft, ARight, ABottom, ATop, AZNear, AZFar: GLdouble); stdcall;
begin
  TFakeGlLog.Lines.Add('glOrtho ' + BitsD(ALeft) + ' ' + BitsD(ARight) + ' ' + BitsD(ABottom) + ' ' +
    BitsD(ATop) + ' ' + BitsD(AZNear) + ' ' + BitsD(AZFar));
end;

procedure FakeGetIntegerv(APname: GLenum; AParams: PGLint); stdcall;
begin
  TFakeGlLog.Lines.Add('glGetIntegerv ' + IntToHex(APname, 4));
  if APname = GL_VIEWPORT then
    Move(TFakeGlLog.Viewport, AParams^, SizeOf(TFakeGlLog.Viewport))
  else if APname = GL_MAX_TEXTURE_SIZE then
    AParams^ := TFakeGlLog.MaxTextureSize
  else if APname = GL_MAX_3D_TEXTURE_SIZE then
    AParams^ := TFakeGlLog.MaxTexture3DSize;
end;

function FakeGetString(AName: GLenum): PAnsiChar; stdcall;
begin
  TFakeGlLog.Lines.Add('glGetString ' + IntToHex(AName, 4));
  case AName of
    GL_VENDOR: Result := PAnsiChar(TFakeGlLog.Vendor);
    GL_RENDERER: Result := PAnsiChar(TFakeGlLog.Renderer);
    GL_VERSION: Result := PAnsiChar(TFakeGlLog.Version);
    GL_EXTENSIONS: Result := PAnsiChar(TFakeGlLog.Extensions);
  else
    Result := nil;
  end;
end;

function FakeGetProcAddress(AProcName: PAnsiChar): Pointer; stdcall;
begin
  TFakeGlLog.Lines.Add('wglGetProcAddress ' + string(AnsiString(AProcName)));
  Result := TFakeGlLog.ExtensionProc;
end;

procedure FakeViewport(AX, AY: GLint; AWidth, AHeight: GLsizei); stdcall;
begin
  TFakeGlLog.Lines.Add('glViewport ' + IntToStr(AX) + ' ' + IntToStr(AY) + ' ' + IntToStr(AWidth) + ' ' + IntToStr(AHeight));
end;

procedure FakeScissor(AX, AY: GLint; AWidth, AHeight: GLsizei); stdcall;
begin
  TFakeGlLog.Lines.Add('glScissor ' + IntToStr(AX) + ' ' + IntToStr(AY) + ' ' + IntToStr(AWidth) + ' ' + IntToStr(AHeight));
end;

procedure FakeClear(AMask: GLbitfield); stdcall;
begin
  TFakeGlLog.Lines.Add('glClear ' + IntToHex(AMask, 8));
end;

procedure FakeClearColor(ARed, AGreen, ABlue, AAlpha: GLclampf); stdcall;
begin
  TFakeGlLog.Lines.Add('glClearColor ' + Bits(ARed) + ' ' + Bits(AGreen) + ' ' + Bits(ABlue) + ' ' + Bits(AAlpha));
end;

procedure FakeClearDepth(ADepth: GLclampd); stdcall;
begin
  TFakeGlLog.Lines.Add('glClearDepth ' + BitsD(ADepth));
end;

procedure FakeHint(ATarget, AMode: GLenum); stdcall;
begin
  TFakeGlLog.Lines.Add('glHint ' + IntToHex(ATarget, 4) + ' ' + IntToHex(AMode, 4));
end;

procedure FakePixelStorei(APname: GLenum; AParam: GLint); stdcall;
begin
  TFakeGlLog.Lines.Add('glPixelStorei ' + IntToHex(APname, 4) + ' ' + IntToStr(AParam));
end;

procedure FakeDepthFunc(AFunc: GLenum); stdcall;
begin
  TFakeGlLog.Lines.Add('glDepthFunc ' + IntToHex(AFunc, 4));
end;

procedure FakeAlphaFunc(AFunc: GLenum; ARef: GLclampf); stdcall;
begin
  TFakeGlLog.Lines.Add('glAlphaFunc ' + IntToHex(AFunc, 4) + ' ' + Bits(ARef));
end;

procedure FakeTexEnvf(ATarget, APname: GLenum; AParam: GLfloat); stdcall;
begin
  TFakeGlLog.Lines.Add('glTexEnvf ' + IntToHex(ATarget, 4) + ' ' + IntToHex(APname, 4) + ' ' + Bits(AParam));
end;

procedure FakeTexGenf(ACoord, APname: GLenum; AParam: GLfloat); stdcall;
begin
  TFakeGlLog.Lines.Add('glTexGenf ' + IntToHex(ACoord, 4) + ' ' + IntToHex(APname, 4) + ' ' + Bits(AParam));
end;

procedure FakeTexGenfv(ACoord, APname: GLenum; const AParams: PGLfloat); stdcall;
var
  LValues: PFloatQuad;
begin
  // GL_EYE_PLANE (the only vector the scene sets) has four floats
  LValues := PFloatQuad(AParams);
  TFakeGlLog.Lines.Add('glTexGenfv ' + IntToHex(ACoord, 4) + ' ' + IntToHex(APname, 4) + ' ' + Bits(LValues[0]) +
    ' ' + Bits(LValues[1]) + ' ' + Bits(LValues[2]) + ' ' + Bits(LValues[3]));
end;

procedure FakeFogi(APname: GLenum; AParam: GLint); stdcall;
begin
  TFakeGlLog.Lines.Add('glFogi ' + IntToHex(APname, 4) + ' ' + IntToStr(AParam));
end;

procedure FakeShadeModel(AMode: GLenum); stdcall;
begin
  TFakeGlLog.Lines.Add('glShadeModel ' + IntToHex(AMode, 4));
end;

procedure FakeMultMatrixd(const AM: PGLdouble); stdcall;
var
  LIndex: Integer;
  LLine: string;
begin
  LLine := 'glMultMatrixd';
  for LIndex := 0 to 15 do
    LLine := LLine + ' ' + BitsD(PDouble(PByte(AM) + LIndex * SizeOf(Double))^);
  TFakeGlLog.Lines.Add(LLine);
end;

procedure FakePolygonMode(AFace, AMode: GLenum); stdcall;
begin
  TFakeGlLog.Lines.Add('glPolygonMode ' + IntToHex(AFace, 4) + ' ' + IntToHex(AMode, 4));
end;

procedure FakeBindTexture(ATarget: GLenum; ATexture: GLuint); stdcall;
begin
  TFakeGlLog.Lines.Add('glBindTexture ' + IntToHex(ATarget, 4) + ' ' + IntToStr(ATexture));
end;

procedure FakeVertex2f(AX, AY: GLfloat); stdcall;
begin
  TFakeGlLog.Lines.Add('glVertex2f ' + Bits(AX) + ' ' + Bits(AY));
end;

procedure FakeTexCoord2f(AText, ATValue: GLfloat); stdcall;
begin
  TFakeGlLog.Lines.Add('glTexCoord2f ' + Bits(AText) + ' ' + Bits(ATValue));
end;

procedure FakeVertex2i(AX, AY: GLint); stdcall;
begin
  TFakeGlLog.Lines.Add('glVertex2i ' + IntToStr(AX) + ' ' + IntToStr(AY));
end;

procedure FakeColor3f(ARed, AGreen, ABlue: GLfloat); stdcall;
begin
  TFakeGlLog.Lines.Add('glColor3f ' + Bits(ARed) + ' ' + Bits(AGreen) + ' ' + Bits(ABlue));
end;

procedure FakeFinish; stdcall;
begin
  TFakeGlLog.Lines.Add('glFinish');
end;

procedure FakeFlush; stdcall;
begin
  TFakeGlLog.Lines.Add('glFlush');
end;

procedure FakeFogf(APname: GLenum; AParam: GLfloat); stdcall;
begin
  TFakeGlLog.Lines.Add('glFogf ' + IntToHex(APname, 4) + ' ' + Bits(AParam));
end;

procedure FakeFogfv(APname: GLenum; AParams: PGLfloat); stdcall;
var
  LValues: PFloatQuad;
begin
  // GL_FOG_COLOR (the only vector the scene sets) has four floats
  LValues := PFloatQuad(AParams);
  TFakeGlLog.Lines.Add('glFogfv ' + IntToHex(APname, 4) + ' ' + Bits(LValues[0]) + ' ' + Bits(LValues[1]) + ' ' +
    Bits(LValues[2]) + ' ' + Bits(LValues[3]));
end;

{ TFakeGlLog }

procedure TFakeGlLog.Install;
begin
  if FInstalled then
    Exit;
  if not Assigned(Lines) then
    Lines := TStringList.Create;
  FSavedPushMatrix := @glPushMatrix;
  FSavedPopMatrix := @glPopMatrix;
  FSavedTranslatef := @glTranslatef;
  FSavedRotatef := @glRotatef;
  FSavedBegin := @glBegin;
  FSavedEnd := @glEnd;
  FSavedColor4f := @glColor4f;
  FSavedVertex3f := @glVertex3f;
  FSavedMatrixMode := @glMatrixMode;
  FSavedDepthMask := @glDepthMask;
  FSavedEnable := @glEnable;
  FSavedDisable := @glDisable;
  FSavedBlendFunc := @glBlendFunc;
  FSavedLoadIdentity := @glLoadIdentity;
  FSavedOrtho := @glOrtho;
  FSavedGetIntegerv := @glGetIntegerv;
  FSavedFinish := @glFinish;
  FSavedFlush := @glFlush;
  glPushMatrix := @FakePushMatrix;
  glPopMatrix := @FakePopMatrix;
  glTranslatef := @FakeTranslatef;
  glRotatef := @FakeRotatef;
  glBegin := @FakeBegin;
  glEnd := @FakeEnd;
  glColor4f := @FakeColor4f;
  glVertex3f := @FakeVertex3f;
  glMatrixMode := @FakeMatrixMode;
  glDepthMask := @FakeDepthMask;
  glEnable := @FakeEnable;
  glDisable := @FakeDisable;
  glBlendFunc := @FakeBlendFunc;
  glLoadIdentity := @FakeLoadIdentity;
  glOrtho := @FakeOrtho;
  glGetIntegerv := @FakeGetIntegerv;
  glFinish := @FakeFinish;
  glFlush := @FakeFlush;
  Hook(@@glFogf, @FakeFogf);
  Hook(@@glFogfv, @FakeFogfv);
  Hook(@@glGetString, @FakeGetString);
  Hook(@@wglGetProcAddress, @FakeGetProcAddress);
  Hook(@@glViewport, @FakeViewport);
  Hook(@@glScissor, @FakeScissor);
  Hook(@@glClear, @FakeClear);
  Hook(@@glClearColor, @FakeClearColor);
  Hook(@@glClearDepth, @FakeClearDepth);
  Hook(@@glHint, @FakeHint);
  Hook(@@glPixelStorei, @FakePixelStorei);
  Hook(@@glDepthFunc, @FakeDepthFunc);
  Hook(@@glAlphaFunc, @FakeAlphaFunc);
  Hook(@@glTexEnvf, @FakeTexEnvf);
  Hook(@@glTexGenf, @FakeTexGenf);
  Hook(@@glTexGenfv, @FakeTexGenfv);
  Hook(@@glFogi, @FakeFogi);
  Hook(@@glShadeModel, @FakeShadeModel);
  Hook(@@glMultMatrixd, @FakeMultMatrixd);
  Hook(@@glPolygonMode, @FakePolygonMode);
  Hook(@@glBindTexture, @FakeBindTexture);
  Hook(@@glVertex2f, @FakeVertex2f);
  Hook(@@glColor3f, @FakeColor3f);
  Hook(@@glTexCoord2f, @FakeTexCoord2f);
  Hook(@@glVertex2i, @FakeVertex2i);
  FInstalled := True;
  Clear;
end;

procedure TFakeGlLog.Hook(const ATarget: PPointer; const AFake: Pointer);
var
  LCount: Integer;
begin
  LCount := Length(FHookTargets);
  SetLength(FHookTargets, LCount + 1);
  SetLength(FHookSaved, LCount + 1);
  FHookTargets[LCount] := ATarget;
  FHookSaved[LCount] := ATarget^;
  ATarget^ := AFake;
end;

procedure TFakeGlLog.Restore;
var
  LIndex: Integer;
begin
  if not FInstalled then
    Exit;
  glPushMatrix := FSavedPushMatrix;
  glPopMatrix := FSavedPopMatrix;
  glTranslatef := FSavedTranslatef;
  glRotatef := FSavedRotatef;
  glBegin := FSavedBegin;
  glEnd := FSavedEnd;
  glColor4f := FSavedColor4f;
  glVertex3f := FSavedVertex3f;
  glMatrixMode := FSavedMatrixMode;
  glDepthMask := FSavedDepthMask;
  glEnable := FSavedEnable;
  glDisable := FSavedDisable;
  glBlendFunc := FSavedBlendFunc;
  glLoadIdentity := FSavedLoadIdentity;
  glOrtho := FSavedOrtho;
  glGetIntegerv := FSavedGetIntegerv;
  glFinish := FSavedFinish;
  glFlush := FSavedFlush;
  for LIndex := High(FHookTargets) downto 0 do
    FHookTargets[LIndex]^ := FHookSaved[LIndex];
  FHookTargets := nil;
  FHookSaved := nil;
  FInstalled := False;
end;

class procedure TFakeGlLog.Clear;
begin
  if Assigned(Lines) then
    Lines.Clear;
end;

initialization

finalization
  FreeAndNil(TFakeGlLog.Lines);

end.

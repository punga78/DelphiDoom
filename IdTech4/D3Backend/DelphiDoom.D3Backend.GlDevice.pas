{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the GL device over the OpenGL binding          }
{                                                                              }
{  ID3GlDevice on the current context: every method calls the function of     }
{  dglOpenGL with the same name (the only unit of the backend that uses the     }
{  binding). Written for the repository.                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.GlDevice;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.GlDevice.Intf;

type
  /// <summary>
  ///   The calls of the backend on the OpenGL context current on the calling thread. The functions of the extensions
  ///   (glActiveTextureARB, glClientActiveTextureARB) must have been read by the binding (ReadExtensions) before
  ///   the first call; the device does not check them
  /// </summary>
  TD3GlDevice = class(TInterfacedObject, ID3GlDevice)
  strict private
    class function ToGlBoolean(const AValue: Boolean): Byte; static;
  public
    /// <summary>glClearDepth</summary>
    procedure ClearDepth(const ADepth: Double);
    /// <summary>glColor4f</summary>
    procedure Color4f(const ARed, AGreen, ABlue, AAlpha: Single);
    /// <summary>glEnableClientState</summary>
    procedure EnableClientState(const AArray: Cardinal);
    /// <summary>glDisableClientState</summary>
    procedure DisableClientState(const AArray: Cardinal);
    /// <summary>glColorMask, GL_TRUE (1) or GL_FALSE (0) for each channel</summary>
    procedure ColorMask(const ARed, AGreen, ABlue, AAlpha: Boolean);
    /// <summary>glEnable</summary>
    procedure Enable(const ACapability: Cardinal);
    /// <summary>glDisable</summary>
    procedure Disable(const ACapability: Cardinal);
    /// <summary>glPolygonMode</summary>
    procedure PolygonMode(const AFace, AMode: Cardinal);
    /// <summary>glDepthMask, GL_TRUE (1) or GL_FALSE (0)</summary>
    procedure DepthMask(const AFlag: Boolean);
    /// <summary>glDepthFunc</summary>
    procedure DepthFunc(const AFunction: Cardinal);
    /// <summary>glCullFace</summary>
    procedure CullFace(const AMode: Cardinal);
    /// <summary>glShadeModel</summary>
    procedure ShadeModel(const AMode: Cardinal);
    /// <summary>glScissor</summary>
    procedure Scissor(const AX, AY, AWidth, AHeight: Integer);
    /// <summary>glViewport</summary>
    procedure Viewport(const AX, AY, AWidth, AHeight: Integer);
    /// <summary>glActiveTextureARB</summary>
    procedure ActiveTexture(const ATexture: Cardinal);
    /// <summary>glClientActiveTextureARB</summary>
    procedure ClientActiveTexture(const ATexture: Cardinal);
    /// <summary>glTexGenf</summary>
    procedure TexGenf(const ACoordinate, AName: Cardinal; const AParameter: Single);
    /// <summary>glTexEnvi</summary>
    procedure TexEnvi(const ATarget, AName: Cardinal; const AParameter: Integer);
    /// <summary>glBlendFunc</summary>
    procedure BlendFunc(const ASourceFactor, ADestinationFactor: Cardinal);
    /// <summary>glAlphaFunc</summary>
    procedure AlphaFunc(const AFunction: Cardinal; const AReference: Single);
    /// <summary>glMatrixMode</summary>
    procedure MatrixMode(const AMode: Cardinal);
    /// <summary>glLoadIdentity</summary>
    procedure LoadIdentity;
    /// <summary>glOrtho</summary>
    procedure Ortho(const ALeft, ARight, ABottom, ATop, ANear, AFar: Double);
    /// <summary>glLoadMatrixf</summary>
    procedure LoadMatrixf(const AMatrix: PSingle);
    /// <summary>glDepthRange</summary>
    procedure DepthRange(const ANear, AFar: Double);
    /// <summary>glVertexPointer</summary>
    procedure VertexPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
      const APointer: Pointer);
    /// <summary>glTexCoordPointer</summary>
    procedure TexCoordPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
      const APointer: Pointer);
    /// <summary>glDrawElements</summary>
    procedure DrawElements(const AMode: Cardinal; const ACount: Integer; const AType: Cardinal;
      const AIndexes: Pointer);
    /// <summary>glPolygonOffset</summary>
    procedure PolygonOffset(const AFactor, AUnits: Single);
    /// <summary>glStencilFunc</summary>
    procedure StencilFunc(const AFunction: Cardinal; const AReference: Integer; const AMask: Cardinal);
    /// <summary>glStencilMask</summary>
    procedure StencilMask(const AMask: Cardinal);
    /// <summary>glClearStencil</summary>
    procedure ClearStencil(const AValue: Integer);
    /// <summary>glClear</summary>
    procedure Clear(const AMask: Cardinal);
    /// <summary>glClearColor</summary>
    procedure ClearColor(const ARed, AGreen, ABlue, AAlpha: Single);
    /// <summary>glColor4fv</summary>
    procedure Color4fv(const AColor: PSingle);
    /// <summary>glTexGenfv</summary>
    procedure TexGenfv(const ACoordinate, AName: Cardinal; const AParameters: PSingle);
    /// <summary>glTexCoord2f</summary>
    procedure TexCoord2f(const ASCoordinate, ATCoordinate: Single);
    /// <summary>glBindTexture</summary>
    procedure BindTexture(const ATarget, ATexture: Cardinal);
    /// <summary>glDrawBuffer</summary>
    procedure DrawBuffer(const AMode: Cardinal);
    /// <summary>glFinish</summary>
    procedure Finish;
    /// <summary>glStencilOp</summary>
    procedure StencilOp(const AFail, ADepthFail, ADepthPass: Cardinal);
    /// <summary>glBindProgramARB</summary>
    procedure BindProgram(const ATarget, AProgram: Cardinal);
    /// <summary>glProgramEnvParameter4fvARB</summary>
    procedure ProgramEnvParameter4fv(const ATarget, AIndex: Cardinal; const AParameters: PSingle);
    /// <summary>glDepthBoundsEXT</summary>
    procedure DepthBounds(const AMinimum, AMaximum: Double);
    /// <summary>glColor3f</summary>
    procedure Color3f(const ARed, AGreen, ABlue: Single);
    // slice 4: the ARB programs and the uploads of the images
    /// <summary>glGetError</summary>
    function GetError: Cardinal;
    /// <summary>glGetIntegerv</summary>
    procedure GetIntegerv(const AName: Cardinal; const AValues: PInteger);
    /// <summary>glGetString as an 8 bit text, empty for nil</summary>
    function GetString(const AName: Cardinal): AnsiString;
    /// <summary>glProgramStringARB</summary>
    procedure ProgramString(const ATarget, AFormat: Cardinal; const ALength: Integer; const AText: Pointer);
    /// <summary>glGenTextures</summary>
    procedure GenTextures(const ACount: Integer; const ATextures: PCardinal);
    /// <summary>glDeleteTextures</summary>
    procedure DeleteTextures(const ACount: Integer; const ATextures: PCardinal);
    /// <summary>glTexImage2D</summary>
    procedure TexImage2D(const ATarget: Cardinal; const ALevel, AInternalFormat, AWidth, AHeight, ABorder: Integer;
      const AFormat, AType: Cardinal; const APixels: Pointer);
    /// <summary>glTexParameterf</summary>
    procedure TexParameterf(const ATarget, AName: Cardinal; const AParameter: Single);
    /// <summary>glTexParameteri</summary>
    procedure TexParameteri(const ATarget, AName: Cardinal; const AParameter: Integer);
    /// <summary>glTexParameterfv</summary>
    procedure TexParameterfv(const ATarget, AName: Cardinal; const AParameters: PSingle);
    /// <summary>glColorPointer</summary>
    procedure ColorPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
      const APointer: Pointer);
    /// <summary>glNormalPointer</summary>
    procedure NormalPointer(const AType: Cardinal; const AStride: Integer; const APointer: Pointer);
    /// <summary>glVertexAttribPointerARB, normalized GL_TRUE (1) or GL_FALSE (0)</summary>
    procedure VertexAttribPointer(const AIndex: Cardinal; const ASize: Integer; const AType: Cardinal;
      const ANormalized: Boolean; const AStride: Integer; const APointer: Pointer);
    /// <summary>glEnableVertexAttribArrayARB</summary>
    procedure EnableVertexAttribArray(const AIndex: Cardinal);
    /// <summary>glDisableVertexAttribArrayARB</summary>
    procedure DisableVertexAttribArray(const AIndex: Cardinal);
    /// <summary>glProgramLocalParameter4fvARB</summary>
    procedure ProgramLocalParameter4fv(const ATarget, AIndex: Cardinal; const AParameters: PSingle);
    /// <summary>glTexEnvfv</summary>
    procedure TexEnvfv(const ATarget, AName: Cardinal; const AParameters: PSingle);
    /// <summary>glColor3fv</summary>
    procedure Color3fv(const AColor: PSingle);
    /// <summary>glPushMatrix</summary>
    procedure PushMatrix;
    /// <summary>glPopMatrix</summary>
    procedure PopMatrix;
    /// <summary>glBegin</summary>
    procedure BeginPrimitives(const AMode: Cardinal);
    /// <summary>glEnd</summary>
    procedure EndPrimitives;
    /// <summary>glVertex2f</summary>
    procedure Vertex2f(const AX, AY: Single);
    /// <summary>glReadBuffer</summary>
    procedure ReadBuffer(const AMode: Cardinal);
    /// <summary>glCopyTexImage2D</summary>
    procedure CopyTexImage2D(const ATarget: Cardinal; const ALevel: Integer; const AInternalFormat: Cardinal;
      const AX, AY, AWidth, AHeight, ABorder: Integer);
    /// <summary>glCopyTexSubImage2D</summary>
    procedure CopyTexSubImage2D(const ATarget: Cardinal; const ALevel, AXOffset, AYOffset, AX, AY, AWidth,
      AHeight: Integer);
    /// <summary>glTexSubImage2D</summary>
    procedure TexSubImage2D(const ATarget: Cardinal; const ALevel, AXOffset, AYOffset, AWidth, AHeight: Integer;
      const AFormat, AType: Cardinal; const APixels: Pointer);
    /// <summary>glReadPixels</summary>
    procedure ReadPixels(const AX, AY, AWidth, AHeight: Integer; const AFormat, AType: Cardinal;
      const APixels: Pointer);
  end;

implementation

uses
  dglOpenGL;

{ TD3GlDevice }

class function TD3GlDevice.ToGlBoolean(const AValue: Boolean): Byte;
begin
  // GL_TRUE is 1: a ByteBool made from the literal True would hold $FF
  Result := Ord(AValue);
end;

procedure TD3GlDevice.ClearDepth(const ADepth: Double);
begin
  glClearDepth(ADepth);
end;

procedure TD3GlDevice.Color4f(const ARed, AGreen, ABlue, AAlpha: Single);
begin
  glColor4f(ARed, AGreen, ABlue, AAlpha);
end;

procedure TD3GlDevice.EnableClientState(const AArray: Cardinal);
begin
  glEnableClientState(AArray);
end;

procedure TD3GlDevice.DisableClientState(const AArray: Cardinal);
begin
  glDisableClientState(AArray);
end;

procedure TD3GlDevice.ColorMask(const ARed, AGreen, ABlue, AAlpha: Boolean);
begin
  glColorMask(GLboolean(ToGlBoolean(ARed)), GLboolean(ToGlBoolean(AGreen)), GLboolean(ToGlBoolean(ABlue)),
    GLboolean(ToGlBoolean(AAlpha)));
end;

procedure TD3GlDevice.Enable(const ACapability: Cardinal);
begin
  glEnable(ACapability);
end;

procedure TD3GlDevice.Disable(const ACapability: Cardinal);
begin
  glDisable(ACapability);
end;

procedure TD3GlDevice.PolygonMode(const AFace, AMode: Cardinal);
begin
  glPolygonMode(AFace, AMode);
end;

procedure TD3GlDevice.DepthMask(const AFlag: Boolean);
begin
  glDepthMask(GLboolean(ToGlBoolean(AFlag)));
end;

procedure TD3GlDevice.DepthFunc(const AFunction: Cardinal);
begin
  glDepthFunc(AFunction);
end;

procedure TD3GlDevice.CullFace(const AMode: Cardinal);
begin
  glCullFace(AMode);
end;

procedure TD3GlDevice.ShadeModel(const AMode: Cardinal);
begin
  glShadeModel(AMode);
end;

procedure TD3GlDevice.Scissor(const AX, AY, AWidth, AHeight: Integer);
begin
  glScissor(AX, AY, AWidth, AHeight);
end;

procedure TD3GlDevice.Viewport(const AX, AY, AWidth, AHeight: Integer);
begin
  glViewport(AX, AY, AWidth, AHeight);
end;

procedure TD3GlDevice.ActiveTexture(const ATexture: Cardinal);
begin
  glActiveTextureARB(ATexture);
end;

procedure TD3GlDevice.ClientActiveTexture(const ATexture: Cardinal);
begin
  glClientActiveTextureARB(ATexture);
end;

procedure TD3GlDevice.TexGenf(const ACoordinate, AName: Cardinal; const AParameter: Single);
begin
  glTexGenf(ACoordinate, AName, AParameter);
end;

procedure TD3GlDevice.TexEnvi(const ATarget, AName: Cardinal; const AParameter: Integer);
begin
  glTexEnvi(ATarget, AName, AParameter);
end;

procedure TD3GlDevice.BlendFunc(const ASourceFactor, ADestinationFactor: Cardinal);
begin
  glBlendFunc(ASourceFactor, ADestinationFactor);
end;

procedure TD3GlDevice.AlphaFunc(const AFunction: Cardinal; const AReference: Single);
begin
  glAlphaFunc(AFunction, AReference);
end;

procedure TD3GlDevice.MatrixMode(const AMode: Cardinal);
begin
  glMatrixMode(AMode);
end;

procedure TD3GlDevice.LoadIdentity;
begin
  glLoadIdentity;
end;

procedure TD3GlDevice.Ortho(const ALeft, ARight, ABottom, ATop, ANear, AFar: Double);
begin
  glOrtho(ALeft, ARight, ABottom, ATop, ANear, AFar);
end;

procedure TD3GlDevice.LoadMatrixf(const AMatrix: PSingle);
begin
  glLoadMatrixf(PGLfloat(AMatrix));
end;

procedure TD3GlDevice.DepthRange(const ANear, AFar: Double);
begin
  glDepthRange(ANear, AFar);
end;

procedure TD3GlDevice.VertexPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
  const APointer: Pointer);
begin
  glVertexPointer(ASize, AType, AStride, APointer);
end;

procedure TD3GlDevice.TexCoordPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
  const APointer: Pointer);
begin
  glTexCoordPointer(ASize, AType, AStride, APointer);
end;

procedure TD3GlDevice.DrawElements(const AMode: Cardinal; const ACount: Integer; const AType: Cardinal;
  const AIndexes: Pointer);
begin
  glDrawElements(AMode, ACount, AType, AIndexes);
end;

procedure TD3GlDevice.PolygonOffset(const AFactor, AUnits: Single);
begin
  glPolygonOffset(AFactor, AUnits);
end;

procedure TD3GlDevice.StencilFunc(const AFunction: Cardinal; const AReference: Integer; const AMask: Cardinal);
begin
  glStencilFunc(AFunction, AReference, AMask);
end;

procedure TD3GlDevice.StencilMask(const AMask: Cardinal);
begin
  glStencilMask(AMask);
end;

procedure TD3GlDevice.ClearStencil(const AValue: Integer);
begin
  glClearStencil(AValue);
end;

procedure TD3GlDevice.Clear(const AMask: Cardinal);
begin
  glClear(AMask);
end;

procedure TD3GlDevice.ClearColor(const ARed, AGreen, ABlue, AAlpha: Single);
begin
  glClearColor(ARed, AGreen, ABlue, AAlpha);
end;

procedure TD3GlDevice.Color4fv(const AColor: PSingle);
begin
  glColor4fv(PGLfloat(AColor));
end;

procedure TD3GlDevice.TexGenfv(const ACoordinate, AName: Cardinal; const AParameters: PSingle);
begin
  glTexGenfv(ACoordinate, AName, PGLfloat(AParameters));
end;

procedure TD3GlDevice.TexCoord2f(const ASCoordinate, ATCoordinate: Single);
begin
  glTexCoord2f(ASCoordinate, ATCoordinate);
end;

procedure TD3GlDevice.BindTexture(const ATarget, ATexture: Cardinal);
begin
  glBindTexture(ATarget, ATexture);
end;

procedure TD3GlDevice.DrawBuffer(const AMode: Cardinal);
begin
  glDrawBuffer(AMode);
end;

procedure TD3GlDevice.Finish;
begin
  glFinish;
end;

procedure TD3GlDevice.StencilOp(const AFail, ADepthFail, ADepthPass: Cardinal);
begin
  glStencilOp(AFail, ADepthFail, ADepthPass);
end;

procedure TD3GlDevice.BindProgram(const ATarget, AProgram: Cardinal);
begin
  glBindProgramARB(ATarget, AProgram);
end;

procedure TD3GlDevice.ProgramEnvParameter4fv(const ATarget, AIndex: Cardinal; const AParameters: PSingle);
begin
  glProgramEnvParameter4fvARB(ATarget, AIndex, PGLfloat(AParameters));
end;

procedure TD3GlDevice.DepthBounds(const AMinimum, AMaximum: Double);
begin
  glDepthBoundsEXT(AMinimum, AMaximum);
end;

procedure TD3GlDevice.Color3f(const ARed, AGreen, ABlue: Single);
begin
  glColor3f(ARed, AGreen, ABlue);
end;

function TD3GlDevice.GetError: Cardinal;
begin
  Result := glGetError();
end;

procedure TD3GlDevice.GetIntegerv(const AName: Cardinal; const AValues: PInteger);
begin
  glGetIntegerv(AName, PGLint(AValues));
end;

function TD3GlDevice.GetString(const AName: Cardinal): AnsiString;
var
  LText: PAnsiChar;
begin
  LText := PAnsiChar(glGetString(AName));
  if Assigned(LText) then
    Result := AnsiString(LText)
  else
    Result := '';
end;

procedure TD3GlDevice.ProgramString(const ATarget, AFormat: Cardinal; const ALength: Integer; const AText: Pointer);
begin
  glProgramStringARB(ATarget, AFormat, ALength, AText);
end;

procedure TD3GlDevice.GenTextures(const ACount: Integer; const ATextures: PCardinal);
begin
  glGenTextures(ACount, PGLuint(ATextures));
end;

procedure TD3GlDevice.DeleteTextures(const ACount: Integer; const ATextures: PCardinal);
begin
  glDeleteTextures(ACount, PGLuint(ATextures));
end;

procedure TD3GlDevice.TexImage2D(const ATarget: Cardinal; const ALevel, AInternalFormat, AWidth, AHeight,
  ABorder: Integer; const AFormat, AType: Cardinal; const APixels: Pointer);
begin
  glTexImage2D(ATarget, ALevel, AInternalFormat, AWidth, AHeight, ABorder, AFormat, AType, APixels);
end;

procedure TD3GlDevice.TexParameterf(const ATarget, AName: Cardinal; const AParameter: Single);
begin
  glTexParameterf(ATarget, AName, AParameter);
end;

procedure TD3GlDevice.TexParameteri(const ATarget, AName: Cardinal; const AParameter: Integer);
begin
  glTexParameteri(ATarget, AName, AParameter);
end;

procedure TD3GlDevice.TexParameterfv(const ATarget, AName: Cardinal; const AParameters: PSingle);
begin
  glTexParameterfv(ATarget, AName, PGLfloat(AParameters));
end;

procedure TD3GlDevice.ColorPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
  const APointer: Pointer);
begin
  glColorPointer(ASize, AType, AStride, APointer);
end;

procedure TD3GlDevice.NormalPointer(const AType: Cardinal; const AStride: Integer; const APointer: Pointer);
begin
  glNormalPointer(AType, AStride, APointer);
end;

procedure TD3GlDevice.VertexAttribPointer(const AIndex: Cardinal; const ASize: Integer; const AType: Cardinal;
  const ANormalized: Boolean; const AStride: Integer; const APointer: Pointer);
begin
  glVertexAttribPointerARB(AIndex, ASize, AType, GLboolean(ToGlBoolean(ANormalized)), AStride, APointer);
end;

procedure TD3GlDevice.EnableVertexAttribArray(const AIndex: Cardinal);
begin
  glEnableVertexAttribArrayARB(AIndex);
end;

procedure TD3GlDevice.DisableVertexAttribArray(const AIndex: Cardinal);
begin
  glDisableVertexAttribArrayARB(AIndex);
end;

procedure TD3GlDevice.ProgramLocalParameter4fv(const ATarget, AIndex: Cardinal; const AParameters: PSingle);
begin
  glProgramLocalParameter4fvARB(ATarget, AIndex, PGLfloat(AParameters));
end;

procedure TD3GlDevice.TexEnvfv(const ATarget, AName: Cardinal; const AParameters: PSingle);
begin
  glTexEnvfv(ATarget, AName, PGLfloat(AParameters));
end;

procedure TD3GlDevice.Color3fv(const AColor: PSingle);
begin
  glColor3fv(PGLfloat(AColor));
end;

procedure TD3GlDevice.PushMatrix;
begin
  glPushMatrix;
end;

procedure TD3GlDevice.PopMatrix;
begin
  glPopMatrix;
end;

procedure TD3GlDevice.BeginPrimitives(const AMode: Cardinal);
begin
  glBegin(AMode);
end;

procedure TD3GlDevice.EndPrimitives;
begin
  glEnd;
end;

procedure TD3GlDevice.Vertex2f(const AX, AY: Single);
begin
  glVertex2f(AX, AY);
end;

procedure TD3GlDevice.ReadBuffer(const AMode: Cardinal);
begin
  glReadBuffer(AMode);
end;

procedure TD3GlDevice.CopyTexImage2D(const ATarget: Cardinal; const ALevel: Integer;
  const AInternalFormat: Cardinal; const AX, AY, AWidth, AHeight, ABorder: Integer);
begin
  glCopyTexImage2D(ATarget, ALevel, AInternalFormat, AX, AY, AWidth, AHeight, ABorder);
end;

procedure TD3GlDevice.CopyTexSubImage2D(const ATarget: Cardinal; const ALevel, AXOffset, AYOffset, AX, AY, AWidth,
  AHeight: Integer);
begin
  glCopyTexSubImage2D(ATarget, ALevel, AXOffset, AYOffset, AX, AY, AWidth, AHeight);
end;

procedure TD3GlDevice.TexSubImage2D(const ATarget: Cardinal; const ALevel, AXOffset, AYOffset, AWidth,
  AHeight: Integer; const AFormat, AType: Cardinal; const APixels: Pointer);
begin
  glTexSubImage2D(ATarget, ALevel, AXOffset, AYOffset, AWidth, AHeight, AFormat, AType, APixels);
end;

procedure TD3GlDevice.ReadPixels(const AX, AY, AWidth, AHeight: Integer; const AFormat, AType: Cardinal;
  const APixels: Pointer);
begin
  glReadPixels(AX, AY, AWidth, AHeight, AFormat, AType, APixels);
end;

end.

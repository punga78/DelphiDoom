{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - IQ3GlApi on OpenGL                         }
{                                                                              }
{  The calls of the renderer on the context of the thread, through dglOpenGL.  }
{  No context is made here: the owner of the window makes it.                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Backend.Gl.OpenGlApi;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, System.Math, dglOpenGL, DelphiDoom.Q3Render.Backend.Gl.Api;

type
  /// <summary>
  ///   IQ3GlApi on dglOpenGL. It is made after the WGL context is current (InitOpenGL done): it reads the entry
  ///   points of that context and raises EQ3RenderException when there is no context or no ARB multitexture, which
  ///   the backend uses. The floating point exceptions are masked by the caller of the calls (TQ3FloatMask, as the
  ///   backend already does)
  /// </summary>
  TQ3OpenGlApi = class(TInterfacedObject, IQ3GlApi)
  strict private
    class constructor Create;
  public
    /// <summary>Reads the entry points of the context that is current</summary>
    constructor Create;
    /// <inheritdoc/>
    procedure ActiveTexture(ATexture: Cardinal);
    /// <inheritdoc/>
    procedure ClientActiveTexture(ATexture: Cardinal);
    /// <inheritdoc/>
    procedure AlphaFunc(AFunction: Cardinal; AReference: Single);
    /// <inheritdoc/>
    procedure BeginPrimitive(AMode: Cardinal);
    /// <inheritdoc/>
    procedure EndPrimitive;
    /// <inheritdoc/>
    procedure BindTexture(ATarget: Cardinal; ATexture: Integer);
    /// <inheritdoc/>
    procedure DeleteTexture(ATexture: Integer);
    /// <inheritdoc/>
    procedure BlendFunc(ASource, ADestination: Cardinal);
    /// <inheritdoc/>
    procedure Clear(AMask: Cardinal);
    /// <inheritdoc/>
    procedure ClearDepth(ADepth: Double);
    /// <inheritdoc/>
    procedure Color3(ARed, AGreen, ABlue: Single);
    /// <inheritdoc/>
    procedure Color4(ARed, AGreen, ABlue, AAlpha: Single);
    /// <inheritdoc/>
    procedure CullFace(AMode: Cardinal);
    /// <inheritdoc/>
    procedure DepthFunc(AFunction: Cardinal);
    /// <inheritdoc/>
    procedure DepthMask(AEnabled: Boolean);
    /// <inheritdoc/>
    procedure DepthRange(ANear, AFar: Double);
    /// <inheritdoc/>
    procedure Enable(ACapability: Cardinal);
    /// <inheritdoc/>
    procedure Disable(ACapability: Cardinal);
    /// <inheritdoc/>
    procedure EnableClientState(ACapability: Cardinal);
    /// <inheritdoc/>
    procedure DisableClientState(ACapability: Cardinal);
    /// <inheritdoc/>
    procedure DrawBuffer(ABuffer: Cardinal);
    /// <inheritdoc/>
    procedure DrawElements(AMode: Cardinal; ACount: Integer; AIndexType: Cardinal; AIndexes: Pointer);
    /// <inheritdoc/>
    procedure Finish;
    /// <inheritdoc/>
    procedure LineWidth(AWidth: Single);
    /// <inheritdoc/>
    procedure LoadIdentity;
    /// <inheritdoc/>
    procedure LoadMatrix(AMatrix: Pointer);
    /// <inheritdoc/>
    procedure MatrixMode(AMode: Cardinal);
    /// <inheritdoc/>
    procedure Ortho(ALeft, ARight, ABottom, ATop, ANear, AFar: Double);
    /// <inheritdoc/>
    procedure PolygonMode(AFace, AMode: Cardinal);
    /// <inheritdoc/>
    procedure ClipPlane(APlane: Cardinal; AEquation: Pointer);
    /// <inheritdoc/>
    procedure PolygonOffset(AFactor, AUnits: Single);
    /// <inheritdoc/>
    procedure ColorMask(ARed, AGreen, ABlue, AAlpha: Boolean);
    /// <inheritdoc/>
    procedure StencilFunc(AFunction: Cardinal; AReference: Integer; AMask: Cardinal);
    /// <inheritdoc/>
    procedure StencilOp(AFail, ADepthFail, ADepthPass: Cardinal);
    /// <inheritdoc/>
    procedure PushMatrix;
    /// <inheritdoc/>
    procedure PopMatrix;
    /// <inheritdoc/>
    procedure Scissor(AX, AY, AWidth, AHeight: Integer);
    /// <inheritdoc/>
    procedure Viewport(AX, AY, AWidth, AHeight: Integer);
    /// <inheritdoc/>
    procedure ShadeModel(AMode: Cardinal);
    /// <inheritdoc/>
    procedure TexCoord2(AS_, AT_: Single);
    /// <inheritdoc/>
    procedure TexEnv(ATarget, AName: Cardinal; AValue: Single);
    /// <inheritdoc/>
    procedure Translate(AX, AY, AZ: Single);
    /// <inheritdoc/>
    procedure Vertex3(AX, AY, AZ: Single);
    /// <inheritdoc/>
    procedure VertexPointer(ASize: Integer; AType: Cardinal; AStride: Integer; AData: Pointer);
    /// <inheritdoc/>
    procedure ColorPointer(ASize: Integer; AType: Cardinal; AStride: Integer; AData: Pointer);
    /// <inheritdoc/>
    procedure TexCoordPointer(ASize: Integer; AType: Cardinal; AStride: Integer; AData: Pointer);
    /// <inheritdoc/>
    procedure TexImage2D(ALevel, AComponents, AWidth, AHeight: Integer; AData: Pointer);
    /// <inheritdoc/>
    procedure TexParameter(AName, AValue: Cardinal);
    /// <inheritdoc/>
    procedure TexBorderColor(ARed, AGreen, ABlue, AAlpha: Single);
    /// <inheritdoc/>
    function ReadDepth(AX, AY: Integer): Single;
    /// <inheritdoc/>
    function MaxTextureSize: Integer;
  end;

implementation

uses
  DelphiDoom.Q3Render.Types;

resourcestring
  SNoContext = 'No OpenGL context is current';
  SNoMultitexture = 'This OpenGL has no ARB multitexture';

const
  // the masks the run time library starts with; see the class constructor
  DEFAULT_EXCEPTION_MASK = [exDenormalized, exUnderflow, exPrecision];

class constructor TQ3OpenGlApi.Create;
begin
  // The initialization of dglOpenGL masks every floating point exception for the whole program, only because the
  // unit is linked. The program must compute as without it: the masks of the run time library come back here
  // (as in GameHost.Win.OpenGlVideoDevice)
  SetExceptionMask(DEFAULT_EXCEPTION_MASK);
{$IFDEF CPUX86}
  // setting the control word again also makes it the one the threads started later take
  Set8087CW(Get8087CW);
{$ENDIF}
end;

constructor TQ3OpenGlApi.Create;
begin
  inherited Create;
  if (not Assigned(GL_LibHandle)) or (dglOpenGL.wglGetCurrentContext = 0) then
    raise EQ3RenderException.Create(SNoContext);
  ReadExtensions;
  if (not Assigned(glActiveTextureARB)) or (not Assigned(glClientActiveTextureARB)) then
    raise EQ3RenderException.Create(SNoMultitexture);
end;

procedure TQ3OpenGlApi.ActiveTexture(ATexture: Cardinal);
begin
  glActiveTextureARB(ATexture);
end;

procedure TQ3OpenGlApi.ClientActiveTexture(ATexture: Cardinal);
begin
  glClientActiveTextureARB(ATexture);
end;

procedure TQ3OpenGlApi.AlphaFunc(AFunction: Cardinal; AReference: Single);
begin
  glAlphaFunc(AFunction, AReference);
end;

procedure TQ3OpenGlApi.BeginPrimitive(AMode: Cardinal);
begin
  glBegin(AMode);
end;

procedure TQ3OpenGlApi.EndPrimitive;
begin
  glEnd;
end;

procedure TQ3OpenGlApi.BindTexture(ATarget: Cardinal; ATexture: Integer);
begin
  glBindTexture(ATarget, GLuint(ATexture));
end;

procedure TQ3OpenGlApi.DeleteTexture(ATexture: Integer);
var
  LName: GLuint;
begin
  LName := GLuint(ATexture);
  glDeleteTextures(1, @LName);
end;

procedure TQ3OpenGlApi.BlendFunc(ASource, ADestination: Cardinal);
begin
  glBlendFunc(ASource, ADestination);
end;

procedure TQ3OpenGlApi.Clear(AMask: Cardinal);
begin
  glClear(AMask);
end;

procedure TQ3OpenGlApi.ClearDepth(ADepth: Double);
begin
  glClearDepth(ADepth);
end;

procedure TQ3OpenGlApi.Color3(ARed, AGreen, ABlue: Single);
begin
  glColor3f(ARed, AGreen, ABlue);
end;

procedure TQ3OpenGlApi.Color4(ARed, AGreen, ABlue, AAlpha: Single);
begin
  glColor4f(ARed, AGreen, ABlue, AAlpha);
end;

procedure TQ3OpenGlApi.CullFace(AMode: Cardinal);
begin
  glCullFace(AMode);
end;

procedure TQ3OpenGlApi.DepthFunc(AFunction: Cardinal);
begin
  glDepthFunc(AFunction);
end;

procedure TQ3OpenGlApi.DepthMask(AEnabled: Boolean);
begin
  glDepthMask(AEnabled);
end;

procedure TQ3OpenGlApi.DepthRange(ANear, AFar: Double);
begin
  glDepthRange(ANear, AFar);
end;

procedure TQ3OpenGlApi.Enable(ACapability: Cardinal);
begin
  glEnable(ACapability);
end;

procedure TQ3OpenGlApi.Disable(ACapability: Cardinal);
begin
  glDisable(ACapability);
end;

procedure TQ3OpenGlApi.EnableClientState(ACapability: Cardinal);
begin
  glEnableClientState(ACapability);
end;

procedure TQ3OpenGlApi.DisableClientState(ACapability: Cardinal);
begin
  glDisableClientState(ACapability);
end;

procedure TQ3OpenGlApi.DrawBuffer(ABuffer: Cardinal);
begin
  glDrawBuffer(ABuffer);
end;

procedure TQ3OpenGlApi.DrawElements(AMode: Cardinal; ACount: Integer; AIndexType: Cardinal; AIndexes: Pointer);
begin
  glDrawElements(AMode, ACount, AIndexType, AIndexes);
end;

procedure TQ3OpenGlApi.Finish;
begin
  glFinish;
end;

procedure TQ3OpenGlApi.LineWidth(AWidth: Single);
begin
  glLineWidth(AWidth);
end;

procedure TQ3OpenGlApi.LoadIdentity;
begin
  glLoadIdentity;
end;

procedure TQ3OpenGlApi.LoadMatrix(AMatrix: Pointer);
begin
  glLoadMatrixf(AMatrix);
end;

procedure TQ3OpenGlApi.MatrixMode(AMode: Cardinal);
begin
  glMatrixMode(AMode);
end;

procedure TQ3OpenGlApi.Ortho(ALeft, ARight, ABottom, ATop, ANear, AFar: Double);
begin
  glOrtho(ALeft, ARight, ABottom, ATop, ANear, AFar);
end;

procedure TQ3OpenGlApi.PolygonMode(AFace, AMode: Cardinal);
begin
  glPolygonMode(AFace, AMode);
end;

procedure TQ3OpenGlApi.ClipPlane(APlane: Cardinal; AEquation: Pointer);
begin
  glClipPlane(APlane, AEquation);
end;

procedure TQ3OpenGlApi.PolygonOffset(AFactor, AUnits: Single);
begin
  glPolygonOffset(AFactor, AUnits);
end;

procedure TQ3OpenGlApi.ColorMask(ARed, AGreen, ABlue, AAlpha: Boolean);
begin
  glColorMask(ARed, AGreen, ABlue, AAlpha);
end;

procedure TQ3OpenGlApi.StencilFunc(AFunction: Cardinal; AReference: Integer; AMask: Cardinal);
begin
  glStencilFunc(AFunction, AReference, AMask);
end;

procedure TQ3OpenGlApi.StencilOp(AFail, ADepthFail, ADepthPass: Cardinal);
begin
  glStencilOp(AFail, ADepthFail, ADepthPass);
end;

procedure TQ3OpenGlApi.PushMatrix;
begin
  glPushMatrix;
end;

procedure TQ3OpenGlApi.PopMatrix;
begin
  glPopMatrix;
end;

procedure TQ3OpenGlApi.Scissor(AX, AY, AWidth, AHeight: Integer);
begin
  glScissor(AX, AY, AWidth, AHeight);
end;

procedure TQ3OpenGlApi.Viewport(AX, AY, AWidth, AHeight: Integer);
begin
  glViewport(AX, AY, AWidth, AHeight);
end;

procedure TQ3OpenGlApi.ShadeModel(AMode: Cardinal);
begin
  glShadeModel(AMode);
end;

procedure TQ3OpenGlApi.TexCoord2(AS_, AT_: Single);
begin
  glTexCoord2f(AS_, AT_);
end;

procedure TQ3OpenGlApi.TexEnv(ATarget, AName: Cardinal; AValue: Single);
begin
  glTexEnvf(ATarget, AName, AValue);
end;

procedure TQ3OpenGlApi.Translate(AX, AY, AZ: Single);
begin
  glTranslatef(AX, AY, AZ);
end;

procedure TQ3OpenGlApi.Vertex3(AX, AY, AZ: Single);
begin
  glVertex3f(AX, AY, AZ);
end;

procedure TQ3OpenGlApi.VertexPointer(ASize: Integer; AType: Cardinal; AStride: Integer; AData: Pointer);
begin
  glVertexPointer(ASize, AType, AStride, AData);
end;

procedure TQ3OpenGlApi.ColorPointer(ASize: Integer; AType: Cardinal; AStride: Integer; AData: Pointer);
begin
  glColorPointer(ASize, AType, AStride, AData);
end;

procedure TQ3OpenGlApi.TexCoordPointer(ASize: Integer; AType: Cardinal; AStride: Integer; AData: Pointer);
begin
  glTexCoordPointer(ASize, AType, AStride, AData);
end;

procedure TQ3OpenGlApi.TexImage2D(ALevel, AComponents, AWidth, AHeight: Integer; AData: Pointer);
begin
  glTexImage2D(GL_TEXTURE_2D, ALevel, AComponents, AWidth, AHeight, 0, GL_RGBA, GL_UNSIGNED_BYTE, AData);
end;

procedure TQ3OpenGlApi.TexParameter(AName, AValue: Cardinal);
begin
  glTexParameteri(GL_TEXTURE_2D, AName, Integer(AValue));
end;

procedure TQ3OpenGlApi.TexBorderColor(ARed, AGreen, ABlue, AAlpha: Single);
var
  LColor: array[0..3] of Single;
begin
  LColor[0] := ARed;
  LColor[1] := AGreen;
  LColor[2] := ABlue;
  LColor[3] := AAlpha;
  glTexParameterfv(GL_TEXTURE_2D, GL_TEXTURE_BORDER_COLOR, @LColor[0]);
end;

function TQ3OpenGlApi.ReadDepth(AX, AY: Integer): Single;
var
  LDepth: GLfloat;
begin
  LDepth := 1;
  glReadPixels(AX, AY, 1, 1, GL_DEPTH_COMPONENT, GL_FLOAT, @LDepth);
  Result := LDepth;
end;

function TQ3OpenGlApi.MaxTextureSize: Integer;
var
  LSize: GLint;
begin
  LSize := 0;
  glGetIntegerv(GL_MAX_TEXTURE_SIZE, @LSize);
  Result := LSize;
end;

end.

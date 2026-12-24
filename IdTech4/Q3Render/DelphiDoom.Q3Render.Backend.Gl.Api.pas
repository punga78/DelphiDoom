{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the GL entry points of the backend         }
{                                                                              }
{  The qgl* functions that the backend and GL_SetDefaultState call, as typed   }
{  methods: the real one is on dglOpenGL, a test gives a fake.                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Backend.Gl.Api;
{$I DelphiDoom.Q3Render.inc}

interface

type
  /// <summary>
  ///   The part of OpenGL 1.1 (with ARB multitexture) that the renderer of Quake III calls. The method names are the
  ///   ones of GL without the gl prefix; the arguments are the ones of GL
  /// </summary>
  IQ3GlApi = interface
    ['{7A1E4C92-3D58-4B6F-9E07-C2815F4DA36B}']
    /// <summary>glActiveTextureARB</summary>
    procedure ActiveTexture(ATexture: Cardinal);
    /// <summary>glClientActiveTextureARB</summary>
    procedure ClientActiveTexture(ATexture: Cardinal);
    /// <summary>glAlphaFunc</summary>
    procedure AlphaFunc(AFunction: Cardinal; AReference: Single);
    /// <summary>glBegin</summary>
    procedure BeginPrimitive(AMode: Cardinal);
    /// <summary>glEnd</summary>
    procedure EndPrimitive;
    /// <summary>glBindTexture</summary>
    procedure BindTexture(ATarget: Cardinal; ATexture: Integer);
    /// <summary>glDeleteTextures of one texture</summary>
    procedure DeleteTexture(ATexture: Integer);
    /// <summary>glBlendFunc</summary>
    procedure BlendFunc(ASource, ADestination: Cardinal);
    /// <summary>glClear</summary>
    procedure Clear(AMask: Cardinal);
    /// <summary>glClearDepth</summary>
    procedure ClearDepth(ADepth: Double);
    /// <summary>glColor3f</summary>
    procedure Color3(ARed, AGreen, ABlue: Single);
    /// <summary>glColor4f</summary>
    procedure Color4(ARed, AGreen, ABlue, AAlpha: Single);
    /// <summary>glCullFace</summary>
    procedure CullFace(AMode: Cardinal);
    /// <summary>glDepthFunc</summary>
    procedure DepthFunc(AFunction: Cardinal);
    /// <summary>glDepthMask</summary>
    procedure DepthMask(AEnabled: Boolean);
    /// <summary>glDepthRange</summary>
    procedure DepthRange(ANear, AFar: Double);
    /// <summary>glEnable</summary>
    procedure Enable(ACapability: Cardinal);
    /// <summary>glDisable</summary>
    procedure Disable(ACapability: Cardinal);
    /// <summary>glEnableClientState</summary>
    procedure EnableClientState(ACapability: Cardinal);
    /// <summary>glDisableClientState</summary>
    procedure DisableClientState(ACapability: Cardinal);
    /// <summary>glDrawBuffer</summary>
    procedure DrawBuffer(ABuffer: Cardinal);
    /// <summary>glDrawElements; the indexes are in memory of the caller</summary>
    procedure DrawElements(AMode: Cardinal; ACount: Integer; AIndexType: Cardinal; AIndexes: Pointer);
    /// <summary>glFinish</summary>
    procedure Finish;
    /// <summary>glLineWidth</summary>
    procedure LineWidth(AWidth: Single);
    /// <summary>glLoadIdentity</summary>
    procedure LoadIdentity;
    /// <summary>glLoadMatrixf: sixteen singles</summary>
    procedure LoadMatrix(AMatrix: Pointer);
    /// <summary>glMatrixMode</summary>
    procedure MatrixMode(AMode: Cardinal);
    /// <summary>glOrtho</summary>
    procedure Ortho(ALeft, ARight, ABottom, ATop, ANear, AFar: Double);
    /// <summary>glPolygonMode</summary>
    procedure PolygonMode(AFace, AMode: Cardinal);
    /// <summary>glClipPlane: four doubles</summary>
    procedure ClipPlane(APlane: Cardinal; AEquation: Pointer);
    /// <summary>glPolygonOffset</summary>
    procedure PolygonOffset(AFactor, AUnits: Single);
    /// <summary>glColorMask: which channels of the colour buffer are written</summary>
    procedure ColorMask(ARed, AGreen, ABlue, AAlpha: Boolean);
    /// <summary>glStencilFunc</summary>
    procedure StencilFunc(AFunction: Cardinal; AReference: Integer; AMask: Cardinal);
    /// <summary>glStencilOp</summary>
    procedure StencilOp(AFail, ADepthFail, ADepthPass: Cardinal);
    /// <summary>glPushMatrix</summary>
    procedure PushMatrix;
    /// <summary>glPopMatrix</summary>
    procedure PopMatrix;
    /// <summary>glScissor</summary>
    procedure Scissor(AX, AY, AWidth, AHeight: Integer);
    /// <summary>glViewport</summary>
    procedure Viewport(AX, AY, AWidth, AHeight: Integer);
    /// <summary>glShadeModel</summary>
    procedure ShadeModel(AMode: Cardinal);
    /// <summary>glTexCoord2f</summary>
    procedure TexCoord2(AS_, AT_: Single);
    /// <summary>glTexEnvf</summary>
    procedure TexEnv(ATarget, AName: Cardinal; AValue: Single);
    /// <summary>glTranslatef</summary>
    procedure Translate(AX, AY, AZ: Single);
    /// <summary>glVertex3f</summary>
    procedure Vertex3(AX, AY, AZ: Single);
    /// <summary>glVertexPointer; AData must stay valid until the draw</summary>
    procedure VertexPointer(ASize: Integer; AType: Cardinal; AStride: Integer; AData: Pointer);
    /// <summary>glColorPointer; AData must stay valid until the draw</summary>
    procedure ColorPointer(ASize: Integer; AType: Cardinal; AStride: Integer; AData: Pointer);
    /// <summary>glTexCoordPointer of the client unit in use; AData must stay valid until the draw</summary>
    procedure TexCoordPointer(ASize: Integer; AType: Cardinal; AStride: Integer; AData: Pointer);
    /// <summary>glTexImage2D of GL_TEXTURE_2D, no border, RGBA bytes in AData</summary>
    procedure TexImage2D(ALevel, AComponents, AWidth, AHeight: Integer; AData: Pointer);
    /// <summary>glTexParameteri of GL_TEXTURE_2D</summary>
    procedure TexParameter(AName, AValue: Cardinal);
    /// <summary>glTexParameterfv of GL_TEXTURE_BORDER_COLOR</summary>
    procedure TexBorderColor(ARed, AGreen, ABlue, AAlpha: Single);
    /// <summary>glReadPixels of one GL_DEPTH_COMPONENT GL_FLOAT at a window position</summary>
    function ReadDepth(AX, AY: Integer): Single;
    /// <summary>glGetIntegerv of GL_MAX_TEXTURE_SIZE</summary>
    function MaxTextureSize: Integer;
  end;

implementation

end.

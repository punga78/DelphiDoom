{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the GL calls of the backend (contract)         }
{                                                                              }
{  The OpenGL functions that the backend calls, as a small contract instead    }
{  of the qgl* pointers of the original, so that the backend runs on a real    }
{  context (TD3GlDevice) or writes its calls (TD3RecordingGlDevice). Written   }
{  for the repository.                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.GlDevice.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>
  ///   The GL calls of the backend, one method per OpenGL function with its own name without the gl prefix. A
  ///   GLenum or a GLbitfield is a Cardinal, a GLboolean a Boolean, a GLclampf a Single, a GLclampd a Double.
  ///   Slice 1 of docs\DOOM3_BACKEND_ARB2.md: the calls of the state machine (tr_backend.cpp); slice 2: the calls
  ///   of RB_ExecuteBackEndCommands, RB_BeginDrawingView and the depth fill. A pointer is a client array or a block
  ///   of floats, never a buffer object
  /// </summary>
  ID3GlDevice = interface
    ['{4C1E9A27-6B3D-4F85-A0D2-7E58C13B9F64}']
    /// <summary>glClearDepth</summary>
    procedure ClearDepth(const ADepth: Double);
    /// <summary>glColor4f</summary>
    procedure Color4f(const ARed, AGreen, ABlue, AAlpha: Single);
    /// <summary>glEnableClientState</summary>
    procedure EnableClientState(const AArray: Cardinal);
    /// <summary>glDisableClientState</summary>
    procedure DisableClientState(const AArray: Cardinal);
    /// <summary>glColorMask</summary>
    procedure ColorMask(const ARed, AGreen, ABlue, AAlpha: Boolean);
    /// <summary>glEnable</summary>
    procedure Enable(const ACapability: Cardinal);
    /// <summary>glDisable</summary>
    procedure Disable(const ACapability: Cardinal);
    /// <summary>glPolygonMode</summary>
    procedure PolygonMode(const AFace, AMode: Cardinal);
    /// <summary>glDepthMask</summary>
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
    // slice 2: the view, the depth fill and the commands of the frame
    /// <summary>glLoadMatrixf: AMatrix points to 16 floats, column major</summary>
    procedure LoadMatrixf(const AMatrix: PSingle);
    /// <summary>glDepthRange</summary>
    procedure DepthRange(const ANear, AFar: Double);
    /// <summary>glVertexPointer: APointer is a client array (no vertex buffer)</summary>
    procedure VertexPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
      const APointer: Pointer);
    /// <summary>glTexCoordPointer of the client unit: APointer is a client array</summary>
    procedure TexCoordPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
      const APointer: Pointer);
    /// <summary>glDrawElements: AIndexes points to ACount indexes of the type AType (no index buffer)</summary>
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
    /// <summary>glClear: AMask is a GLbitfield</summary>
    procedure Clear(const AMask: Cardinal);
    /// <summary>glClearColor</summary>
    procedure ClearColor(const ARed, AGreen, ABlue, AAlpha: Single);
    /// <summary>glColor4fv: AColor points to 4 floats</summary>
    procedure Color4fv(const AColor: PSingle);
    /// <summary>glTexGenfv: AParameters points to 4 floats (a plane) or 1 (the mode)</summary>
    procedure TexGenfv(const ACoordinate, AName: Cardinal; const AParameters: PSingle);
    /// <summary>glTexCoord2f</summary>
    procedure TexCoord2f(const ASCoordinate, ATCoordinate: Single);
    /// <summary>glBindTexture</summary>
    procedure BindTexture(const ATarget, ATexture: Cardinal);
    /// <summary>glDrawBuffer</summary>
    procedure DrawBuffer(const AMode: Cardinal);
    /// <summary>glFinish</summary>
    procedure Finish;
    // slice 3: the stencil shadows
    /// <summary>glStencilOp</summary>
    procedure StencilOp(const AFail, ADepthFail, ADepthPass: Cardinal);
    /// <summary>glBindProgramARB</summary>
    procedure BindProgram(const ATarget, AProgram: Cardinal);
    /// <summary>glProgramEnvParameter4fvARB: AParameters points to 4 floats</summary>
    procedure ProgramEnvParameter4fv(const ATarget, AIndex: Cardinal; const AParameters: PSingle);
    /// <summary>glDepthBoundsEXT</summary>
    procedure DepthBounds(const AMinimum, AMaximum: Double);
    /// <summary>glColor3f</summary>
    procedure Color3f(const ARed, AGreen, ABlue: Single);
    // slice 4: the ARB programs and the uploads of the images (the first functions that answer)
    /// <summary>glGetError: the oldest error of the context, GL_NO_ERROR (0) if there is none</summary>
    function GetError: Cardinal;
    /// <summary>glGetIntegerv: AValues points to as many integers as the name gives (1 for the backend)</summary>
    procedure GetIntegerv(const AName: Cardinal; const AValues: PInteger);
    /// <summary>glGetString as an 8 bit text; empty if the context gives nil</summary>
    function GetString(const AName: Cardinal): AnsiString;
    /// <summary>glProgramStringARB: AText points to ALength bytes of the program</summary>
    procedure ProgramString(const ATarget, AFormat: Cardinal; const ALength: Integer; const AText: Pointer);
    /// <summary>glGenTextures: writes ACount new texture names at ATextures</summary>
    procedure GenTextures(const ACount: Integer; const ATextures: PCardinal);
    /// <summary>glDeleteTextures: the ACount names at ATextures</summary>
    procedure DeleteTextures(const ACount: Integer; const ATextures: PCardinal);
    /// <summary>glTexImage2D: AInternalFormat is a GLint, as in the binding</summary>
    procedure TexImage2D(const ATarget: Cardinal; const ALevel, AInternalFormat, AWidth, AHeight, ABorder: Integer;
      const AFormat, AType: Cardinal; const APixels: Pointer);
    /// <summary>glTexParameterf</summary>
    procedure TexParameterf(const ATarget, AName: Cardinal; const AParameter: Single);
    /// <summary>glTexParameteri</summary>
    procedure TexParameteri(const ATarget, AName: Cardinal; const AParameter: Integer);
    /// <summary>glTexParameterfv: AParameters points to the floats of the name (4 for the border colour)</summary>
    procedure TexParameterfv(const ATarget, AName: Cardinal; const AParameters: PSingle);
    // slice 6 (2026-12-20): the shader passes, the fog and blend lights, the light scale
    /// <summary>glColorPointer: APointer is a client array</summary>
    procedure ColorPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
      const APointer: Pointer);
    /// <summary>glNormalPointer: APointer is a client array</summary>
    procedure NormalPointer(const AType: Cardinal; const AStride: Integer; const APointer: Pointer);
    /// <summary>glVertexAttribPointerARB: APointer is a client array</summary>
    procedure VertexAttribPointer(const AIndex: Cardinal; const ASize: Integer; const AType: Cardinal;
      const ANormalized: Boolean; const AStride: Integer; const APointer: Pointer);
    /// <summary>glEnableVertexAttribArrayARB</summary>
    procedure EnableVertexAttribArray(const AIndex: Cardinal);
    /// <summary>glDisableVertexAttribArrayARB</summary>
    procedure DisableVertexAttribArray(const AIndex: Cardinal);
    /// <summary>glProgramLocalParameter4fvARB: AParameters points to 4 floats</summary>
    procedure ProgramLocalParameter4fv(const ATarget, AIndex: Cardinal; const AParameters: PSingle);
    /// <summary>glTexEnvfv: AParameters points to 4 floats (GL_TEXTURE_ENV_COLOR) or 1</summary>
    procedure TexEnvfv(const ATarget, AName: Cardinal; const AParameters: PSingle);
    /// <summary>glColor3fv: AColor points to 3 floats</summary>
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
    // slice 8 (2026-12-20): the copies of the framebuffer and the uploads of the scratch images
    /// <summary>glReadBuffer</summary>
    procedure ReadBuffer(const AMode: Cardinal);
    /// <summary>glCopyTexImage2D: AInternalFormat is a GLenum, as in the binding</summary>
    procedure CopyTexImage2D(const ATarget: Cardinal; const ALevel: Integer; const AInternalFormat: Cardinal;
      const AX, AY, AWidth, AHeight, ABorder: Integer);
    /// <summary>glCopyTexSubImage2D</summary>
    procedure CopyTexSubImage2D(const ATarget: Cardinal; const ALevel, AXOffset, AYOffset, AX, AY, AWidth,
      AHeight: Integer);
    /// <summary>glTexSubImage2D: APixels points to AWidth x AHeight pixels of the format and type</summary>
    procedure TexSubImage2D(const ATarget: Cardinal; const ALevel, AXOffset, AYOffset, AWidth, AHeight: Integer;
      const AFormat, AType: Cardinal; const APixels: Pointer);
    // #297 (2026-12-27): the screenshot of a save (CaptureRenderToFile)
    /// <summary>
    ///   glReadPixels: APixels receives AWidth x AHeight pixels of the format and type, each row padded as
    ///   GL_PACK_ALIGNMENT says (4 by default)
    /// </summary>
    procedure ReadPixels(const AX, AY, AWidth, AHeight: Integer; const AFormat, AType: Cardinal;
      const APixels: Pointer);
  end;

implementation

end.

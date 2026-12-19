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

end.

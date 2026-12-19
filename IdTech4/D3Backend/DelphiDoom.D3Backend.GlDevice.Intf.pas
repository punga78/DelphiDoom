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
  ///   Slice 1 of docs\DOOM3_BACKEND_ARB2.md: the calls of the state machine (tr_backend.cpp)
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
  end;

implementation

end.

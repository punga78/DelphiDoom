{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the device that writes the GL calls            }
{                                                                              }
{  ID3GlDevice without a context: every call becomes the line that the         }
{  recording thunks of Framework\Sistema\OpenGlBinding\Recorder write for the  }
{  same OpenGL function, so that the backend is compared with the original     }
{  without a window and without a driver. Written for the repository.          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.RecordingGlDevice;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.OpenGl.Recorder.Encoder,
  DelphiDoom.OpenGl.Recorder.Types,
  DelphiDoom.D3Backend.GlDevice.Intf;

type
  /// <summary>
  ///   Writes every call to a recorder, with the encoder of the recording thunks and the same kind for every argument
  ///   as the thunk of the function (DelphiDoom.OpenGl.Recorder.Thunks): a GLboolean is an integer, a GLclampd a
  ///   double. A call out of a frame of the recorder is encoded (the encoder follows the client arrays) and dropped
  /// </summary>
  TD3RecordingGlDevice = class(TInterfacedObject, ID3GlDevice)
  strict private
    FRecorder: IGlCallRecorder;
    FEncoder: TGlCallEncoder;
    procedure Write(const AName: string; const AValues: array of TGlValue);
    class function FromBoolean(const AValue: Boolean): TGlValue; static;
  public
    /// <summary>The device writes to the recorder; EArgumentNilException if it is nil</summary>
    constructor Create(const ARecorder: IGlCallRecorder);
    destructor Destroy; override;
    /// <summary>glClearDepth(#bits of the double)</summary>
    procedure ClearDepth(const ADepth: Double);
    /// <summary>glColor4f with the bits of the four floats</summary>
    procedure Color4f(const ARed, AGreen, ABlue, AAlpha: Single);
    /// <summary>glEnableClientState($array)</summary>
    procedure EnableClientState(const AArray: Cardinal);
    /// <summary>glDisableClientState($array)</summary>
    procedure DisableClientState(const AArray: Cardinal);
    /// <summary>glColorMask with 0 or 1 for each channel</summary>
    procedure ColorMask(const ARed, AGreen, ABlue, AAlpha: Boolean);
    /// <summary>glEnable($capability)</summary>
    procedure Enable(const ACapability: Cardinal);
    /// <summary>glDisable($capability)</summary>
    procedure Disable(const ACapability: Cardinal);
    /// <summary>glPolygonMode($face,$mode)</summary>
    procedure PolygonMode(const AFace, AMode: Cardinal);
    /// <summary>glDepthMask(0 or 1)</summary>
    procedure DepthMask(const AFlag: Boolean);
    /// <summary>glDepthFunc($function)</summary>
    procedure DepthFunc(const AFunction: Cardinal);
    /// <summary>glCullFace($mode)</summary>
    procedure CullFace(const AMode: Cardinal);
    /// <summary>glShadeModel($mode)</summary>
    procedure ShadeModel(const AMode: Cardinal);
    /// <summary>glScissor with four integers</summary>
    procedure Scissor(const AX, AY, AWidth, AHeight: Integer);
    /// <summary>glViewport with four integers</summary>
    procedure Viewport(const AX, AY, AWidth, AHeight: Integer);
    /// <summary>glActiveTextureARB($texture)</summary>
    procedure ActiveTexture(const ATexture: Cardinal);
    /// <summary>
    ///   glClientActiveTextureARB($texture): the encoder follows the client unit of the texture coordinates
    /// </summary>
    procedure ClientActiveTexture(const ATexture: Cardinal);
    /// <summary>glTexGenf($coordinate,$name,#bits of the float)</summary>
    procedure TexGenf(const ACoordinate, AName: Cardinal; const AParameter: Single);
    /// <summary>glTexEnvi($target,$name,integer)</summary>
    procedure TexEnvi(const ATarget, AName: Cardinal; const AParameter: Integer);
    /// <summary>glBlendFunc($source,$destination)</summary>
    procedure BlendFunc(const ASourceFactor, ADestinationFactor: Cardinal);
    /// <summary>glAlphaFunc($function,#bits of the float)</summary>
    procedure AlphaFunc(const AFunction: Cardinal; const AReference: Single);
    /// <summary>glMatrixMode($mode)</summary>
    procedure MatrixMode(const AMode: Cardinal);
    /// <summary>glLoadIdentity()</summary>
    procedure LoadIdentity;
    /// <summary>glOrtho with the bits of the six doubles</summary>
    procedure Ortho(const ALeft, ARight, ABottom, ATop, ANear, AFar: Double);
  end;

implementation

uses
  System.SysUtils;

resourcestring
  SRecordingDeviceRecorderNil = 'The recording GL device needs a recorder';

{ TD3RecordingGlDevice }

constructor TD3RecordingGlDevice.Create(const ARecorder: IGlCallRecorder);
begin
  inherited Create;
  if not Assigned(ARecorder) then
    raise EArgumentNilException.Create(SRecordingDeviceRecorderNil);
  FRecorder := ARecorder;
  FEncoder := TGlCallEncoder.Create;
end;

destructor TD3RecordingGlDevice.Destroy;
begin
  FEncoder.Free;
  inherited Destroy;
end;

procedure TD3RecordingGlDevice.Write(const AName: string; const AValues: array of TGlValue);
begin
  // as GlSessionRecord: encoded even out of a frame, the recorder drops the line
  FRecorder.Call(FEncoder.Encode(AName, AValues));
end;

class function TD3RecordingGlDevice.FromBoolean(const AValue: Boolean): TGlValue;
begin
  // a GLboolean is a byte, 0 or 1: the thunks write it as an integer
  Result := TGlValue.FromInteger(Ord(AValue));
end;

procedure TD3RecordingGlDevice.ClearDepth(const ADepth: Double);
begin
  Write('glClearDepth', [TGlValue.FromDouble(ADepth)]);
end;

procedure TD3RecordingGlDevice.Color4f(const ARed, AGreen, ABlue, AAlpha: Single);
begin
  Write('glColor4f', [TGlValue.FromSingle(ARed), TGlValue.FromSingle(AGreen), TGlValue.FromSingle(ABlue),
    TGlValue.FromSingle(AAlpha)]);
end;

procedure TD3RecordingGlDevice.EnableClientState(const AArray: Cardinal);
begin
  Write('glEnableClientState', [TGlValue.FromEnum(AArray)]);
end;

procedure TD3RecordingGlDevice.DisableClientState(const AArray: Cardinal);
begin
  Write('glDisableClientState', [TGlValue.FromEnum(AArray)]);
end;

procedure TD3RecordingGlDevice.ColorMask(const ARed, AGreen, ABlue, AAlpha: Boolean);
begin
  Write('glColorMask', [FromBoolean(ARed), FromBoolean(AGreen), FromBoolean(ABlue), FromBoolean(AAlpha)]);
end;

procedure TD3RecordingGlDevice.Enable(const ACapability: Cardinal);
begin
  Write('glEnable', [TGlValue.FromEnum(ACapability)]);
end;

procedure TD3RecordingGlDevice.Disable(const ACapability: Cardinal);
begin
  Write('glDisable', [TGlValue.FromEnum(ACapability)]);
end;

procedure TD3RecordingGlDevice.PolygonMode(const AFace, AMode: Cardinal);
begin
  Write('glPolygonMode', [TGlValue.FromEnum(AFace), TGlValue.FromEnum(AMode)]);
end;

procedure TD3RecordingGlDevice.DepthMask(const AFlag: Boolean);
begin
  Write('glDepthMask', [FromBoolean(AFlag)]);
end;

procedure TD3RecordingGlDevice.DepthFunc(const AFunction: Cardinal);
begin
  Write('glDepthFunc', [TGlValue.FromEnum(AFunction)]);
end;

procedure TD3RecordingGlDevice.CullFace(const AMode: Cardinal);
begin
  Write('glCullFace', [TGlValue.FromEnum(AMode)]);
end;

procedure TD3RecordingGlDevice.ShadeModel(const AMode: Cardinal);
begin
  Write('glShadeModel', [TGlValue.FromEnum(AMode)]);
end;

procedure TD3RecordingGlDevice.Scissor(const AX, AY, AWidth, AHeight: Integer);
begin
  Write('glScissor', [TGlValue.FromInteger(AX), TGlValue.FromInteger(AY), TGlValue.FromInteger(AWidth),
    TGlValue.FromInteger(AHeight)]);
end;

procedure TD3RecordingGlDevice.Viewport(const AX, AY, AWidth, AHeight: Integer);
begin
  Write('glViewport', [TGlValue.FromInteger(AX), TGlValue.FromInteger(AY), TGlValue.FromInteger(AWidth),
    TGlValue.FromInteger(AHeight)]);
end;

procedure TD3RecordingGlDevice.ActiveTexture(const ATexture: Cardinal);
begin
  Write('glActiveTextureARB', [TGlValue.FromEnum(ATexture)]);
end;

procedure TD3RecordingGlDevice.ClientActiveTexture(const ATexture: Cardinal);
begin
  Write('glClientActiveTextureARB', [TGlValue.FromEnum(ATexture)]);
end;

procedure TD3RecordingGlDevice.TexGenf(const ACoordinate, AName: Cardinal; const AParameter: Single);
begin
  Write('glTexGenf', [TGlValue.FromEnum(ACoordinate), TGlValue.FromEnum(AName), TGlValue.FromSingle(AParameter)]);
end;

procedure TD3RecordingGlDevice.TexEnvi(const ATarget, AName: Cardinal; const AParameter: Integer);
begin
  Write('glTexEnvi', [TGlValue.FromEnum(ATarget), TGlValue.FromEnum(AName), TGlValue.FromInteger(AParameter)]);
end;

procedure TD3RecordingGlDevice.BlendFunc(const ASourceFactor, ADestinationFactor: Cardinal);
begin
  Write('glBlendFunc', [TGlValue.FromEnum(ASourceFactor), TGlValue.FromEnum(ADestinationFactor)]);
end;

procedure TD3RecordingGlDevice.AlphaFunc(const AFunction: Cardinal; const AReference: Single);
begin
  Write('glAlphaFunc', [TGlValue.FromEnum(AFunction), TGlValue.FromSingle(AReference)]);
end;

procedure TD3RecordingGlDevice.MatrixMode(const AMode: Cardinal);
begin
  Write('glMatrixMode', [TGlValue.FromEnum(AMode)]);
end;

procedure TD3RecordingGlDevice.LoadIdentity;
begin
  Write('glLoadIdentity', []);
end;

procedure TD3RecordingGlDevice.Ortho(const ALeft, ARight, ABottom, ATop, ANear, AFar: Double);
begin
  Write('glOrtho', [TGlValue.FromDouble(ALeft), TGlValue.FromDouble(ARight), TGlValue.FromDouble(ABottom),
    TGlValue.FromDouble(ATop), TGlValue.FromDouble(ANear), TGlValue.FromDouble(AFar)]);
end;

end.

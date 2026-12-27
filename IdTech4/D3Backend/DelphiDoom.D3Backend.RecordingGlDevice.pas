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
  DelphiDoom.D3Backend.GlDriverAnswers.Intf,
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
    FAnswers: ID3GlDriverAnswers;
    procedure Write(const AName: string; const AValues: array of TGlValue);
    class function FromBoolean(const AValue: Boolean): TGlValue; static;
  public
    /// <summary>
    ///   The device writes to the recorder and answers as a driver that never fails (TD3GlDriverAnswers);
    ///   EArgumentNilException if the recorder is nil
    /// </summary>
    constructor Create(const ARecorder: IGlCallRecorder); overload;
    /// <summary>
    ///   The device writes to the recorder and takes the answers of glGetError, glGetIntegerv, glGetString and
    ///   glGenTextures from AAnswers; EArgumentNilException if one of them is nil
    /// </summary>
    constructor Create(const ARecorder: IGlCallRecorder; const AAnswers: ID3GlDriverAnswers); overload;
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
    /// <summary>glLoadMatrixf with the hash of the 16 floats</summary>
    procedure LoadMatrixf(const AMatrix: PSingle);
    /// <summary>glDepthRange with the bits of the two doubles</summary>
    procedure DepthRange(const ANear, AFar: Double);
    /// <summary>glVertexPointer: the encoder follows the array, the pointer is written as ptr</summary>
    procedure VertexPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
      const APointer: Pointer);
    /// <summary>glTexCoordPointer of the client unit: the encoder follows the array</summary>
    procedure TexCoordPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
      const APointer: Pointer);
    /// <summary>glDrawElements with the hash of the indexes and of the elements of every enabled array</summary>
    procedure DrawElements(const AMode: Cardinal; const ACount: Integer; const AType: Cardinal;
      const AIndexes: Pointer);
    /// <summary>glPolygonOffset with the bits of the two floats</summary>
    procedure PolygonOffset(const AFactor, AUnits: Single);
    /// <summary>glStencilFunc($function,reference,mask)</summary>
    procedure StencilFunc(const AFunction: Cardinal; const AReference: Integer; const AMask: Cardinal);
    /// <summary>glStencilMask(mask)</summary>
    procedure StencilMask(const AMask: Cardinal);
    /// <summary>glClearStencil(value)</summary>
    procedure ClearStencil(const AValue: Integer);
    /// <summary>glClear(mask) as an integer, as the thunk writes a GLbitfield</summary>
    procedure Clear(const AMask: Cardinal);
    /// <summary>glClearColor with the bits of the four floats</summary>
    procedure ClearColor(const ARed, AGreen, ABlue, AAlpha: Single);
    /// <summary>glColor4fv with the hash of the 4 floats</summary>
    procedure Color4fv(const AColor: PSingle);
    /// <summary>glTexGenfv with the hash of the floats (1 for the mode, 4 for a plane)</summary>
    procedure TexGenfv(const ACoordinate, AName: Cardinal; const AParameters: PSingle);
    /// <summary>glTexCoord2f with the bits of the two floats</summary>
    procedure TexCoord2f(const ASCoordinate, ATCoordinate: Single);
    /// <summary>glBindTexture($target,texture)</summary>
    procedure BindTexture(const ATarget, ATexture: Cardinal);
    /// <summary>glDrawBuffer($mode)</summary>
    procedure DrawBuffer(const AMode: Cardinal);
    /// <summary>glFinish()</summary>
    procedure Finish;
    /// <summary>glStencilOp($fail,$depthfail,$depthpass)</summary>
    procedure StencilOp(const AFail, ADepthFail, ADepthPass: Cardinal);
    /// <summary>glBindProgramARB($target,program)</summary>
    procedure BindProgram(const ATarget, AProgram: Cardinal);
    /// <summary>glProgramEnvParameter4fvARB($target,index,hash of the 4 floats)</summary>
    procedure ProgramEnvParameter4fv(const ATarget, AIndex: Cardinal; const AParameters: PSingle);
    /// <summary>glDepthBoundsEXT with the bits of the two doubles</summary>
    procedure DepthBounds(const AMinimum, AMaximum: Double);
    /// <summary>glColor3f with the bits of the three floats</summary>
    procedure Color3f(const ARed, AGreen, ABlue: Single);
    // slice 4: the ARB programs and the uploads of the images
    /// <summary>glGetError(), then the answer of the driver</summary>
    function GetError: Cardinal;
    /// <summary>glGetIntegerv($name,ptr), then the answer of the driver in the first integer</summary>
    procedure GetIntegerv(const AName: Cardinal; const AValues: PInteger);
    /// <summary>glGetString($name), then the answer of the driver</summary>
    function GetString(const AName: Cardinal): AnsiString;
    /// <summary>glProgramStringARB($target,$format,length,hash of the text)</summary>
    procedure ProgramString(const ATarget, AFormat: Cardinal; const ALength: Integer; const AText: Pointer);
    /// <summary>glGenTextures(count,ptr), then the names the driver gives</summary>
    procedure GenTextures(const ACount: Integer; const ATextures: PCardinal);
    /// <summary>glDeleteTextures(count,hash of the names)</summary>
    procedure DeleteTextures(const ACount: Integer; const ATextures: PCardinal);
    /// <summary>glTexImage2D with the hash of the pixels (plain formats and types)</summary>
    procedure TexImage2D(const ATarget: Cardinal; const ALevel, AInternalFormat, AWidth, AHeight, ABorder: Integer;
      const AFormat, AType: Cardinal; const APixels: Pointer);
    /// <summary>glTexParameterf($target,$name,#bits of the float)</summary>
    procedure TexParameterf(const ATarget, AName: Cardinal; const AParameter: Single);
    /// <summary>glTexParameteri($target,$name,integer)</summary>
    procedure TexParameteri(const ATarget, AName: Cardinal; const AParameter: Integer);
    /// <summary>glTexParameterfv($target,$name,ptr): the encoder has no rule for it</summary>
    procedure TexParameterfv(const ATarget, AName: Cardinal; const AParameters: PSingle);
    /// <summary>glColorPointer: the encoder follows the array</summary>
    procedure ColorPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
      const APointer: Pointer);
    /// <summary>glNormalPointer: the encoder follows the array</summary>
    procedure NormalPointer(const AType: Cardinal; const AStride: Integer; const APointer: Pointer);
    /// <summary>glVertexAttribPointerARB with normalized as 0 or 1: the encoder follows the array</summary>
    procedure VertexAttribPointer(const AIndex: Cardinal; const ASize: Integer; const AType: Cardinal;
      const ANormalized: Boolean; const AStride: Integer; const APointer: Pointer);
    /// <summary>glEnableVertexAttribArrayARB(index)</summary>
    procedure EnableVertexAttribArray(const AIndex: Cardinal);
    /// <summary>glDisableVertexAttribArrayARB(index)</summary>
    procedure DisableVertexAttribArray(const AIndex: Cardinal);
    /// <summary>glProgramLocalParameter4fvARB($target,index,hash of the 4 floats)</summary>
    procedure ProgramLocalParameter4fv(const ATarget, AIndex: Cardinal; const AParameters: PSingle);
    /// <summary>glTexEnvfv($target,$name,hash of the floats)</summary>
    procedure TexEnvfv(const ATarget, AName: Cardinal; const AParameters: PSingle);
    /// <summary>glColor3fv(hash of the 3 floats)</summary>
    procedure Color3fv(const AColor: PSingle);
    /// <summary>glPushMatrix()</summary>
    procedure PushMatrix;
    /// <summary>glPopMatrix()</summary>
    procedure PopMatrix;
    /// <summary>glBegin($mode)</summary>
    procedure BeginPrimitives(const AMode: Cardinal);
    /// <summary>glEnd()</summary>
    procedure EndPrimitives;
    /// <summary>glVertex2f with the bits of the two floats</summary>
    procedure Vertex2f(const AX, AY: Single);
    /// <summary>glReadBuffer($mode)</summary>
    procedure ReadBuffer(const AMode: Cardinal);
    /// <summary>glCopyTexImage2D($target,level,$internal format,x,y,width,height,border)</summary>
    procedure CopyTexImage2D(const ATarget: Cardinal; const ALevel: Integer; const AInternalFormat: Cardinal;
      const AX, AY, AWidth, AHeight, ABorder: Integer);
    /// <summary>glCopyTexSubImage2D($target,level,x offset,y offset,x,y,width,height)</summary>
    procedure CopyTexSubImage2D(const ATarget: Cardinal; const ALevel, AXOffset, AYOffset, AX, AY, AWidth,
      AHeight: Integer);
    /// <summary>glTexSubImage2D with the hash of the pixels (plain formats and types)</summary>
    procedure TexSubImage2D(const ATarget: Cardinal; const ALevel, AXOffset, AYOffset, AWidth, AHeight: Integer;
      const AFormat, AType: Cardinal; const APixels: Pointer);
    /// <summary>glReadPixels(x,y,width,height,$format,$type,ptr): there are no pixels, the buffer is not touched</summary>
    procedure ReadPixels(const AX, AY, AWidth, AHeight: Integer; const AFormat, AType: Cardinal;
      const APixels: Pointer);
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.GlDriverAnswers;

resourcestring
  SRecordingDeviceRecorderNil = 'The recording GL device needs a recorder';
  SRecordingDeviceAnswersNil = 'The recording GL device needs the answers of a driver';

{ TD3RecordingGlDevice }

constructor TD3RecordingGlDevice.Create(const ARecorder: IGlCallRecorder);
begin
  Create(ARecorder, TD3GlDriverAnswers.Create);
end;

constructor TD3RecordingGlDevice.Create(const ARecorder: IGlCallRecorder; const AAnswers: ID3GlDriverAnswers);
begin
  inherited Create;
  if not Assigned(ARecorder) then
    raise EArgumentNilException.Create(SRecordingDeviceRecorderNil);
  if not Assigned(AAnswers) then
    raise EArgumentNilException.Create(SRecordingDeviceAnswersNil);
  FRecorder := ARecorder;
  FAnswers := AAnswers;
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

procedure TD3RecordingGlDevice.LoadMatrixf(const AMatrix: PSingle);
begin
  Write('glLoadMatrixf', [TGlValue.FromPointer(AMatrix)]);
end;

procedure TD3RecordingGlDevice.DepthRange(const ANear, AFar: Double);
begin
  Write('glDepthRange', [TGlValue.FromDouble(ANear), TGlValue.FromDouble(AFar)]);
end;

procedure TD3RecordingGlDevice.VertexPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
  const APointer: Pointer);
begin
  Write('glVertexPointer', [TGlValue.FromInteger(ASize), TGlValue.FromEnum(AType), TGlValue.FromInteger(AStride),
    TGlValue.FromPointer(APointer)]);
end;

procedure TD3RecordingGlDevice.TexCoordPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
  const APointer: Pointer);
begin
  Write('glTexCoordPointer', [TGlValue.FromInteger(ASize), TGlValue.FromEnum(AType), TGlValue.FromInteger(AStride),
    TGlValue.FromPointer(APointer)]);
end;

procedure TD3RecordingGlDevice.DrawElements(const AMode: Cardinal; const ACount: Integer; const AType: Cardinal;
  const AIndexes: Pointer);
begin
  Write('glDrawElements', [TGlValue.FromEnum(AMode), TGlValue.FromInteger(ACount), TGlValue.FromEnum(AType),
    TGlValue.FromPointer(AIndexes)]);
end;

procedure TD3RecordingGlDevice.PolygonOffset(const AFactor, AUnits: Single);
begin
  Write('glPolygonOffset', [TGlValue.FromSingle(AFactor), TGlValue.FromSingle(AUnits)]);
end;

procedure TD3RecordingGlDevice.StencilFunc(const AFunction: Cardinal; const AReference: Integer;
  const AMask: Cardinal);
begin
  Write('glStencilFunc', [TGlValue.FromEnum(AFunction), TGlValue.FromInteger(AReference),
    TGlValue.FromInteger(Int64(AMask))]);
end;

procedure TD3RecordingGlDevice.StencilMask(const AMask: Cardinal);
begin
  Write('glStencilMask', [TGlValue.FromInteger(Int64(AMask))]);
end;

procedure TD3RecordingGlDevice.ClearStencil(const AValue: Integer);
begin
  Write('glClearStencil', [TGlValue.FromInteger(AValue)]);
end;

procedure TD3RecordingGlDevice.Clear(const AMask: Cardinal);
begin
  Write('glClear', [TGlValue.FromInteger(Int64(AMask))]);
end;

procedure TD3RecordingGlDevice.ClearColor(const ARed, AGreen, ABlue, AAlpha: Single);
begin
  Write('glClearColor', [TGlValue.FromSingle(ARed), TGlValue.FromSingle(AGreen), TGlValue.FromSingle(ABlue),
    TGlValue.FromSingle(AAlpha)]);
end;

procedure TD3RecordingGlDevice.Color4fv(const AColor: PSingle);
begin
  Write('glColor4fv', [TGlValue.FromPointer(AColor)]);
end;

procedure TD3RecordingGlDevice.TexGenfv(const ACoordinate, AName: Cardinal; const AParameters: PSingle);
begin
  Write('glTexGenfv', [TGlValue.FromEnum(ACoordinate), TGlValue.FromEnum(AName), TGlValue.FromPointer(AParameters)]);
end;

procedure TD3RecordingGlDevice.TexCoord2f(const ASCoordinate, ATCoordinate: Single);
begin
  Write('glTexCoord2f', [TGlValue.FromSingle(ASCoordinate), TGlValue.FromSingle(ATCoordinate)]);
end;

procedure TD3RecordingGlDevice.BindTexture(const ATarget, ATexture: Cardinal);
begin
  Write('glBindTexture', [TGlValue.FromEnum(ATarget), TGlValue.FromInteger(Int64(ATexture))]);
end;

procedure TD3RecordingGlDevice.DrawBuffer(const AMode: Cardinal);
begin
  Write('glDrawBuffer', [TGlValue.FromEnum(AMode)]);
end;

procedure TD3RecordingGlDevice.Finish;
begin
  Write('glFinish', []);
end;

procedure TD3RecordingGlDevice.StencilOp(const AFail, ADepthFail, ADepthPass: Cardinal);
begin
  Write('glStencilOp', [TGlValue.FromEnum(AFail), TGlValue.FromEnum(ADepthFail), TGlValue.FromEnum(ADepthPass)]);
end;

procedure TD3RecordingGlDevice.BindProgram(const ATarget, AProgram: Cardinal);
begin
  Write('glBindProgramARB', [TGlValue.FromEnum(ATarget), TGlValue.FromInteger(Int64(AProgram))]);
end;

procedure TD3RecordingGlDevice.ProgramEnvParameter4fv(const ATarget, AIndex: Cardinal; const AParameters: PSingle);
begin
  Write('glProgramEnvParameter4fvARB', [TGlValue.FromEnum(ATarget), TGlValue.FromInteger(Int64(AIndex)),
    TGlValue.FromPointer(AParameters)]);
end;

procedure TD3RecordingGlDevice.DepthBounds(const AMinimum, AMaximum: Double);
begin
  Write('glDepthBoundsEXT', [TGlValue.FromDouble(AMinimum), TGlValue.FromDouble(AMaximum)]);
end;

procedure TD3RecordingGlDevice.Color3f(const ARed, AGreen, ABlue: Single);
begin
  Write('glColor3f', [TGlValue.FromSingle(ARed), TGlValue.FromSingle(AGreen), TGlValue.FromSingle(ABlue)]);
end;

function TD3RecordingGlDevice.GetError: Cardinal;
begin
  Write('glGetError', []);
  Result := FAnswers.NextError;
end;

procedure TD3RecordingGlDevice.GetIntegerv(const AName: Cardinal; const AValues: PInteger);
begin
  // the thunk writes the line before it calls the driver: the output pointer is ptr, never its content
  Write('glGetIntegerv', [TGlValue.FromEnum(AName), TGlValue.FromPointer(AValues)]);
  AValues^ := FAnswers.NextInteger(AName);
end;

function TD3RecordingGlDevice.GetString(const AName: Cardinal): AnsiString;
begin
  Write('glGetString', [TGlValue.FromEnum(AName)]);
  Result := FAnswers.NextString(AName);
end;

procedure TD3RecordingGlDevice.ProgramString(const ATarget, AFormat: Cardinal; const ALength: Integer;
  const AText: Pointer);
begin
  Write('glProgramStringARB', [TGlValue.FromEnum(ATarget), TGlValue.FromEnum(AFormat), TGlValue.FromInteger(ALength),
    TGlValue.FromPointer(AText)]);
end;

procedure TD3RecordingGlDevice.GenTextures(const ACount: Integer; const ATextures: PCardinal);
var
  LIndex: Integer;
  LTexture: PCardinal;
begin
  Write('glGenTextures', [TGlValue.FromInteger(ACount), TGlValue.FromPointer(ATextures)]);
  LTexture := ATextures;
  for LIndex := 1 to ACount do
  begin
    LTexture^ := FAnswers.NextTexture;
    Inc(LTexture);
  end;
end;

procedure TD3RecordingGlDevice.DeleteTextures(const ACount: Integer; const ATextures: PCardinal);
begin
  Write('glDeleteTextures', [TGlValue.FromInteger(ACount), TGlValue.FromPointer(ATextures)]);
end;

procedure TD3RecordingGlDevice.TexImage2D(const ATarget: Cardinal; const ALevel, AInternalFormat, AWidth, AHeight,
  ABorder: Integer; const AFormat, AType: Cardinal; const APixels: Pointer);
begin
  Write('glTexImage2D', [TGlValue.FromEnum(ATarget), TGlValue.FromInteger(ALevel),
    TGlValue.FromInteger(AInternalFormat), TGlValue.FromInteger(AWidth), TGlValue.FromInteger(AHeight),
    TGlValue.FromInteger(ABorder), TGlValue.FromEnum(AFormat), TGlValue.FromEnum(AType),
    TGlValue.FromPointer(APixels)]);
end;

procedure TD3RecordingGlDevice.TexParameterf(const ATarget, AName: Cardinal; const AParameter: Single);
begin
  Write('glTexParameterf', [TGlValue.FromEnum(ATarget), TGlValue.FromEnum(AName), TGlValue.FromSingle(AParameter)]);
end;

procedure TD3RecordingGlDevice.TexParameteri(const ATarget, AName: Cardinal; const AParameter: Integer);
begin
  Write('glTexParameteri', [TGlValue.FromEnum(ATarget), TGlValue.FromEnum(AName), TGlValue.FromInteger(AParameter)]);
end;

procedure TD3RecordingGlDevice.TexParameterfv(const ATarget, AName: Cardinal; const AParameters: PSingle);
begin
  Write('glTexParameterfv', [TGlValue.FromEnum(ATarget), TGlValue.FromEnum(AName), TGlValue.FromPointer(AParameters)]);
end;

procedure TD3RecordingGlDevice.ColorPointer(const ASize: Integer; const AType: Cardinal; const AStride: Integer;
  const APointer: Pointer);
begin
  Write('glColorPointer', [TGlValue.FromInteger(ASize), TGlValue.FromEnum(AType), TGlValue.FromInteger(AStride),
    TGlValue.FromPointer(APointer)]);
end;

procedure TD3RecordingGlDevice.NormalPointer(const AType: Cardinal; const AStride: Integer; const APointer: Pointer);
begin
  Write('glNormalPointer', [TGlValue.FromEnum(AType), TGlValue.FromInteger(AStride), TGlValue.FromPointer(APointer)]);
end;

procedure TD3RecordingGlDevice.VertexAttribPointer(const AIndex: Cardinal; const ASize: Integer;
  const AType: Cardinal; const ANormalized: Boolean; const AStride: Integer; const APointer: Pointer);
begin
  Write('glVertexAttribPointerARB', [TGlValue.FromInteger(Int64(AIndex)), TGlValue.FromInteger(ASize),
    TGlValue.FromEnum(AType), TGlValue.FromInteger(Ord(ANormalized)), TGlValue.FromInteger(AStride),
    TGlValue.FromPointer(APointer)]);
end;

procedure TD3RecordingGlDevice.EnableVertexAttribArray(const AIndex: Cardinal);
begin
  Write('glEnableVertexAttribArrayARB', [TGlValue.FromInteger(Int64(AIndex))]);
end;

procedure TD3RecordingGlDevice.DisableVertexAttribArray(const AIndex: Cardinal);
begin
  Write('glDisableVertexAttribArrayARB', [TGlValue.FromInteger(Int64(AIndex))]);
end;

procedure TD3RecordingGlDevice.ProgramLocalParameter4fv(const ATarget, AIndex: Cardinal; const AParameters: PSingle);
begin
  Write('glProgramLocalParameter4fvARB', [TGlValue.FromEnum(ATarget), TGlValue.FromInteger(Int64(AIndex)),
    TGlValue.FromPointer(AParameters)]);
end;

procedure TD3RecordingGlDevice.TexEnvfv(const ATarget, AName: Cardinal; const AParameters: PSingle);
begin
  Write('glTexEnvfv', [TGlValue.FromEnum(ATarget), TGlValue.FromEnum(AName), TGlValue.FromPointer(AParameters)]);
end;

procedure TD3RecordingGlDevice.Color3fv(const AColor: PSingle);
begin
  Write('glColor3fv', [TGlValue.FromPointer(AColor)]);
end;

procedure TD3RecordingGlDevice.PushMatrix;
begin
  Write('glPushMatrix', []);
end;

procedure TD3RecordingGlDevice.PopMatrix;
begin
  Write('glPopMatrix', []);
end;

procedure TD3RecordingGlDevice.BeginPrimitives(const AMode: Cardinal);
begin
  Write('glBegin', [TGlValue.FromEnum(AMode)]);
end;

procedure TD3RecordingGlDevice.EndPrimitives;
begin
  Write('glEnd', []);
end;

procedure TD3RecordingGlDevice.Vertex2f(const AX, AY: Single);
begin
  Write('glVertex2f', [TGlValue.FromSingle(AX), TGlValue.FromSingle(AY)]);
end;

procedure TD3RecordingGlDevice.ReadBuffer(const AMode: Cardinal);
begin
  Write('glReadBuffer', [TGlValue.FromEnum(AMode)]);
end;

procedure TD3RecordingGlDevice.CopyTexImage2D(const ATarget: Cardinal; const ALevel: Integer;
  const AInternalFormat: Cardinal; const AX, AY, AWidth, AHeight, ABorder: Integer);
begin
  Write('glCopyTexImage2D', [TGlValue.FromEnum(ATarget), TGlValue.FromInteger(ALevel),
    TGlValue.FromEnum(AInternalFormat), TGlValue.FromInteger(AX), TGlValue.FromInteger(AY),
    TGlValue.FromInteger(AWidth), TGlValue.FromInteger(AHeight), TGlValue.FromInteger(ABorder)]);
end;

procedure TD3RecordingGlDevice.CopyTexSubImage2D(const ATarget: Cardinal; const ALevel, AXOffset, AYOffset, AX, AY,
  AWidth, AHeight: Integer);
begin
  Write('glCopyTexSubImage2D', [TGlValue.FromEnum(ATarget), TGlValue.FromInteger(ALevel),
    TGlValue.FromInteger(AXOffset), TGlValue.FromInteger(AYOffset), TGlValue.FromInteger(AX),
    TGlValue.FromInteger(AY), TGlValue.FromInteger(AWidth), TGlValue.FromInteger(AHeight)]);
end;

procedure TD3RecordingGlDevice.TexSubImage2D(const ATarget: Cardinal; const ALevel, AXOffset, AYOffset, AWidth,
  AHeight: Integer; const AFormat, AType: Cardinal; const APixels: Pointer);
begin
  Write('glTexSubImage2D', [TGlValue.FromEnum(ATarget), TGlValue.FromInteger(ALevel),
    TGlValue.FromInteger(AXOffset), TGlValue.FromInteger(AYOffset), TGlValue.FromInteger(AWidth),
    TGlValue.FromInteger(AHeight), TGlValue.FromEnum(AFormat), TGlValue.FromEnum(AType),
    TGlValue.FromPointer(APixels)]);
end;

procedure TD3RecordingGlDevice.ReadPixels(const AX, AY, AWidth, AHeight: Integer; const AFormat, AType: Cardinal;
  const APixels: Pointer);
begin
  Write('glReadPixels', [TGlValue.FromInteger(AX), TGlValue.FromInteger(AY), TGlValue.FromInteger(AWidth),
    TGlValue.FromInteger(AHeight), TGlValue.FromEnum(AFormat), TGlValue.FromEnum(AType), TGlValue.FromPointer(APixels)]);
end;

end.

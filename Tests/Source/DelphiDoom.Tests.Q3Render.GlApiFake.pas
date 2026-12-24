{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - a GL that only        }
{  writes down what it is asked                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.GlApiFake;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Q3Render.Backend.Gl.Api;

type
  /// <summary>
  ///   IQ3GlApi that keeps one line for each call: the name and the numbers, enums as hexadecimal, singles as their
  ///   bits. For a pointer it keeps the first 32 bits it points to, read at the time of the call, so no call of this
  ///   class may be given a dangling pointer
  /// </summary>
  TQ3FakeGlApi = class(TInterfacedObject, IQ3GlApi)
  strict private
    FLines: TStringList;
    FTextureLimit: Integer;
    FDepth: Single;
    procedure Add(const ALine: string);
    class function Bits(AValue: Single): string; static;
    class function First(AData: Pointer): string; static;
  public
    /// <summary>No call yet</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>How many calls of the name there are</summary>
    function Count(const AName: string): Integer;
    /// <summary>All the calls, one for each line</summary>
    property Lines: TStringList read FLines;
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
    function MaxTextureSize: Integer;
    /// <inheritdoc/>
    function ReadDepth(AX, AY: Integer): Single;
    /// <summary>What ReadDepth answers (1, the cleared buffer, at the start)</summary>
    property Depth: Single read FDepth write FDepth;
    /// <summary>What MaxTextureSize answers (2048 at the start)</summary>
    property TextureLimit: Integer read FTextureLimit write FTextureLimit;
  end;

implementation

constructor TQ3FakeGlApi.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
  FTextureLimit := 2048;
  FDepth := 1;
end;

function TQ3FakeGlApi.ReadDepth(AX, AY: Integer): Single;
begin
  Add(Format('ReadDepth %d %d', [AX, AY]));
  Result := FDepth;
end;

destructor TQ3FakeGlApi.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

procedure TQ3FakeGlApi.Add(const ALine: string);
begin
  FLines.Add(ALine);
end;

class function TQ3FakeGlApi.Bits(AValue: Single): string;
begin
  Result := IntToHex(PCardinal(@AValue)^, 8);
end;

class function TQ3FakeGlApi.First(AData: Pointer): string;
begin
  if not Assigned(AData) then
    Result := 'nil'
  else
    Result := IntToHex(PCardinal(AData)^, 8);
end;

function TQ3FakeGlApi.Count(const AName: string): Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in FLines do
    if (LLine = AName) or LLine.StartsWith(AName + ' ') then
      Inc(Result);
end;

procedure TQ3FakeGlApi.ActiveTexture(ATexture: Cardinal);
begin
  Add(Format('ActiveTexture %.4x', [ATexture]));
end;

procedure TQ3FakeGlApi.ClientActiveTexture(ATexture: Cardinal);
begin
  Add(Format('ClientActiveTexture %.4x', [ATexture]));
end;

procedure TQ3FakeGlApi.AlphaFunc(AFunction: Cardinal; AReference: Single);
begin
  Add(Format('AlphaFunc %.4x %s', [AFunction, Bits(AReference)]));
end;

procedure TQ3FakeGlApi.BeginPrimitive(AMode: Cardinal);
begin
  Add(Format('BeginPrimitive %.4x', [AMode]));
end;

procedure TQ3FakeGlApi.EndPrimitive;
begin
  Add('EndPrimitive');
end;

procedure TQ3FakeGlApi.BindTexture(ATarget: Cardinal; ATexture: Integer);
begin
  Add(Format('BindTexture %.4x %d', [ATarget, ATexture]));
end;

procedure TQ3FakeGlApi.DeleteTexture(ATexture: Integer);
begin
  Add(Format('DeleteTexture %d', [ATexture]));
end;

procedure TQ3FakeGlApi.BlendFunc(ASource, ADestination: Cardinal);
begin
  Add(Format('BlendFunc %.4x %.4x', [ASource, ADestination]));
end;

procedure TQ3FakeGlApi.Clear(AMask: Cardinal);
begin
  Add(Format('Clear %.4x', [AMask]));
end;

procedure TQ3FakeGlApi.ClearDepth(ADepth: Double);
begin
  Add('ClearDepth ' + Bits(ADepth));
end;

procedure TQ3FakeGlApi.Color3(ARed, AGreen, ABlue: Single);
begin
  Add(Format('Color3 %s %s %s', [Bits(ARed), Bits(AGreen), Bits(ABlue)]));
end;

procedure TQ3FakeGlApi.Color4(ARed, AGreen, ABlue, AAlpha: Single);
begin
  Add(Format('Color4 %s %s %s %s', [Bits(ARed), Bits(AGreen), Bits(ABlue), Bits(AAlpha)]));
end;

procedure TQ3FakeGlApi.CullFace(AMode: Cardinal);
begin
  Add(Format('CullFace %.4x', [AMode]));
end;

procedure TQ3FakeGlApi.DepthFunc(AFunction: Cardinal);
begin
  Add(Format('DepthFunc %.4x', [AFunction]));
end;

procedure TQ3FakeGlApi.DepthMask(AEnabled: Boolean);
begin
  Add(Format('DepthMask %d', [Ord(AEnabled)]));
end;

procedure TQ3FakeGlApi.DepthRange(ANear, AFar: Double);
begin
  Add(Format('DepthRange %s %s', [Bits(ANear), Bits(AFar)]));
end;

procedure TQ3FakeGlApi.Enable(ACapability: Cardinal);
begin
  Add(Format('Enable %.4x', [ACapability]));
end;

procedure TQ3FakeGlApi.Disable(ACapability: Cardinal);
begin
  Add(Format('Disable %.4x', [ACapability]));
end;

procedure TQ3FakeGlApi.EnableClientState(ACapability: Cardinal);
begin
  Add(Format('EnableClientState %.4x', [ACapability]));
end;

procedure TQ3FakeGlApi.DisableClientState(ACapability: Cardinal);
begin
  Add(Format('DisableClientState %.4x', [ACapability]));
end;

procedure TQ3FakeGlApi.DrawBuffer(ABuffer: Cardinal);
begin
  Add(Format('DrawBuffer %.4x', [ABuffer]));
end;

procedure TQ3FakeGlApi.DrawElements(AMode: Cardinal; ACount: Integer; AIndexType: Cardinal; AIndexes: Pointer);
begin
  Add(Format('DrawElements %.4x %d %.4x %s', [AMode, ACount, AIndexType, First(AIndexes)]));
end;

procedure TQ3FakeGlApi.Finish;
begin
  Add('Finish');
end;

procedure TQ3FakeGlApi.LineWidth(AWidth: Single);
begin
  Add('LineWidth ' + Bits(AWidth));
end;

procedure TQ3FakeGlApi.LoadIdentity;
begin
  Add('LoadIdentity');
end;

procedure TQ3FakeGlApi.LoadMatrix(AMatrix: Pointer);
begin
  Add('LoadMatrix ' + First(AMatrix));
end;

procedure TQ3FakeGlApi.MatrixMode(AMode: Cardinal);
begin
  Add(Format('MatrixMode %.4x', [AMode]));
end;

procedure TQ3FakeGlApi.Ortho(ALeft, ARight, ABottom, ATop, ANear, AFar: Double);
begin
  Add(Format('Ortho %s %s %s %s %s %s', [Bits(ALeft), Bits(ARight), Bits(ABottom), Bits(ATop), Bits(ANear),
    Bits(AFar)]));
end;

procedure TQ3FakeGlApi.PolygonMode(AFace, AMode: Cardinal);
begin
  Add(Format('PolygonMode %.4x %.4x', [AFace, AMode]));
end;

procedure TQ3FakeGlApi.ClipPlane(APlane: Cardinal; AEquation: Pointer);
var
  LEquation: PDouble;
begin
  LEquation := AEquation;
  Add(Format('ClipPlane %.4x %s', [APlane, Bits(LEquation^)]));
end;

procedure TQ3FakeGlApi.PolygonOffset(AFactor, AUnits: Single);
begin
  Add(Format('PolygonOffset %s %s', [Bits(AFactor), Bits(AUnits)]));
end;

procedure TQ3FakeGlApi.ColorMask(ARed, AGreen, ABlue, AAlpha: Boolean);
begin
  Add(Format('ColorMask %d %d %d %d', [Ord(ARed), Ord(AGreen), Ord(ABlue), Ord(AAlpha)]));
end;

procedure TQ3FakeGlApi.StencilFunc(AFunction: Cardinal; AReference: Integer; AMask: Cardinal);
begin
  Add(Format('StencilFunc %.4x %d %d', [AFunction, AReference, AMask]));
end;

procedure TQ3FakeGlApi.StencilOp(AFail, ADepthFail, ADepthPass: Cardinal);
begin
  Add(Format('StencilOp %.4x %.4x %.4x', [AFail, ADepthFail, ADepthPass]));
end;

procedure TQ3FakeGlApi.PushMatrix;
begin
  Add('PushMatrix');
end;

procedure TQ3FakeGlApi.PopMatrix;
begin
  Add('PopMatrix');
end;

procedure TQ3FakeGlApi.Scissor(AX, AY, AWidth, AHeight: Integer);
begin
  Add(Format('Scissor %d %d %d %d', [AX, AY, AWidth, AHeight]));
end;

procedure TQ3FakeGlApi.Viewport(AX, AY, AWidth, AHeight: Integer);
begin
  Add(Format('Viewport %d %d %d %d', [AX, AY, AWidth, AHeight]));
end;

procedure TQ3FakeGlApi.ShadeModel(AMode: Cardinal);
begin
  Add(Format('ShadeModel %.4x', [AMode]));
end;

procedure TQ3FakeGlApi.TexCoord2(AS_, AT_: Single);
begin
  Add(Format('TexCoord2 %s %s', [Bits(AS_), Bits(AT_)]));
end;

procedure TQ3FakeGlApi.TexEnv(ATarget, AName: Cardinal; AValue: Single);
begin
  Add(Format('TexEnv %.4x %.4x %s', [ATarget, AName, Bits(AValue)]));
end;

procedure TQ3FakeGlApi.Translate(AX, AY, AZ: Single);
begin
  Add(Format('Translate %s %s %s', [Bits(AX), Bits(AY), Bits(AZ)]));
end;

procedure TQ3FakeGlApi.Vertex3(AX, AY, AZ: Single);
begin
  Add(Format('Vertex3 %s %s %s', [Bits(AX), Bits(AY), Bits(AZ)]));
end;

procedure TQ3FakeGlApi.VertexPointer(ASize: Integer; AType: Cardinal; AStride: Integer; AData: Pointer);
begin
  Add(Format('VertexPointer %d %.4x %d %s', [ASize, AType, AStride, First(AData)]));
end;

procedure TQ3FakeGlApi.ColorPointer(ASize: Integer; AType: Cardinal; AStride: Integer; AData: Pointer);
begin
  Add(Format('ColorPointer %d %.4x %d %s', [ASize, AType, AStride, First(AData)]));
end;

procedure TQ3FakeGlApi.TexCoordPointer(ASize: Integer; AType: Cardinal; AStride: Integer; AData: Pointer);
begin
  Add(Format('TexCoordPointer %d %.4x %d %s', [ASize, AType, AStride, First(AData)]));
end;

procedure TQ3FakeGlApi.TexImage2D(ALevel, AComponents, AWidth, AHeight: Integer; AData: Pointer);
begin
  Add(Format('TexImage2D %d %d %dx%d %s', [ALevel, AComponents, AWidth, AHeight, First(AData)]));
end;

procedure TQ3FakeGlApi.TexParameter(AName, AValue: Cardinal);
begin
  Add(Format('TexParameter %.4x %.4x', [AName, AValue]));
end;

procedure TQ3FakeGlApi.TexBorderColor(ARed, AGreen, ABlue, AAlpha: Single);
begin
  Add(Format('TexBorderColor %s %s %s %s', [Bits(ARed), Bits(AGreen), Bits(ABlue), Bits(AAlpha)]));
end;

function TQ3FakeGlApi.MaxTextureSize: Integer;
begin
  Result := FTextureLimit;
end;

end.

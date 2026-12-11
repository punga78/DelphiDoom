{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer - Windows and WGL that are not  }
{  there                                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.WglPlatformFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, DelphiDoom.Q3Render.Context.Platform.Intf,
  DelphiDoom.Q3Render.Backend.Gl.Api, DelphiDoom.Tests.Q3Render.GlApiFake;

type
  /// <summary>
  ///   Writes one line for each call and fails the step that has the name in FailAt: 'load', 'dc', 'choose',
  ///   'set', 'create', 'current', 'api' or 'swap'. The device context is 7 and the rendering context 9
  /// </summary>
  TQ3FakeWglPlatform = class(TInterfacedObject, IQ3WglPlatform)
  strict private
    FLines: TStringList;
    FFailAt: string;
    FApi: TQ3FakeGlApi;
    FApiKeeper: IQ3GlApi;
    function Step(const AName, ALine: string): Boolean;
  public
    /// <summary>No call yet and nothing fails</summary>
    constructor Create;
    destructor Destroy; override;
    /// <inheritdoc/>
    function LoadGlLibrary: Boolean;
    /// <inheritdoc/>
    function GetDeviceContext(AWindow: HWND): HDC;
    /// <inheritdoc/>
    function ChoosePixelFormat(ADeviceContext: HDC): Integer;
    /// <inheritdoc/>
    function SetPixelFormat(ADeviceContext: HDC; AFormat: Integer): Boolean;
    /// <inheritdoc/>
    function CreateContext(ADeviceContext: HDC): HGLRC;
    /// <inheritdoc/>
    function MakeCurrent(ADeviceContext: HDC; AContext: HGLRC): Boolean;
    /// <inheritdoc/>
    procedure DeleteContext(AContext: HGLRC);
    /// <inheritdoc/>
    procedure ReleaseDeviceContext(AWindow: HWND; ADeviceContext: HDC);
    /// <inheritdoc/>
    function SwapBuffers(ADeviceContext: HDC): Boolean;
    /// <inheritdoc/>
    function CreateApi: IQ3GlApi;
    /// <inheritdoc/>
    function Describe: string;
    /// <inheritdoc/>
    function LastErrorText: string;
    /// <summary>All the calls, one for each line</summary>
    property Lines: TStringList read FLines;
    /// <summary>The step that fails; empty for none</summary>
    property FailAt: string read FFailAt write FFailAt;
    /// <summary>The calls made on the context</summary>
    property Api: TQ3FakeGlApi read FApi;
  end;

implementation

uses
  DelphiDoom.Q3Render.Types;

resourcestring
  SNoMultitexture = 'no multitexture';

constructor TQ3FakeWglPlatform.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
  FApi := TQ3FakeGlApi.Create;
  FApiKeeper := FApi;
end;

destructor TQ3FakeWglPlatform.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

function TQ3FakeWglPlatform.Step(const AName, ALine: string): Boolean;
begin
  FLines.Add(ALine);
  Result := FFailAt <> AName;
end;

function TQ3FakeWglPlatform.LoadGlLibrary: Boolean;
begin
  Result := Step('load', 'load');
end;

function TQ3FakeWglPlatform.GetDeviceContext(AWindow: HWND): HDC;
begin
  if Step('dc', Format('dc %d', [NativeUInt(AWindow)])) then
    Result := 7
  else
    Result := 0;
end;

function TQ3FakeWglPlatform.ChoosePixelFormat(ADeviceContext: HDC): Integer;
begin
  Result := Ord(Step('choose', 'choose'));
end;

function TQ3FakeWglPlatform.SetPixelFormat(ADeviceContext: HDC; AFormat: Integer): Boolean;
begin
  Result := Step('set', 'set');
end;

function TQ3FakeWglPlatform.CreateContext(ADeviceContext: HDC): HGLRC;
begin
  if Step('create', 'create') then
    Result := 9
  else
    Result := 0;
end;

function TQ3FakeWglPlatform.MakeCurrent(ADeviceContext: HDC; AContext: HGLRC): Boolean;
begin
  // letting go of the context never fails
  if AContext = 0 then
  begin
    FLines.Add('current none');
    Exit(True);
  end;
  Result := Step('current', 'current');
end;

procedure TQ3FakeWglPlatform.DeleteContext(AContext: HGLRC);
begin
  FLines.Add(Format('delete %d', [NativeUInt(AContext)]));
end;

procedure TQ3FakeWglPlatform.ReleaseDeviceContext(AWindow: HWND; ADeviceContext: HDC);
begin
  FLines.Add(Format('release %d', [NativeUInt(ADeviceContext)]));
end;

function TQ3FakeWglPlatform.SwapBuffers(ADeviceContext: HDC): Boolean;
begin
  Result := Step('swap', Format('swap %d', [NativeUInt(ADeviceContext)]));
end;

function TQ3FakeWglPlatform.CreateApi: IQ3GlApi;
begin
  if not Step('api', 'api') then
    raise EQ3RenderException.Create(SNoMultitexture);
  Result := FApiKeeper;
end;

function TQ3FakeWglPlatform.Describe: string;
begin
  Result := 'fake OpenGL';
end;

function TQ3FakeWglPlatform.LastErrorText: string;
begin
  Result := 'reason';
end;

end.

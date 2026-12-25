{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - a screen with modes and a      }
{  gamma ramp that are fakes (no window, the desktop is not touched)           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ModeScreenFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes, DelphiDoom.Q3Render.Context.Intf, DelphiDoom.Quake3.Video.Intf, DelphiDoom.Tests.Quake3.ScreenFake;

type
  /// <summary>A TQ3FakeScreen over a monitor of 1920 x 1080 with a linear ramp</summary>
  TQ3FakeModeScreen = class(TQ3FakeScreen, IQ3ScreenModes, IQ3GammaHardware)
  strict private
    FModes: TStringList;
    FRamp: TQ3GammaRampTable;
    FRampWrites: Integer;
    FHasRamp: Boolean;
    FRefuses: Boolean;
  public
    const
      MONITOR_WIDTH = 1920;
      MONITOR_HEIGHT = 1080;
    constructor Create(const AContext: IQ3GlContext);
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure SetMode(AWidth, AHeight: Integer; AFullscreen: Boolean; out ADrawWidth, ADrawHeight: Integer);
    /// <inheritdoc/>
    function GetRamp(out ARamp: TQ3GammaRampTable): Boolean;
    /// <inheritdoc/>
    function SetRamp(const ARamp: TQ3GammaRampTable): Boolean;
    /// <summary>A word of the ramp of the screen</summary>
    function RampWord(AColor, AIndex: Integer): Word;
    /// <summary>Changes a word of the ramp as the desktop left it</summary>
    procedure PutRampWord(AColor, AIndex: Integer; AValue: Word);
    /// <summary>Every SetMode, as "640x480 W" or "1024x768 FS"</summary>
    property Modes: TStringList read FModes;
    /// <summary>How many times SetRamp was called</summary>
    property RampWrites: Integer read FRampWrites;
    /// <summary>False: GetDeviceGammaRamp fails</summary>
    property HasRamp: Boolean read FHasRamp write FHasRamp;
    /// <summary>True: SetDeviceGammaRamp fails</summary>
    property Refuses: Boolean read FRefuses write FRefuses;
  end;

implementation

uses
  System.SysUtils;

constructor TQ3FakeModeScreen.Create(const AContext: IQ3GlContext);
var
  LColor, LIndex: Integer;
begin
  inherited Create(AContext);
  FModes := TStringList.Create;
  FHasRamp := True;
  for LColor := 0 to 2 do
    for LIndex := 0 to 255 do
      FRamp[LColor, LIndex] := (LIndex shl 8) or LIndex;
end;

destructor TQ3FakeModeScreen.Destroy;
begin
  FModes.Free;
  inherited Destroy;
end;

procedure TQ3FakeModeScreen.SetMode(AWidth, AHeight: Integer; AFullscreen: Boolean;
  out ADrawWidth, ADrawHeight: Integer);
var
  LKind: string;
begin
  ADrawWidth := AWidth;
  ADrawHeight := AHeight;
  LKind := 'W';
  if AFullscreen then
  begin
    ADrawWidth := MONITOR_WIDTH;
    ADrawHeight := MONITOR_HEIGHT;
    LKind := 'FS';
  end;
  FModes.Add(Format('%dx%d %s', [AWidth, AHeight, LKind]));
end;

function TQ3FakeModeScreen.GetRamp(out ARamp: TQ3GammaRampTable): Boolean;
begin
  ARamp := FRamp;
  Result := FHasRamp;
end;

function TQ3FakeModeScreen.SetRamp(const ARamp: TQ3GammaRampTable): Boolean;
begin
  Inc(FRampWrites);
  Result := not FRefuses;
  if Result then
    FRamp := ARamp;
end;

function TQ3FakeModeScreen.RampWord(AColor, AIndex: Integer): Word;
begin
  Result := FRamp[AColor, AIndex];
end;

procedure TQ3FakeModeScreen.PutRampWord(AColor, AIndex: Integer; AValue: Word);
begin
  FRamp[AColor, AIndex] := AValue;
end;

end.

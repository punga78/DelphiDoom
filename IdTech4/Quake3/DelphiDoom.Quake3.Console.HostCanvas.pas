{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the console on the renderer of cgame       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Console.HostCanvas;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Q3Render.Intf, DelphiDoom.Quake3.Console.Intf,
  DelphiDoom.Quake3.Video.Intf;

type
  /// <summary>The canvas of the console on the renderer cgame draws with: the 2D goes into the same frame</summary>
  TQ3ConsoleHostCanvas = class(TInterfacedObject, IQ3ConsoleCanvas)
  strict private
    FRenderer: IQ3HostRenderer;
    FColor: IQ3Render2DColor;
    FVideo: IQ3VideoOutput;
  public
    /// <summary>
    ///   re.SetColor of cgame reads the memory of its machine: the color of the program goes by AColor.
    ///   EArgumentNilException if one is missing
    /// </summary>
    constructor Create(const ARenderer: IQ3HostRenderer; const AColor: IQ3Render2DColor;
      const AVideo: IQ3VideoOutput = nil);
    /// <inheritdoc/>
    function RegisterShader(const AName: AnsiString): Integer;
    /// <inheritdoc/>
    procedure SetColor(ARed, AGreen, ABlue, AAlpha: Single);
    /// <inheritdoc/>
    procedure DrawStretchPic(AX, AY, AWidth, AHeight, AS1, AT1, AS2, AT2: Single; AShader: Integer);
  end;

implementation

uses
  DelphiDoom.Quake3.Types;

{ TQ3ConsoleHostCanvas }

constructor TQ3ConsoleHostCanvas.Create(const ARenderer: IQ3HostRenderer; const AColor: IQ3Render2DColor;
  const AVideo: IQ3VideoOutput);
begin
  inherited Create;
  if not Assigned(ARenderer) then
    raise EArgumentNilException.Create('ARenderer');
  if not Assigned(AColor) then
    raise EArgumentNilException.Create('AColor');
  FRenderer := ARenderer;
  FColor := AColor;
  FVideo := AVideo;
end;

function TQ3ConsoleHostCanvas.RegisterShader(const AName: AnsiString): Integer;
begin
  Result := FRenderer.RegisterShader(AName);
end;

procedure TQ3ConsoleHostCanvas.SetColor(ARed, AGreen, ABlue, AAlpha: Single);
begin
  FColor.SetPicColor(TArray<Single>.Create(ARed, AGreen, ABlue, AAlpha));
end;

procedure TQ3ConsoleHostCanvas.DrawStretchPic(AX, AY, AWidth, AHeight, AS1, AT1, AS2, AT2: Single;
  AShader: Integer);
var
  LScaleX: Single;
  LScaleY: Single;
begin
  // SCR_AdjustFrom640: the program draws on 640 x 480
  LScaleX := 1;
  LScaleY := 1;
  if Assigned(FVideo) then
  begin
    LScaleX := FVideo.Width / Q3_SCREEN_WIDTH;
    LScaleY := FVideo.Height / Q3_SCREEN_HEIGHT;
  end;
  FRenderer.DrawStretchPic(AX * LScaleX, AY * LScaleY, AWidth * LScaleX, AHeight * LScaleY, AS1, AT1, AS2, AT2,
    AShader);
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the video part of R_Init                    }
{                                                                              }
{  GLimp_Init (the mode of the screen) and the GLimp_SetGamma of               }
{  R_SetColorMappings, on a screen that stays open. Based on the Quake III     }
{  Arena GPL Source Code (id Software). Copyright (C) 1999-2005 Id Software,   }
{  Inc. This unit is derived from the Quake III Arena source code and is       }
{  therefore available under the GNU General Public License, version 2 or (at  }
{  your option) any later version.                                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Video.Output;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Render.Texture.Types,
  DelphiDoom.Quake3.Screen.Intf, DelphiDoom.Quake3.Video.Intf, DelphiDoom.Quake3.Video.GammaControl;

type
  /// <summary>
  ///   IQ3VideoOutput on a screen: its size changes if it is an IQ3ScreenModes, its ramp if it is an
  ///   IQ3GammaHardware; a screen that is neither stays 640 x 480
  /// </summary>
  TQ3VideoOutput = class(TInterfacedObject, IQ3VideoOutput)
  strict private
    FScreen: IQ3Screen;
    FCVars: IQ3CVarSystem;
    FPrint: IQ3HostConsole;
    FGamma: TQ3GammaControl;
    FWidth: Integer;
    FHeight: Integer;
  public
    /// <summary>EArgumentNilException without the screen or the variables; APrint may be nil</summary>
    constructor Create(const AScreen: IQ3Screen; const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole);
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure Apply(var AStartup: TQ3RenderStartup);
    /// <inheritdoc/>
    procedure Restore;
    /// <inheritdoc/>
    function Width: Integer;
    /// <inheritdoc/>
    function Height: Integer;
  end;

implementation

uses
  DelphiDoom.Q3Render.Texture.ColorMappings, DelphiDoom.Quake3.Types, DelphiDoom.Quake3.Video.Mode;

constructor TQ3VideoOutput.Create(const AScreen: IQ3Screen; const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole);
var
  LHardware: IQ3GammaHardware;
begin
  inherited Create;
  if not Assigned(AScreen) then
    raise EArgumentNilException.Create('AScreen');
  if not Assigned(ACVars) then
    raise EArgumentNilException.Create('ACVars');
  FScreen := AScreen;
  FCVars := ACVars;
  FPrint := APrint;
  if not Supports(AScreen, IQ3GammaHardware, LHardware) then
    LHardware := nil;
  FGamma := TQ3GammaControl.Create(LHardware, APrint);
  FWidth := Q3_SCREEN_WIDTH;
  FHeight := Q3_SCREEN_HEIGHT;
end;

destructor TQ3VideoOutput.Destroy;
begin
  // the ramp goes back while the screen is there
  FGamma.Free;
  inherited Destroy;
end;

procedure TQ3VideoOutput.Apply(var AStartup: TQ3RenderStartup);
var
  LMode: TQ3VideoModeSettings;
  LModes: IQ3ScreenModes;
  LRamp: Boolean;
begin
  LMode := TQ3VideoMode.Read(FCVars, FPrint);
  if Supports(FScreen, IQ3ScreenModes, LModes) then
    LModes.SetMode(LMode.Width, LMode.Height, LMode.Fullscreen, FWidth, FHeight)
  else
    LMode.Fullscreen := False;
  LRamp := LMode.Fullscreen and not LMode.IgnoreHardwareGamma and FGamma.Supported;
  AStartup.VidWidth := FWidth;
  AStartup.VidHeight := FHeight;
  AStartup.ColorMappings.Fullscreen := LMode.Fullscreen;
  AStartup.ColorMappings.DeviceSupportsGamma := LRamp;
  if LRamp then
    FGamma.Apply(TQ3ColorMappings.Compute(AStartup.ColorMappings).GammaTable)
  else
    FGamma.Restore;
end;

procedure TQ3VideoOutput.Restore;
begin
  FGamma.Restore;
end;

function TQ3VideoOutput.Width: Integer;
begin
  Result := FWidth;
end;

function TQ3VideoOutput.Height: Integer;
begin
  Result := FHeight;
end;

end.

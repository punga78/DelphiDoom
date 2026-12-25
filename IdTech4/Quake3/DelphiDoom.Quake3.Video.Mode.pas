{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - r_mode and r_fullscreen                     }
{                                                                              }
{  r_vidModes and R_GetModeInfo (renderer\tr_init.c), the fallback of          }
{  GLW_LoadOpenGL (win32\win_glimp.c). Based on the Quake III Arena GPL Source }
{  Code (id Software). Copyright (C) 1999-2005 Id Software, Inc. This unit is  }
{  derived from the Quake III Arena source code and is therefore available     }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Video.Mode;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf;

type
  /// <summary>The video mode R_Init asks for</summary>
  // stile-ok: S05 il risultato di TQ3VideoMode.Read
  TQ3VideoModeSettings = record
    Width: Integer;
    Height: Integer;
    Fullscreen: Boolean;
    /// <summary>r_ignorehwgamma: the ramp of the screen is left alone</summary>
    IgnoreHardwareGamma: Boolean;
  end;

  /// <summary>
  ///   The cvars of the video mode, latched as in the C: a new value applies at the next R_Init (vid_restart). A mode
  ///   that does not exist says so and falls back to mode 3 (640 x 480). Difference from the C, declared:
  ///   r_fullscreen starts at 0 (1 in the C)
  /// </summary>
  // stile-ok: S05 il record e' il risultato di Read
  TQ3VideoMode = class sealed
  public
    const
      DEFAULT_MODE = 3;
    /// <summary>Gets the cvars (the latched values apply)</summary>
    class procedure Register(const ACVars: IQ3CVarSystem); static;
    /// <summary>R_GetModeInfo; mode -1 is the custom one. False for a mode that does not exist</summary>
    class function TryModeSize(AMode, ACustomWidth, ACustomHeight: Integer; out AWidth, AHeight: Integer): Boolean;
      static;
    /// <summary>Register, then the mode the cvars ask for; APrint may be nil</summary>
    class function Read(const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole): TQ3VideoModeSettings; static;
  end;

implementation

uses
  DelphiDoom.Console.Q3.Types;

const
  MODE_COUNT = 12;
  CUSTOM_MODE = -1;
  MODE_WIDTHS: array[0..MODE_COUNT - 1] of Integer = (320, 400, 512, 640, 800, 960, 1024, 1152, 1280, 1600, 2048, 856);
  MODE_HEIGHTS: array[0..MODE_COUNT - 1] of Integer = (240, 300, 384, 480, 600, 720, 768, 864, 1024, 1200, 1536, 480);

resourcestring
  SSettingMode = '...setting mode %d: %d %d %s';
  SInvalidMode = 'WARNING: could not set the given mode (%d)';

class procedure TQ3VideoMode.Register(const ACVars: IQ3CVarSystem);
const
  FLAGS = Q3_CVAR_ARCHIVE or Q3_CVAR_LATCH;
begin
  ACVars.Get('r_mode', '3', FLAGS);
  ACVars.Get('r_fullscreen', '0', FLAGS);
  ACVars.Get('r_customwidth', '1600', FLAGS);
  ACVars.Get('r_customheight', '1024', FLAGS);
  ACVars.Get('r_ignorehwgamma', '0', FLAGS);
end;

class function TQ3VideoMode.TryModeSize(AMode, ACustomWidth, ACustomHeight: Integer;
  out AWidth, AHeight: Integer): Boolean;
begin
  AWidth := 0;
  AHeight := 0;
  if AMode = CUSTOM_MODE then
  begin
    AWidth := ACustomWidth;
    AHeight := ACustomHeight;
  end
  else if (AMode >= 0) and (AMode < MODE_COUNT) then
  begin
    AWidth := MODE_WIDTHS[AMode];
    AHeight := MODE_HEIGHTS[AMode];
  end;
  // the C would ask the system for a custom mode with no size
  Result := (AWidth > 0) and (AHeight > 0);
end;

class function TQ3VideoMode.Read(const ACVars: IQ3CVarSystem; const APrint: IQ3HostConsole): TQ3VideoModeSettings;
var
  LMode: Integer;
  LText: string;
begin
  if not Assigned(ACVars) then
    raise EArgumentNilException.Create('ACVars');
  Register(ACVars);
  LMode := ACVars.VariableIntegerValue('r_mode');
  Result.Fullscreen := ACVars.VariableIntegerValue('r_fullscreen') <> 0;
  Result.IgnoreHardwareGamma := ACVars.VariableIntegerValue('r_ignorehwgamma') <> 0;
  if not TryModeSize(LMode, ACVars.VariableIntegerValue('r_customwidth'),
    ACVars.VariableIntegerValue('r_customheight'), Result.Width, Result.Height) then
  begin
    if Assigned(APrint) then
      APrint.Print(AnsiString(Format(SInvalidMode, [LMode]) + #10));
    LMode := DEFAULT_MODE;
    TryModeSize(LMode, 0, 0, Result.Width, Result.Height);
  end;
  LText := 'W';
  if Result.Fullscreen then
    LText := 'FS';
  if Assigned(APrint) then
    APrint.Print(AnsiString(Format(SSettingMode, [LMode, Result.Width, Result.Height, LText]) + #10));
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - what r_mode, r_fullscreen and the gamma     }
{  ramp ask of a screen                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Video.Intf;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Q3Render.Texture.Types;

type
  /// <summary>The ramp of Get/SetDeviceGammaRamp: 256 words for red, green and blue</summary>
  // stile-ok: S05 il tipo dei parametri di IQ3GammaHardware
  TQ3GammaRampTable = array[0..2, 0..255] of Word;

  /// <summary>A screen that can change its size in place: the window and the OpenGL context stay</summary>
  IQ3ScreenModes = interface
    ['{A4D1B7E2-3C95-4F60-8B2A-6E9D0C5F1137}']
    /// <summary>
    ///   Gives the picture the size asked (full screen: the whole monitor, whatever the size asked). The result is the
    ///   size that can be drawn
    /// </summary>
    procedure SetMode(AWidth, AHeight: Integer; AFullscreen: Boolean; out ADrawWidth, ADrawHeight: Integer);
  end;

  /// <summary>The gamma ramp of the screen; a screen that has none does not implement it</summary>
  // stile-ok: S05 le tre interfacce del video, contratto unico
  IQ3GammaHardware = interface
    ['{5E82C40F-1D7B-4A39-90C6-B8F3A2D46E51}']
    /// <summary>GetDeviceGammaRamp; False when the device has no ramp</summary>
    function GetRamp(out ARamp: TQ3GammaRampTable): Boolean;
    /// <summary>SetDeviceGammaRamp; False when the device refuses it</summary>
    function SetRamp(const ARamp: TQ3GammaRampTable): Boolean;
  end;

  /// <summary>The video of the program on its screen</summary>
  // stile-ok: S05 le tre interfacce del video, contratto unico
  IQ3VideoOutput = interface
    ['{C7390E5A-84B1-4D2F-A65C-0F1B9D837E24}']
    /// <summary>
    ///   Sets the mode the cvars ask for, gives its size and full screen to AStartup and sets the gamma ramp (only in
    ///   full screen: a window leaves the ramp of the desktop alone, the gamma goes to the texels)
    /// </summary>
    procedure Apply(var AStartup: TQ3RenderStartup);
    /// <summary>The ramp of the screen as it was</summary>
    procedure Restore;
    /// <summary>glConfig.vidWidth (640 before the first Apply)</summary>
    function Width: Integer;
    /// <summary>glConfig.vidHeight (480 before the first Apply)</summary>
    function Height: Integer;
  end;

implementation

end.

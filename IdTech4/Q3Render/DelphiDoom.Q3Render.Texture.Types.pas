{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the data of a texture                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Texture.Types;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Scene.Types;

type
  /// <summary>The arguments of R_FindImageFile that change the texture made from an image</summary>
  TQ3TextureParams = record
    MipMap: Boolean;
    PicMip: Boolean;
    /// <summary>GL_CLAMP instead of GL_REPEAT</summary>
    Clamp: Boolean;
    /// <summary>The three arguments in the order of the C</summary>
    class function Make(AMipMap, APicMip, AClamp: Boolean): TQ3TextureParams; static;
  end;

  /// <summary>The cvars and the limit of the card that Upload32 reads</summary>
  TQ3TextureSettings = record
    /// <summary>r_picmip</summary>
    PicMip: Integer;
    /// <summary>r_roundImagesDown</summary>
    RoundImagesDown: Boolean;
    /// <summary>glConfig.maxTextureSize</summary>
    MaxTextureSize: Integer;
    /// <summary>r_gamma of a card without a gamma ramp (0.5..3): 1 changes nothing</summary>
    Gamma: Single;
    /// <summary>r_intensity (at least 1), for the textures with mipmaps: 1 changes nothing</summary>
    Intensity: Single;
    /// <summary>The defaults of tr_init.c (picmip 1, round down) for a card with this limit</summary>
    class function Defaults(AMaxTextureSize: Integer): TQ3TextureSettings; static;
  end;

  /// <summary>What R_SetColorMappings reads: three cvars and three facts of the card (glConfig)</summary>
  TQ3ColorMappingsInput = record
    /// <summary>r_overBrightBits</summary>
    OverBrightBits: Integer;
    /// <summary>r_gamma</summary>
    Gamma: Single;
    /// <summary>r_intensity</summary>
    Intensity: Single;
    /// <summary>glConfig.deviceSupportsGamma: the gamma goes to the ramp of the screen and not to the texels</summary>
    DeviceSupportsGamma: Boolean;
    /// <summary>glConfig.isFullscreen: a window never has overbright</summary>
    Fullscreen: Boolean;
    /// <summary>glConfig.colorBits: 2 overbright bits above 16, 1 otherwise</summary>
    ColorBits: Integer;
    /// <summary>
    ///   A full screen of 32 bit with a gamma ramp, r_overBrightBits 1, r_gamma and r_intensity 1: the overbright of
    ///   the goldens of the backend
    /// </summary>
    class function Defaults: TQ3ColorMappingsInput; static;
    /// <summary>A window of 32 bit that never touches the ramp of the screen (the gamma goes to the texels)</summary>
    class function Windowed(AGamma, AIntensity: Single): TQ3ColorMappingsInput; static;
  end;

  /// <summary>s_gammatable or s_intensitytable: a byte for each byte</summary>
  TQ3ColorTable = array[Byte] of Byte;

  /// <summary>What R_SetColorMappings leaves: tr.overbrightBits, the identity light, the cvars and the tables</summary>
  TQ3ColorMappingsResult = record
    /// <summary>tr.overbrightBits</summary>
    OverBrightBits: Integer;
    /// <summary>tr.identityLight</summary>
    IdentityLight: Single;
    /// <summary>tr.identityLightByte (truncated)</summary>
    IdentityLightByte: Integer;
    /// <summary>r_gamma after the limits (0.5..3)</summary>
    Gamma: Single;
    /// <summary>r_intensity after the limit (at least 1)</summary>
    Intensity: Single;
    /// <summary>The text of Cvar_Set("r_gamma"), empty when the value was inside the limits</summary>
    GammaText: AnsiString;
    /// <summary>Cvar_Set("r_intensity", "1"): the C does it whenever the value is not above 1</summary>
    IntensityReset: Boolean;
    /// <summary>GLimp_SetGamma would be called (the card has a ramp); this library never calls it</summary>
    SetsRamp: Boolean;
    /// <summary>s_gammatable, shifted by the overbright bits</summary>
    GammaTable: TQ3ColorTable;
    /// <summary>s_intensitytable</summary>
    IntensityTable: TQ3ColorTable;
  end;

  /// <summary>What R_Init reads again at every start of the renderer: the cvars that make its tables</summary>
  TQ3RenderStartup = record
    /// <summary>The input of R_SetColorMappings</summary>
    ColorMappings: TQ3ColorMappingsInput;
    /// <summary>r_picmip (0..16)</summary>
    PicMip: Integer;
    /// <summary>
    ///   r_shadows (the cvar cg_shadows), read at every frame and not only at R_Init; nil: the default of the settings
    /// </summary>
    ShadowsOf: TFunc<Integer>;
    /// <summary>r_flares, r_flareSize and r_flareFade, read at every frame; nil: the default of the settings</summary>
    FlaresOf: TFunc<TQ3FlareSettings>;
    /// <summary>glConfig.vidWidth and vidHeight; 0: not said, 640 x 480 stays</summary>
    VidWidth: Integer;
    VidHeight: Integer;
    /// <summary>The defaults of tr_init.c on a full screen (picmip 1)</summary>
    class function Defaults: TQ3RenderStartup; static;
  end;

  /// <summary>What Upload32 gives to OpenGL: the levels and the parameters of the texture</summary>
  TQ3TextureData = record
    /// <summary>The internal format as r_texturebits 0 asks for it: 3 (no alpha) or 4</summary>
    Components: Integer;
    /// <summary>Level 0 first; one level only without mipmaps</summary>
    Levels: TArray<TQ3RenderImage>;
    MinFilter: Cardinal;
    MagFilter: Cardinal;
    /// <summary>GL_CLAMP or GL_REPEAT, for both axes</summary>
    Wrap: Cardinal;
  end;

implementation

class function TQ3TextureParams.Make(AMipMap, APicMip, AClamp: Boolean): TQ3TextureParams;
begin
  Result.MipMap := AMipMap;
  Result.PicMip := APicMip;
  Result.Clamp := AClamp;
end;

class function TQ3TextureSettings.Defaults(AMaxTextureSize: Integer): TQ3TextureSettings;
begin
  Result.PicMip := 1;
  Result.RoundImagesDown := True;
  Result.MaxTextureSize := AMaxTextureSize;
  Result.Gamma := 1;
  Result.Intensity := 1;
end;

class function TQ3ColorMappingsInput.Defaults: TQ3ColorMappingsInput;
begin
  Result.OverBrightBits := 1;
  Result.Gamma := 1;
  Result.Intensity := 1;
  Result.DeviceSupportsGamma := True;
  Result.Fullscreen := True;
  Result.ColorBits := 32;
end;

class function TQ3ColorMappingsInput.Windowed(AGamma, AIntensity: Single): TQ3ColorMappingsInput;
begin
  Result := Defaults;
  Result.Gamma := AGamma;
  Result.Intensity := AIntensity;
  Result.DeviceSupportsGamma := False;
  Result.Fullscreen := False;
end;

class function TQ3RenderStartup.Defaults: TQ3RenderStartup;
begin
  Result.ColorMappings := TQ3ColorMappingsInput.Defaults;
  Result.PicMip := 1;
  Result.ShadowsOf := nil;
  Result.FlaresOf := nil;
  Result.VidWidth := 0;
  Result.VidHeight := 0;
end;

end.

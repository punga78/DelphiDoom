{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the images that the renderer makes             }
{                                                                              }
{  Port of the generator functions of renderer\Image_init.cpp (id Software,    }
{  Doom 3, GPL v3): R_DefaultImage, R_WhiteImage, R_BlackImage,                }
{  R_BorderClampImage, R_RGBA8Image, R_RGB8Image, R_AlphaNotchImage,           }
{  R_FlatNormalImage, R_AmbientNormalImage, R_RampImage, R_AlphaRampImage,     }
{  R_SpecularTableImage, R_Specular2DTableImage, makeNormalizeVectorCubeMap,   }
{  R_CreateNoFalloffImage, R_FogImage, FogFraction, R_FogEnterImage,           }
{  R_QuadraticImage.                                                           }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ImageGenerators;

{$I DelphiDoom.D3Backend.inc}

// The casts to byte of the original keep the low 8 bits of the integer part (a float out of 0..255 converted to
// an unsigned char): the fog images rely on it, so the arithmetic of this unit does not check the ranges.
{$Q-}
{$R-}

interface

uses
  System.SysUtils,
  DelphiDoom.D3Backend.Image.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.ImageSettings.Intf,
  DelphiDoom.D3Backend.GeneratedImage.Intf;

type
  /// <summary>
  ///   The generator functions of the built in images of idImageManager::Init, as TD3ImageGenerator. The float
  ///   arithmetic follows the C++ variable by variable (every value stored in a Single where the original stores a
  ///   float)
  /// </summary>
  TD3ImageGenerators = class
  strict private
    FDevice: ID3GlDevice;
    FSettings: ID3ImageSettings;
    FConfig: TD3ImageConfig;
    class function FogFraction(const AViewHeight, ATargetHeight: Single): Single; static;
    class function LowByte(const AValue: Double): Byte; static;
    class procedure CubeVector(const AFace, ASize, AX, AY: Integer; out AVector: array of Single); static;
  public
    /// <summary>
    ///   The generators read the settings (image_useNormalCompression, com_developer) and the context when they run;
    ///   EArgumentNilException if the device or the settings are nil
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const ASettings: ID3ImageSettings; const AConfig: TD3ImageConfig);
    /// <summary>The generator of a built in image by its name ('_white', '_fog'...); nil for another name</summary>
    function ByName(const AName: AnsiString): TD3ImageGenerator;
    /// <summary>A new glConfig (R_BorderClampImage reads isInitialized)</summary>
    procedure SetConfig(const AConfig: TD3ImageConfig);
    /// <summary>The names of idImageManager::Init that have a generator here, in the order of Init</summary>
    class function BuiltInNames: TArray<AnsiString>; static;
    /// <summary>R_DefaultImage: idImage::MakeDefault</summary>
    function DefaultImage: TD3ImageGenerator;
    /// <summary>R_WhiteImage: 16 x 16 white</summary>
    function WhiteImage: TD3ImageGenerator;
    /// <summary>R_BlackImage: 16 x 16 black</summary>
    function BlackImage: TD3ImageGenerator;
    /// <summary>R_BorderClampImage: white with a black border, clamped to a zero border colour</summary>
    function BorderClampImage: TD3ImageGenerator;
    /// <summary>R_RGBA8Image: black with one pixel, high quality with alpha</summary>
    function Rgba8Image: TD3ImageGenerator;
    /// <summary>R_RGB8Image: black with one pixel, high quality without alpha</summary>
    function Rgb8Image: TD3ImageGenerator;
    /// <summary>R_AlphaNotchImage: 2 x 1, alpha 0 then 255 (the clip planes of the mirrors)</summary>
    function AlphaNotchImage: TD3ImageGenerator;
    /// <summary>R_FlatNormalImage: a 2 x 2 flat normal map (red in alpha unless image_useNormalCompression 1)</summary>
    function FlatNormalImage: TD3ImageGenerator;
    /// <summary>R_AmbientNormalImage: a cube of 2 x 2 faces of tr.ambientLightVector</summary>
    function AmbientNormalImage: TD3ImageGenerator;
    /// <summary>R_RampImage: 256 x 1, 0 to 255 in every channel</summary>
    function RampImage: TD3ImageGenerator;
    /// <summary>R_AlphaRampImage: 256 x 1, white with the alpha from 0 to 255 (not used by Init)</summary>
    function AlphaRampImage: TD3ImageGenerator;
    /// <summary>R_SpecularTableImage: 256 x 1, the specular of the fragment programs</summary>
    function SpecularTableImage: TD3ImageGenerator;
    /// <summary>R_Specular2DTableImage: 256 x 256, pow(x, y)</summary>
    function Specular2DTableImage: TD3ImageGenerator;
    /// <summary>makeNormalizeVectorCubeMap: a cube of 32 x 32 faces of normalized vectors</summary>
    function NormalizeCubeMap: TD3ImageGenerator;
    /// <summary>R_CreateNoFalloffImage: 64 x 16 white, zero clamped</summary>
    function NoFalloffImage: TD3ImageGenerator;
    /// <summary>R_FogImage: 128 x 128, the density of the fog by the distance</summary>
    function FogImage: TD3ImageGenerator;
    /// <summary>R_FogEnterImage: 64 x 64, FogFraction of the heights</summary>
    function FogEnterImage: TD3ImageGenerator;
    /// <summary>R_QuadraticImage: 32 x 4, a quadratic falloff</summary>
    function QuadraticImage: TD3ImageGenerator;
  end;

implementation

uses
  System.Math,
  dglOpenGL,
  DelphiDoom.IdLib.Math.Math,
  DelphiDoom.Decl.Material.Types;

resourcestring
  SGeneratorsDeviceNil = 'The image generators need a device';
  SGeneratorsSettingsNil = 'The image generators need the settings of the images';

const
  // the sizes of Image_init.cpp and tr_local.h
  DEFAULT_SIZE = 16;
  BORDER_CLAMP_SIZE = 32;
  NORMAL_MAP_SIZE = 32;
  FALLOFF_TEXTURE_SIZE = 64;
  FOG_SIZE = 128;
  FOG_ENTER_SIZE = 64;
  QUADRATIC_WIDTH = 32;
  QUADRATIC_HEIGHT = 4;
  // FogFraction: the float constants of the original
  RAMP_RANGE: Single = 8;
  DEEP_RANGE: Single = -30;

type
  TPixels = TBytes;

procedure SetPixel(var APixels: TPixels; const AWidth, AX, AY: Integer; const ARed, AGreen, ABlue, AAlpha: Byte);
var
  LAt: Integer;
begin
  LAt := (AY * AWidth + AX) * 4;
  APixels[LAt] := ARed;
  APixels[LAt + 1] := AGreen;
  APixels[LAt + 2] := ABlue;
  APixels[LAt + 3] := AAlpha;
end;

function Filled(const AWidth, AHeight: Integer; const AValue: Byte): TPixels;
begin
  SetLength(Result, AWidth * AHeight * 4);
  FillChar(Result[0], Length(Result), AValue);
end;

{ TD3ImageGenerators }

constructor TD3ImageGenerators.Create(const ADevice: ID3GlDevice; const ASettings: ID3ImageSettings;
  const AConfig: TD3ImageConfig);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SGeneratorsDeviceNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SGeneratorsSettingsNil);
  FDevice := ADevice;
  FSettings := ASettings;
  FConfig := AConfig;
end;

class function TD3ImageGenerators.LowByte(const AValue: Double): Byte;
begin
  // (byte)( float ): the integer part (cvttss2si), then its low 8 bits
  Result := Byte(Trunc(AValue) and $FF);
end;

class function TD3ImageGenerators.BuiltInNames: TArray<AnsiString>;
begin
  // idImageManager::Init, without _cinematic, _scratch, _scratch2, _accum, _scratchCubeMap, _currentRender (the
  // same generators as _rgba8 and _normalCubeMap under other names)
  Result := ['_default', '_white', '_black', '_borderClamp', '_flat', '_ambient', '_specularTable',
    '_specular2DTable', '_ramp', '_alphaRamp', '_alphaNotch', '_fog', '_fogEnter', '_normalCubeMap', '_noFalloff',
    '_quadratic', '_rgba8', '_rgb8'];
end;

function TD3ImageGenerators.ByName(const AName: AnsiString): TD3ImageGenerator;
begin
  if AName = '_default' then
    Result := DefaultImage()
  else if AName = '_white' then
    Result := WhiteImage()
  else if AName = '_black' then
    Result := BlackImage()
  else if AName = '_borderClamp' then
    Result := BorderClampImage()
  else if AName = '_flat' then
    Result := FlatNormalImage()
  else if AName = '_ambient' then
    Result := AmbientNormalImage()
  else if AName = '_specularTable' then
    Result := SpecularTableImage()
  else if AName = '_specular2DTable' then
    Result := Specular2DTableImage()
  else if (AName = '_ramp') or (AName = '_alphaRamp') then
    // Init gives R_RampImage to _alphaRamp too: R_AlphaRampImage is never used
    Result := RampImage()
  else if AName = '_alphaNotch' then
    Result := AlphaNotchImage()
  else if AName = '_fog' then
    Result := FogImage()
  else if AName = '_fogEnter' then
    Result := FogEnterImage()
  else if (AName = '_normalCubeMap') or (AName = '_scratchCubeMap') then
    Result := NormalizeCubeMap()
  else if AName = '_noFalloff' then
    Result := NoFalloffImage()
  else if AName = '_quadratic' then
    Result := QuadraticImage()
  else if (AName = '_rgba8') or (AName = '_cinematic') or (AName = '_scratch') or (AName = '_scratch2') or
    (AName = '_accum') or (AName = '_currentRender') then
    Result := Rgba8Image()
  else if AName = '_rgb8' then
    Result := Rgb8Image()
  else
    Result := nil;
end;

procedure TD3ImageGenerators.SetConfig(const AConfig: TD3ImageConfig);
begin
  FConfig := AConfig;
end;

function TD3ImageGenerators.DefaultImage: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    begin
      AImage.MakeDefault;
    end;
end;

function TD3ImageGenerators.WhiteImage: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    begin
      // solid white texture
      AImage.GenerateImage(Filled(DEFAULT_SIZE, DEFAULT_SIZE, 255), DEFAULT_SIZE, DEFAULT_SIZE,
        TMaterialTextureFilter.Default, False, TMaterialTextureRepeat.Repeated, TMaterialTextureDepth.Default);
    end;
end;

function TD3ImageGenerators.BlackImage: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    begin
      // solid black texture
      AImage.GenerateImage(Filled(DEFAULT_SIZE, DEFAULT_SIZE, 0), DEFAULT_SIZE, DEFAULT_SIZE,
        TMaterialTextureFilter.Default, False, TMaterialTextureRepeat.Repeated, TMaterialTextureDepth.Default);
    end;
end;

function TD3ImageGenerators.BorderClampImage: TD3ImageGenerator;
var
  LSelf: TD3ImageGenerators;
begin
  LSelf := Self;
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TPixels;
      LIndex: Integer;
      LColor: array[0..3] of Single;
    begin
      // solid white texture with a single pixel black border
      LPixels := Filled(BORDER_CLAMP_SIZE, BORDER_CLAMP_SIZE, 255);
      for LIndex := 0 to BORDER_CLAMP_SIZE - 1 do
      begin
        SetPixel(LPixels, BORDER_CLAMP_SIZE, 0, LIndex, 0, 0, 0, 0);
        SetPixel(LPixels, BORDER_CLAMP_SIZE, BORDER_CLAMP_SIZE - 1, LIndex, 0, 0, 0, 0);
        SetPixel(LPixels, BORDER_CLAMP_SIZE, LIndex, 0, 0, 0, 0, 0);
        SetPixel(LPixels, BORDER_CLAMP_SIZE, LIndex, BORDER_CLAMP_SIZE - 1, 0, 0, 0, 0);
      end;
      AImage.GenerateImage(LPixels, BORDER_CLAMP_SIZE, BORDER_CLAMP_SIZE, TMaterialTextureFilter.Linear, False,
        TMaterialTextureRepeat.ClampToBorder, TMaterialTextureDepth.Default);
      // can't call qglTexParameterfv without a context
      if not LSelf.FConfig.IsInitialized then
        Exit;
      // explicit zero border
      FillChar(LColor, SizeOf(LColor), 0);
      LSelf.FDevice.TexParameterfv(GL_TEXTURE_2D, GL_TEXTURE_BORDER_COLOR, @LColor[0]);
    end;
end;

function TD3ImageGenerators.Rgba8Image: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TPixels;
    begin
      LPixels := Filled(DEFAULT_SIZE, DEFAULT_SIZE, 0);
      SetPixel(LPixels, DEFAULT_SIZE, 0, 0, 16, 32, 48, 96);
      AImage.GenerateImage(LPixels, DEFAULT_SIZE, DEFAULT_SIZE, TMaterialTextureFilter.Default, False,
        TMaterialTextureRepeat.Repeated, TMaterialTextureDepth.HighQuality);
    end;
end;

function TD3ImageGenerators.Rgb8Image: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TPixels;
    begin
      LPixels := Filled(DEFAULT_SIZE, DEFAULT_SIZE, 0);
      SetPixel(LPixels, DEFAULT_SIZE, 0, 0, 16, 32, 48, 255);
      AImage.GenerateImage(LPixels, DEFAULT_SIZE, DEFAULT_SIZE, TMaterialTextureFilter.Default, False,
        TMaterialTextureRepeat.Repeated, TMaterialTextureDepth.HighQuality);
    end;
end;

function TD3ImageGenerators.AlphaNotchImage: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TPixels;
    begin
      // used for alpha test clip planes
      LPixels := Filled(2, 1, 255);
      LPixels[3] := 0;
      AImage.GenerateImage(LPixels, 2, 1, TMaterialTextureFilter.Nearest, False, TMaterialTextureRepeat.Clamp,
        TMaterialTextureDepth.HighQuality);
    end;
end;

function TD3ImageGenerators.FlatNormalImage: TD3ImageGenerator;
var
  LSelf: TD3ImageGenerators;
begin
  LSelf := Self;
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TPixels;
      LRed, LAlpha, LIndex: Integer;
    begin
      if LSelf.FSettings.UseNormalCompression = 1 then
        LRed := 0
      else
        LRed := 3;
      if LRed = 0 then
        LAlpha := 3
      else
        LAlpha := 0;
      // flat normal map for default bump mapping: the four pixels of the 2 x 2 image
      SetLength(LPixels, 2 * 2 * 4);
      for LIndex := 0 to 3 do
      begin
        LPixels[LIndex * 4 + LRed] := 128;
        LPixels[LIndex * 4 + 1] := 128;
        LPixels[LIndex * 4 + 2] := 255;
        LPixels[LIndex * 4 + LAlpha] := 255;
      end;
      AImage.GenerateImage(LPixels, 2, 2, TMaterialTextureFilter.Default, True, TMaterialTextureRepeat.Repeated,
        TMaterialTextureDepth.HighQuality);
    end;
end;

function TD3ImageGenerators.AmbientNormalImage: TD3ImageGenerator;
var
  LSelf: TD3ImageGenerators;
begin
  LSelf := Self;
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TPixels;
      LRed, LAlpha, LIndex: Integer;
      LHalf, LOffset: Single;
      LVector: array[0..2] of Single;
    begin
      // tr.ambientLightVector of idRenderSystemLocal::Init, as floats
      LHalf := 0.5;
      LOffset := 0.385;
      LVector[0] := LHalf;
      LVector[1] := LHalf - LOffset;
      LVector[2] := 0.8925;
      if LSelf.FSettings.UseNormalCompression = 1 then
        LRed := 0
      else
        LRed := 3;
      if LRed = 0 then
        LAlpha := 3
      else
        LAlpha := 0;
      SetLength(LPixels, 2 * 2 * 4);
      for LIndex := 0 to 3 do
      begin
        LPixels[LIndex * 4 + LRed] := LowByte(255 * LVector[0]);
        LPixels[LIndex * 4 + 1] := LowByte(255 * LVector[1]);
        LPixels[LIndex * 4 + 2] := LowByte(255 * LVector[2]);
        LPixels[LIndex * 4 + LAlpha] := 255;
      end;
      // a cube map, for the fragment programs to substitute it for the normalization cube map
      AImage.GenerateCubeImage([LPixels, LPixels, LPixels, LPixels, LPixels, LPixels], 2,
        TMaterialTextureFilter.Default, True, TMaterialTextureDepth.HighQuality);
    end;
end;

function TD3ImageGenerators.RampImage: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TPixels;
      LX: Integer;
    begin
      SetLength(LPixels, 256 * 4);
      for LX := 0 to 255 do
        SetPixel(LPixels, 256, LX, 0, LX, LX, LX, LX);
      AImage.GenerateImage(LPixels, 256, 1, TMaterialTextureFilter.Nearest, False, TMaterialTextureRepeat.Clamp,
        TMaterialTextureDepth.HighQuality);
    end;
end;

function TD3ImageGenerators.AlphaRampImage: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TPixels;
      LX: Integer;
    begin
      SetLength(LPixels, 256 * 4);
      for LX := 0 to 255 do
        SetPixel(LPixels, 256, LX, 0, 255, 255, 255, LX);
      AImage.GenerateImage(LPixels, 256, 1, TMaterialTextureFilter.Nearest, False, TMaterialTextureRepeat.Clamp,
        TMaterialTextureDepth.HighQuality);
    end;
end;

function TD3ImageGenerators.SpecularTableImage: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TPixels;
      LX, LB: Integer;
      LF, LStep: Single;
    begin
      SetLength(LPixels, 256 * 4);
      for LX := 0 to 255 do
      begin
        LF := LX / Single(255);
        // the behavior of the hacked up fragment programs that can't really do a power function
        LF := (LF - 0.75) * 4;
        if LF < 0 then
          LF := 0;
        LStep := LF * LF;
        LF := LStep;
        LB := Trunc(LF * Single(255));
        SetPixel(LPixels, 256, LX, 0, Byte(LB), Byte(LB), Byte(LB), Byte(LB));
      end;
      AImage.GenerateImage(LPixels, 256, 1, TMaterialTextureFilter.Linear, False, TMaterialTextureRepeat.Clamp,
        TMaterialTextureDepth.HighQuality);
    end;
end;

function TD3ImageGenerators.Specular2DTableImage: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TPixels;
      LX, LY, LB: Integer;
      LF: Single;
    begin
      LPixels := Filled(256, 256, 0);
      for LX := 0 to 255 do
      begin
        LF := LX / Single(255);
        for LY := 0 to 255 do
        begin
          LB := Trunc(Power(LF, LY) * Single(255));
          // as soon as b equals zero all remaining values in this column are going to be zero
          if LB = 0 then
            Break;
          SetPixel(LPixels, 256, LX, LY, Byte(LB), Byte(LB), Byte(LB), Byte(LB));
        end;
      end;
      AImage.GenerateImage(LPixels, 256, 256, TMaterialTextureFilter.Linear, False, TMaterialTextureRepeat.Clamp,
        TMaterialTextureDepth.HighQuality);
    end;
end;

class procedure TD3ImageGenerators.CubeVector(const AFace, ASize, AX, AY: Integer; out AVector: array of Single);
var
  LS, LT, LSc, LTc, LMagnitude: Single;
begin
  // getCubeVector: a cube map face index, the size and a position on the face give the normalized vector
  LS := (AX + 0.5) / ASize;
  LT := (AY + 0.5) / ASize;
  LSc := LS * 2.0 - 1.0;
  LTc := LT * 2.0 - 1.0;
  case AFace of
    0:
      begin
        AVector[0] := 1.0;
        AVector[1] := -LTc;
        AVector[2] := -LSc;
      end;
    1:
      begin
        AVector[0] := -1.0;
        AVector[1] := -LTc;
        AVector[2] := LSc;
      end;
    2:
      begin
        AVector[0] := LSc;
        AVector[1] := 1.0;
        AVector[2] := LTc;
      end;
    3:
      begin
        AVector[0] := LSc;
        AVector[1] := -1.0;
        AVector[2] := -LTc;
      end;
    4:
      begin
        AVector[0] := LSc;
        AVector[1] := -LTc;
        AVector[2] := 1.0;
      end;
  else
    begin
      AVector[0] := -LSc;
      AVector[1] := -LTc;
      AVector[2] := -1.0;
    end;
  end;
  LMagnitude := TIdMath.InvSqrt(AVector[0] * AVector[0] + AVector[1] * AVector[1] + AVector[2] * AVector[2]);
  AVector[0] := AVector[0] * LMagnitude;
  AVector[1] := AVector[1] * LMagnitude;
  AVector[2] := AVector[2] * LMagnitude;
end;

function TD3ImageGenerators.NormalizeCubeMap: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LFaces: array[0..5] of TPixels;
      LFace, LX, LY: Integer;
      LVector: array[0..2] of Single;
      LValue: Single;
    begin
      for LFace := 0 to 5 do
      begin
        SetLength(LFaces[LFace], NORMAL_MAP_SIZE * NORMAL_MAP_SIZE * 4);
        for LY := 0 to NORMAL_MAP_SIZE - 1 do
          for LX := 0 to NORMAL_MAP_SIZE - 1 do
          begin
            CubeVector(LFace, NORMAL_MAP_SIZE, LX, LY, LVector);
            LValue := 128 + 127 * LVector[0];
            LFaces[LFace][4 * (LY * NORMAL_MAP_SIZE + LX)] := LowByte(LValue);
            LValue := 128 + 127 * LVector[1];
            LFaces[LFace][4 * (LY * NORMAL_MAP_SIZE + LX) + 1] := LowByte(LValue);
            LValue := 128 + 127 * LVector[2];
            LFaces[LFace][4 * (LY * NORMAL_MAP_SIZE + LX) + 2] := LowByte(LValue);
            LFaces[LFace][4 * (LY * NORMAL_MAP_SIZE + LX) + 3] := 255;
          end;
      end;
      AImage.GenerateCubeImage(LFaces, NORMAL_MAP_SIZE, TMaterialTextureFilter.Linear, False,
        TMaterialTextureDepth.HighQuality);
    end;
end;

function TD3ImageGenerators.NoFalloffImage: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TPixels;
      LX, LY: Integer;
    begin
      // a solid white texture that is zero clamped
      LPixels := Filled(FALLOFF_TEXTURE_SIZE, 16, 0);
      for LX := 1 to FALLOFF_TEXTURE_SIZE - 2 do
        for LY := 1 to 14 do
          SetPixel(LPixels, FALLOFF_TEXTURE_SIZE, LX, LY, 255, 255, 255, 255);
      AImage.GenerateImage(LPixels, FALLOFF_TEXTURE_SIZE, 16, TMaterialTextureFilter.Default, False,
        TMaterialTextureRepeat.ClampToZero, TMaterialTextureDepth.HighQuality);
    end;
end;

function TD3ImageGenerators.FogImage: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TPixels;
      LStep: array[0..255] of Single;
      LRemaining, LFactor, LD: Single;
      LIndex, LX, LY, LB: Integer;
    begin
      LRemaining := 1.0;
      LFactor := 0.982;
      for LIndex := 0 to 255 do
      begin
        LStep[LIndex] := LRemaining;
        LRemaining := LRemaining * LFactor;
      end;
      SetLength(LPixels, FOG_SIZE * FOG_SIZE * 4);
      for LX := 0 to FOG_SIZE - 1 do
        for LY := 0 to FOG_SIZE - 1 do
        begin
          LD := TIdMath.Sqrt((LX - FOG_SIZE div 2) * (LX - FOG_SIZE div 2) +
            (LY - FOG_SIZE div 2) * (LY - FOG_SIZE div 2));
          LD := LD / (FOG_SIZE div 2 - 1);
          LB := LowByte(LD * 255);
          if LB <= 0 then
            LB := 0
          else if LB > 255 then
            LB := 255;
          LB := LowByte(255 * (1.0 - Double(LStep[LB])));
          // avoid clamping issues
          if (LX = 0) or (LX = FOG_SIZE - 1) or (LY = 0) or (LY = FOG_SIZE - 1) then
            LB := 255;
          SetPixel(LPixels, FOG_SIZE, LX, LY, 255, 255, 255, Byte(LB));
        end;
      AImage.GenerateImage(LPixels, FOG_SIZE, FOG_SIZE, TMaterialTextureFilter.Linear, False,
        TMaterialTextureRepeat.Clamp, TMaterialTextureDepth.HighQuality);
    end;
end;

class function TD3ImageGenerators.FogFraction(const AViewHeight, ATargetHeight: Single): Single;
var
  LTotal, LAbove, LRampTop, LRampBottom, LRampSlope, LRamp, LFraction, LDeepest, LDeepFraction: Single;
begin
  // height values below zero are inside the fog volume
  LTotal := TIdMath.Fabs(ATargetHeight - AViewHeight);
  // only ranges that cross the ramp range are special
  if (ATargetHeight > 0) and (AViewHeight > 0) then
    Exit(0.0);
  if (ATargetHeight < -RAMP_RANGE) and (AViewHeight < -RAMP_RANGE) then
    Exit(1.0);
  if ATargetHeight > 0 then
    LAbove := ATargetHeight
  else if AViewHeight > 0 then
    LAbove := AViewHeight
  else
    LAbove := 0;
  if AViewHeight > ATargetHeight then
  begin
    LRampTop := AViewHeight;
    LRampBottom := ATargetHeight;
  end
  else
  begin
    LRampTop := ATargetHeight;
    LRampBottom := AViewHeight;
  end;
  if LRampTop > 0 then
    LRampTop := 0;
  if LRampBottom < -RAMP_RANGE then
    LRampBottom := -RAMP_RANGE;
  LRampSlope := 1.0 / RAMP_RANGE;
  if LTotal = 0 then
    Exit(-AViewHeight * LRampSlope);
  LRamp := (1.0 - (LRampTop * LRampSlope + LRampBottom * LRampSlope) * -0.5) * (LRampTop - LRampBottom);
  LFraction := (LTotal - LAbove - LRamp) / LTotal;
  // after it gets moderately deep, always use full value
  if AViewHeight < ATargetHeight then
    LDeepest := AViewHeight
  else
    LDeepest := ATargetHeight;
  LDeepFraction := LDeepest / DEEP_RANGE;
  if LDeepFraction >= 1.0 then
    Exit(1.0);
  LFraction := LFraction * (1.0 - LDeepFraction) + LDeepFraction;
  Result := LFraction;
end;

function TD3ImageGenerators.FogEnterImage: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TPixels;
      LX, LY, LB: Integer;
      LD: Single;
    begin
      SetLength(LPixels, FOG_ENTER_SIZE * FOG_ENTER_SIZE * 4);
      for LX := 0 to FOG_ENTER_SIZE - 1 do
        for LY := 0 to FOG_ENTER_SIZE - 1 do
        begin
          LD := FogFraction(LX - FOG_ENTER_SIZE div 2, LY - FOG_ENTER_SIZE div 2);
          LB := LowByte(LD * 255);
          if LB <= 0 then
            LB := 0
          else if LB > 255 then
            LB := 255;
          SetPixel(LPixels, FOG_ENTER_SIZE, LX, LY, 255, 255, 255, Byte(LB));
        end;
      // if mipmapped, acutely viewed surfaces fade wrong
      AImage.GenerateImage(LPixels, FOG_ENTER_SIZE, FOG_ENTER_SIZE, TMaterialTextureFilter.Linear, False,
        TMaterialTextureRepeat.Clamp, TMaterialTextureDepth.HighQuality);
    end;
end;

function TD3ImageGenerators.QuadraticImage: TD3ImageGenerator;
begin
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TPixels;
      LX, LY, LB: Integer;
      LD: Single;
    begin
      SetLength(LPixels, QUADRATIC_WIDTH * QUADRATIC_HEIGHT * 4);
      for LX := 0 to QUADRATIC_WIDTH - 1 do
        for LY := 0 to QUADRATIC_HEIGHT - 1 do
        begin
          LD := LX - (QUADRATIC_WIDTH div 2 - 0.5);
          LD := TIdMath.Fabs(LD);
          LD := LD - 0.5;
          LD := LD / (QUADRATIC_WIDTH div 2);
          LD := 1.0 - LD;
          LD := LD * LD;
          LB := LowByte(LD * 255);
          if LB <= 0 then
            LB := 0
          else if LB > 255 then
            LB := 255;
          SetPixel(LPixels, QUADRATIC_WIDTH, LX, LY, Byte(LB), Byte(LB), Byte(LB), 255);
        end;
      AImage.GenerateImage(LPixels, QUADRATIC_WIDTH, QUADRATIC_HEIGHT, TMaterialTextureFilter.Default, False,
        TMaterialTextureRepeat.Clamp, TMaterialTextureDepth.HighQuality);
    end;
end;

end.

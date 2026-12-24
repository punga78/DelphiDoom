{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - an image and its texture                       }
{                                                                              }
{  Port of renderer\Image_load.cpp (id Software, Doom 3, GPL v3): the parts    }
{  of idImage that give a texture to GL. GenerateImage, GenerateCubeImage,     }
{  GetDownsize, SetImageFilterAndRepeat, PurgeImage, Bind (with the load on    }
{  demand of ActuallyLoadImage through the generator), MakeDefault of          }
{  Image_init.cpp; CopyFramebuffer and UploadScratch (slice 8).               }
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
unit DelphiDoom.D3Backend.GlImage;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Imaging.Rgba.Image,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Image.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.ImageSettings.Intf,
  DelphiDoom.D3Backend.ImageFormatSelector,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.CopyImage.Intf,
  DelphiDoom.D3Backend.GeneratedImage.Intf;

type
  /// <summary>
  ///   An image of the renderer: its name, its generator, its texture once made. Bind makes the texture the first
  ///   time (the generator gives the pixels) and binds it on the current unit; the precompressed files, the partial
  ///   images, the background loads and the statistics of the original are not here
  /// </summary>
  TD3GlImage = class(TInterfacedObject, ID3BackendImage, ID3BackendCopyImage, ID3GeneratedImage)
  strict private
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    FSettings: ID3ImageSettings;
    FLog: ILog;
    FConfig: TD3ImageConfig;
    FSelector: TD3ImageFormatSelector;
    FName: AnsiString;
    FGenerator: TD3ImageGenerator;
    FTexture: Cardinal;
    FTextureType: TD3TextureType;
    FFilter: TMaterialTextureFilter;
    FAllowDownSize: Boolean;
    FRepeat: TMaterialTextureRepeat;
    FDepth: TMaterialTextureDepth;
    FInternalFormat: Cardinal;
    FMonochrome: Boolean;
    FUploadWidth: Integer;
    FUploadHeight: Integer;
    FDefaulted: Boolean;
    procedure GetDownsize(var AWidth, AHeight: Integer);
    procedure SetFilter(const ATarget: Cardinal);
    procedure SetImageFilterAndRepeat;
    procedure UploadLevel(const ATarget: Cardinal; const ALevel, AWidth, AHeight: Integer; const APixels: TBytes);
    class function MakePowerOfTwo(const ANumber: Integer): Integer; static;
    class function MipMap(const AImage: TImagingRgbaImage; const APreserveBorder: Boolean): TImagingRgbaImage; static;
    class procedure SetBorderTexels(var AImage: TImagingRgbaImage; const ABorder: array of Byte); static;
  public
    /// <summary>
    ///   An image without a texture (texnum TEXTURE_NOT_LOADED); AGenerator may be nil (an image that only a caller
    ///   of GenerateImage fills). EArgumentNilException if the device, the state, the settings or the log are nil
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const AState: ID3GlState; const ASettings: ID3ImageSettings;
      const ALog: ILog; const AConfig: TD3ImageConfig; const AName: AnsiString; const AGenerator: TD3ImageGenerator);
    destructor Destroy; override;
    /// <summary>
    ///   The owner of the generator goes away: the generator is dropped, and Bind of an image without a texture is
    ///   ED3BackendException
    /// </summary>
    procedure DetachGenerator;
    /// <summary>
    ///   idImage::Bind: without a texture the generator is called first (ActuallyLoadImage; ED3BackendException without
    ///   a generator: the files are loaded by a generator that the caller gives), then the GL part on the current unit
    /// </summary>
    procedure Bind;
    /// <summary>The name of the image (imgName)</summary>
    function Name: AnsiString;
    /// <summary>idImage::GenerateImage; ED3BackendException for a side that is not a power of two</summary>
    procedure GenerateImage(const APixels: TBytes; const AWidth, AHeight: Integer;
      const AFilter: TMaterialTextureFilter; const AAllowDownSize: Boolean; const ARepeat: TMaterialTextureRepeat;
      const ADepth: TMaterialTextureDepth);
    /// <summary>idImage::GenerateCubeImage; ED3BackendException unless there are six faces</summary>
    procedure GenerateCubeImage(const AFaces: array of TBytes; const ASize: Integer;
      const AFilter: TMaterialTextureFilter; const AAllowDownSize: Boolean; const ADepth: TMaterialTextureDepth);
    /// <summary>idImage::MakeDefault</summary>
    procedure MakeDefault;
    /// <summary>
    ///   idImage::CopyFramebuffer (slice 8): bound first (the generator gives the texture of an image not loaded),
    ///   then the rectangle of the back buffer, the texture made again with a power of two size when it cannot hold
    ///   it, the last column and row duplicated for the bilinear filter, linear and clamped
    /// </summary>
    procedure CopyFramebuffer(const AX, AY, AImageWidth, AImageHeight: Integer; const AUseOversizedBuffer,
      ALowResFullscreenFx: Boolean);
    /// <summary>
    ///   idImage::UploadScratch (slice 8): the pixels of a cinematic as a 2D texture, or as a cube map when ARows is
    ///   ACols * 6; a sub upload when the size is the same. ED3BackendException if APixels is shorter than the size
    /// </summary>
    procedure UploadScratch(const APixels: TBytes; const ACols, ARows: Integer);
    /// <summary>uploadWidth</summary>
    function GetUploadWidth: Integer;
    /// <summary>uploadHeight</summary>
    function GetUploadHeight: Integer;
    /// <summary>idImage::PurgeImage: the texture deleted, the bound textures of every unit forgotten</summary>
    procedure PurgeImage;
    /// <summary>A new glConfig (the context made or lost): the original reads the global at every call</summary>
    procedure SetConfig(const AConfig: TD3ImageConfig);
    /// <summary>texnum (TEXTURE_NOT_LOADED without a texture)</summary>
    property Texture: Cardinal read FTexture;
    /// <summary>type: the kind of the texture (Disabled before the first upload)</summary>
    property TextureType: TD3TextureType read FTextureType;
    /// <summary>internalFormat of the last upload</summary>
    property InternalFormat: Cardinal read FInternalFormat;
    /// <summary>isMonochrome of the last upload</summary>
    property Monochrome: Boolean read FMonochrome;
    /// <summary>uploadWidth</summary>
    property UploadWidth: Integer read FUploadWidth;
    /// <summary>uploadHeight</summary>
    property UploadHeight: Integer read FUploadHeight;
    /// <summary>defaulted: MakeDefault made the pixels</summary>
    property Defaulted: Boolean read FDefaulted;
    /// <summary>The filter of the last upload</summary>
    property Filter: TMaterialTextureFilter read FFilter;
    /// <summary>The wrap of the last upload</summary>
    property RepeatMode: TMaterialTextureRepeat read FRepeat;
    /// <summary>The depth of the last upload</summary>
    property Depth: TMaterialTextureDepth read FDepth;
  end;

implementation

uses
  dglOpenGL,
  DelphiDoom.Imaging.Rgba.Sampler,
  DelphiDoom.D3Backend.GlErrorCheck;

resourcestring
  SGlImageDeviceNil = 'An image needs a device';
  SGlImageStateNil = 'An image needs the GL state';
  SGlImageSettingsNil = 'An image needs the settings of the images';
  SGlImageLogNil = 'An image needs a log';
  SGlImageNoGenerator = 'idImage::Bind: the image %s has no texture and no generator';
  SGlImageFaces = 'GenerateCubeImage: %d faces instead of 6';
  SGlImagePixels = 'GenerateImage: %d bytes for %d x %d pixels';
  SGlImagePalette = 'GenerateImage: the 8 bit palette of the normal maps (GL_COLOR_INDEX8_EXT) is not supported';
  // the text of common->Error in Image_load.cpp
  SGlImageNotPowerOfTwo = 'R_CreateImage: not a power of 2 image';
  // the text of common->FatalError in Image_process.cpp
  SGlImageMipMapSize = 'R_MipMap called with size %d,%d';
  SGlImageScratchPixels = 'UploadScratch: %d bytes for %d x %d pixels';

const
  // mipBlendColors of Image_load.cpp: the colour of every mip level with image_colorMipLevels
  GMipBlendColors: array[0..15, 0..3] of Byte = (
    (0, 0, 0, 0), (255, 0, 0, 128), (0, 255, 0, 128), (0, 0, 255, 128), (255, 0, 0, 128), (0, 255, 0, 128),
    (0, 0, 255, 128), (255, 0, 0, 128), (0, 255, 0, 128), (0, 0, 255, 128), (255, 0, 0, 128), (0, 255, 0, 128),
    (0, 0, 255, 128), (255, 0, 0, 128), (0, 255, 0, 128), (0, 0, 255, 128));
  // DEFAULT_SIZE of Image_init.cpp
  DEFAULT_SIZE = 16;

{ TD3GlImage }

constructor TD3GlImage.Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
  const ASettings: ID3ImageSettings; const ALog: ILog; const AConfig: TD3ImageConfig; const AName: AnsiString;
  const AGenerator: TD3ImageGenerator);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SGlImageDeviceNil);
  if not Assigned(AState) then
    raise EArgumentNilException.Create(SGlImageStateNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SGlImageSettingsNil);
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SGlImageLogNil);
  FDevice := ADevice;
  FState := AState;
  FSettings := ASettings;
  FLog := ALog;
  FConfig := AConfig;
  FSelector := TD3ImageFormatSelector.Create(ASettings, AConfig);
  FName := AName;
  FGenerator := AGenerator;
  // the members that the constructor of idImage sets
  FTexture := D3_TEXTURE_NOT_LOADED;
  FTextureType := TD3TextureType.Disabled;
  FFilter := TMaterialTextureFilter.Default;
  FRepeat := TMaterialTextureRepeat.Repeated;
  FDepth := TMaterialTextureDepth.Default;
end;

destructor TD3GlImage.Destroy;
begin
  FSelector.Free;
  inherited Destroy;
end;

procedure TD3GlImage.DetachGenerator;
begin
  FGenerator := nil;
end;

class function TD3GlImage.MakePowerOfTwo(const ANumber: Integer): Integer;
begin
  Result := 1;
  while Result < ANumber do
    Result := Result shl 1;
end;

class function TD3GlImage.MipMap(const AImage: TImagingRgbaImage; const APreserveBorder: Boolean): TImagingRgbaImage;
begin
  // R_MipMap of a 1 x 1 image is a common->FatalError of the original (a 16 x 2 image with a limit of 4 asks it)
  if AImage.Width + AImage.Height = 2 then
    raise ED3BackendException.CreateFmt(SGlImageMipMapSize, [AImage.Width, AImage.Height]);
  Result := TImagingRgbaSampler.MipMap(AImage, APreserveBorder);
end;

class procedure TD3GlImage.SetBorderTexels(var AImage: TImagingRgbaImage; const ABorder: array of Byte);
var
  LIndex: Integer;
begin
  // R_SetBorderTexels of Image_process.cpp: the left and right columns, then the bottom and top rows
  for LIndex := 0 to AImage.Height - 1 do
  begin
    Move(ABorder[0], AImage.Pixels[LIndex * AImage.Width * 4], 4);
    Move(ABorder[0], AImage.Pixels[LIndex * AImage.Width * 4 + (AImage.Width - 1) * 4], 4);
  end;
  for LIndex := 0 to AImage.Width - 1 do
  begin
    Move(ABorder[0], AImage.Pixels[LIndex * 4], 4);
    Move(ABorder[0], AImage.Pixels[AImage.Width * 4 * (AImage.Height - 1) + LIndex * 4], 4);
  end;
end;

function TD3GlImage.Name: AnsiString;
begin
  Result := FName;
end;

procedure TD3GlImage.PurgeImage;
begin
  if FTexture <> D3_TEXTURE_NOT_LOADED then
  begin
    FDevice.DeleteTextures(1, @FTexture);
    FTexture := D3_TEXTURE_NOT_LOADED;
  end;
  // clear all the current binding caches, so the next bind will do a real one
  FState.ForgetTextureBindings;
end;

procedure TD3GlImage.SetConfig(const AConfig: TD3ImageConfig);
begin
  FConfig := AConfig;
  FSelector.SetConfig(AConfig);
end;

procedure TD3GlImage.Bind;
begin
  // load the image if necessary: the generator is the ONLY place that gives the pixels (ActuallyLoadImage)
  if FTexture = D3_TEXTURE_NOT_LOADED then
  begin
    if not Assigned(FGenerator) then
      raise ED3BackendException.CreateFmt(SGlImageNoGenerator, [string(FName)]);
    FGenerator(Self);
  end;
  // without a context the generator gives no texture: the original binds TEXTURE_NOT_LOADED all the same
  FState.BindImage(FTextureType, FTexture);
end;

procedure TD3GlImage.GetDownsize(var AWidth, AHeight: Integer);
var
  LSize: Integer;
begin
  LSize := 0;
  // perform optional picmip operation to save texture memory
  if (FDepth = TMaterialTextureDepth.Specular) and (FSettings.DownSizeSpecular <> 0) then
  begin
    LSize := FSettings.DownSizeSpecularLimit;
    if LSize = 0 then
      LSize := 64;
  end
  else if (FDepth = TMaterialTextureDepth.Bump) and (FSettings.DownSizeBump <> 0) then
  begin
    LSize := FSettings.DownSizeBumpLimit;
    if LSize = 0 then
      LSize := 64;
  end
  else if (FAllowDownSize or FSettings.ForceDownSize) and (FSettings.DownSize <> 0) then
  begin
    LSize := FSettings.DownSizeLimit;
    if LSize = 0 then
      LSize := 256;
  end;
  if LSize > 0 then
    while (AWidth > LSize) or (AHeight > LSize) do
    begin
      if AWidth > 1 then
        AWidth := AWidth shr 1;
      if AHeight > 1 then
        AHeight := AHeight shr 1;
    end;
  // clamp to minimum size
  if AWidth < 1 then
    AWidth := 1;
  if AHeight < 1 then
    AHeight := 1;
  // clamp to the hardware limit, both axis down equally: a 512 x 256 texture becomes 256 x 128 on a voodoo3
  while (AWidth > FConfig.MaxTextureSize) or (AHeight > FConfig.MaxTextureSize) do
  begin
    AWidth := AWidth shr 1;
    AHeight := AHeight shr 1;
  end;
end;

procedure TD3GlImage.SetFilter(const ATarget: Cardinal);
begin
  // the minimize and maximize filtering; qglTexParameterf takes the enum as a float
  case FFilter of
    TMaterialTextureFilter.Default:
      begin
        FDevice.TexParameterf(ATarget, GL_TEXTURE_MIN_FILTER, FSettings.TextureMinFilter);
        FDevice.TexParameterf(ATarget, GL_TEXTURE_MAG_FILTER, FSettings.TextureMaxFilter);
      end;
    TMaterialTextureFilter.Linear:
      begin
        FDevice.TexParameterf(ATarget, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
        FDevice.TexParameterf(ATarget, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
      end;
    TMaterialTextureFilter.Nearest:
      begin
        FDevice.TexParameterf(ATarget, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
        FDevice.TexParameterf(ATarget, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
      end;
  end;
end;

procedure TD3GlImage.SetImageFilterAndRepeat;
begin
  SetFilter(GL_TEXTURE_2D);
  if FConfig.AnisotropicAvailable then
  begin
    // only do aniso filtering on mip mapped images
    if FFilter = TMaterialTextureFilter.Default then
      FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MAX_ANISOTROPY_EXT, FSettings.TextureAnisotropy)
    else
      FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MAX_ANISOTROPY_EXT, 1);
  end;
  if FConfig.TextureLodBiasAvailable then
    FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_LOD_BIAS_EXT, FSettings.TextureLodBias);
  // the wrap and clamp modes
  case FRepeat of
    TMaterialTextureRepeat.Repeated:
      begin
        FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
        FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
      end;
    TMaterialTextureRepeat.ClampToBorder:
      begin
        FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_BORDER);
        FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_BORDER);
      end;
    TMaterialTextureRepeat.ClampToZero, TMaterialTextureRepeat.ClampToZeroAlpha, TMaterialTextureRepeat.Clamp:
      begin
        FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
        FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
      end;
  end;
end;

procedure TD3GlImage.UploadLevel(const ATarget: Cardinal; const ALevel, AWidth, AHeight: Integer;
  const APixels: TBytes);
begin
  if FInternalFormat = GL_COLOR_INDEX8_EXT then
    raise ED3BackendException.Create(SGlImagePalette);
  FDevice.TexImage2D(ATarget, ALevel, Integer(FInternalFormat), AWidth, AHeight, 0, GL_RGBA, GL_UNSIGNED_BYTE,
    Pointer(APixels));
end;

procedure TD3GlImage.GenerateImage(const APixels: TBytes; const AWidth, AHeight: Integer;
  const AFilter: TMaterialTextureFilter; const AAllowDownSize: Boolean; const ARepeat: TMaterialTextureRepeat;
  const ADepth: TMaterialTextureDepth);
var
  LPreserveBorder: Boolean;
  LWidth, LHeight: Integer;
  LScaledWidth, LScaledHeight: Integer;
  LScaled: TImagingRgbaImage;
  LIndex, LMipLevel: Integer;
begin
  PurgeImage;
  FFilter := AFilter;
  FAllowDownSize := AAllowDownSize;
  FRepeat := ARepeat;
  FDepth := ADepth;
  // without a rendering context only the parameters are kept: a shader that matches the image before OpenGL starts
  // must find them
  if not FConfig.IsInitialized then
    Exit;
  if Length(APixels) <> AWidth * AHeight * 4 then
    raise ED3BackendException.CreateFmt(SGlImagePixels, [Length(APixels), AWidth, AHeight]);

  // don't let mip mapping smear the texture into the clamped border
  LPreserveBorder := ARepeat = TMaterialTextureRepeat.ClampToZero;
  LWidth := AWidth;
  LHeight := AHeight;
  LScaledWidth := MakePowerOfTwo(LWidth);
  LScaledHeight := MakePowerOfTwo(LHeight);
  if (LScaledWidth <> LWidth) or (LScaledHeight <> LHeight) then
    raise ED3BackendException.Create(SGlImageNotPowerOfTwo);
  // optionally modify the width and height on options and hardware
  GetDownsize(LScaledWidth, LScaledHeight);

  FDevice.GenTextures(1, @FTexture);
  // the internal format is selected before the resampling
  FInternalFormat := FSelector.Select([APixels], LWidth, LHeight, FDepth, FMonochrome);

  // copy or resample the data for the first mip level (the copy is needed: the border zeroing modifies it)
  LScaled := TImagingRgbaImage.FromBytes(LWidth, LHeight, APixels);
  if (LScaledWidth <> LWidth) or (LScaledHeight <> LHeight) then
  begin
    LScaled := MipMap(LScaled, LPreserveBorder);
    LWidth := LWidth shr 1;
    LHeight := LHeight shr 1;
    if LWidth < 1 then
      LWidth := 1;
    if LHeight < 1 then
      LHeight := 1;
    while (LWidth > LScaledWidth) or (LHeight > LScaledHeight) do
    begin
      LScaled := MipMap(LScaled, LPreserveBorder);
      LWidth := LWidth shr 1;
      LHeight := LHeight shr 1;
      if LWidth < 1 then
        LWidth := 1;
      if LHeight < 1 then
        LHeight := 1;
    end;
    // one might have shrunk down below the target size
    LScaledWidth := LWidth;
    LScaledHeight := LHeight;
  end;
  FUploadWidth := LScaledWidth;
  FUploadHeight := LScaledHeight;
  FTextureType := TD3TextureType.Texture2D;

  // zero the border if desired, allowing clamped projection textures even after picmip resampling
  if ARepeat = TMaterialTextureRepeat.ClampToZero then
    SetBorderTexels(LScaled, [0, 0, 0, 255]);
  if ARepeat = TMaterialTextureRepeat.ClampToZeroAlpha then
    SetBorderTexels(LScaled, [255, 255, 255, 0]);

  // swap the red and alpha for rxgb support, also on tga normal maps, so that one fragment program is enough
  if (FDepth = TMaterialTextureDepth.Bump) and (FSettings.UseNormalCompression <> 1) then
  begin
    LIndex := 0;
    while LIndex < LScaledWidth * LScaledHeight * 4 do
    begin
      LScaled.Pixels[LIndex + 3] := LScaled.Pixels[LIndex];
      LScaled.Pixels[LIndex] := 0;
      Inc(LIndex, 4);
    end;
  end;

  // upload the main image level
  Bind;
  UploadLevel(GL_TEXTURE_2D, 0, LScaledWidth, LScaledHeight, LScaled.Pixels);

  // create and upload the mip map levels, which is done in all cases, even if they are not needed
  LMipLevel := 0;
  while (LScaledWidth > 1) or (LScaledHeight > 1) do
  begin
    // preserve the border after mip map unless repeating
    LScaled := MipMap(LScaled, LPreserveBorder);
    LScaledWidth := LScaledWidth shr 1;
    LScaledHeight := LScaledHeight shr 1;
    if LScaledWidth < 1 then
      LScaledWidth := 1;
    if LScaledHeight < 1 then
      LScaledHeight := 1;
    Inc(LMipLevel);
    // a visualization tool that shades each mip map level with a different color
    if (FDepth = TMaterialTextureDepth.Diffuse) and FSettings.ColorMipLevels then
      TImagingRgbaSampler.BlendOver(LScaled, GMipBlendColors[LMipLevel]);
    UploadLevel(GL_TEXTURE_2D, LMipLevel, LScaledWidth, LScaledHeight, LScaled.Pixels);
  end;

  SetImageFilterAndRepeat;
  // see if we messed anything up
  TD3GlErrorCheck.Check(FDevice, FLog, FSettings.IgnoreGlErrors);
end;

procedure TD3GlImage.GenerateCubeImage(const AFaces: array of TBytes; const ASize: Integer;
  const AFilter: TMaterialTextureFilter; const AAllowDownSize: Boolean; const ADepth: TMaterialTextureDepth);
var
  LScaledWidth, LScaledHeight: Integer;
  LFace, LMipLevel: Integer;
  LShrunk: array[0..5] of TImagingRgbaImage;
begin
  PurgeImage;
  FFilter := AFilter;
  FAllowDownSize := AAllowDownSize;
  FDepth := ADepth;
  FTextureType := TD3TextureType.Cubic;
  // without a rendering context only the parameters are kept
  if not FConfig.IsInitialized then
    Exit;
  if not FConfig.CubeMapAvailable then
    Exit;
  if Length(AFaces) <> 6 then
    raise ED3BackendException.CreateFmt(SGlImageFaces, [Length(AFaces)]);
  for LFace := 0 to 5 do
    if Length(AFaces[LFace]) <> ASize * ASize * 4 then
      raise ED3BackendException.CreateFmt(SGlImagePixels, [Length(AFaces[LFace]), ASize, ASize]);

  FDevice.GenTextures(1, @FTexture);
  // the internal format is selected before the resampling
  FInternalFormat := FSelector.Select(AFaces, ASize, ASize, FDepth, FMonochrome);
  // don't bother with downsample for now
  LScaledWidth := ASize;
  LScaledHeight := ASize;
  FUploadWidth := LScaledWidth;
  FUploadHeight := LScaledHeight;

  Bind;
  // no other clamp mode makes sense
  FDevice.TexParameteri(GL_TEXTURE_CUBE_MAP_EXT, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
  FDevice.TexParameteri(GL_TEXTURE_CUBE_MAP_EXT, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
  SetFilter(GL_TEXTURE_CUBE_MAP_EXT);

  // upload the base level
  for LFace := 0 to 5 do
    UploadLevel(GL_TEXTURE_CUBE_MAP_POSITIVE_X_EXT + Cardinal(LFace), 0, LScaledWidth, LScaledHeight, AFaces[LFace]);

  // create and upload the mip map levels
  for LFace := 0 to 5 do
    LShrunk[LFace] := MipMap(TImagingRgbaImage.FromBytes(ASize, ASize, AFaces[LFace]), False);
  LMipLevel := 1;
  while LScaledWidth > 1 do
  begin
    for LFace := 0 to 5 do
    begin
      UploadLevel(GL_TEXTURE_CUBE_MAP_POSITIVE_X_EXT + Cardinal(LFace), LMipLevel, LScaledWidth div 2,
        LScaledHeight div 2, LShrunk[LFace].Pixels);
      if LScaledWidth > 2 then
        LShrunk[LFace] := MipMap(LShrunk[LFace], False)
      else
        LShrunk[LFace] := Default(TImagingRgbaImage);
    end;
    LScaledWidth := LScaledWidth shr 1;
    LScaledHeight := LScaledHeight shr 1;
    Inc(LMipLevel);
  end;

  // see if we messed anything up
  TD3GlErrorCheck.Check(FDevice, FLog, FSettings.IgnoreGlErrors);
end;

procedure TD3GlImage.MakeDefault;
var
  LPixels: TBytes;
  LX, LY: Integer;

  procedure SetPixel(const AX, AY: Integer; const ARed, AGreen, ABlue, AAlpha: Byte);
  var
    LAt: Integer;
  begin
    LAt := (AY * DEFAULT_SIZE + AX) * 4;
    LPixels[LAt] := ARed;
    LPixels[LAt + 1] := AGreen;
    LPixels[LAt + 2] := ABlue;
    LPixels[LAt + 3] := AAlpha;
  end;

begin
  SetLength(LPixels, DEFAULT_SIZE * DEFAULT_SIZE * 4);
  if FSettings.Developer then
  begin
    // grey center
    for LY := 0 to DEFAULT_SIZE - 1 do
      for LX := 0 to DEFAULT_SIZE - 1 do
        SetPixel(LX, LY, 32, 32, 32, 255);
    // white border
    for LX := 0 to DEFAULT_SIZE - 1 do
    begin
      SetPixel(LX, 0, 255, 255, 255, 255);
      SetPixel(0, LX, 255, 255, 255, 255);
      SetPixel(LX, DEFAULT_SIZE - 1, 255, 255, 255, 255);
      SetPixel(DEFAULT_SIZE - 1, LX, 255, 255, 255, 255);
    end;
  end
  else
    FillChar(LPixels[0], Length(LPixels), 0);
  GenerateImage(LPixels, DEFAULT_SIZE, DEFAULT_SIZE, TMaterialTextureFilter.Default, True,
    TMaterialTextureRepeat.Repeated, TMaterialTextureDepth.Default);
  FDefaulted := True;
end;

procedure TD3GlImage.CopyFramebuffer(const AX, AY, AImageWidth, AImageHeight: Integer; const AUseOversizedBuffer,
  ALowResFullscreenFx: Boolean);
var
  LImageWidth, LImageHeight: Integer;
  LPotWidth, LPotHeight: Integer;
  LJunk: TBytes;
begin
  Bind;

  LImageWidth := AImageWidth;
  LImageHeight := AImageHeight;
  if ALowResFullscreenFx then
  begin
    LImageWidth := 512;
    LImageHeight := 512;
  end;

  // if the size isn't a power of 2, the image must be increased in size
  LPotWidth := MakePowerOfTwo(LImageWidth);
  LPotHeight := MakePowerOfTwo(LImageHeight);

  GetDownsize(LImageWidth, LImageHeight);
  GetDownsize(LPotWidth, LPotHeight);

  FDevice.ReadBuffer(GL_BACK);

  // only resize if the current dimensions can't hold it at all, otherwise subview renderings could thrash this
  if (AUseOversizedBuffer and ((FUploadWidth < LPotWidth) or (FUploadHeight < LPotHeight))) or
    (not AUseOversizedBuffer and ((FUploadWidth <> LPotWidth) or (FUploadHeight <> LPotHeight))) then
  begin
    FUploadWidth := LPotWidth;
    FUploadHeight := LPotHeight;
    if (LPotWidth = LImageWidth) and (LPotHeight = LImageHeight) then
      FDevice.CopyTexImage2D(GL_TEXTURE_2D, 0, GL_RGB8, AX, AY, LImageWidth, LImageHeight, 0)
    else
    begin
      // we need to create a dummy image with power of two dimensions, then do a qglCopyTexSubImage2D of the data we
      // want (the junk is black: the green strip of the original is disabled)
      SetLength(LJunk, LPotWidth * LPotHeight * 4);
      FillChar(Pointer(LJunk)^, Length(LJunk), 0);
      FDevice.TexImage2D(GL_TEXTURE_2D, 0, GL_RGB, LPotWidth, LPotHeight, 0, GL_RGBA, GL_UNSIGNED_BYTE,
        Pointer(LJunk));
      FDevice.CopyTexSubImage2D(GL_TEXTURE_2D, 0, 0, 0, AX, AY, LImageWidth, LImageHeight);
    end;
  end
  else
    // otherwise, just subimage upload it so that drivers can tell we are going to be changing it and don't try and
    // do a texture compression or some other silliness
    FDevice.CopyTexSubImage2D(GL_TEXTURE_2D, 0, 0, 0, AX, AY, LImageWidth, LImageHeight);

  // if the image isn't a full power of two, duplicate an extra row and/or column to fix bilerps
  if LImageWidth <> LPotWidth then
    FDevice.CopyTexSubImage2D(GL_TEXTURE_2D, 0, LImageWidth, 0, AX + LImageWidth - 1, AY, 1, LImageHeight);
  if LImageHeight <> LPotHeight then
    FDevice.CopyTexSubImage2D(GL_TEXTURE_2D, 0, 0, LImageHeight, AX, AY + LImageHeight - 1, LImageWidth, 1);

  FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
  FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);

  FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
  FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
end;

procedure TD3GlImage.UploadScratch(const APixels: TBytes; const ACols, ARows: Integer);
var
  LRows: Integer;
  LFace: Integer;
  LFaceBytes: Integer;
begin
  // the original reads the pixels it is given without a size: a short buffer would be read beyond its end
  if (ACols < 1) or (ARows < 1) or (Int64(Length(APixels)) < Int64(ACols) * ARows * 4) then
    raise ED3BackendException.CreateFmt(SGlImageScratchPixels, [Length(APixels), ACols, ARows]);
  // if rows = cols * 6, assume it is a cube map animation
  if ARows = ACols * 6 then
  begin
    if FTextureType <> TD3TextureType.Cubic then
    begin
      FTextureType := TD3TextureType.Cubic;
      // for a non-sub upload
      FUploadWidth := -1;
    end;

    Bind;

    LRows := ARows div 6;
    LFaceBytes := ACols * LRows * 4;
    // if the scratchImage isn't in the format we want, specify it as a new texture
    if (ACols <> FUploadWidth) or (LRows <> FUploadHeight) then
    begin
      FUploadWidth := ACols;
      FUploadHeight := LRows;

      // upload the base level
      for LFace := 0 to 5 do
        FDevice.TexImage2D(GL_TEXTURE_CUBE_MAP_POSITIVE_X_EXT + Cardinal(LFace), 0, GL_RGB8, ACols, LRows, 0,
          GL_RGBA, GL_UNSIGNED_BYTE, @APixels[LFaceBytes * LFace]);
    end
    else
      // otherwise, just subimage upload it so that drivers can tell we are going to be changing it and don't try and
      // do a texture compression
      for LFace := 0 to 5 do
        FDevice.TexSubImage2D(GL_TEXTURE_CUBE_MAP_POSITIVE_X_EXT + Cardinal(LFace), 0, 0, 0, ACols, LRows, GL_RGBA,
          GL_UNSIGNED_BYTE, @APixels[LFaceBytes * LFace]);
    // the filters are set on the 2D target, as in the original
    FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    // no other clamp mode makes sense
    FDevice.TexParameteri(GL_TEXTURE_CUBE_MAP_EXT, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    FDevice.TexParameteri(GL_TEXTURE_CUBE_MAP_EXT, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
  end
  else
  begin
    // otherwise, it is a 2D image
    if FTextureType <> TD3TextureType.Texture2D then
    begin
      FTextureType := TD3TextureType.Texture2D;
      // for a non-sub upload
      FUploadWidth := -1;
    end;

    Bind;

    // if the scratchImage isn't in the format we want, specify it as a new texture
    if (ACols <> FUploadWidth) or (ARows <> FUploadHeight) then
    begin
      FUploadWidth := ACols;
      FUploadHeight := ARows;
      FDevice.TexImage2D(GL_TEXTURE_2D, 0, GL_RGB8, ACols, ARows, 0, GL_RGBA, GL_UNSIGNED_BYTE, Pointer(APixels));
    end
    else
      // otherwise, just subimage upload it so that drivers can tell we are going to be changing it and don't try and
      // do a texture compression
      FDevice.TexSubImage2D(GL_TEXTURE_2D, 0, 0, 0, ACols, ARows, GL_RGBA, GL_UNSIGNED_BYTE, Pointer(APixels));
    FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    // these probably should be clamp, but we have a lot of issues with editor geometry coming out with texcoords
    // slightly off one side, resulting in a smear across the entire polygon
    FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
    FDevice.TexParameterf(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
  end;
end;

function TD3GlImage.GetUploadWidth: Integer;
begin
  Result := FUploadWidth;
end;

function TD3GlImage.GetUploadHeight: Integer;
begin
  Result := FUploadHeight;
end;

end.

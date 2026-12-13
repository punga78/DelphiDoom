{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - loading an image                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.ImageLoader;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Rgba.Image, DelphiDoom.Texture.IdImage.Intf;

const
  /// <summary>The biggest side the viewer keeps: a whole level must fit in a 32 bit process</summary>
  D3_VIEW_MAX_IMAGE_SIDE = 512;

type
  /// <summary>The image of a material: the file as Doom 3 loads it (TGA), else the precompressed DDS</summary>
  TD3ViewImageLoader = class
  strict private
    FSource: IIdImageSource;
    FLoader: IIdImageLoader;
    FMaxSide: Integer;
    function TryLoadPlain(const AName: string; out AImage: TImagingRgbaImage): Boolean;
    function TryLoadDds(const AName: string; out AImage: TImagingRgbaImage): Boolean;
    function Shrink(const AImage: TImagingRgbaImage): TImagingRgbaImage;
  public
    /// <summary>EArgumentNilException when the source or the loader are nil</summary>
    constructor Create(const ASource: IIdImageSource; const ALoader: IIdImageLoader;
      const AMaxSide: Integer = D3_VIEW_MAX_IMAGE_SIDE);
    /// <summary>False when there is no image of that name or it is damaged</summary>
    function TryLoad(const AName: string; out AImage: TImagingRgbaImage): Boolean;
  end;

implementation

uses
  System.Math, DelphiDoom.Imaging.Rgba.Sampler, DelphiDoom.Texture.Types, DelphiDoom.Texture.Dds.Types,
  DelphiDoom.Texture.Dds.Reader;

constructor TD3ViewImageLoader.Create(const ASource: IIdImageSource; const ALoader: IIdImageLoader;
  const AMaxSide: Integer);
begin
  inherited Create;
  if not Assigned(ASource) then
    raise EArgumentNilException.Create('ASource');
  if not Assigned(ALoader) then
    raise EArgumentNilException.Create('ALoader');
  FSource := ASource;
  FLoader := ALoader;
  FMaxSide := Max(1, AMaxSide);
end;

function TD3ViewImageLoader.TryLoadPlain(const AName: string; out AImage: TImagingRgbaImage): Boolean;
var
  LTimestamp: Int64;
begin
  try
    Result := FLoader.Load(AName, False, AImage, LTimestamp);
  except
    on ETextureException do
    begin
      AImage := Default(TImagingRgbaImage);
      Result := False;
    end;
  end;
end;

function TD3ViewImageLoader.TryLoadDds(const AName: string; out AImage: TImagingRgbaImage): Boolean;
var
  LBytes: TBytes;
  LTimestamp: Int64;
  LDds: TDdsImage;
  LLevel: Integer;
begin
  AImage := Default(TImagingRgbaImage);
  if not FSource.ReadFile('dds/' + ChangeFileExt(AName.ToLower, '') + '.dds', LBytes, LTimestamp) then
    Exit(False);
  try
    LDds := TDdsReader.Read(LBytes);
  except
    on ETextureException do
      Exit(False);
  end;
  // the file has its own smaller copies: take the first that is small enough
  LLevel := 0;
  while (LLevel < High(LDds.Levels)) and
    (Max(LDds.Levels[LLevel].Width, LDds.Levels[LLevel].Height) > FMaxSide) do
    Inc(LLevel);
  AImage := LDds.Levels[LLevel];
  Result := True;
end;

function TD3ViewImageLoader.Shrink(const AImage: TImagingRgbaImage): TImagingRgbaImage;
var
  LWidth: Integer;
  LHeight: Integer;
begin
  LWidth := AImage.Width;
  LHeight := AImage.Height;
  while Max(LWidth, LHeight) > FMaxSide do
  begin
    LWidth := Max(1, LWidth div 2);
    LHeight := Max(1, LHeight div 2);
  end;
  if (LWidth = AImage.Width) and (LHeight = AImage.Height) then
    Result := AImage
  else
    Result := TImagingRgbaSampler.Resample(AImage, LWidth, LHeight);
end;

function TD3ViewImageLoader.TryLoad(const AName: string; out AImage: TImagingRgbaImage): Boolean;
begin
  Result := (AName <> '') and (TryLoadPlain(AName, AImage) or TryLoadDds(AName, AImage));
  if Result then
    AImage := Shrink(AImage)
  else
    AImage := Default(TImagingRgbaImage);
end;

end.

//------------------------------------------------------------------------------
//
//  DelphiDoom: Engine - an external texture as the renderers use it
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit DelphiDoom.Engine.Texture.Item;

interface

uses
  d_delphi,
  DelphiDoom.Texture.Image;

type
  TPalette = array[0..255] of integer;
  PPalette = ^TPalette;

  PTexture = ^TTexture;

  /// <summary>
  ///   An external texture (the old object of t_main): a TTextureImage of Framework\Formati\Texture with the
  ///   methods that the renderers call. The files are read by IEngineTextureFiles
  /// </summary>
  TTexture = object
  private
    FImage: TTextureImage;
  public
    /// <summary>
    ///   Creates the empty TTextureImage that this texture wraps. Textures are filled later with SetImage, usually by
    ///   the file readers of the engine.
    /// </summary>
    constructor Create;
    /// <summary>
    ///   Frees the wrapped TTextureImage and clears the reference.
    /// </summary>
    destructor Destroy;
    /// <summary>
    ///   Clears the wrapped image (pixels, palette and size) but keeps the image object so the texture can be loaded
    ///   again.
    /// </summary>
    procedure Empty;
    /// <summary>Takes the image (the texture owns it from now on); the old one is freed</summary>
    procedure SetImage(const AImage: TTextureImage);
    /// <summary>
    ///   Returns the pointer to the pixel data of the image, as the renderers read it directly.
    /// </summary>
    function GetImage: pointer;
    /// <summary>
    ///   Returns a pointer to the 256 entry palette of the image, as stored in the file.
    /// </summary>
    function GetPalette: PPalette;
    /// <summary>
    ///   Returns a pointer to the palette after the transformations the image applied (for example color conversion),
    ///   as used when drawing.
    /// </summary>
    function GetTransformedPalette: PPalette;
    /// <summary>
    ///   Returns the width of the image in pixels.
    /// </summary>
    function GetWidth: integer;
    /// <summary>
    ///   Returns the height of the image in pixels.
    /// </summary>
    function GetHeight: integer;
    /// <summary>
    ///   Tells whether the image is paletted (indexed colors) rather than direct color.
    /// </summary>
    function HasPalette: boolean;
    /// <summary>
    ///   Copies the column ACol of the image, converted to 32 bit pixels, into ADest, which must hold ASize bytes.
    /// </summary>
    procedure GetColumn32(ACol: integer; ASize: integer; ADest: pointer);
    /// <summary>
    ///   Writes the 32 bit pixels of AData into the column ACol of the image.
    /// </summary>
    procedure SetColumn32(ACol: integer; AData: PLongWordArray);
    /// <summary>
    ///   Copies the column ACol into ADest (ASize bytes) as 32 bit pixels using the palette; APalColor is the color
    ///   passed to the image for the transparent entry. Returns the image answer, False when it could not be done.
    /// </summary>
    function GetPalettedColumn32(ACol: integer; ASize: integer; ADest: pointer; APalColor: Cardinal): boolean;
    /// <summary>
    ///   Copies the row ARow of the image, converted to 32 bit pixels, into ADest, which must hold ASize bytes.
    /// </summary>
    procedure GetRow32(ARow: integer; ASize: integer; ADest: pointer);
    /// <summary>
    ///   Writes the 32 bit pixels of AData into the row ARow of the image.
    /// </summary>
    procedure SetRow32(ARow: integer; AData: PLongWordArray);
    /// <summary>
    ///   Copies the row ARow into ADest (ASize bytes) as 32 bit pixels using the palette; APalColor is the color
    ///   passed to the image for the transparent entry. Returns the image answer, False when it could not be done.
    /// </summary>
    function GetPalettedRow32(ARow: integer; ASize: integer; ADest: pointer; APalColor: Cardinal): boolean;
    /// <summary>
    ///   Resamples the image to AWidth by AHeight pixels.
    /// </summary>
    procedure ScaleTo(AWidth, AHeight: word);
    /// <summary>
    ///   Sets the width of the image to AValue pixels, delegating to the image.
    /// </summary>
    procedure SetWidth(AValue: word);
    /// <summary>
    ///   Sets the height of the image to AValue pixels, delegating to the image.
    /// </summary>
    procedure SetHeight(AValue: word);
    /// <summary>
    ///   Sets the number of bytes per pixel of the image (for example 1 for paletted, 3 or 4 for direct color),
    ///   delegating to the image.
    /// </summary>
    procedure SetBytesPerPixel(AValue: word);
    /// <summary>
    ///   Swaps the red and blue components of every pixel of the image, to convert between RGB and BGR order.
    /// </summary>
    procedure SwapRGB;
    /// <summary>
    ///   Sets the alpha channel of every pixel of the image to AValue, through TTextureAlpha.
    /// </summary>
    procedure SetAlphaChannel(AValue: byte);
    /// <summary>
    ///   Sets the default alpha channel of the image (the one TTextureAlpha uses when the file gives none).
    /// </summary>
    procedure SetDefaultAlphaChannel;
    /// <summary>
    ///   Makes the whole image opaque, removing any transparency, through TTextureAlpha.
    /// </summary>
    procedure RemoveTransparency;
    /// <summary>
    ///   Tells whether the image got its alpha channel from an external source (such as a separate file) instead of
    ///   the pixel format.
    /// </summary>
    function ExternalAlphaPresent: boolean;
    /// <summary>
    ///   Converts the image to 32 bit pixels in place.
    /// </summary>
    procedure ConvertTo32bit;
    /// <summary>
    ///   Converts the image to gray scale in place.
    /// </summary>
    procedure ConvertToGrayScale;
    /// <summary>
    ///   Returns the number of bytes per pixel of the image.
    /// </summary>
    function GetBytesPerPixel: word;
    /// <summary>
    ///   Sets the palette color of the image to AColor, which the image uses as the color to treat specially when
    ///   converting paletted pixels.
    /// </summary>
    procedure SetPalColor(AColor: Cardinal);
    /// <summary>
    ///   Adjusts the transparency of a 32 bit image for drawing, through TTextureAlpha.AdjustTransparency.
    /// </summary>
    procedure Adjust32bitTransparency;
    /// <summary>
    ///   Flips the image horizontally, delegating to the image.
    /// </summary>
    procedure Mirror;
    /// <summary>
    ///   Returns the left offset of the image, the patch style offset used to place a sprite or patch.
    /// </summary>
    function GetLeftOffset: integer;
    /// <summary>
    ///   Stores AOffs as the left offset of the image.
    /// </summary>
    procedure SetLeftOffset(const AOffs: integer);
    /// <summary>
    ///   Returns the top offset of the image, the patch style offset used to place a sprite or patch.
    /// </summary>
    function GetTopOffset: integer;
    /// <summary>
    ///   Stores AOffs as the top offset of the image.
    /// </summary>
    procedure SetTopOffset(const AOffs: integer);
    /// <summary>
    ///   Tells whether the image carries left and top offsets, for example from a PNG offset chunk.
    /// </summary>
    function GetHasOffsets: boolean;
    /// <summary>
    ///   Property giving the left offset of the image; reads and writes through GetLeftOffset and SetLeftOffset.
    /// </summary>
    property LeftOffset: integer read GetLeftOffset write SetLeftOffset;
    /// <summary>
    ///   Property giving the top offset of the image; reads and writes through GetTopOffset and SetTopOffset.
    /// </summary>
    property TopOffset: integer read GetTopOffset write SetTopOffset;
    /// <summary>
    ///   Read only property telling whether the image has offsets; reads GetHasOffsets.
    /// </summary>
    property HasOffsets: boolean read GetHasOffsets;
  end;

implementation

uses
  DelphiDoom.Texture.Alpha;
//==============================================================================
//
// TTexture.Create
//
//==============================================================================
constructor TTexture.Create;
begin
  FImage := TTextureImage.Create;
end;

//==============================================================================
//
// TTexture.Destroy
//
//==============================================================================
destructor TTexture.Destroy;
begin
  FImage.Free;
  FImage := nil;
end;

//==============================================================================
//
// TTexture.Empty
//
//==============================================================================
procedure TTexture.Empty;
begin
  FImage.Clear;
end;

//==============================================================================
//
// TTexture.SetImage
//
//==============================================================================
procedure TTexture.SetImage(const AImage: TTextureImage);
begin
  if AImage <> FImage then
  begin
    FImage.Free;
    FImage := AImage;
  end;
end;

//==============================================================================
//
// TTexture.GetImage
//
//==============================================================================
function TTexture.GetImage: pointer;
begin
  result := FImage.PixelsPointer;
end;

//==============================================================================
//
// TTexture.GetPalette
//
//==============================================================================
function TTexture.GetPalette: PPalette;
begin
  result := PPalette(FImage.PalettePointer);
end;

//==============================================================================
//
// TTexture.GetTransformedPalette
//
//==============================================================================
function TTexture.GetTransformedPalette: PPalette;
begin
  result := PPalette(FImage.TransformedPalettePointer);
end;

//==============================================================================
//
// TTexture.GetWidth
//
//==============================================================================
function TTexture.GetWidth: integer;
begin
  result := FImage.Width;
end;

//==============================================================================
//
// TTexture.GetHeight
//
//==============================================================================
function TTexture.GetHeight: integer;
begin
  result := FImage.Height;
end;

//==============================================================================
//
// TTexture.HasPalette
//
//==============================================================================
function TTexture.HasPalette: boolean;
begin
  result := FImage.HasPalette;
end;

//==============================================================================
//
// TTexture.GetColumn32
//
//==============================================================================
procedure TTexture.GetColumn32(ACol: integer; ASize: integer; ADest: pointer);
begin
  FImage.GetColumn32(ACol, ASize, ADest);
end;

//==============================================================================
//
// TTexture.SetColumn32
//
//==============================================================================
procedure TTexture.SetColumn32(ACol: integer; AData: PLongWordArray);
begin
  FImage.SetColumn32(ACol, PCardinal(AData));
end;

//==============================================================================
//
// TTexture.GetPalettedColumn32
//
//==============================================================================
function TTexture.GetPalettedColumn32(ACol: integer; ASize: integer; ADest: pointer; APalColor: Cardinal): boolean;
begin
  result := FImage.GetPalettedColumn32(ACol, ASize, ADest, APalColor);
end;

//==============================================================================
//
// TTexture.GetRow32
//
//==============================================================================
procedure TTexture.GetRow32(ARow: integer; ASize: integer; ADest: pointer);
begin
  FImage.GetRow32(ARow, ASize, ADest);
end;

//==============================================================================
//
// TTexture.SetRow32
//
//==============================================================================
procedure TTexture.SetRow32(ARow: integer; AData: PLongWordArray);
begin
  FImage.SetRow32(ARow, PCardinal(AData));
end;

//==============================================================================
//
// TTexture.GetPalettedRow32
//
//==============================================================================
function TTexture.GetPalettedRow32(ARow: integer; ASize: integer; ADest: pointer; APalColor: Cardinal): boolean;
begin
  result := FImage.GetPalettedRow32(ARow, ASize, ADest, APalColor);
end;

//==============================================================================
//
// TTexture.ScaleTo
//
//==============================================================================
procedure TTexture.ScaleTo(AWidth, AHeight: word);
begin
  FImage.ScaleTo(AWidth, AHeight);
end;

//==============================================================================
//
// TTexture.SetWidth
//
//==============================================================================
procedure TTexture.SetWidth(AValue: word);
begin
  FImage.SetWidth(AValue);
end;

//==============================================================================
//
// TTexture.SetHeight
//
//==============================================================================
procedure TTexture.SetHeight(AValue: word);
begin
  FImage.SetHeight(AValue);
end;

//==============================================================================
//
// TTexture.SetBytesPerPixel
//
//==============================================================================
procedure TTexture.SetBytesPerPixel(AValue: word);
begin
  FImage.SetBytesPerPixel(AValue);
end;

//==============================================================================
//
// TTexture.SwapRGB
//
//==============================================================================
procedure TTexture.SwapRGB;
begin
  FImage.SwapRGB;
end;

//==============================================================================
//
// TTexture.SetAlphaChannel
//
//==============================================================================
procedure TTexture.SetAlphaChannel(AValue: byte);
begin
  TTextureAlpha.SetChannel(FImage, AValue);
end;

//==============================================================================
//
// TTexture.SetDefaultAlphaChannel
//
//==============================================================================
procedure TTexture.SetDefaultAlphaChannel;
begin
  TTextureAlpha.SetDefaultChannel(FImage);
end;

//==============================================================================
//
// TTexture.RemoveTransparency
//
//==============================================================================
procedure TTexture.RemoveTransparency;
begin
  TTextureAlpha.RemoveTransparency(FImage);
end;

//==============================================================================
//
// TTexture.ExternalAlphaPresent
//
//==============================================================================
function TTexture.ExternalAlphaPresent: boolean;
begin
  result := FImage.ExternalAlphaPresent;
end;

//==============================================================================
//
// TTexture.ConvertTo32bit
//
//==============================================================================
procedure TTexture.ConvertTo32bit;
begin
  FImage.ConvertTo32bit;
end;

//==============================================================================
//
// TTexture.ConvertToGrayScale
//
//==============================================================================
procedure TTexture.ConvertToGrayScale;
begin
  FImage.ConvertToGrayScale;
end;

//==============================================================================
//
// TTexture.GetBytesPerPixel
//
//==============================================================================
function TTexture.GetBytesPerPixel: word;
begin
  result := FImage.BytesPerPixel;
end;

//==============================================================================
//
// TTexture.SetPalColor
//
//==============================================================================
procedure TTexture.SetPalColor(AColor: Cardinal);
begin
  FImage.SetPaletteColor(AColor);
end;

//==============================================================================
// TTexture.Adjust32bitTransparency
//
// JVAL: Adjust custom transparent color
//
//==============================================================================
procedure TTexture.Adjust32bitTransparency;
begin
  TTextureAlpha.AdjustTransparency(FImage);
end;

//==============================================================================
//
// TTexture.Mirror
//
//==============================================================================
procedure TTexture.Mirror;
begin
  FImage.Mirror;
end;

//==============================================================================
//
// TTexture.GetLeftOffset
//
//==============================================================================
function TTexture.GetLeftOffset: integer;
begin
  result := FImage.LeftOffset;
end;

//==============================================================================
//
// TTexture.SetLeftOffset
//
//==============================================================================
procedure TTexture.SetLeftOffset(const AOffs: integer);
begin
  FImage.LeftOffset := AOffs;
end;

//==============================================================================
//
// TTexture.GetTopOffset
//
//==============================================================================
function TTexture.GetTopOffset: integer;
begin
  result := FImage.TopOffset;
end;

//==============================================================================
//
// TTexture.SetTopOffset
//
//==============================================================================
procedure TTexture.SetTopOffset(const AOffs: integer);
begin
  FImage.TopOffset := AOffs;
end;

//==============================================================================
//
// TTexture.GetHasOffsets
//
//==============================================================================
function TTexture.GetHasOffsets: boolean;
begin
  result := FImage.HasOffsets;
end;

end.

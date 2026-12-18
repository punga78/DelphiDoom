{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the stack of the render crops             }
{                                                                              }
{  Port of idRenderSystemLocal::RenderViewToViewport, CropRenderSize, UnCrop   }
{  and RoundDownToPowerOfTwo (RenderSystem.cpp) of the Doom 3 GPL Source Code, }
{  without the window: its size is given. Copyright (C) 1999-2011 id Software  }
{  LLC, a ZeniMax Media company. This unit is derived from the Doom 3 GPL      }
{  source code and is therefore available under the GNU General Public         }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.RenderCrops;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.ScreenRect;

const
  /// <summary>The virtual screen of the render views (SCREEN_WIDTH, SCREEN_HEIGHT)</summary>
  D3_SCREEN_WIDTH = 640;
  D3_SCREEN_HEIGHT = 480;
  /// <summary>The crops that can be pushed on the whole window (MAX_RENDER_CROPS)</summary>
  D3_MAX_RENDER_CROPS = 8;

type
  /// <summary>
  ///   The render crops of the renderer (renderCrops, currentRenderCrop): the first is the whole window; a subview
  ///   that renders to the image of a stage pushes a crop of the size of the image, scaled to the pixels of the crop
  ///   it is in, rounded down to a power of two and halved until it fits the window, and pops it when done.
  ///   <para>Headless: the window is the viewport of the main view (glConfig.vidWidth, vidHeight); the original does
  ///   nothing without OpenGL, here the sizes are computed all the same. Eight crops can be pushed and the ninth is
  ///   an error, as in the original (whose array has room for the window and seven: it writes the eighth past its
  ///   end; here the array has room for it).</para>
  /// </summary>
  TD3RenderCrops = class
  strict private
    type
      TCrop = record
        X, Y, Width, Height: Integer;
      end;
  strict private
    FCrops: array[0..D3_MAX_RENDER_CROPS] of TCrop;
    FCurrent: Integer;
    FWindowWidth: Integer;
    FWindowHeight: Integer;
    class function RoundDownToPowerOfTwo(const AValue: Integer): Integer; static;
  public
    /// <summary>Only the whole window, of that size in pixels</summary>
    procedure Reset(const AWindowWidth, AWindowHeight: Integer);
    /// <summary>
    ///   RenderViewToViewport: a rectangle of the virtual screen (x, y, width, height of 640x480) in the pixels of
    ///   the current crop, OpenGL style (0 at the bottom)
    /// </summary>
    function RenderViewToViewport(const AX, AY, AWidth, AHeight: Integer): TD3ScreenRect;
    /// <summary>CropRenderSize( width, height, true ): a crop for an image of that size (an error past the limit)</summary>
    procedure Push(const AWidth, AHeight: Integer);
    /// <summary>UnCrop (an error with only the window)</summary>
    procedure Pop;
    /// <summary>The viewport of a render view of the whole virtual screen in the current crop</summary>
    function FullViewport: TD3ScreenRect;
    /// <summary>currentRenderCrop: 0 is the window</summary>
    property Current: Integer read FCurrent;
  end;

implementation

uses
  System.Math, DelphiDoom.D3Render.Types;

const
  SBadSizes = 'CropRenderSize: bad sizes';
  STooManyCrops = 'idRenderSystemLocal::CropRenderSize: currentRenderCrop == MAX_RENDER_CROPS';
  SUncropped = 'idRenderSystemLocal::UnCrop: currentRenderCrop < 1';

{ TD3RenderCrops }

procedure TD3RenderCrops.Reset(const AWindowWidth, AWindowHeight: Integer);
begin
  FWindowWidth := AWindowWidth;
  FWindowHeight := AWindowHeight;
  FCurrent := 0;
  FCrops[0].X := 0;
  FCrops[0].Y := 0;
  FCrops[0].Width := AWindowWidth;
  FCrops[0].Height := AWindowHeight;
end;

class function TD3RenderCrops.RoundDownToPowerOfTwo(const AValue: Integer): Integer;
var
  LBit: Integer;
begin
  for LBit := 0 to 19 do
  begin
    if (1 shl LBit) = AValue then
      Exit(AValue);
    if (1 shl LBit) > AValue then
      Exit(1 shl (LBit - 1));
  end;
  Result := 1 shl 20;
end;

function TD3RenderCrops.RenderViewToViewport(const AX, AY, AWidth, AHeight: Integer): TD3ScreenRect;
var
  LCrop: TCrop;
  LWidthRatio, LHeightRatio: Single;
begin
  LCrop := FCrops[FCurrent];
  LWidthRatio := LCrop.Width / D3_SCREEN_WIDTH;
  LHeightRatio := LCrop.Height / D3_SCREEN_HEIGHT;
  // idMath::Ftoi truncates
  Result.X1 := Trunc(LCrop.X + AX * LWidthRatio);
  Result.X2 := Trunc(LCrop.X + Floor((AX + AWidth) * LWidthRatio + Single(0.5)) - 1);
  Result.Y1 := Trunc((LCrop.Y + LCrop.Height) - Floor((AY + AHeight) * LHeightRatio + Single(0.5)));
  Result.Y2 := Trunc((LCrop.Y + LCrop.Height) - Floor(AY * LHeightRatio + Single(0.5)) - 1);
end;

procedure TD3RenderCrops.Push(const AWidth, AHeight: Integer);
var
  LRect: TD3ScreenRect;
  LWidth, LHeight: Integer;
begin
  if (AWidth < 1) or (AHeight < 1) then
    raise ED3RenderException.Create(SBadSizes);
  // convert from virtual SCREEN_WIDTH/SCREEN_HEIGHT coordinates to physical pixels
  LRect := RenderViewToViewport(0, 0, AWidth, AHeight);
  LWidth := LRect.X2 - LRect.X1 + 1;
  LHeight := LRect.Y2 - LRect.Y1 + 1;
  // a crop of less than a pixel: the original takes 1 shl -1 (undefined)
  if (LWidth < 1) or (LHeight < 1) then
    raise ED3RenderException.Create(SBadSizes);
  // drop to next lower power of two after scaling to physical pixels
  LWidth := RoundDownToPowerOfTwo(LWidth);
  LHeight := RoundDownToPowerOfTwo(LHeight);
  while LWidth > FWindowWidth do
    LWidth := LWidth shr 1;
  while LHeight > FWindowHeight do
    LHeight := LHeight shr 1;
  if FCurrent = D3_MAX_RENDER_CROPS then
    raise ED3RenderException.Create(STooManyCrops);
  Inc(FCurrent);
  FCrops[FCurrent].X := 0;
  FCrops[FCurrent].Y := 0;
  FCrops[FCurrent].Width := LWidth;
  FCrops[FCurrent].Height := LHeight;
end;

procedure TD3RenderCrops.Pop;
begin
  if FCurrent < 1 then
    raise ED3RenderException.Create(SUncropped);
  Dec(FCurrent);
end;

function TD3RenderCrops.FullViewport: TD3ScreenRect;
begin
  Result := RenderViewToViewport(0, 0, D3_SCREEN_WIDTH, D3_SCREEN_HEIGHT);
end;

end.

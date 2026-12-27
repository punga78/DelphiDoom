{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the screenshot of a save on the backend of     }
{  the map                                                                     }
{                                                                              }
{  Port of Doom 3 (id Software): framework\Session.cpp (the screenshot of      }
{  idSessionLocal::SaveGame: CropRenderSize( 320, 240, false ), game->Draw,    }
{  CaptureRenderToFile, UnCrop) and renderer\RenderSystem.cpp (the size of     }
{  CropRenderSize).                                                            }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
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
unit DelphiDoom.Doom3.MapScreenshot;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Doom3.SaveScreenshot.Intf, DelphiDoom.Doom3.MapBackend;

type
  /// <summary>What runs the capture: the program may wrap it (the frame of the recorder); nil runs it as it is</summary>
  TD3ScreenshotFrame = reference to procedure(const ACapture: TProc);

  /// <summary>
  ///   <c>ID3SaveScreenshot</c> of -record and -glwindow: the view of the player drawn by the backend of the map in
  ///   the crop of 320 x 240 of the virtual screen (in the pixels of the window of the start, glConfig.vidWidth and
  ///   vidHeight), read back from the back buffer before any swap, and written as R_WriteTGA does (rows from the
  ///   bottom, the flip bit off). A map that has no backend yet gets it first (the original always has a renderer).
  ///   The guis are not drawn (the backend draws none): the HUD of game->Draw is not in the picture. The map
  ///   backend is not owned and must outlive this object.
  /// </summary>
  TD3MapScreenshot = class(TInterfacedObject, ID3SaveScreenshot)
  strict private
    FMapBackend: TD3MapBackend;
    FVidWidth: Integer;
    FVidHeight: Integer;
    FFrame: TFunc<Integer>;
    FWrap: TD3ScreenshotFrame;
    FCaptures: Integer;
  public
    const
      /// <summary>The size of the screenshot on the virtual screen of 640 x 480</summary>
      SCREENSHOT_WIDTH = 320;
      /// <summary>The size of the screenshot on the virtual screen of 640 x 480</summary>
      SCREENSHOT_HEIGHT = 240;
    /// <summary>
    ///   Over the backend of the maps, with the size of the window when the renderer started and the frame the
    ///   backend is told (RC_SET_BUFFER); <c>AWrap</c> may be nil. EArgumentNilException for a nil backend or frame
    /// </summary>
    constructor Create(const AMapBackend: TD3MapBackend; const AVidWidth, AVidHeight: Integer;
      const AFrame: TFunc<Integer>; const AWrap: TD3ScreenshotFrame);
    /// <summary>
    ///   CropRenderSize( 320, 240, false ) on a window of that size: the crop in the pixels of the window, halved
    ///   until it fits. ED3BackendException for a window that has no pixel for it (CropRenderSize: bad sizes)
    /// </summary>
    class procedure CropSize(const AVidWidth, AVidHeight: Integer; out AWidth, AHeight: Integer); static;
    /// <summary>The TGA of the view of the player; false without a map in game</summary>
    function Capture(out ATga: TBytes): Boolean;
    /// <summary>The screenshots taken</summary>
    property Captures: Integer read FCaptures;
  end;

implementation

uses
  DelphiDoom.D3Render.ScreenRect, DelphiDoom.D3Render.RenderCrops, DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Renderer.Types, DelphiDoom.D3Backend.TgaFile;

const
  SBadSizes = 'CropRenderSize: bad sizes';

constructor TD3MapScreenshot.Create(const AMapBackend: TD3MapBackend; const AVidWidth, AVidHeight: Integer;
  const AFrame: TFunc<Integer>; const AWrap: TD3ScreenshotFrame);
begin
  inherited Create;
  if not Assigned(AMapBackend) then
    raise EArgumentNilException.Create('AMapBackend');
  if not Assigned(AFrame) then
    raise EArgumentNilException.Create('AFrame');
  FMapBackend := AMapBackend;
  FVidWidth := AVidWidth;
  FVidHeight := AVidHeight;
  FFrame := AFrame;
  FWrap := AWrap;
end;

class procedure TD3MapScreenshot.CropSize(const AVidWidth, AVidHeight: Integer; out AWidth, AHeight: Integer);
var
  LCrops: TD3RenderCrops;
  LRect: TD3ScreenRect;
begin
  LCrops := TD3RenderCrops.Create;
  try
    LCrops.Reset(AVidWidth, AVidHeight);
    // convert from virtual SCREEN_WIDTH/SCREEN_HEIGHT coordinates to physical OpenGL pixels
    LRect := LCrops.RenderViewToViewport(0, 0, SCREENSHOT_WIDTH, SCREENSHOT_HEIGHT);
  finally
    LCrops.Free;
  end;
  AWidth := LRect.X2 - LRect.X1 + 1;
  AHeight := LRect.Y2 - LRect.Y1 + 1;
  // not makePowerOfTwo; a crop of no pixel would never end below (the original halves forever)
  if (AWidth < 1) or (AHeight < 1) then
    raise ED3BackendException.Create(SBadSizes);
  while AWidth > AVidWidth do
    AWidth := AWidth shr 1;
  while AHeight > AVidHeight do
    AHeight := AHeight shr 1;
end;

function TD3MapScreenshot.Capture(out ATga: TBytes): Boolean;
var
  LTga: TBytes;
  LCapture: TProc;
begin
  ATga := nil;
  LTga := nil;
  LCapture :=
    procedure
    var
      LWidth, LHeight: Integer;
      LStats: TD3BackendFrameStats;
    begin
      if FMapBackend.NeedsPreparation then
        FMapBackend.Prepare;
      if not Assigned(FMapBackend.Backend) then
        Exit;
      CropSize(FVidWidth, FVidHeight, LWidth, LHeight);
      LTga := TD3TgaFile.Encode(FMapBackend.Backend.CapturePlayerFrame(LWidth, LHeight, FFrame(), LStats), LWidth,
        LHeight, True);
    end;
  if Assigned(FWrap) then
    FWrap(LCapture)
  else
    LCapture();
  Result := Assigned(LTga);
  if Result then
  begin
    ATga := LTga;
    Inc(FCaptures);
  end;
end;

end.

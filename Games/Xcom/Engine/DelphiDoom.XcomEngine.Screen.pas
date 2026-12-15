{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - Screen of OpenXcom (the picture of the    }
{  game, its scaling to the window and the palette of the display) Derived     }
{  from OpenXcom (the OpenXcom Developers), available under the GNU General    }
{  Public License, version 3 or (at your option) any later version; see        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomEngine.Screen;

interface

uses
  System.SysUtils, System.Math, DelphiDoom.Xcom.Types, DelphiDoom.XcomSurface.Surface,
  DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Intf, DelphiDoom.XcomEngine.Options,
  DelphiDoom.XcomEngine.Action, DelphiDoom.XcomEngine.TrueColor.Intf;

const
  XCOM_ORIGINAL_WIDTH = 320;
  XCOM_ORIGINAL_HEIGHT = 200;

type
  /// <summary>ScaleType of the options: the size of the game picture as a function of the original and the window</summary>
  TXcomScaleType = (stOriginal, st15x, st2x, stScreenDiv3, stScreenDiv2, stScreen);

  /// <summary>
  ///   The picture where every state draws (the base surface, 8 bits with a palette) and how it goes to the window:
  ///   scaled by the nearest pixel (Zoom::_zoomSurfaceY, the software scaler without filters) with black bands when
  ///   the aspect ratio is kept. The software filters (HQX, xBRZ, Scale2x) are not ported. With Options::useOpenGL
  ///   a device that is an IXcomFilteredDisplay receives the base surface and scales it itself (the OpenGL class of
  ///   the C++); the scaled picture is made all the same, for DisplayPixels. The palette is deferred as in the
  ///   C++: it reaches the display with the next flip. A screen that is given an IXcomFrameComposer (issue 183)
  ///   flips through it: the composer makes the frame of colors and shows it, and the path above is what is left
  ///   when there is none or when it cannot
  /// </summary>
  TXcomScreen = class
  strict private
    FOptions: TXcomOptions;
    FDevice: IXcomVideoDevice;
    FFiltered: IXcomFilteredDisplay;
    FComposer: IXcomFrameComposer;
    FComposerSource: TXcomFrameComposerSource;
    FSurface: TXcomSurface;
    FDisplay: TBytes;
    FDisplayWidth: Integer;
    FDisplayHeight: Integer;
    FBaseWidth: Integer;
    FBaseHeight: Integer;
    FScaleX: Double;
    FScaleY: Double;
    FTopBlackBand: Integer;
    FBottomBlackBand: Integer;
    FLeftBlackBand: Integer;
    FRightBlackBand: Integer;
    FCursorTopBlackBand: Integer;
    FCursorLeftBlackBand: Integer;
    FDeferredPalette: TXcomColors;
    FScreenshotRequested: Boolean;
    /// <summary>The composer showed the last frame: the scaled indexes are made when DisplayPixels is asked</summary>
    FDisplayStale: Boolean;
    procedure Zoom(ADestWidth, ADestHeight, ALeft, ATop: Integer);
    procedure GiveDisplayFilter;
    procedure TakeDisplayFilter;
    procedure GiveGeometry;
  public
    /// <summary>The screen of the game on a video device</summary>
    /// <param name="AComposer">Makes and shows the frames in true color; nil: the 8 bit path of OpenXcom</param>
    constructor Create(AOptions: TXcomOptions; const ADevice: IXcomVideoDevice;
      const AComposer: IXcomFrameComposer = nil);
    destructor Destroy; override;
    /// <summary>Screen::getSurface: the base surface the states blit on</summary>
    function GetSurface: TXcomSurface;
    /// <summary>Screen::handle: the screenshot key; returns true when the key asks for one (see TakeScreenshotRequest)</summary>
    procedure Handle(AAction: TXcomAction);
    /// <summary>True once after a screenshot key was seen; the caller saves the picture with DisplayPixels</summary>
    function TakeScreenshotRequest: Boolean;
    /// <summary>Screen::flip: scales the base surface to the display and shows it</summary>
    procedure Flip;
    /// <summary>Screen::clear</summary>
    procedure Clear;
    /// <summary>Screen::setPalette: the colors go to the base surface and, with the next flip, to the display</summary>
    procedure SetPalette(AColors: PXcomColor; AFirst: Integer = 0; ACount: Integer = 256);
    /// <summary>The palette of the display as the next flip gives it</summary>
    function Palette: PXcomColors;
    /// <summary>The width of the display</summary>
    function Width: Integer;
    /// <summary>The height of the display</summary>
    function Height: Integer;
    /// <summary>Screen::resetDisplay: the display and the base surface take the sizes of the options</summary>
    procedure ResetDisplay(AResetVideo: Boolean = True);
    /// <summary>Screen::getXScale</summary>
    function XScale: Double;
    /// <summary>Screen::getYScale</summary>
    function YScale: Double;
    /// <summary>Screen::getCursorTopBlackBand</summary>
    function CursorTopBlackBand: Integer;
    /// <summary>Screen::getCursorLeftBlackBand</summary>
    function CursorLeftBlackBand: Integer;
    /// <summary>Screen::getDX: the shift to center an original size (320 x 200) screen in the base surface</summary>
    function DX: Integer;
    /// <summary>Screen::getDY: the vertical shift, as DX</summary>
    function DY: Integer;
    /// <summary>The last flipped picture: Width x Height indexed pixels of the display (what screenshot saves)</summary>
    function DisplayPixels: TBytes;
    /// <summary>
    ///   Where a widget leaves a finer drawing of itself for the frame in true color; nil when the screen has no
    ///   composer (a widget then draws only on the game picture)
    /// </summary>
    function DetailLayers: IXcomDetailLayers;
    /// <summary>
    ///   The picture the last flip showed as colors, for the screenshot key: the frame of the composer when it
    ///   showed it (with the finer drawings and the true color texts), else the indexes of the display with the
    ///   palette. Before the first flip it is a black picture
    /// </summary>
    function Snapshot(out APixels: TXcomTrueColorPixels; out AWidth, AHeight: Integer): Boolean;
    /// <summary>
    ///   Where a widget leaves the colors of its pixels that are blends (smoke over what is behind it); nil when
    ///   the screen has no composer or the composer has no such thing
    /// </summary>
    function BlendLayers: IXcomBlendLayers;
    /// <summary>
    ///   Where a widget asks for smooth edges when its pixels are enlarged; nil when the screen has no composer or
    ///   the composer has no such thing
    /// </summary>
    function SmoothLayers: IXcomSmoothLayers;
    /// <summary>
    ///   Where a widget leaves a veil of colors to be laid over the finished frame (issue 212); nil when the screen
    ///   has no composer or the composer has no such thing
    /// </summary>
    function TintLayers: IXcomTintLayers;
    /// <summary>
    ///   Asked for the composer at every ResetDisplay from when it is given (the options are confirmed with one):
    ///   without a source the screen keeps the composer of its constructor
    /// </summary>
    property ComposerSource: TXcomFrameComposerSource read FComposerSource write FComposerSource;
    /// <summary>Screen::updateScale: the size of the game picture for a scale type</summary>
    class procedure UpdateScale(AOptions: TXcomOptions; AType: Integer; var AWidth, AHeight: Integer;
      AChange: Boolean); static;
  end;

implementation

constructor TXcomScreen.Create(AOptions: TXcomOptions; const ADevice: IXcomVideoDevice;
  const AComposer: IXcomFrameComposer);
begin
  inherited Create;
  FOptions := AOptions;
  FDevice := ADevice;
  FComposer := AComposer;
  Supports(FDevice, IXcomFilteredDisplay, FFiltered);
  FBaseWidth := XCOM_ORIGINAL_WIDTH;
  FBaseHeight := XCOM_ORIGINAL_HEIGHT;
  FScaleX := 1.0;
  FScaleY := 1.0;
  ResetDisplay;
end;

destructor TXcomScreen.Destroy;
begin
  FSurface.Free;
  inherited Destroy;
end;

function TXcomScreen.GetSurface: TXcomSurface;
begin
  Result := FSurface;
end;

procedure TXcomScreen.Handle(AAction: TXcomAction);
begin
  if (AAction.Details^.Kind = ekKeyDown) and (AAction.Details^.Key = FOptions.KeyScreenshot) then
    FScreenshotRequested := True;
end;

function TXcomScreen.TakeScreenshotRequest: Boolean;
begin
  Result := FScreenshotRequested;
  FScreenshotRequested := False;
end;

procedure TXcomScreen.Zoom(ADestWidth, ADestHeight, ALeft, ATop: Integer);
var
  LStepX: TArray<Integer>;
  LStepY: TArray<Integer>;
  LCounter: Integer;
  LX: Integer;
  LY: Integer;
  LSourceRow: Integer;
  LSourceColumn: Integer;
  LSource: TBytes;
  LSourceWidth: Integer;
  LSourceHeight: Integer;
begin
  // Zoom::_zoomSurfaceY: the source index advances by a precomputed step after every destination pixel
  LSource := FSurface.Pixels;
  LSourceWidth := FSurface.Width;
  LSourceHeight := FSurface.Height;
  SetLength(LStepX, ADestWidth);
  SetLength(LStepY, ADestHeight);
  LCounter := 0;
  for LX := 0 to ADestWidth - 1 do
  begin
    Inc(LCounter, LSourceWidth);
    LStepX[LX] := 0;
    while LCounter >= ADestWidth do
    begin
      Dec(LCounter, ADestWidth);
      Inc(LStepX[LX]);
    end;
  end;
  LCounter := 0;
  for LY := 0 to ADestHeight - 1 do
  begin
    Inc(LCounter, LSourceHeight);
    LStepY[LY] := 0;
    while LCounter >= ADestHeight do
    begin
      Dec(LCounter, ADestHeight);
      Inc(LStepY[LY]);
    end;
  end;
  LSourceRow := 0;
  for LY := 0 to ADestHeight - 1 do
  begin
    LSourceColumn := 0;
    for LX := 0 to ADestWidth - 1 do
    begin
      FDisplay[(ATop + LY) * FDisplayWidth + ALeft + LX] := LSource[LSourceRow * LSourceWidth + LSourceColumn];
      Inc(LSourceColumn, LStepX[LX]);
    end;
    Inc(LSourceRow, LStepY[LY]);
  end;
end;

procedure TXcomScreen.GiveDisplayFilter;
var
  LFilter: TXcomDisplayFilter;
begin
  if not Assigned(FFiltered) then
    Exit;
  LFilter.UseOpenGL := FOptions.UseOpenGL;
  LFilter.Shader := FOptions.UseOpenGLShader;
  LFilter.Smoothing := FOptions.GetBool('useOpenGLSmoothing');
  LFilter.VSync := FOptions.GetBool('vSyncForOpenGL');
  FFiltered.SetDisplayFilter(LFilter);
end;

procedure TXcomScreen.TakeDisplayFilter;
var
  LFilter: TXcomDisplayFilter;
begin
  // Screen::resetDisplay: a display that cannot be made with OpenGL is made without it and the option is turned
  // off; a shader that cannot be used is forgotten
  if not (Assigned(FFiltered) and FOptions.UseOpenGL) then
    Exit;
  LFilter := FFiltered.DisplayFilter;
  if not LFilter.UseOpenGL then
    FOptions.UseOpenGL := False
  else if LFilter.Shader = '' then
    FOptions.UseOpenGLShader := '';
end;

procedure TXcomScreen.Flip;
var
  LWidth: Integer;
  LHeight: Integer;
  LBands: TXcomBlackBands;
begin
  // the frame in true color: the indexes are not scaled for nothing (DisplayPixels does it when asked)
  if Assigned(FComposer) and FComposer.Present(FSurface, FDeferredPalette) then
  begin
    FDisplayStale := True;
    Exit;
  end;
  FDisplayStale := False;
  LWidth := FDisplayWidth - FLeftBlackBand - FRightBlackBand;
  LHeight := FDisplayHeight - FTopBlackBand - FBottomBlackBand;
  if (LWidth > 0) and (LHeight > 0) then
    Zoom(LWidth, LHeight, FLeftBlackBand, FTopBlackBand);
  if Assigned(FFiltered) and FOptions.UseOpenGL then
  begin
    LBands.Top := FTopBlackBand;
    LBands.Bottom := FBottomBlackBand;
    LBands.Left := FLeftBlackBand;
    LBands.Right := FRightBlackBand;
    if FFiltered.PresentUnscaled(FSurface.Pixels, FSurface.Width, FSurface.Height, FDeferredPalette, FDisplayWidth,
      FDisplayHeight, LBands) then
      Exit;
  end;
  FDevice.Present(FDisplay, FDisplayWidth, FDisplayHeight, FDeferredPalette);
end;

procedure TXcomScreen.Clear;
begin
  FSurface.Clear;
  if Length(FDisplay) > 0 then
    FillChar(FDisplay[0], Length(FDisplay), 0);
end;

procedure TXcomScreen.SetPalette(AColors: PXcomColor; AFirst, ACount: Integer);
var
  LColors: TArray<TXcomColor>;
begin
  if ACount <= 0 then
    Exit;
  Move(AColors^, FDeferredPalette[AFirst], ACount * SizeOf(TXcomColor));
  SetLength(LColors, ACount);
  Move(AColors^, LColors[0], ACount * SizeOf(TXcomColor));
  FSurface.SetColors(LColors, AFirst);
end;

function TXcomScreen.Palette: PXcomColors;
begin
  Result := @FDeferredPalette;
end;

function TXcomScreen.Width: Integer;
begin
  Result := FDisplayWidth;
end;

function TXcomScreen.Height: Integer;
begin
  Result := FDisplayHeight;
end;

procedure TXcomScreen.ResetDisplay(AResetVideo: Boolean);
var
  LWidth: Integer;
  LHeight: Integer;
  LPixelRatioY: Double;
  LCursorInBlackBands: Boolean;
  LTarget: Integer;
  LStyle: IXcomWindowStyle;
  LPlacement: IXcomWindowPlacement;
begin
  if Assigned(FComposerSource) then
    FComposer := FComposerSource();
  LWidth := FOptions.DisplayWidth;
  LHeight := FOptions.DisplayHeight;
  FBaseWidth := FOptions.BaseXResolution;
  FBaseHeight := FOptions.BaseYResolution;
  if (not Assigned(FSurface)) or (FSurface.Width <> FBaseWidth) or (FSurface.Height <> FBaseHeight) then
  begin
    FSurface.Free;
    FSurface := TXcomSurface.Create(FBaseWidth, FBaseHeight);
    FSurface.SetColors(FDeferredPalette);
  end;
  if AResetVideo or (Length(FDisplay) = 0) then
  begin
    if Supports(FDevice, IXcomWindowStyle, LStyle) then
      LStyle.SetWindowStyle(FOptions.Borderless, FOptions.AllowResize);
    if Supports(FDevice, IXcomWindowPlacement, LPlacement) then
      LPlacement.SetWindowPlacement((not FOptions.Fullscreen) and FOptions.RootWindowedMode,
        FOptions.WindowedModePositionX, FOptions.WindowedModePositionY,
        (not FOptions.RootWindowedMode) and FOptions.Borderless);
    GiveDisplayFilter;
    FDevice.SetMode(LWidth, LHeight, FOptions.Fullscreen);
    TakeDisplayFilter;
  end;
  FDisplayWidth := LWidth;
  FDisplayHeight := LHeight;
  SetLength(FDisplay, LWidth * LHeight);
  FillChar(FDisplay[0], Length(FDisplay), 0);
  FOptions.DisplayWidth := FDisplayWidth;
  FOptions.DisplayHeight := FDisplayHeight;
  FScaleX := FDisplayWidth / FBaseWidth;
  FScaleY := FDisplayHeight / FBaseHeight;
  LPixelRatioY := 1.0;
  if FOptions.NonSquarePixelRatio and not FOptions.AllowResize then
    LPixelRatioY := 1.2;
  if not FOptions.KeepAspectRatio then
    LCursorInBlackBands := False
  else if FOptions.Fullscreen then
    LCursorInBlackBands := FOptions.CursorInBlackBandsInFullscreen
  else if not FOptions.Borderless then
    LCursorInBlackBands := FOptions.CursorInBlackBandsInWindow
  else
    LCursorInBlackBands := FOptions.CursorInBlackBandsInBorderlessWindow;
  FTopBlackBand := 0;
  FBottomBlackBand := 0;
  FLeftBlackBand := 0;
  FRightBlackBand := 0;
  FCursorTopBlackBand := 0;
  FCursorLeftBlackBand := 0;
  if (FScaleX > FScaleY) and FOptions.KeepAspectRatio then
  begin
    LTarget := Floor(FScaleY * FBaseWidth);
    FLeftBlackBand := Max(0, (FDisplayWidth - LTarget) div 2);
    FRightBlackBand := FDisplayWidth - LTarget - FLeftBlackBand;
    if LCursorInBlackBands then
    begin
      FScaleX := FScaleY;
      FCursorLeftBlackBand := FLeftBlackBand;
    end;
  end
  else if (FScaleY > FScaleX) and FOptions.KeepAspectRatio then
  begin
    LTarget := Floor(FScaleX * FBaseHeight * LPixelRatioY);
    FTopBlackBand := Max(0, (FDisplayHeight - LTarget) div 2);
    FBottomBlackBand := Max(0, FDisplayHeight - LTarget - FTopBlackBand);
    if LCursorInBlackBands then
    begin
      FScaleY := FScaleX;
      FCursorTopBlackBand := FTopBlackBand;
    end;
  end;
  GiveGeometry;
end;

procedure TXcomScreen.GiveGeometry;
var
  LBands: TXcomBlackBands;
begin
  if not Assigned(FComposer) then
    Exit;
  LBands.Top := FTopBlackBand;
  LBands.Bottom := FBottomBlackBand;
  LBands.Left := FLeftBlackBand;
  LBands.Right := FRightBlackBand;
  FComposer.SetGeometry(FBaseWidth, FBaseHeight, FDisplayWidth, FDisplayHeight, LBands);
end;

function TXcomScreen.Snapshot(out APixels: TXcomTrueColorPixels; out AWidth, AHeight: Integer): Boolean;
var
  LLast: IXcomLastFrame;
  LIndexes: TBytes;
  LIndex: Integer;
begin
  Result := False;
  APixels := nil;
  AWidth := FDisplayWidth;
  AHeight := FDisplayHeight;
  if FDisplayStale and Supports(FComposer, IXcomLastFrame, LLast) then
  begin
    APixels := LLast.LastFrame(AWidth, AHeight);
    Exit(Length(APixels) = AWidth * AHeight);
  end;
  LIndexes := DisplayPixels;
  if Length(LIndexes) <> AWidth * AHeight then
    Exit;
  SetLength(APixels, Length(LIndexes));
  for LIndex := 0 to High(LIndexes) do
    APixels[LIndex] := $FF000000 or (Cardinal(FDeferredPalette[LIndexes[LIndex]].Red) shl 16) or
      (Cardinal(FDeferredPalette[LIndexes[LIndex]].Green) shl 8) or Cardinal(FDeferredPalette[LIndexes[LIndex]].Blue);
  Result := True;
end;

function TXcomScreen.BlendLayers: IXcomBlendLayers;
begin
  if not Supports(FComposer, IXcomBlendLayers, Result) then
    Result := nil;
end;

function TXcomScreen.SmoothLayers: IXcomSmoothLayers;
begin
  if not Supports(FComposer, IXcomSmoothLayers, Result) then
    Result := nil;
end;

function TXcomScreen.TintLayers: IXcomTintLayers;
begin
  if not Supports(FComposer, IXcomTintLayers, Result) then
    Result := nil;
end;

function TXcomScreen.DetailLayers: IXcomDetailLayers;
begin
  if Assigned(FComposer) then
    Result := FComposer.DetailLayers
  else
    Result := nil;
end;

function TXcomScreen.XScale: Double;
begin
  Result := FScaleX;
end;

function TXcomScreen.YScale: Double;
begin
  Result := FScaleY;
end;

function TXcomScreen.CursorTopBlackBand: Integer;
begin
  Result := FCursorTopBlackBand;
end;

function TXcomScreen.CursorLeftBlackBand: Integer;
begin
  Result := FCursorLeftBlackBand;
end;

function TXcomScreen.DX: Integer;
begin
  Result := (FBaseWidth - XCOM_ORIGINAL_WIDTH) div 2;
end;

function TXcomScreen.DY: Integer;
begin
  Result := (FBaseHeight - XCOM_ORIGINAL_HEIGHT) div 2;
end;

function TXcomScreen.DisplayPixels: TBytes;
var
  LWidth: Integer;
  LHeight: Integer;
begin
  if FDisplayStale then
  begin
    // what Flip does on the 8 bit path, for the frame the composer showed
    FDisplayStale := False;
    LWidth := FDisplayWidth - FLeftBlackBand - FRightBlackBand;
    LHeight := FDisplayHeight - FTopBlackBand - FBottomBlackBand;
    if (LWidth > 0) and (LHeight > 0) then
      Zoom(LWidth, LHeight, FLeftBlackBand, FTopBlackBand);
  end;
  Result := FDisplay;
end;

class procedure TXcomScreen.UpdateScale(AOptions: TXcomOptions; AType: Integer; var AWidth, AHeight: Integer;
  AChange: Boolean);
var
  LPixelRatioY: Double;
begin
  LPixelRatioY := 1.0;
  if AOptions.NonSquarePixelRatio then
    LPixelRatioY := 1.2;
  case TXcomScaleType(AType) of
    st15x:
      begin
        AWidth := Trunc(XCOM_ORIGINAL_WIDTH * 1.5);
        AHeight := Trunc(XCOM_ORIGINAL_HEIGHT * 1.5);
      end;
    st2x:
      begin
        AWidth := XCOM_ORIGINAL_WIDTH * 2;
        AHeight := XCOM_ORIGINAL_HEIGHT * 2;
      end;
    stScreenDiv3:
      begin
        AWidth := Trunc(AOptions.DisplayWidth / 3.0);
        AHeight := Trunc(AOptions.DisplayHeight / LPixelRatioY / 3.0);
      end;
    stScreenDiv2:
      begin
        AWidth := Trunc(AOptions.DisplayWidth / 2.0);
        AHeight := Trunc(AOptions.DisplayHeight / LPixelRatioY / 2.0);
      end;
    stScreen:
      begin
        AWidth := AOptions.DisplayWidth;
        AHeight := Trunc(AOptions.DisplayHeight / LPixelRatioY);
      end;
  else
    AWidth := XCOM_ORIGINAL_WIDTH;
    AHeight := XCOM_ORIGINAL_HEIGHT;
  end;
  AWidth := Max(AWidth, XCOM_ORIGINAL_WIDTH);
  AHeight := Max(AHeight, XCOM_ORIGINAL_HEIGHT);
  if AChange and ((AOptions.BaseXResolution <> AWidth) or (AOptions.BaseYResolution <> AHeight)) then
  begin
    AOptions.BaseXResolution := AWidth;
    AOptions.BaseYResolution := AHeight;
  end;
end;

end.

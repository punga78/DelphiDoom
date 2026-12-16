{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the picture an SVG is drawn on (issue    }
{  217): colors with premultiplied alpha, painted through a coverage           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgCanvas;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.SvgGradientPaint;

type
  /// <summary>
  ///   A picture of Width x Height pixels where the shapes of an SVG are painted one over the other ("source over").
  ///   Inside, the colors have their alpha premultiplied; Pixels gives them back as $AARRGGBB not premultiplied.
  ///   Every step rounds to the nearest with whole numbers
  /// </summary>
  TXcomSvgCanvas = class
  strict private
    FWidth: Integer;
    FHeight: Integer;
    FPixels: TArray<Cardinal>;
    procedure Blend(AIndex: Integer; AColor: Cardinal; ACoverage: Integer; AOpacity: Integer);
  public
    /// <summary>A transparent picture</summary>
    constructor Create(AWidth, AHeight: Integer);
    /// <summary>Paints a color ($AARRGGBB) where ACoverage (0..FULL of TXcomSvgCoverage) says, at AOpacity (0..255)</summary>
    procedure FillColor(const ACoverage: TArray<Word>; AColor: Cardinal; AOpacity: Integer);
    /// <summary>Paints a gradient where ACoverage says, at AOpacity (0..255)</summary>
    procedure FillGradient(const ACoverage: TArray<Word>; APaint: TXcomSvgGradientPaint; AOpacity: Integer);
    /// <summary>Lays another picture of the same size over this one at AOpacity (the opacity of a group)</summary>
    procedure Composite(ALayer: TXcomSvgCanvas; AOpacity: Integer);
    /// <summary>The pixels, $AARRGGBB not premultiplied, rows from the top</summary>
    function Pixels: TArray<Cardinal>;
    /// <summary>The width</summary>
    property Width: Integer read FWidth;
    /// <summary>The height</summary>
    property Height: Integer read FHeight;
  end;

implementation

uses
  DelphiDoom.XcomSurface.SvgCoverage;

constructor TXcomSvgCanvas.Create(AWidth, AHeight: Integer);
begin
  inherited Create;
  FWidth := AWidth;
  FHeight := AHeight;
  SetLength(FPixels, AWidth * AHeight);
end;

procedure TXcomSvgCanvas.Blend(AIndex: Integer; AColor: Cardinal; ACoverage: Integer; AOpacity: Integer);
var
  LAlpha: Cardinal;
  LRest: Cardinal;
  LUnder: Cardinal;
  LResult: Cardinal;
  LShift: Integer;
  LSource: Cardinal;
begin
  // the alpha of the color, by the opacity, by the coverage
  LAlpha := ((AColor shr 24) * Cardinal(AOpacity) + 127) div 255;
  LAlpha := (LAlpha * Cardinal(ACoverage) + TXcomSvgCoverage.FULL div 2) div TXcomSvgCoverage.FULL;
  if LAlpha = 0 then
    Exit;
  LRest := 255 - LAlpha;
  LUnder := FPixels[AIndex];
  LResult := 0;
  for LShift := 0 to 2 do
  begin
    LSource := (((AColor shr (LShift * 8)) and $FF) * LAlpha + 127) div 255;
    LResult := LResult or ((LSource + (((LUnder shr (LShift * 8)) and $FF) * LRest + 127) div 255) shl (LShift * 8));
  end;
  LResult := LResult or ((LAlpha + ((LUnder shr 24) * LRest + 127) div 255) shl 24);
  FPixels[AIndex] := LResult;
end;

procedure TXcomSvgCanvas.FillColor(const ACoverage: TArray<Word>; AColor: Cardinal; AOpacity: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FPixels) do
    if ACoverage[LIndex] <> 0 then
      Blend(LIndex, AColor, ACoverage[LIndex], AOpacity);
end;

procedure TXcomSvgCanvas.FillGradient(const ACoverage: TArray<Word>; APaint: TXcomSvgGradientPaint;
  AOpacity: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FPixels) do
    if ACoverage[LIndex] <> 0 then
      Blend(LIndex, APaint.ColorAt(LIndex mod FWidth, LIndex div FWidth), ACoverage[LIndex], AOpacity);
end;

procedure TXcomSvgCanvas.Composite(ALayer: TXcomSvgCanvas; AOpacity: Integer);
var
  LIndex: Integer;
  LShift: Integer;
  LSource: Cardinal;
  LUnder: Cardinal;
  LAlpha: Cardinal;
  LResult: Cardinal;
  LLayer: TArray<Cardinal>;
begin
  // the layer is premultiplied already: each of its channels is scaled by the opacity
  LLayer := ALayer.FPixels;
  for LIndex := 0 to High(FPixels) do
  begin
    LSource := LLayer[LIndex];
    if LSource = 0 then
      Continue;
    LAlpha := ((LSource shr 24) * Cardinal(AOpacity) + 127) div 255;
    LUnder := FPixels[LIndex];
    LResult := 0;
    for LShift := 0 to 2 do
      LResult := LResult or (((((LSource shr (LShift * 8)) and $FF) * Cardinal(AOpacity) + 127) div 255
        + (((LUnder shr (LShift * 8)) and $FF) * (255 - LAlpha) + 127) div 255) shl (LShift * 8));
    LResult := LResult or ((LAlpha + ((LUnder shr 24) * (255 - LAlpha) + 127) div 255) shl 24);
    FPixels[LIndex] := LResult;
  end;
end;

function TXcomSvgCanvas.Pixels: TArray<Cardinal>;
var
  LIndex: Integer;
  LPixel: Cardinal;
  LAlpha: Cardinal;
  LShift: Integer;
  LChannel: Cardinal;
begin
  SetLength(Result, Length(FPixels));
  for LIndex := 0 to High(FPixels) do
  begin
    LPixel := FPixels[LIndex];
    LAlpha := LPixel shr 24;
    if LAlpha = 0 then
    begin
      Result[LIndex] := 0;
      Continue;
    end;
    Result[LIndex] := LAlpha shl 24;
    for LShift := 0 to 2 do
    begin
      LChannel := (((LPixel shr (LShift * 8)) and $FF) * 255 + LAlpha div 2) div LAlpha;
      if LChannel > 255 then
        LChannel := 255;
      Result[LIndex] := Result[LIndex] or (LChannel shl (LShift * 8));
    end;
  end;
end;

end.

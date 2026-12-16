{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - an SVG document drawn on a picture of    }
{  colors (issue 217): shapes, paths, fills, strokes, gradients, transforms,   }
{  opacity                                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgRenderer;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.XcomSurface.SvgTypes, DelphiDoom.XcomSurface.SvgElement,
  DelphiDoom.XcomSurface.SvgCanvas;

type
  /// <summary>
  ///   Draws the elements of an SVG the HD pack needs, in the order of the document: svg (viewBox,
  ///   preserveAspectRatio none or centered meet), g, path, rect (rounded too), circle, ellipse, line, polyline,
  ///   polygon; fill and stroke (color, url(#gradient), none, currentColor), fill-rule, stroke-width, linecap,
  ///   linejoin, miterlimit, the opacities (opacity of an element is a layer), transform, display:none, the
  ///   presentation attributes and the style attribute. Gradients: linearGradient and radialGradient with stops,
  ///   gradientUnits, gradientTransform, spreadMethod and href to the stops of another. Not drawn: text, images,
  ///   use, patterns, markers, filters, clips, masks, dashes, CSS in a style element.
  ///   Everything is computed with whole numbers: the same picture on every platform
  /// </summary>
  TXcomSvgRenderer = class
  strict private
    type
      TStyle = record
        Fill: TXcomSvgPaint;
        Stroke: TXcomSvgPaint;
        FillOpacity: Integer;
        StrokeOpacity: Integer;
        StrokeWidth: Int64;
        FillRule: TXcomSvgFillRule;
        LineCap: TXcomSvgLineCap;
        LineJoin: TXcomSvgLineJoin;
        MiterLimit: Int64;
        CurrentColor: Cardinal;
        Hidden: Boolean;
      end;
    var
      FWidth: Integer;
      FHeight: Integer;
      FViewWidth: Int64;
      FGradients: TDictionary<string, TXcomSvgElement>;
    procedure CollectGradients(AElement: TXcomSvgElement);
    procedure DrawElement(AElement: TXcomSvgElement; const AMatrix: TXcomSvgMatrix; const AParent: TStyle;
      ACanvas: TXcomSvgCanvas);
    procedure DrawChildren(AElement: TXcomSvgElement; const AMatrix: TXcomSvgMatrix; const AStyle: TStyle;
      ACanvas: TXcomSvgCanvas);
    procedure DrawShape(AElement: TXcomSvgElement; const AMatrix: TXcomSvgMatrix; const AStyle: TStyle;
      ACanvas: TXcomSvgCanvas);
    procedure Paint(const APaint: TXcomSvgPaint; AOpacity: Integer; const ACoverage: TArray<Word>;
      const AMatrix: TXcomSvgMatrix; AHasBox: Boolean; const AMinimum, AMaximum: TXcomSvgPoint;
      const AStyle: TStyle; ACanvas: TXcomSvgCanvas);
    function TryGetGradient(const AId: string; out AGradient: TXcomSvgGradient): Boolean;
    function GradientAttribute(AElement: TXcomSvgElement; const AName: string; out AValue: string): Boolean;
    function GradientStops(AElement: TXcomSvgElement): TArray<TXcomSvgStop>;
    function GradientLength(AElement: TXcomSvgElement; const AName: string; ADefault: Int64; AUserSpace: Boolean): Int64;
    class function Length(AElement: TXcomSvgElement; const AName: string; ADefault: Int64): Int64; static;
    class function ApplyProperty(var AStyle: TStyle; const AName, AValue: string): Boolean; static;
    class procedure ReadStyle(AElement: TXcomSvgElement; var AStyle: TStyle); static;
    class function ReadPaint(const AValue: string; const AStyle: TStyle; out APaint: TXcomSvgPaint): Boolean; static;
    class function OpacityOf(const AValue: string): Integer; static;
    class function HrefOf(AElement: TXcomSvgElement): string; static;
    class function ViewMatrix(ARoot: TXcomSvgElement; AWidth, AHeight: Integer; ADefaultWidth,
      ADefaultHeight: Int64; out AViewWidth: Int64): TXcomSvgMatrix; static;
    constructor Create(AWidth, AHeight: Integer);
  public
    destructor Destroy; override;
    /// <summary>The transform attribute of SVG: a list of matrix, translate, scale, rotate, skewX, skewY</summary>
    class function ParseTransform(const AText: string): TXcomSvgMatrix; static;
    /// <summary>
    ///   Draws the document whose root is ARoot (an svg element) on a picture of AWidth x AHeight pixels: the viewBox
    ///   fills it (without a viewBox, the width and height of the root, else ADefaultWidth x ADefaultHeight units).
    ///   The pixels are $AARRGGBB not premultiplied, rows from the top
    /// </summary>
    class function Render(ARoot: TXcomSvgElement; AWidth, AHeight: Integer; ADefaultWidth,
      ADefaultHeight: Int64): TArray<Cardinal>; static;
  end;

implementation

uses
  DelphiDoom.XcomSurface.SvgFixed, DelphiDoom.XcomSurface.SvgNumberReader, DelphiDoom.XcomSurface.SvgColorReader,
  DelphiDoom.XcomSurface.SvgPathBuilder, DelphiDoom.XcomSurface.SvgPathParser, DelphiDoom.XcomSurface.SvgStroker,
  DelphiDoom.XcomSurface.SvgCoverage, DelphiDoom.XcomSurface.SvgGradientPaint;

const
  SNotSvg = 'Svg: the root element is "%s", not svg';
  SBadSize = 'Svg: the picture has no pixels';
  // 4/3 (sqrt(2) - 1): the control points of a quarter of a circle as a cubic curve
  KAPPA = Int64(36195);
  DEFAULT_MITER_LIMIT = 4;
  MAX_HREF_DEPTH = 4;
  // the elements whose children are not drawn where they are
  SKIPPED: array[0..12] of string = ('defs', 'linearGradient', 'radialGradient', 'title', 'desc', 'metadata',
    'symbol', 'clipPath', 'mask', 'style', 'script', 'pattern', 'marker');

constructor TXcomSvgRenderer.Create(AWidth, AHeight: Integer);
begin
  inherited Create;
  FWidth := AWidth;
  FHeight := AHeight;
  FGradients := TDictionary<string, TXcomSvgElement>.Create;
end;

destructor TXcomSvgRenderer.Destroy;
begin
  FGradients.Free;
  inherited Destroy;
end;

class function TXcomSvgRenderer.Render(ARoot: TXcomSvgElement; AWidth, AHeight: Integer; ADefaultWidth,
  ADefaultHeight: Int64): TArray<Cardinal>;
var
  LRenderer: TXcomSvgRenderer;
  LCanvas: TXcomSvgCanvas;
  LMatrix: TXcomSvgMatrix;
  LStyle: TStyle;
begin
  if not SameText(ARoot.Name, 'svg') then
    raise EXcomSvgException.CreateFmt(SNotSvg, [ARoot.Name]);
  if (AWidth <= 0) or (AHeight <= 0) then
    raise EXcomSvgException.Create(SBadSize);
  LRenderer := TXcomSvgRenderer.Create(AWidth, AHeight);
  LCanvas := TXcomSvgCanvas.Create(AWidth, AHeight);
  try
    LRenderer.CollectGradients(ARoot);
    LMatrix := ViewMatrix(ARoot, AWidth, AHeight, ADefaultWidth, ADefaultHeight, LRenderer.FViewWidth);
    // the initial values of the properties
    LStyle.Fill.Kind := pkColor;
    LStyle.Fill.Color := $FF000000;
    LStyle.Stroke.Kind := pkNone;
    LStyle.FillOpacity := 255;
    LStyle.StrokeOpacity := 255;
    LStyle.StrokeWidth := TXcomSvgFixed.ONE;
    LStyle.FillRule := frNonZero;
    LStyle.LineCap := lcButt;
    LStyle.LineJoin := ljMiter;
    LStyle.MiterLimit := TXcomSvgFixed.FromInt(DEFAULT_MITER_LIMIT);
    LStyle.CurrentColor := $FF000000;
    LStyle.Hidden := False;
    LRenderer.DrawChildren(ARoot, LMatrix, LStyle, LCanvas);
    Result := LCanvas.Pixels;
  finally
    LCanvas.Free;
    LRenderer.Free;
  end;
end;

class function TXcomSvgRenderer.ViewMatrix(ARoot: TXcomSvgElement; AWidth, AHeight: Integer; ADefaultWidth,
  ADefaultHeight: Int64; out AViewWidth: Int64): TXcomSvgMatrix;
var
  LBox: TArray<Int64>;
  LMinX: Int64;
  LMinY: Int64;
  LViewWidth: Int64;
  LViewHeight: Int64;
  LScaleX: Int64;
  LScaleY: Int64;
  LOffsetX: Int64;
  LOffsetY: Int64;
begin
  LBox := TXcomSvgNumberReader.NumbersOf(ARoot.Attribute('viewBox'));
  if (System.Length(LBox) = 4) and (LBox[2] > 0) and (LBox[3] > 0) then
  begin
    LMinX := LBox[0];
    LMinY := LBox[1];
    LViewWidth := LBox[2];
    LViewHeight := LBox[3];
  end
  else
  begin
    LMinX := 0;
    LMinY := 0;
    LViewWidth := TXcomSvgNumberReader.NumberOf(ARoot.Attribute('width'), ADefaultWidth);
    LViewHeight := TXcomSvgNumberReader.NumberOf(ARoot.Attribute('height'), ADefaultHeight);
    if (LViewWidth <= 0) or (LViewHeight <= 0) then
    begin
      LViewWidth := ADefaultWidth;
      LViewHeight := ADefaultHeight;
    end;
  end;
  AViewWidth := LViewWidth;
  LScaleX := TXcomSvgFixed.Divide(TXcomSvgFixed.FromInt(AWidth), LViewWidth);
  LScaleY := TXcomSvgFixed.Divide(TXcomSvgFixed.FromInt(AHeight), LViewHeight);
  LOffsetX := 0;
  LOffsetY := 0;
  if not SameText(Trim(ARoot.Attribute('preserveAspectRatio')), 'none') then
  begin
    // meet, centered: the smaller scale on both sides
    if LScaleX < LScaleY then
    begin
      LScaleY := LScaleX;
      LOffsetY := (TXcomSvgFixed.FromInt(AHeight) - TXcomSvgFixed.Mul(LViewHeight, LScaleY)) div 2;
    end
    else
    begin
      LScaleX := LScaleY;
      LOffsetX := (TXcomSvgFixed.FromInt(AWidth) - TXcomSvgFixed.Mul(LViewWidth, LScaleX)) div 2;
    end;
  end;
  Result := TXcomSvgMatrix.Make(LScaleX, 0, 0, LScaleY, LOffsetX - TXcomSvgFixed.Mul(LMinX, LScaleX),
    LOffsetY - TXcomSvgFixed.Mul(LMinY, LScaleY));
end;

procedure TXcomSvgRenderer.CollectGradients(AElement: TXcomSvgElement);
var
  LId: string;
  LChild: TXcomSvgElement;
begin
  if (SameText(AElement.Name, 'linearGradient') or SameText(AElement.Name, 'radialGradient'))
    and AElement.TryGetAttribute('id', LId) and (LId <> '') then
    FGradients.AddOrSetValue(LId, AElement);
  for LChild in AElement.Children do
    CollectGradients(LChild);
end;

class function TXcomSvgRenderer.OpacityOf(const AValue: string): Integer;
var
  LReader: TXcomSvgNumberReader;
  LValue: Int64;
  LPercent: Boolean;
begin
  LReader := TXcomSvgNumberReader.Create(AValue);
  if not LReader.TryReadLength(LValue, LPercent) then
    Exit(255);
  Result := TXcomSvgFixed.Round(LValue * 255);
  if Result < 0 then
    Result := 0
  else if Result > 255 then
    Result := 255;
end;

class function TXcomSvgRenderer.ReadPaint(const AValue: string; const AStyle: TStyle;
  out APaint: TXcomSvgPaint): Boolean;
var
  LValue: string;
  LStart: Integer;
  LEnd: Integer;
begin
  LValue := Trim(AValue);
  APaint.Kind := pkNone;
  APaint.Color := 0;
  APaint.GradientId := '';
  Result := True;
  if SameText(LValue, 'none') then
    Exit;
  if SameText(LValue, 'currentColor') then
  begin
    APaint.Kind := pkColor;
    APaint.Color := AStyle.CurrentColor;
    Exit;
  end;
  if SameText(Copy(LValue, 1, 4), 'url(') then
  begin
    // url(#id) and a fallback after it, which is not used
    LStart := Pos('#', LValue);
    LEnd := Pos(')', LValue);
    Result := (LStart > 0) and (LEnd > LStart);
    if Result then
    begin
      APaint.Kind := pkGradient;
      APaint.GradientId := Copy(LValue, LStart + 1, LEnd - LStart - 1);
    end;
    Exit;
  end;
  Result := TXcomSvgColorReader.TryRead(LValue, APaint.Color);
  if Result then
    APaint.Kind := pkColor;
end;

class function TXcomSvgRenderer.ApplyProperty(var AStyle: TStyle; const AName, AValue: string): Boolean;
var
  LValue: string;
  LPaint: TXcomSvgPaint;
  LColor: Cardinal;
begin
  Result := True;
  LValue := Trim(AValue);
  if (LValue = '') or SameText(LValue, 'inherit') then
    Exit;
  if AName = 'fill' then
  begin
    if ReadPaint(LValue, AStyle, LPaint) then
      AStyle.Fill := LPaint;
  end
  else if AName = 'stroke' then
  begin
    if ReadPaint(LValue, AStyle, LPaint) then
      AStyle.Stroke := LPaint;
  end
  else if AName = 'color' then
  begin
    if TXcomSvgColorReader.TryRead(LValue, LColor) then
      AStyle.CurrentColor := LColor;
  end
  else if AName = 'fill-opacity' then
    AStyle.FillOpacity := OpacityOf(LValue)
  else if AName = 'stroke-opacity' then
    AStyle.StrokeOpacity := OpacityOf(LValue)
  else if AName = 'stroke-width' then
    AStyle.StrokeWidth := TXcomSvgNumberReader.NumberOf(LValue, AStyle.StrokeWidth)
  else if AName = 'stroke-miterlimit' then
    AStyle.MiterLimit := TXcomSvgNumberReader.NumberOf(LValue, AStyle.MiterLimit)
  else if AName = 'fill-rule' then
  begin
    if SameText(LValue, 'evenodd') then
      AStyle.FillRule := frEvenOdd
    else
      AStyle.FillRule := frNonZero;
  end
  else if AName = 'stroke-linecap' then
  begin
    if SameText(LValue, 'round') then
      AStyle.LineCap := lcRound
    else if SameText(LValue, 'square') then
      AStyle.LineCap := lcSquare
    else
      AStyle.LineCap := lcButt;
  end
  else if AName = 'stroke-linejoin' then
  begin
    if SameText(LValue, 'round') then
      AStyle.LineJoin := ljRound
    else if SameText(LValue, 'bevel') then
      AStyle.LineJoin := ljBevel
    else
      AStyle.LineJoin := ljMiter;
  end
  else if AName = 'display' then
  begin
    if SameText(LValue, 'none') then
      AStyle.Hidden := True;
  end
  else if AName = 'visibility' then
    AStyle.Hidden := SameText(LValue, 'hidden') or SameText(LValue, 'collapse')
  else
    Result := False;
end;

class procedure TXcomSvgRenderer.ReadStyle(AElement: TXcomSvgElement; var AStyle: TStyle);
const
  PROPERTIES: array[0..11] of string = ('color', 'fill', 'stroke', 'fill-opacity', 'stroke-opacity', 'stroke-width',
    'stroke-miterlimit', 'fill-rule', 'stroke-linecap', 'stroke-linejoin', 'display', 'visibility');
var
  LName: string;
  LValue: string;
  LDeclaration: string;
  LColon: Integer;
begin
  // the presentation attributes first, the style attribute over them
  for LName in PROPERTIES do
    if AElement.TryGetAttribute(LName, LValue) then
      ApplyProperty(AStyle, LName, LValue);
  for LDeclaration in AElement.Attribute('style').Split([';']) do
  begin
    LColon := Pos(':', LDeclaration);
    if LColon = 0 then
      Continue;
    ApplyProperty(AStyle, LowerCase(Trim(Copy(LDeclaration, 1, LColon - 1))), Copy(LDeclaration, LColon + 1, MaxInt));
  end;
end;

class function TXcomSvgRenderer.ParseTransform(const AText: string): TXcomSvgMatrix;
var
  LRest: string;
  LOpen: Integer;
  LClose: Integer;
  LName: string;
  LValues: TArray<Int64>;
  LStep: TXcomSvgMatrix;
begin
  Result := TXcomSvgMatrix.Identity;
  LRest := AText;
  while True do
  begin
    LOpen := Pos('(', LRest);
    LClose := Pos(')', LRest);
    if (LOpen = 0) or (LClose < LOpen) then
      Break;
    LName := LowerCase(Trim(StringReplace(Copy(LRest, 1, LOpen - 1), ',', '', [rfReplaceAll])));
    LValues := TXcomSvgNumberReader.NumbersOf(Copy(LRest, LOpen + 1, LClose - LOpen - 1));
    LRest := Copy(LRest, LClose + 1, MaxInt);
    LStep := TXcomSvgMatrix.Identity;
    if (LName = 'matrix') and (System.Length(LValues) = 6) then
      LStep := TXcomSvgMatrix.Make(LValues[0], LValues[1], LValues[2], LValues[3], LValues[4], LValues[5])
    else if (LName = 'translate') and (System.Length(LValues) >= 1) then
    begin
      if System.Length(LValues) = 1 then
        LValues := LValues + [0];
      LStep := TXcomSvgMatrix.Translate(LValues[0], LValues[1]);
    end
    else if (LName = 'scale') and (System.Length(LValues) >= 1) then
    begin
      if System.Length(LValues) = 1 then
        LValues := LValues + [LValues[0]];
      LStep := TXcomSvgMatrix.Scale(LValues[0], LValues[1]);
    end
    else if (LName = 'rotate') and (System.Length(LValues) >= 1) then
    begin
      LStep := TXcomSvgMatrix.Rotate(LValues[0]);
      // about a point: there, turn, and back
      if System.Length(LValues) >= 3 then
        LStep := TXcomSvgMatrix.Multiply(TXcomSvgMatrix.Translate(LValues[1], LValues[2]),
          TXcomSvgMatrix.Multiply(LStep, TXcomSvgMatrix.Translate(-LValues[1], -LValues[2])));
    end
    else if (LName = 'skewx') and (System.Length(LValues) = 1) then
      LStep := TXcomSvgMatrix.Skew(LValues[0], 0)
    else if (LName = 'skewy') and (System.Length(LValues) = 1) then
      LStep := TXcomSvgMatrix.Skew(0, LValues[0]);
    // the transforms of a list apply from the last: each one is inside the ones before it
    Result := TXcomSvgMatrix.Multiply(Result, LStep);
  end;
end;

class function TXcomSvgRenderer.Length(AElement: TXcomSvgElement; const AName: string; ADefault: Int64): Int64;
begin
  Result := TXcomSvgNumberReader.NumberOf(AElement.Attribute(AName), ADefault);
end;

class function TXcomSvgRenderer.HrefOf(AElement: TXcomSvgElement): string;
begin
  Result := AElement.Attribute('xlink:href', AElement.Attribute('href'));
  if (Result <> '') and (Result[1] = '#') then
    Delete(Result, 1, 1)
  else
    Result := '';
end;

function TXcomSvgRenderer.GradientAttribute(AElement: TXcomSvgElement; const AName: string;
  out AValue: string): Boolean;
var
  LDepth: Integer;
  LCurrent: TXcomSvgElement;
begin
  // an attribute the gradient does not have comes from the one its href names
  LCurrent := AElement;
  for LDepth := 0 to MAX_HREF_DEPTH do
  begin
    if LCurrent.TryGetAttribute(AName, AValue) then
      Exit(True);
    if not FGradients.TryGetValue(HrefOf(LCurrent), LCurrent) then
      Break;
  end;
  Result := False;
end;

function TXcomSvgRenderer.GradientLength(AElement: TXcomSvgElement; const AName: string; ADefault: Int64;
  AUserSpace: Boolean): Int64;
var
  LText: string;
  LReader: TXcomSvgNumberReader;
  LPercent: Boolean;
begin
  if not GradientAttribute(AElement, AName, LText) then
    Exit(ADefault);
  LReader := TXcomSvgNumberReader.Create(LText);
  if not LReader.TryReadLength(Result, LPercent) then
    Exit(ADefault);
  // a percentage in the units of the user is of the width of the viewBox
  if LPercent and AUserSpace then
    Result := TXcomSvgFixed.Mul(Result, FViewWidth);
end;

function TXcomSvgRenderer.GradientStops(AElement: TXcomSvgElement): TArray<TXcomSvgStop>;
var
  LDepth: Integer;
  LCurrent: TXcomSvgElement;
  LChild: TXcomSvgElement;
  LStop: TXcomSvgStop;
  LReader: TXcomSvgNumberReader;
  LPercent: Boolean;
  LOpacity: Integer;
  LText: string;
  LDeclaration: string;
  LColon: Integer;
  LName: string;
  LColor: Cardinal;
begin
  Result := nil;
  LCurrent := AElement;
  for LDepth := 0 to MAX_HREF_DEPTH do
  begin
    for LChild in LCurrent.Children do
    begin
      if not SameText(LChild.Name, 'stop') then
        Continue;
      LReader := TXcomSvgNumberReader.Create(LChild.Attribute('offset', '0'));
      if not LReader.TryReadLength(LStop.Offset, LPercent) then
        LStop.Offset := 0;
      // the offsets are 0..1 and never go back
      if LStop.Offset < 0 then
        LStop.Offset := 0
      else if LStop.Offset > TXcomSvgFixed.ONE then
        LStop.Offset := TXcomSvgFixed.ONE;
      if (System.Length(Result) > 0) and (LStop.Offset < Result[High(Result)].Offset) then
        LStop.Offset := Result[High(Result)].Offset;
      LColor := $FF000000;
      LOpacity := 255;
      if LChild.TryGetAttribute('stop-color', LText) then
        TXcomSvgColorReader.TryRead(LText, LColor);
      if LChild.TryGetAttribute('stop-opacity', LText) then
        LOpacity := OpacityOf(LText);
      for LDeclaration in LChild.Attribute('style').Split([';']) do
      begin
        LColon := Pos(':', LDeclaration);
        if LColon = 0 then
          Continue;
        LName := LowerCase(Trim(Copy(LDeclaration, 1, LColon - 1)));
        LText := Copy(LDeclaration, LColon + 1, MaxInt);
        if LName = 'stop-color' then
          TXcomSvgColorReader.TryRead(LText, LColor)
        else if LName = 'stop-opacity' then
          LOpacity := OpacityOf(LText);
      end;
      LStop.Color := (LColor and $FFFFFF) or (Cardinal(((LColor shr 24) * Cardinal(LOpacity) + 127) div 255) shl 24);
      Result := Result + [LStop];
    end;
    // a gradient without stops takes the ones of its href
    if (System.Length(Result) > 0) or not FGradients.TryGetValue(HrefOf(LCurrent), LCurrent) then
      Break;
  end;
end;

function TXcomSvgRenderer.TryGetGradient(const AId: string; out AGradient: TXcomSvgGradient): Boolean;
var
  LElement: TXcomSvgElement;
  LText: string;
  LUserSpace: Boolean;
begin
  Result := FGradients.TryGetValue(AId, LElement);
  if not Result then
    Exit;
  if SameText(LElement.Name, 'radialGradient') then
    AGradient.Kind := gkRadial
  else
    AGradient.Kind := gkLinear;
  LUserSpace := GradientAttribute(LElement, 'gradientUnits', LText) and SameText(Trim(LText), 'userSpaceOnUse');
  AGradient.UserSpace := LUserSpace;
  AGradient.X1 := GradientLength(LElement, 'x1', 0, LUserSpace);
  AGradient.Y1 := GradientLength(LElement, 'y1', 0, LUserSpace);
  AGradient.X2 := GradientLength(LElement, 'x2', TXcomSvgFixed.ONE, LUserSpace);
  AGradient.Y2 := GradientLength(LElement, 'y2', 0, LUserSpace);
  AGradient.CX := GradientLength(LElement, 'cx', TXcomSvgFixed.ONE div 2, LUserSpace);
  AGradient.CY := GradientLength(LElement, 'cy', TXcomSvgFixed.ONE div 2, LUserSpace);
  AGradient.R := GradientLength(LElement, 'r', TXcomSvgFixed.ONE div 2, LUserSpace);
  AGradient.Spread := spPad;
  if GradientAttribute(LElement, 'spreadMethod', LText) then
    if SameText(Trim(LText), 'reflect') then
      AGradient.Spread := spReflect
    else if SameText(Trim(LText), 'repeat') then
      AGradient.Spread := spRepeat;
  AGradient.Transform := TXcomSvgMatrix.Identity;
  if GradientAttribute(LElement, 'gradientTransform', LText) then
    AGradient.Transform := ParseTransform(LText);
  AGradient.Stops := GradientStops(LElement);
end;

procedure TXcomSvgRenderer.Paint(const APaint: TXcomSvgPaint; AOpacity: Integer; const ACoverage: TArray<Word>;
  const AMatrix: TXcomSvgMatrix; AHasBox: Boolean; const AMinimum, AMaximum: TXcomSvgPoint; const AStyle: TStyle;
  ACanvas: TXcomSvgCanvas);
var
  LGradient: TXcomSvgGradient;
  LToPicture: TXcomSvgMatrix;
  LPaint: TXcomSvgGradientPaint;
begin
  case APaint.Kind of
    pkColor:
      ACanvas.FillColor(ACoverage, APaint.Color, AOpacity);
    pkGradient:
      begin
        // a gradient that is not there paints nothing (the fallback of url() is not read)
        if not TryGetGradient(APaint.GradientId, LGradient) then
          Exit;
        LToPicture := AMatrix;
        if not LGradient.UserSpace then
        begin
          // the units of the box: 0..1 on the box of the shape; a box without width or height paints nothing
          if (not AHasBox) or (AMaximum.X = AMinimum.X) or (AMaximum.Y = AMinimum.Y) then
            Exit;
          LToPicture := TXcomSvgMatrix.Multiply(LToPicture, TXcomSvgMatrix.Make(AMaximum.X - AMinimum.X, 0, 0,
            AMaximum.Y - AMinimum.Y, AMinimum.X, AMinimum.Y));
        end;
        LToPicture := TXcomSvgMatrix.Multiply(LToPicture, LGradient.Transform);
        LPaint := TXcomSvgGradientPaint.Create(LGradient, LToPicture);
        try
          ACanvas.FillGradient(ACoverage, LPaint, AOpacity);
        finally
          LPaint.Free;
        end;
      end;
  end;
end;

procedure TXcomSvgRenderer.DrawShape(AElement: TXcomSvgElement; const AMatrix: TXcomSvgMatrix; const AStyle: TStyle;
  ACanvas: TXcomSvgCanvas);
var
  LBuilder: TXcomSvgPathBuilder;
  LName: string;
  LX: Int64;
  LY: Int64;
  LWidth: Int64;
  LHeight: Int64;
  LRadiusX: Int64;
  LRadiusY: Int64;
  LKappaX: Int64;
  LKappaY: Int64;
  LPoints: TArray<Int64>;
  LIndex: Integer;
  LHasBox: Boolean;
  LMinimum: TXcomSvgPoint;
  LMaximum: TXcomSvgPoint;
  LCoverage: TArray<Word>;
  LPieces: TXcomSvgPolygons;
  LHalfWidth: Int64;
  LHasRx: Boolean;
  LHasRy: Boolean;
  LText: string;
begin
  LName := AElement.Name;
  LBuilder := TXcomSvgPathBuilder.Create(AMatrix);
  try
    if LName = 'path' then
      TXcomSvgPathParser.Parse(AElement.Attribute('d'), LBuilder)
    else if LName = 'rect' then
    begin
      LX := Length(AElement, 'x', 0);
      LY := Length(AElement, 'y', 0);
      LWidth := Length(AElement, 'width', 0);
      LHeight := Length(AElement, 'height', 0);
      if (LWidth <= 0) or (LHeight <= 0) then
        Exit;
      LHasRx := AElement.TryGetAttribute('rx', LText);
      LRadiusX := TXcomSvgNumberReader.NumberOf(LText, 0);
      LHasRy := AElement.TryGetAttribute('ry', LText);
      LRadiusY := TXcomSvgNumberReader.NumberOf(LText, 0);
      // one radius given is both; neither more than half the side
      if LHasRx and not LHasRy then
        LRadiusY := LRadiusX
      else if LHasRy and not LHasRx then
        LRadiusX := LRadiusY;
      if LRadiusX > LWidth div 2 then
        LRadiusX := LWidth div 2;
      if LRadiusY > LHeight div 2 then
        LRadiusY := LHeight div 2;
      if (LRadiusX <= 0) or (LRadiusY <= 0) then
      begin
        LBuilder.MoveTo(TXcomSvgPoint.Make(LX, LY));
        LBuilder.LineTo(TXcomSvgPoint.Make(LX + LWidth, LY));
        LBuilder.LineTo(TXcomSvgPoint.Make(LX + LWidth, LY + LHeight));
        LBuilder.LineTo(TXcomSvgPoint.Make(LX, LY + LHeight));
      end
      else
      begin
        LBuilder.MoveTo(TXcomSvgPoint.Make(LX + LRadiusX, LY));
        LBuilder.LineTo(TXcomSvgPoint.Make(LX + LWidth - LRadiusX, LY));
        LBuilder.ArcTo(LRadiusX, LRadiusY, 0, False, True, TXcomSvgPoint.Make(LX + LWidth, LY + LRadiusY));
        LBuilder.LineTo(TXcomSvgPoint.Make(LX + LWidth, LY + LHeight - LRadiusY));
        LBuilder.ArcTo(LRadiusX, LRadiusY, 0, False, True, TXcomSvgPoint.Make(LX + LWidth - LRadiusX, LY + LHeight));
        LBuilder.LineTo(TXcomSvgPoint.Make(LX + LRadiusX, LY + LHeight));
        LBuilder.ArcTo(LRadiusX, LRadiusY, 0, False, True, TXcomSvgPoint.Make(LX, LY + LHeight - LRadiusY));
        LBuilder.LineTo(TXcomSvgPoint.Make(LX, LY + LRadiusY));
        LBuilder.ArcTo(LRadiusX, LRadiusY, 0, False, True, TXcomSvgPoint.Make(LX + LRadiusX, LY));
      end;
      LBuilder.Close;
    end
    else if (LName = 'circle') or (LName = 'ellipse') then
    begin
      LX := Length(AElement, 'cx', 0);
      LY := Length(AElement, 'cy', 0);
      if LName = 'circle' then
      begin
        LRadiusX := Length(AElement, 'r', 0);
        LRadiusY := LRadiusX;
      end
      else
      begin
        LRadiusX := Length(AElement, 'rx', 0);
        LRadiusY := Length(AElement, 'ry', 0);
      end;
      if (LRadiusX <= 0) or (LRadiusY <= 0) then
        Exit;
      // four quarters, each a cubic curve
      LKappaX := TXcomSvgFixed.Mul(LRadiusX, KAPPA);
      LKappaY := TXcomSvgFixed.Mul(LRadiusY, KAPPA);
      LBuilder.MoveTo(TXcomSvgPoint.Make(LX + LRadiusX, LY));
      LBuilder.CubicTo(TXcomSvgPoint.Make(LX + LRadiusX, LY + LKappaY), TXcomSvgPoint.Make(LX + LKappaX, LY + LRadiusY),
        TXcomSvgPoint.Make(LX, LY + LRadiusY));
      LBuilder.CubicTo(TXcomSvgPoint.Make(LX - LKappaX, LY + LRadiusY), TXcomSvgPoint.Make(LX - LRadiusX, LY + LKappaY),
        TXcomSvgPoint.Make(LX - LRadiusX, LY));
      LBuilder.CubicTo(TXcomSvgPoint.Make(LX - LRadiusX, LY - LKappaY), TXcomSvgPoint.Make(LX - LKappaX, LY - LRadiusY),
        TXcomSvgPoint.Make(LX, LY - LRadiusY));
      LBuilder.CubicTo(TXcomSvgPoint.Make(LX + LKappaX, LY - LRadiusY), TXcomSvgPoint.Make(LX + LRadiusX, LY - LKappaY),
        TXcomSvgPoint.Make(LX + LRadiusX, LY));
      LBuilder.Close;
    end
    else if LName = 'line' then
    begin
      LBuilder.MoveTo(TXcomSvgPoint.Make(Length(AElement, 'x1', 0), Length(AElement, 'y1', 0)));
      LBuilder.LineTo(TXcomSvgPoint.Make(Length(AElement, 'x2', 0), Length(AElement, 'y2', 0)));
    end
    else if (LName = 'polyline') or (LName = 'polygon') then
    begin
      LPoints := TXcomSvgNumberReader.NumbersOf(AElement.Attribute('points'));
      if System.Length(LPoints) < 4 then
        Exit;
      LBuilder.MoveTo(TXcomSvgPoint.Make(LPoints[0], LPoints[1]));
      LIndex := 2;
      while LIndex + 1 <= High(LPoints) do
      begin
        LBuilder.LineTo(TXcomSvgPoint.Make(LPoints[LIndex], LPoints[LIndex + 1]));
        Inc(LIndex, 2);
      end;
      if LName = 'polygon' then
        LBuilder.Close;
    end
    else
      Exit;
    LHasBox := LBuilder.TryGetBox(LMinimum, LMaximum);
    // the fill first, the stroke over it; a line has nothing to fill
    if (AStyle.Fill.Kind <> pkNone) and (LName <> 'line') then
    begin
      LCoverage := TXcomSvgCoverage.Rasterize(LBuilder.Polylines, AStyle.FillRule, FWidth, FHeight);
      Paint(AStyle.Fill, AStyle.FillOpacity, LCoverage, AMatrix, LHasBox, LMinimum, LMaximum, AStyle, ACanvas);
    end;
    if (AStyle.Stroke.Kind <> pkNone) and (AStyle.StrokeWidth > 0) then
    begin
      LHalfWidth := TXcomSvgFixed.Mul(AStyle.StrokeWidth, AMatrix.MeanScale) div 2;
      LPieces := TXcomSvgStroker.Stroke(LBuilder.Polylines, LBuilder.ClosedFlags, LHalfWidth, AStyle.LineCap,
        AStyle.LineJoin, AStyle.MiterLimit);
      LCoverage := TXcomSvgCoverage.Rasterize(LPieces, frNonZero, FWidth, FHeight);
      Paint(AStyle.Stroke, AStyle.StrokeOpacity, LCoverage, AMatrix, LHasBox, LMinimum, LMaximum, AStyle, ACanvas);
    end;
  finally
    LBuilder.Free;
  end;
end;

procedure TXcomSvgRenderer.DrawChildren(AElement: TXcomSvgElement; const AMatrix: TXcomSvgMatrix;
  const AStyle: TStyle; ACanvas: TXcomSvgCanvas);
var
  LChild: TXcomSvgElement;
begin
  for LChild in AElement.Children do
    DrawElement(LChild, AMatrix, AStyle, ACanvas);
end;

procedure TXcomSvgRenderer.DrawElement(AElement: TXcomSvgElement; const AMatrix: TXcomSvgMatrix;
  const AParent: TStyle; ACanvas: TXcomSvgCanvas);
var
  LStyle: TStyle;
  LMatrix: TXcomSvgMatrix;
  LText: string;
  LOpacity: Integer;
  LLayer: TXcomSvgCanvas;
  LSkipped: string;
  LDeclaration: string;
begin
  for LSkipped in SKIPPED do
    if SameText(AElement.Name, LSkipped) then
      Exit;
  LStyle := AParent;
  // what is not inherited starts again
  LStyle.Hidden := False;
  ReadStyle(AElement, LStyle);
  if LStyle.Hidden then
    Exit;
  LMatrix := AMatrix;
  if AElement.TryGetAttribute('transform', LText) then
    LMatrix := TXcomSvgMatrix.Multiply(AMatrix, ParseTransform(LText));
  LOpacity := 255;
  if AElement.TryGetAttribute('opacity', LText) then
    LOpacity := OpacityOf(LText);
  for LDeclaration in AElement.Attribute('style').Split([';']) do
    if SameText(Trim(Copy(LDeclaration, 1, Pos(':', LDeclaration) - 1)), 'opacity') then
      LOpacity := OpacityOf(Copy(LDeclaration, Pos(':', LDeclaration) + 1, MaxInt));
  if LOpacity = 0 then
    Exit;
  LLayer := ACanvas;
  // an element with an opacity is drawn on its own and laid over the rest as a whole
  if LOpacity < 255 then
    LLayer := TXcomSvgCanvas.Create(FWidth, FHeight);
  try
    if SameText(AElement.Name, 'g') or SameText(AElement.Name, 'svg') or SameText(AElement.Name, 'a') then
      DrawChildren(AElement, LMatrix, LStyle, LLayer)
    else
      DrawShape(AElement, LMatrix, LStyle, LLayer);
    if LLayer <> ACanvas then
      ACanvas.Composite(LLayer, LOpacity);
  finally
    if LLayer <> ACanvas then
      LLayer.Free;
  end;
end;

end.

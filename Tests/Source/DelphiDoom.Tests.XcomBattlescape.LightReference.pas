{******************************************************************************}
{                                                                              }
{  DelphiDoom: the smooth light of the battlescape as it was before it was     }
{  made faster (issue 211): the reference the new painter must match bit by    }
{  bit                                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomBattlescape.LightReference;

interface

uses
  System.SysUtils, System.Math, DelphiDoom.Xcom.Types, DelphiDoom.XcomSurface.Types,
  DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomBattlescape.TileLight;

type
  /// <summary>
  ///   A copy of the code of the smooth light before the change of issue 211 (commit 97111ffb): the field of
  ///   TXcomTileLight (Build, ShadeAt), the painter (PaintField, PaintLevel) and the part of TXcomBlendOverlay they
  ///   use (Cover, SetColor, Keep, ShadedColor, Mix). Nothing of it is optimized: it is what the new code is compared
  ///   with
  /// </summary>
  TReferenceLightOverlay = class
  public
    const
      OPAQUE = 256;
      LEVEL = 256;
      CENTER_X = 16;
      CENTER_Y = 32;
  strict private
    FWidth: Integer;
    FHeight: Integer;
    FValid: TBytes;
    FColors: TArray<Cardinal>;
    FPalette: array[0..255] of Cardinal;
    FCount: Integer;
    FLeft: Integer;
    FTop: Integer;
    FRight: Integer;
    FBottom: Integer;
    FValues: array[0..2, 0..2] of Integer;
    procedure Keep(AIndex, AX, AY: Integer; AColor: Cardinal);
    function Outside(AX, AY, AWidth, AHeight: Integer): Boolean;
    class function Mix(AUnder, AOver: Cardinal; AOpacity: Integer): Cardinal; static;
  public
    /// <summary>An overlay with no blends</summary>
    constructor Create(AWidth, AHeight: Integer);
    /// <summary>The palette (TXcomBlendOverlay.SetPalette)</summary>
    procedure SetPalette(const AColors: array of TXcomColor);
    /// <summary>TXcomBlendOverlay.Cover</summary>
    procedure Cover(ASprite: TXcomSurface; AX, AY: Integer; const ARange: TXcomGraphSubset);
    /// <summary>TXcomBlendOverlay.SetColor</summary>
    procedure SetColor(AX, AY: Integer; AColor: Cardinal);
    /// <summary>TXcomBlendOverlay.ShadedColor</summary>
    function ShadedColor(AGroup, APosition: Integer): Cardinal;
    /// <summary>TXcomTileLight.Build: the field the next PaintField uses</summary>
    procedure Build(const ANeighbours: TXcomLightNeighbours);
    /// <summary>TXcomTileLight.ShadeAt of the field of Build</summary>
    function ShadeAt(AX, AY: Integer): Integer;
    /// <summary>TXcomLightPainter.PaintField with the field of Build</summary>
    procedure PaintField(ASprite: TXcomSurface; AX, AY, AShade: Integer; const ARange: TXcomGraphSubset;
      ATileX, ATileY: Integer);
    /// <summary>TXcomLightPainter.PaintLevel</summary>
    procedure PaintLevel(ASprite: TXcomSurface; AX, AY, ALevel: Integer; const ARange: TXcomGraphSubset);
    /// <summary>True when at least one pixel is a blend</summary>
    function HasBlends: Boolean;
    /// <summary>1 for the pixels that are a blend</summary>
    property Valid: TBytes read FValid;
    /// <summary>The colors of the pixels that are a blend</summary>
    property Colors: TArray<Cardinal> read FColors;
  end;

implementation

constructor TReferenceLightOverlay.Create(AWidth, AHeight: Integer);
begin
  inherited Create;
  FWidth := AWidth;
  FHeight := AHeight;
  SetLength(FValid, AWidth * AHeight);
  SetLength(FColors, AWidth * AHeight);
  FLeft := FWidth;
  FTop := FHeight;
  FRight := -1;
  FBottom := -1;
end;

procedure TReferenceLightOverlay.SetPalette(const AColors: array of TXcomColor);
var
  LIndex: Integer;
begin
  for LIndex := 0 to Min(255, High(AColors)) do
    FPalette[LIndex] := $FF000000 or (Cardinal(AColors[LIndex].Red) shl 16) or
      (Cardinal(AColors[LIndex].Green) shl 8) or Cardinal(AColors[LIndex].Blue);
end;

function TReferenceLightOverlay.HasBlends: Boolean;
begin
  Result := FCount > 0;
end;

class function TReferenceLightOverlay.Mix(AUnder, AOver: Cardinal; AOpacity: Integer): Cardinal;
var
  LRest: Cardinal;
  LPart: Cardinal;
begin
  LPart := Cardinal(AOpacity);
  LRest := Cardinal(OPAQUE - AOpacity);
  Result := $FF000000
    or (((((AUnder shr 16) and $FF) * LRest + ((AOver shr 16) and $FF) * LPart) shr 8) shl 16)
    or (((((AUnder shr 8) and $FF) * LRest + ((AOver shr 8) and $FF) * LPart) shr 8) shl 8)
    or (((AUnder and $FF) * LRest + (AOver and $FF) * LPart) shr 8);
end;

procedure TReferenceLightOverlay.Keep(AIndex, AX, AY: Integer; AColor: Cardinal);
begin
  if FValid[AIndex] = 0 then
  begin
    FValid[AIndex] := 1;
    Inc(FCount);
  end;
  FColors[AIndex] := AColor;
  if AX < FLeft then
    FLeft := AX;
  if AX > FRight then
    FRight := AX;
  if AY < FTop then
    FTop := AY;
  if AY > FBottom then
    FBottom := AY;
end;

function TReferenceLightOverlay.Outside(AX, AY, AWidth, AHeight: Integer): Boolean;
begin
  Result := (FCount = 0) or (AX > FRight) or (AY > FBottom) or (AX + AWidth <= FLeft) or (AY + AHeight <= FTop);
end;

procedure TReferenceLightOverlay.Cover(ASprite: TXcomSurface; AX, AY: Integer; const ARange: TXcomGraphSubset);
var
  LX: Integer;
  LY: Integer;
  LTargetX: Integer;
  LTargetY: Integer;
  LIndex: Integer;
  LPixels: TBytes;
begin
  if (not Assigned(ASprite)) or Outside(AX, AY, ASprite.Width, ASprite.Height) then
    Exit;
  LPixels := ASprite.Pixels;
  for LY := 0 to ASprite.Height - 1 do
  begin
    LTargetY := AY + LY;
    if (LTargetY < FTop) or (LTargetY > FBottom) or (LTargetY < ARange.BegY) or (LTargetY >= ARange.EndY) then
      Continue;
    for LX := 0 to ASprite.Width - 1 do
    begin
      LTargetX := AX + LX;
      if (LTargetX < FLeft) or (LTargetX > FRight) or (LTargetX < ARange.BegX) or (LTargetX >= ARange.EndX)
        or (LPixels[LY * ASprite.Width + LX] = 0) then
        Continue;
      LIndex := LTargetY * FWidth + LTargetX;
      if FValid[LIndex] <> 0 then
      begin
        FValid[LIndex] := 0;
        Dec(FCount);
      end;
    end;
  end;
end;

procedure TReferenceLightOverlay.SetColor(AX, AY: Integer; AColor: Cardinal);
begin
  if (AX < 0) or (AY < 0) or (AX >= FWidth) or (AY >= FHeight) then
    Exit;
  Keep(AY * FWidth + AX, AX, AY, AColor);
end;

function TReferenceLightOverlay.ShadedColor(AGroup, APosition: Integer): Cardinal;
const
  LAST = 15;
var
  LShade: Integer;
  LFraction: Integer;
  LFirst: Cardinal;
  LSecond: Cardinal;
begin
  if APosition < 0 then
    APosition := 0;
  LShade := APosition shr 8;
  LFraction := APosition and $FF;
  if LShade > LAST then
    Exit(FPalette[LAST]);
  LFirst := FPalette[(AGroup and $F0) + LShade];
  if LFraction = 0 then
    Exit(LFirst);
  if LShade = LAST then
    LSecond := FPalette[LAST]
  else
    LSecond := FPalette[(AGroup and $F0) + LShade + 1];
  Result := Mix(LFirst, LSecond, LFraction);
end;

procedure TReferenceLightOverlay.Build(const ANeighbours: TXcomLightNeighbours);
var
  LX: Integer;
  LY: Integer;
  LSum: Integer;
  LCount: Integer;

  procedure Take(AColumn, ARow: Integer);
  begin
    if ANeighbours[AColumn, ARow] <> TXcomTileLight.NOT_LIT then
    begin
      Inc(LSum, ANeighbours[AColumn, ARow]);
      Inc(LCount);
    end;
  end;

begin
  for LX := 0 to 2 do
    for LY := 0 to 2 do
    begin
      LSum := 0;
      LCount := 0;
      Take(1, 1);
      if LX <> 1 then
        Take(LX, 1);
      if LY <> 1 then
        Take(1, LY);
      if (LX <> 1) and (LY <> 1) then
        Take(LX, LY);
      FValues[LX, LY] := (LSum * LEVEL) div LCount;
    end;
end;

function TReferenceLightOverlay.ShadeAt(AX, AY: Integer): Integer;
var
  LDoubleX: Integer;
  LDoubleY: Integer;
  LLimit: Integer;
  LGridX: Integer;
  LGridY: Integer;
  LColumn: Integer;
  LRow: Integer;
  LFractionX: Integer;
  LFractionY: Integer;
begin
  LDoubleX := 2 * (AX - CENTER_X) + 1;
  LDoubleY := 2 * (AY - CENTER_Y) + 1;
  LLimit := 16 - Abs(LDoubleX) div 2;
  if LLimit < 0 then
    LLimit := 0;
  if LDoubleY > LLimit then
    LDoubleY := LLimit
  else if LDoubleY < -LLimit then
    LDoubleY := -LLimit;
  LGridX := 8 * LDoubleX + 16 * LDoubleY + LEVEL;
  LGridY := 16 * LDoubleY - 8 * LDoubleX + LEVEL;
  if LGridX < 0 then
    LGridX := 0
  else if LGridX > 2 * LEVEL then
    LGridX := 2 * LEVEL;
  if LGridY < 0 then
    LGridY := 0
  else if LGridY > 2 * LEVEL then
    LGridY := 2 * LEVEL;
  LColumn := Ord(LGridX >= LEVEL);
  LRow := Ord(LGridY >= LEVEL);
  LFractionX := LGridX - LColumn * LEVEL;
  LFractionY := LGridY - LRow * LEVEL;
  Result := ((FValues[LColumn, LRow] * (LEVEL - LFractionX) + FValues[LColumn + 1, LRow] * LFractionX) *
    (LEVEL - LFractionY) + (FValues[LColumn, LRow + 1] * (LEVEL - LFractionX) +
    FValues[LColumn + 1, LRow + 1] * LFractionX) * LFractionY) div (LEVEL * LEVEL);
end;

procedure TReferenceLightOverlay.PaintField(ASprite: TXcomSurface; AX, AY, AShade: Integer;
  const ARange: TXcomGraphSubset; ATileX, ATileY: Integer);
var
  LX: Integer;
  LY: Integer;
  LLevel: Integer;
  LBase: Integer;
  LSource: Integer;
  LPixels: PByte;
begin
  LPixels := PByte(ASprite.Pixels);
  LBase := AShade * LEVEL;
  for LY := Max(Max(ARange.BegY, 0) - AY, 0) to Min(Min(ARange.EndY, FHeight) - AY, ASprite.Height) - 1 do
    for LX := Max(Max(ARange.BegX, 0) - AX, 0) to Min(Min(ARange.EndX, FWidth) - AX, ASprite.Width) - 1 do
    begin
      LSource := LPixels[LY * ASprite.Width + LX];
      if LSource = 0 then
        Continue;
      LLevel := ShadeAt(AX + LX - ATileX, AY + LY - ATileY);
      if LLevel <> LBase then
        SetColor(AX + LX, AY + LY, ShadedColor(LSource, (LSource and 15) * LEVEL + LLevel));
    end;
end;

procedure TReferenceLightOverlay.PaintLevel(ASprite: TXcomSurface; AX, AY, ALevel: Integer;
  const ARange: TXcomGraphSubset);
var
  LX: Integer;
  LY: Integer;
  LSource: Integer;
  LPixels: PByte;
begin
  LPixels := PByte(ASprite.Pixels);
  for LY := Max(Max(ARange.BegY, 0) - AY, 0) to Min(Min(ARange.EndY, FHeight) - AY, ASprite.Height) - 1 do
    for LX := Max(Max(ARange.BegX, 0) - AX, 0) to Min(Min(ARange.EndX, FWidth) - AX, ASprite.Width) - 1 do
    begin
      LSource := LPixels[LY * ASprite.Width + LX];
      if LSource <> 0 then
        SetColor(AX + LX, AY + LY, ShadedColor(LSource, (LSource and 15) * LEVEL + ALevel));
    end;
end;

end.

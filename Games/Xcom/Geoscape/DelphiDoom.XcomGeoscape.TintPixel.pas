{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the pixel of a veil of colors: a color  }
{  with an opacity, laid over another (issue 212)                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomGeoscape.TintPixel;

interface

type
  /// <summary>
  ///   A pixel of a veil is $AARRGGBB: the color in the three low bytes and the opacity in the top one (255: the
  ///   color, 0: nothing)
  /// </summary>
  TXcomTintPixel = class
  public
    /// <summary>The pixel for a color of 0..255 channels and an opacity of 0..1 (clamped)</summary>
    class function Make(ARed, AGreen, ABlue: Integer; AOpacity: Double): Cardinal; static;
    /// <summary>The veil AOver laid over the veil AUnder: what a pixel under both sees</summary>
    class function Over(AUnder, AOver: Cardinal): Cardinal; static;
  end;

implementation

class function TXcomTintPixel.Make(ARed, AGreen, ABlue: Integer; AOpacity: Double): Cardinal;
var
  LAlpha: Integer;
begin
  if AOpacity <= 0 then
    Exit(0);
  if AOpacity >= 1 then
    LAlpha := 255
  else
    LAlpha := Round(AOpacity * 255);
  if ARed < 0 then
    ARed := 0
  else if ARed > 255 then
    ARed := 255;
  if AGreen < 0 then
    AGreen := 0
  else if AGreen > 255 then
    AGreen := 255;
  if ABlue < 0 then
    ABlue := 0
  else if ABlue > 255 then
    ABlue := 255;
  Result := (Cardinal(LAlpha) shl 24) or (Cardinal(ARed) shl 16) or (Cardinal(AGreen) shl 8) or Cardinal(ABlue);
end;

class function TXcomTintPixel.Over(AUnder, AOver: Cardinal): Cardinal;
var
  LUnderAlpha, LOverAlpha, LAlpha, LRed, LGreen, LBlue: Cardinal;
begin
  LOverAlpha := AOver shr 24;
  if LOverAlpha = 0 then
    Exit(AUnder);
  LUnderAlpha := AUnder shr 24;
  if (LUnderAlpha = 0) or (LOverAlpha = 255) then
    Exit(AOver);
  // the opacity of the two together, and the colors weighted by what each lets through
  LAlpha := LOverAlpha + (LUnderAlpha * (255 - LOverAlpha) + 127) div 255;
  LRed := (((AOver shr 16) and $FF) * LOverAlpha * 255 + ((AUnder shr 16) and $FF) * LUnderAlpha * (255 - LOverAlpha))
    div (LAlpha * 255);
  LGreen := (((AOver shr 8) and $FF) * LOverAlpha * 255 + ((AUnder shr 8) and $FF) * LUnderAlpha * (255 - LOverAlpha))
    div (LAlpha * 255);
  LBlue := ((AOver and $FF) * LOverAlpha * 255 + (AUnder and $FF) * LUnderAlpha * (255 - LOverAlpha))
    div (LAlpha * 255);
  Result := (LAlpha shl 24) or (LRed shl 16) or (LGreen shl 8) or LBlue;
end;

end.

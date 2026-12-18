{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape drawing library - the transparency tables      }
{  (Mod::createTransparencyLUT) Derived from OpenXcom (the OpenXcom            }
{  Developers), available under the GNU General Public License, version 3 or   }
{  (at your option) any later version; see Games\Xcom\Formats\README.md for    }
{  the license of this unit                                                    }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomBattlescape.TransparencyTable;

interface

uses
  System.SysUtils, System.Math, DelphiDoom.Xcom.Types, DelphiDoom.Xcom.Palette, DelphiDoom.XcomMod.Ruleset;

type
  /// <summary>
  ///   The lookup tables of the transparency that the particles are drawn with: for every tint of the ruleset, four
  ///   levels of opacity, and for every level the palette index that is closest to the color of the pixel under it
  ///   mixed with the tint (Mod::createTransparencyLUT). The result is 1024 bytes per tint: tint * 1024 + level * 256
  ///   + pixel, with the level from 0 (opacity 1) to 3
  /// </summary>
  TXcomTransparencyTable = class
  public
    /// <summary>The tables of all the tints: for each, four levels of 256 palette indexes</summary>
    /// <param name="APalette">The palette of the battlescape (PAL_BATTLESCAPE)</param>
    /// <param name="ATints">The tints of the ruleset (Mod::getTransparencies)</param>
    class function Build(const APalette: TXcomPalette; const ATints: TArray<TXcomTransparencyColor>): TBytes; static;
    /// <summary>
    ///   The color Build looks for in the palette, not rounded to it: AUnder ($FFRRGGBB) mixed with the tint at the
    ///   level (0 to 3) of a particle (issue 211)
    /// </summary>
    class function Blend(AUnder: Cardinal; const ATint: TXcomTransparencyColor; ALevel: Integer): Cardinal; static;
  end;

implementation

uses
  DelphiDoom.Palette.NearestColor;

{ TXcomTransparencyTable }

class function TXcomTransparencyTable.Blend(AUnder: Cardinal; const ATint: TXcomTransparencyColor;
  ALevel: Integer): Cardinal;
var
  LStep: Integer;
  LKept: Single;

  function Channel(AShift: Cardinal; APart: Integer): Cardinal;
  begin
    Result := Cardinal(Min(255, Floor(Integer((AUnder shr AShift) and $FF) * LKept + APart * LStep + 0.5)))
      shl AShift;
  end;

begin
  LStep := EnsureRange((ALevel + 1) * ATint.Unused, 0, 64);
  LKept := 1.0 - Sqr(LStep / 64.0);
  Result := $FF000000 or Channel(16, ATint.R) or Channel(8, ATint.G) or Channel(0, ATint.B);
end;

class function TXcomTransparencyTable.Build(const APalette: TXcomPalette;
  const ATints: TArray<TXcomTransparencyColor>): TBytes;
const
  OPACITY_MAX = 4;
var
  LTint: Integer;
  LOpacity: Integer;
  LOpacityStep: Integer;
  LCurrent: Integer;
  LCo: Single;
  LTo: Single;
  LRed: Integer;
  LGreen: Integer;
  LBlue: Integer;
  LClosest: Integer;
  LPosition: Integer;
  LSingle: Single;

  function RoundFloat(AValue: Single): Integer;
  begin
    // Round(float): ceil(x - 0.5) below zero, floor(x + 0.5) otherwise
    if AValue < 0 then
      Result := Ceil(AValue - 0.5)
    else
      Result := Floor(AValue + 0.5);
  end;

begin
  SetLength(Result, Length(ATints) * 256 * OPACITY_MAX);
  LPosition := 0;
  for LTint := 0 to High(ATints) do
    for LOpacity := 1 to OPACITY_MAX do
    begin
      LOpacityStep := EnsureRange(LOpacity * ATints[LTint].Unused, 0, 64);
      LSingle := LOpacityStep / 64.0;
      LCo := 1.0 - LSingle * LSingle;
      LTo := LOpacityStep * 1.0;
      for LCurrent := 0 to 255 do
      begin
        LRed := Min(255, RoundFloat(Single(APalette.Colors[LCurrent].Red * LCo) + Single(ATints[LTint].R * LTo)));
        LGreen := Min(255, RoundFloat(Single(APalette.Colors[LCurrent].Green * LCo) + Single(ATints[LTint].G * LTo)));
        LBlue := Min(255, RoundFloat(Single(APalette.Colors[LCurrent].Blue * LCo) + Single(ATints[LTint].B * LTo)));
        LClosest := LCurrent;
        // opacity zero keeps the color, and the transparent color stays the same; the search skips index 0 and
        // takes the first of the nearest, as TNearestColor does (TXcomColor read as a Cardinal has the red as its
        // low byte)
        if (LOpacityStep <> 0) and (LCurrent <> 0) then
          LClosest := TNearestColor.Find(PCardinal(@APalette.Colors[0]),
            Cardinal(LRed) or (Cardinal(LGreen) shl 8) or (Cardinal(LBlue) shl 16), 1, 255);
        Result[LPosition] := LClosest;
        Inc(LPosition);
      end;
    end;
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the colors of SVG (issue 217): #rgb,     }
{  #rrggbb, rgb(), the common names                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgColorReader;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   Reads a color of SVG into $FFRRGGBB: '#rgb', '#rrggbb', 'rgb(r, g, b)' with numbers 0..255 or percentages,
  ///   and the names of the colors of HTML 4 plus orange, brown, pink and transparent (alpha 0). Other names are
  ///   not colors
  /// </summary>
  TXcomSvgColorReader = class
  strict private
    class function TryReadHex(const AText: string; out AColor: Cardinal): Boolean; static;
    class function TryReadFunction(const AText: string; out AColor: Cardinal): Boolean; static;
    class function TryReadName(const AText: string; out AColor: Cardinal): Boolean; static;
  public
    /// <summary>The color of AText; false when it is not one</summary>
    class function TryRead(const AText: string; out AColor: Cardinal): Boolean; static;
  end;

implementation

uses
  DelphiDoom.XcomSurface.SvgNumberReader, DelphiDoom.XcomSurface.SvgFixed;

const
  OPAQUE = $FF000000;
  COLOR_NAMES: array[0..20] of string = ('black', 'silver', 'gray', 'grey', 'white', 'maroon', 'red', 'purple',
    'fuchsia', 'magenta', 'green', 'lime', 'olive', 'yellow', 'navy', 'blue', 'teal', 'aqua', 'cyan', 'orange',
    'brown');
  COLOR_VALUES: array[0..20] of Cardinal = ($000000, $C0C0C0, $808080, $808080, $FFFFFF, $800000, $FF0000, $800080,
    $FF00FF, $FF00FF, $008000, $00FF00, $808000, $FFFF00, $000080, $0000FF, $008080, $00FFFF, $00FFFF, $FFA500,
    $A52A2A);
  PINK = $FFC0CB;

class function TXcomSvgColorReader.TryRead(const AText: string; out AColor: Cardinal): Boolean;
var
  LText: string;
begin
  LText := Trim(AText);
  AColor := 0;
  if LText = '' then
    Exit(False);
  if LText[1] = '#' then
    Result := TryReadHex(LText, AColor)
  else if SameText(Copy(LText, 1, 4), 'rgb(') then
    Result := TryReadFunction(LText, AColor)
  else
    Result := TryReadName(LText, AColor);
end;

class function TXcomSvgColorReader.TryReadHex(const AText: string; out AColor: Cardinal): Boolean;
var
  LValue: Integer;
  LDigits: string;
begin
  LDigits := Copy(AText, 2, MaxInt);
  Result := ((Length(LDigits) = 3) or (Length(LDigits) = 6)) and TryStrToInt('$' + LDigits, LValue);
  if not Result then
    Exit;
  if Length(LDigits) = 3 then
    // #abc is #aabbcc
    AColor := OPAQUE or (Cardinal((LValue shr 8) and $F) * $110000) or (Cardinal((LValue shr 4) and $F) * $1100)
      or (Cardinal(LValue and $F) * $11)
  else
    AColor := OPAQUE or Cardinal(LValue);
end;

class function TXcomSvgColorReader.TryReadFunction(const AText: string; out AColor: Cardinal): Boolean;
var
  LReader: TXcomSvgNumberReader;
  LIndex: Integer;
  LValue: Int64;
  LPercent: Boolean;
  LChannel: Int64;
  LClose: Integer;
begin
  LClose := Pos(')', AText);
  Result := LClose > 0;
  if not Result then
    Exit;
  LReader := TXcomSvgNumberReader.Create(Copy(AText, 5, LClose - 5));
  AColor := OPAQUE;
  for LIndex := 0 to 2 do
  begin
    if not LReader.TryReadLength(LValue, LPercent) then
      Exit(False);
    // a percentage was divided by 100: 1.0 is 255
    if LPercent then
      LChannel := TXcomSvgFixed.Round(LValue * 255)
    else
      LChannel := TXcomSvgFixed.Round(LValue);
    if LChannel < 0 then
      LChannel := 0
    else if LChannel > 255 then
      LChannel := 255;
    AColor := AColor or (Cardinal(LChannel) shl ((2 - LIndex) * 8));
  end;
end;

class function TXcomSvgColorReader.TryReadName(const AText: string; out AColor: Cardinal): Boolean;
var
  LIndex: Integer;
begin
  Result := True;
  if SameText(AText, 'transparent') then
  begin
    AColor := 0;
    Exit;
  end;
  if SameText(AText, 'pink') then
  begin
    AColor := OPAQUE or PINK;
    Exit;
  end;
  for LIndex := 0 to High(COLOR_NAMES) do
    if SameText(AText, COLOR_NAMES[LIndex]) then
    begin
      AColor := OPAQUE or COLOR_VALUES[LIndex];
      Exit;
    end;
  Result := False;
end;

end.

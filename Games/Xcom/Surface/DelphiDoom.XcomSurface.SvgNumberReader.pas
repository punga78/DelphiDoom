{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the numbers of an SVG read as fixed      }
{  point numbers (issue 217): path data, lists, lengths                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgNumberReader;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   Reads numbers from the text of an attribute, one after the other, as SVG writes them: '-1.5e2', '.5', '10px',
  ///   separated by spaces and commas or by nothing ('1-2' are two numbers, '0.5.5' too). The value is a fixed point
  ///   number (16 bits of fraction) computed with whole numbers only: the same on every platform. At most 12
  ///   significant digits are read, the others only move the point
  /// </summary>
  TXcomSvgNumberReader = record
  strict private
    FText: string;
    FPosition: Integer;
    function Peek: Char;
    procedure SkipUnit;
  public
    /// <summary>A reader at the start of AText</summary>
    class function Create(const AText: string): TXcomSvgNumberReader; static;
    /// <summary>Skips the spaces and at most one comma</summary>
    procedure SkipSeparators;
    /// <summary>True when only spaces and commas are left</summary>
    function AtEnd: Boolean;
    /// <summary>The next character that is not a separator (#0 at the end), not read</summary>
    function NextChar: Char;
    /// <summary>Reads the character NextChar gives</summary>
    procedure Skip;
    /// <summary>Reads a number (no unit after it); false (nothing read) when the text does not start with one</summary>
    function TryReadNumber(out AValue: Int64): Boolean;
    /// <summary>Reads a number of an attribute: a unit after it is skipped, '%' divides it by 100</summary>
    function TryReadLength(out AValue: Int64; out APercent: Boolean): Boolean;
    /// <summary>Reads a flag of an arc: '0' or '1', also without a separator after it</summary>
    function TryReadFlag(out AValue: Boolean): Boolean;
    /// <summary>The number in a whole text ('12.5px'); ADefault when there is none</summary>
    class function NumberOf(const AText: string; ADefault: Int64): Int64; static;
    /// <summary>The numbers of a list ('1 2,3'); stops at the first thing that is not one</summary>
    class function NumbersOf(const AText: string): TArray<Int64>; static;
  end;

implementation

uses
  DelphiDoom.XcomSurface.SvgFixed;

const
  MAX_DIGITS = 12;
  POWERS: array[0..18] of Int64 = (1, 10, 100, 1000, 10000, 100000, 1000000, 10000000, 100000000, 1000000000,
    10000000000, 100000000000, 1000000000000, 10000000000000, 100000000000000, 1000000000000000,
    10000000000000000, 100000000000000000, 1000000000000000000);
  // a value too large for a coordinate stops here (a sixteenth of the range of Int64)
  LARGEST = Int64(1) shl 58;

class function TXcomSvgNumberReader.Create(const AText: string): TXcomSvgNumberReader;
begin
  Result.FText := AText;
  Result.FPosition := 1;
end;

function TXcomSvgNumberReader.Peek: Char;
begin
  if FPosition <= Length(FText) then
    Result := FText[FPosition]
  else
    Result := #0;
end;

procedure TXcomSvgNumberReader.SkipUnit;
begin
  // a unit after the number of an attribute (px, pt...) is read and not used: the units are those of the user
  while CharInSet(Peek, ['a'..'z', 'A'..'Z']) do
    Inc(FPosition);
end;

procedure TXcomSvgNumberReader.SkipSeparators;
begin
  while CharInSet(Peek, [' ', #9, #10, #13]) do
    Inc(FPosition);
  if Peek = ',' then
  begin
    Inc(FPosition);
    while CharInSet(Peek, [' ', #9, #10, #13]) do
      Inc(FPosition);
  end;
end;

function TXcomSvgNumberReader.AtEnd: Boolean;
begin
  SkipSeparators;
  Result := FPosition > Length(FText);
end;

function TXcomSvgNumberReader.NextChar: Char;
begin
  SkipSeparators;
  Result := Peek;
end;

procedure TXcomSvgNumberReader.Skip;
begin
  SkipSeparators;
  if FPosition <= Length(FText) then
    Inc(FPosition);
end;

function TXcomSvgNumberReader.TryReadNumber(out AValue: Int64): Boolean;
var
  LStart: Integer;
  LNegative: Boolean;
  LMantissa: Int64;
  LDigits: Integer;
  LExponent: Integer;
  LExponentValue: Integer;
  LExponentNegative: Boolean;
  LAnyDigit: Boolean;
  LSave: Integer;
  LScaled: Int64;
begin
  AValue := 0;
  SkipSeparators;
  LStart := FPosition;
  LNegative := False;
  if CharInSet(Peek, ['+', '-']) then
  begin
    LNegative := Peek = '-';
    Inc(FPosition);
  end;
  LMantissa := 0;
  LDigits := 0;
  LExponent := 0;
  LAnyDigit := False;
  while CharInSet(Peek, ['0'..'9']) do
  begin
    LAnyDigit := True;
    if (LDigits < MAX_DIGITS) and ((LMantissa > 0) or (Peek <> '0')) then
    begin
      LMantissa := LMantissa * 10 + Ord(Peek) - Ord('0');
      Inc(LDigits);
    end
    else if LMantissa > 0 then
      // a digit past the ones that are kept still counts for the place of the point
      Inc(LExponent);
    Inc(FPosition);
  end;
  if Peek = '.' then
  begin
    Inc(FPosition);
    while CharInSet(Peek, ['0'..'9']) do
    begin
      LAnyDigit := True;
      if LDigits < MAX_DIGITS then
      begin
        LMantissa := LMantissa * 10 + Ord(Peek) - Ord('0');
        if LMantissa > 0 then
          Inc(LDigits);
        Dec(LExponent);
      end;
      Inc(FPosition);
    end;
  end;
  if not LAnyDigit then
  begin
    FPosition := LStart;
    Exit(False);
  end;
  // an exponent: 'e' followed by a number ('em' of a unit is not one)
  if CharInSet(Peek, ['e', 'E']) then
  begin
    LSave := FPosition;
    Inc(FPosition);
    LExponentNegative := False;
    if CharInSet(Peek, ['+', '-']) then
    begin
      LExponentNegative := Peek = '-';
      Inc(FPosition);
    end;
    if CharInSet(Peek, ['0'..'9']) then
    begin
      LExponentValue := 0;
      while CharInSet(Peek, ['0'..'9']) do
      begin
        if LExponentValue < 1000 then
          LExponentValue := LExponentValue * 10 + Ord(Peek) - Ord('0');
        Inc(FPosition);
      end;
      if LExponentNegative then
        Dec(LExponent, LExponentValue)
      else
        Inc(LExponent, LExponentValue);
    end
    else
      FPosition := LSave;
  end;
  // mantissa x 10^exponent x 65536, rounded half away from zero
  LScaled := LMantissa * TXcomSvgFixed.ONE;
  if LExponent >= 0 then
  begin
    while (LExponent > 0) and (LScaled < LARGEST) do
    begin
      LScaled := LScaled * 10;
      Dec(LExponent);
    end;
    if LScaled > LARGEST then
      LScaled := LARGEST;
  end
  else if -LExponent > High(POWERS) then
    LScaled := 0
  else
    LScaled := (LScaled + POWERS[-LExponent] div 2) div POWERS[-LExponent];
  if LNegative then
    AValue := -LScaled
  else
    AValue := LScaled;
  Result := True;
end;

function TXcomSvgNumberReader.TryReadLength(out AValue: Int64; out APercent: Boolean): Boolean;
begin
  APercent := False;
  Result := TryReadNumber(AValue);
  if Result then
    SkipUnit;
  if Result and (Peek = '%') then
  begin
    Inc(FPosition);
    APercent := True;
    AValue := AValue div 100;
  end;
end;

function TXcomSvgNumberReader.TryReadFlag(out AValue: Boolean): Boolean;
begin
  AValue := False;
  SkipSeparators;
  Result := CharInSet(Peek, ['0', '1']);
  if Result then
  begin
    AValue := Peek = '1';
    Inc(FPosition);
  end;
end;

class function TXcomSvgNumberReader.NumberOf(const AText: string; ADefault: Int64): Int64;
var
  LReader: TXcomSvgNumberReader;
begin
  LReader := TXcomSvgNumberReader.Create(AText);
  if not LReader.TryReadNumber(Result) then
    Result := ADefault;
end;

class function TXcomSvgNumberReader.NumbersOf(const AText: string): TArray<Int64>;
var
  LReader: TXcomSvgNumberReader;
  LValue: Int64;
begin
  Result := nil;
  LReader := TXcomSvgNumberReader.Create(AText);
  while LReader.TryReadNumber(LValue) do
  begin
    Result := Result + [LValue];
    LReader.SkipUnit;
  end;
end;

end.

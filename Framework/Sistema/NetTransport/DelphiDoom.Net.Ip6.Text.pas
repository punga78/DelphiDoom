{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - the text of an IPv6 address             }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Ip6.Text;
{$I DelphiDoom.Net.Transport.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Datagram6.Types;

type
  /// <summary>
  ///   IPv6 addresses to text and back, in pure Pascal (no resolver, no Winsock): the compressed form of RFC 5952
  ///   ("2001:db8::1"), "[address]:port" and a numeric scope after a percent sign ("fe80::1%3"). Names of
  ///   interfaces are not understood: the scope is a number
  /// </summary>
  TNetIp6Text = class sealed
  strict private
    class function ParseGroups(const AText: string; AAllowDotted: Boolean;
      var AGroups: TArray<Word>): Boolean; static;
    class function ParseDotted(const AText: string; var AGroups: TArray<Word>): Boolean; static;
    class function ParseNumber(const AText: string; AMaximum: Cardinal; out AValue: Cardinal): Boolean; static;
  public
    /// <summary>The compressed form: lowercase, the first longest run of two or more zero groups as "::"</summary>
    class function Format(const AIp: TNetIp6Bytes): string; static;
    /// <summary>"[address]:port" ("[address%scope]:port" with a scope)</summary>
    class function FormatEndpoint(const AAddress: TNetDatagramAddress6): string; static;
    /// <summary>
    ///   The address alone: eight groups, or fewer with one "::", the last two groups may be a dotted IPv4
    ///   address. False for anything else (no brackets, no port, no scope here)
    /// </summary>
    class function TryParse(const AText: string; out AIp: TNetIp6Bytes): Boolean; static;
    /// <summary>
    ///   "address", "address%scope", "[address]" or "[address]:port" (the scope inside the brackets): False when
    ///   the text is none of them; AHasPort tells if a port was there, otherwise the port is 0
    /// </summary>
    class function TryParseEndpoint(const AText: string; out AAddress: TNetDatagramAddress6;
      out AHasPort: Boolean): Boolean; static;
  end;

implementation

class function TNetIp6Text.Format(const AIp: TNetIp6Bytes): string;
var
  LGroups: array[0..7] of Word;
  LIndex, LRun, LBestStart, LBestLength, LRunStart: Integer;
begin
  for LIndex := 0 to 7 do
    LGroups[LIndex] := (Word(AIp[LIndex * 2]) shl 8) or AIp[LIndex * 2 + 1];
  // the first longest run of zero groups, if it has two or more
  LBestStart := -1;
  LBestLength := 0;
  LRunStart := -1;
  LRun := 0;
  for LIndex := 0 to 7 do
    if LGroups[LIndex] = 0 then
    begin
      if LRun = 0 then
        LRunStart := LIndex;
      Inc(LRun);
      if LRun > LBestLength then
      begin
        LBestLength := LRun;
        LBestStart := LRunStart;
      end;
    end
    else
      LRun := 0;
  if LBestLength < 2 then
    LBestStart := -1;

  Result := '';
  LIndex := 0;
  while LIndex < 8 do
  begin
    if LIndex = LBestStart then
    begin
      Result := Result + '::';
      Inc(LIndex, LBestLength);
      Continue;
    end;
    if (Result <> '') and (Result[Length(Result)] <> ':') then
      Result := Result + ':';
    Result := Result + LowerCase(IntToHex(LGroups[LIndex], 1));
    Inc(LIndex);
  end;
end;

class function TNetIp6Text.FormatEndpoint(const AAddress: TNetDatagramAddress6): string;
begin
  Result := '[' + Format(AAddress.Ip);
  if AAddress.ScopeId <> 0 then
    Result := Result + '%' + UIntToStr(AAddress.ScopeId);
  Result := Result + ']:' + IntToStr(AAddress.Port);
end;

class function TNetIp6Text.ParseNumber(const AText: string; AMaximum: Cardinal; out AValue: Cardinal): Boolean;
var
  LIndex: Integer;
  LValue: UInt64;
begin
  AValue := 0;
  Result := (AText <> '') and (Length(AText) <= 10);
  if not Result then
    Exit;
  LValue := 0;
  for LIndex := 1 to Length(AText) do
  begin
    if not CharInSet(AText[LIndex], ['0'..'9']) then
      Exit(False);
    LValue := LValue * 10 + UInt64(Ord(AText[LIndex]) - Ord('0'));
  end;
  Result := LValue <= AMaximum;
  if Result then
    AValue := Cardinal(LValue);
end;

class function TNetIp6Text.ParseDotted(const AText: string; var AGroups: TArray<Word>): Boolean;
var
  LParts: TArray<string>;
  LValues: array[0..3] of Cardinal;
  LIndex: Integer;
begin
  LParts := AText.Split(['.']);
  Result := Length(LParts) = 4;
  if not Result then
    Exit;
  for LIndex := 0 to 3 do
    if (Length(LParts[LIndex]) > 3) or not ParseNumber(LParts[LIndex], 255, LValues[LIndex]) then
      Exit(False);
  AGroups := AGroups + [Word((LValues[0] shl 8) or LValues[1]), Word((LValues[2] shl 8) or LValues[3])];
end;

class function TNetIp6Text.ParseGroups(const AText: string; AAllowDotted: Boolean;
  var AGroups: TArray<Word>): Boolean;
var
  LParts: TArray<string>;
  LIndex, LDigit: Integer;
  LValue: Cardinal;
begin
  Result := True;
  if AText = '' then
    Exit;
  LParts := AText.Split([':']);
  for LIndex := 0 to High(LParts) do
  begin
    if LParts[LIndex] = '' then
      Exit(False);
    if Pos('.', LParts[LIndex]) > 0 then
    begin
      // a dotted IPv4 address is only the end of the whole address
      if (not AAllowDotted) or (LIndex <> High(LParts)) then
        Exit(False);
      Exit(ParseDotted(LParts[LIndex], AGroups));
    end;
    if Length(LParts[LIndex]) > 4 then
      Exit(False);
    LValue := 0;
    for LDigit := 1 to Length(LParts[LIndex]) do
    begin
      if not CharInSet(LParts[LIndex][LDigit], ['0'..'9', 'a'..'f', 'A'..'F']) then
        Exit(False);
      LValue := LValue * 16 + Cardinal(StrToInt('$' + LParts[LIndex][LDigit]));
    end;
    AGroups := AGroups + [Word(LValue)];
  end;
end;

class function TNetIp6Text.TryParse(const AText: string; out AIp: TNetIp6Bytes): Boolean;
var
  LHeadGroups, LTailGroups, LAll: TArray<Word>;
  LPosition, LIndex, LMissing: Integer;
begin
  AIp := Default(TNetIp6Bytes);
  Result := False;
  LPosition := Pos('::', AText);
  if LPosition = 0 then
  begin
    if not ParseGroups(AText, True, LAll) or (Length(LAll) <> 8) then
      Exit;
  end
  else
  begin
    // only one "::", and not ":::"
    if (Pos('::', Copy(AText, LPosition + 1, MaxInt)) > 0) or (Copy(AText, LPosition + 2, 1) = ':') then
      Exit;
    if not ParseGroups(Copy(AText, 1, LPosition - 1), False, LHeadGroups) then
      Exit;
    if not ParseGroups(Copy(AText, LPosition + 2, MaxInt), True, LTailGroups) then
      Exit;
    LMissing := 8 - Length(LHeadGroups) - Length(LTailGroups);
    // "::" stands for at least one group of zeros
    if LMissing < 1 then
      Exit;
    LAll := LHeadGroups;
    for LIndex := 1 to LMissing do
      LAll := LAll + [Word(0)];
    LAll := LAll + LTailGroups;
  end;
  for LIndex := 0 to 7 do
  begin
    AIp[LIndex * 2] := Byte(LAll[LIndex] shr 8);
    AIp[LIndex * 2 + 1] := Byte(LAll[LIndex] and $FF);
  end;
  Result := True;
end;

class function TNetIp6Text.TryParseEndpoint(const AText: string; out AAddress: TNetDatagramAddress6;
  out AHasPort: Boolean): Boolean;
var
  LHost, LRest, LScope: string;
  LClose, LPercent: Integer;
  LNumber: Cardinal;
begin
  AAddress := Default(TNetDatagramAddress6);
  AHasPort := False;
  Result := False;
  LRest := '';
  if (AText <> '') and (AText[1] = '[') then
  begin
    LClose := Pos(']', AText);
    if LClose = 0 then
      Exit;
    LHost := Copy(AText, 2, LClose - 2);
    LRest := Copy(AText, LClose + 1, MaxInt);
    if LRest <> '' then
    begin
      if LRest[1] <> ':' then
        Exit;
      if not ParseNumber(Copy(LRest, 2, MaxInt), $FFFF, LNumber) then
        Exit;
      AAddress.Port := Word(LNumber);
      AHasPort := True;
    end;
  end
  else
    LHost := AText;
  LPercent := Pos('%', LHost);
  if LPercent > 0 then
  begin
    LScope := Copy(LHost, LPercent + 1, MaxInt);
    LHost := Copy(LHost, 1, LPercent - 1);
    if not ParseNumber(LScope, High(Cardinal), LNumber) then
      Exit;
    AAddress.ScopeId := LNumber;
  end;
  Result := TryParse(LHost, AAddress.Ip);
  if not Result then
  begin
    AAddress := Default(TNetDatagramAddress6);
    AHasPort := False;
  end;
end;

end.

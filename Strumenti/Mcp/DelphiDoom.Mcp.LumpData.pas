{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - bytes of a lump as JSON text                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LumpData;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Types;

type
  /// <summary>
  ///   The three ways a lump travels in JSON: "text" (one character per byte, 0..255, as the
  ///   engine reads text lumps), "hex" (two digits per byte) and "base64" (without line breaks)
  /// </summary>
  TMcpLumpData = class
  strict private
    class function HexToBytes(const AText: string): TBytes; static;
    class function TextToBytes(const AText: string): TBytes; static;
  public
    /// <summary>
    ///   The bytes given by at most one of the fields text, hex and base64 of AObject; none means
    ///   an empty lump (a marker). EMcpToolException for two fields, bad digits or more than
    ///   AMaximumBytes bytes
    /// </summary>
    class function Decode(const AObject: TJSONObject; AMaximumBytes: Integer): TBytes; static;
    /// <summary>The bytes in the format "text", "hex" or "base64"</summary>
    class function Encode(const ABytes: TBytes; const AFormat: string): string; static;
    /// <summary>True for "text", "hex" and "base64"</summary>
    class function IsFormat(const AFormat: string): Boolean; static;
  end;

implementation

uses
  System.NetEncoding;

const
  FORMAT_TEXT = 'text';
  FORMAT_HEX = 'hex';
  FORMAT_BASE64 = 'base64';
  HEX_DIGITS = '0123456789ABCDEF';
  FORMATS: array[0..2] of string = (FORMAT_TEXT, FORMAT_HEX, FORMAT_BASE64);

resourcestring
  STwoFormats = 'Give the data of a lump with only one of text, hex and base64';
  SNotString = 'The field "%s" of a lump must be a string';
  SBadHex = 'The hex data has an odd length or a character that is not a hex digit';
  SBadText = 'The text of a lump may contain only characters from #0 to #255 (one byte each)';
  SBadBase64 = 'The base64 data is not valid';
  STooLarge = 'The data of the lumps is larger than %d bytes';
  SUnknownFormat = 'Unknown format "%s": use text, hex or base64';

{ TMcpLumpData }

class function TMcpLumpData.IsFormat(const AFormat: string): Boolean;
begin
  Result := (AFormat = FORMAT_TEXT) or (AFormat = FORMAT_HEX) or (AFormat = FORMAT_BASE64);
end;

class function TMcpLumpData.HexToBytes(const AText: string): TBytes;
var
  LIndex: Integer;
  LHigh: Integer;
  LLow: Integer;
begin
  if Odd(Length(AText)) then
    raise EMcpToolException.Create(SBadHex);
  SetLength(Result, Length(AText) div 2);
  for LIndex := 0 to High(Result) do
  begin
    LHigh := Pos(UpCase(AText[LIndex * 2 + 1]), HEX_DIGITS) - 1;
    LLow := Pos(UpCase(AText[LIndex * 2 + 2]), HEX_DIGITS) - 1;
    if (LHigh < 0) or (LLow < 0) then
      raise EMcpToolException.Create(SBadHex);
    Result[LIndex] := Byte(LHigh * 16 + LLow);
  end;
end;

class function TMcpLumpData.TextToBytes(const AText: string): TBytes;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AText));
  for LIndex := 1 to Length(AText) do
  begin
    if Ord(AText[LIndex]) > 255 then
      raise EMcpToolException.Create(SBadText);
    Result[LIndex - 1] := Byte(Ord(AText[LIndex]));
  end;
end;

class function TMcpLumpData.Decode(const AObject: TJSONObject; AMaximumBytes: Integer): TBytes;
var
  LFormat: string;
  LFound: string;
  LValue: TJSONValue;
  LText: string;
begin
  LFound := '';
  for LFormat in FORMATS do
  begin
    LValue := AObject.GetValue(LFormat);
    if not Assigned(LValue) or (LValue is TJSONNull) then
      Continue;
    if LFound <> '' then
      raise EMcpToolException.Create(STwoFormats);
    // TJSONNumber descends from TJSONString: a number is not a text
    if not (LValue is TJSONString) or (LValue is TJSONNumber) then
      raise EMcpToolException.CreateFmt(SNotString, [LFormat]);
    LFound := LFormat;
    LText := TJSONString(LValue).Value;
  end;
  if LFound = '' then
    Exit(nil);
  if LFound = FORMAT_TEXT then
    Result := TextToBytes(LText)
  else if LFound = FORMAT_HEX then
    Result := HexToBytes(LText)
  else
  begin
    try
      Result := TNetEncoding.Base64.DecodeStringToBytes(LText);
    except
      raise EMcpToolException.Create(SBadBase64);
    end;
  end;
  if Length(Result) > AMaximumBytes then
    raise EMcpToolException.CreateFmt(STooLarge, [AMaximumBytes]);
end;

class function TMcpLumpData.Encode(const ABytes: TBytes; const AFormat: string): string;
var
  LIndex: Integer;
  LEncoding: TBase64Encoding;
begin
  if AFormat = FORMAT_TEXT then
  begin
    SetLength(Result, Length(ABytes));
    for LIndex := 0 to High(ABytes) do
      Result[LIndex + 1] := Char(ABytes[LIndex]);
  end
  else if AFormat = FORMAT_HEX then
  begin
    SetLength(Result, Length(ABytes) * 2);
    for LIndex := 0 to High(ABytes) do
    begin
      Result[LIndex * 2 + 1] := HEX_DIGITS[ABytes[LIndex] shr 4 + 1];
      Result[LIndex * 2 + 2] := HEX_DIGITS[ABytes[LIndex] and $0F + 1];
    end;
  end
  else if AFormat = FORMAT_BASE64 then
  begin
    LEncoding := TBase64Encoding.Create(0);
    try
      Result := LEncoding.EncodeBytesToString(ABytes);
    finally
      LEncoding.Free;
    end;
  end
  else
    raise EMcpToolException.CreateFmt(SUnknownFormat, [AFormat]);
end;

end.

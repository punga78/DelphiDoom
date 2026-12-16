{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - fields of a snapshot written one by one           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.StreamFields;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, System.Classes;

type
  /// <summary>
  ///   Writes and reads the fields of a snapshot one at a time, with a fixed size and no padding, so that the bytes are
  ///   the same at 32 and 64 bit and two snapshots of the same state can be compared byte by byte (issue #253). A
  ///   value that cannot be one of its type (a boolean that is not 0 or 1, a string longer than its limit) is
  ///   EWarException; a stream that ends too soon is EReadError, which the snapshots turn into EWarException
  /// </summary>
  TWarStreamFields = class sealed
  public
    /// <summary>A byte</summary>
    class procedure WriteByte(const AStream: TStream; AValue: Byte); static;
    /// <summary>A byte</summary>
    class function ReadByte(const AStream: TStream): Byte; static;
    /// <summary>A boolean as the byte 0 or 1</summary>
    class procedure WriteBoolean(const AStream: TStream; AValue: Boolean); static;
    /// <summary>A boolean written by WriteBoolean; EWarException if the byte is not 0 or 1</summary>
    class function ReadBoolean(const AStream: TStream): Boolean; static;
    /// <summary>A Word, two bytes</summary>
    class procedure WriteWord(const AStream: TStream; AValue: Word); static;
    /// <summary>A Word, two bytes</summary>
    class function ReadWord(const AStream: TStream): Word; static;
    /// <summary>An Integer, four bytes</summary>
    class procedure WriteInteger(const AStream: TStream; AValue: Integer); static;
    /// <summary>An Integer, four bytes</summary>
    class function ReadInteger(const AStream: TStream): Integer; static;
    /// <summary>An Integer that must be in AMinimum..AMaximum; EWarException if it is not</summary>
    class function ReadIntegerIn(const AStream: TStream; AMinimum, AMaximum: Integer): Integer; static;
    /// <summary>A Cardinal, four bytes</summary>
    class procedure WriteCardinal(const AStream: TStream; AValue: Cardinal); static;
    /// <summary>A Cardinal, four bytes</summary>
    class function ReadCardinal(const AStream: TStream): Cardinal; static;
    /// <summary>A Single, its four bytes</summary>
    class procedure WriteSingle(const AStream: TStream; AValue: Single); static;
    /// <summary>A Single, its four bytes</summary>
    class function ReadSingle(const AStream: TStream): Single; static;
    /// <summary>A Double, its eight bytes</summary>
    class procedure WriteDouble(const AStream: TStream; AValue: Double); static;
    /// <summary>A Double, its eight bytes</summary>
    class function ReadDouble(const AStream: TStream): Double; static;
    /// <summary>A string of bytes: its length (an Integer), then the bytes</summary>
    class procedure WriteAnsiString(const AStream: TStream; const AValue: AnsiString); static;
    /// <summary>A string written by WriteAnsiString; EWarException if it is longer than AMaximumLength</summary>
    class function ReadAnsiString(const AStream: TStream; AMaximumLength: Integer): AnsiString; static;
    /// <summary>The bytes: their count (an Integer), then the bytes</summary>
    class procedure WriteBytes(const AStream: TStream; const AValue: TBytes); static;
    /// <summary>Bytes written by WriteBytes; EWarException if there are more than AMaximumLength</summary>
    class function ReadBytes(const AStream: TStream; AMaximumLength: Integer): TBytes; static;
  end;

resourcestring
  SWarStreamFieldBad = 'A field of the saved state has a value that it cannot have';

implementation

uses
  DelphiDoom.War.Types;

{ TWarStreamFields }

class procedure TWarStreamFields.WriteByte(const AStream: TStream; AValue: Byte);
begin
  AStream.WriteBuffer(AValue, SizeOf(AValue));
end;

class function TWarStreamFields.ReadByte(const AStream: TStream): Byte;
begin
  AStream.ReadBuffer(Result, SizeOf(Result));
end;

class procedure TWarStreamFields.WriteBoolean(const AStream: TStream; AValue: Boolean);
begin
  WriteByte(AStream, Ord(AValue));
end;

class function TWarStreamFields.ReadBoolean(const AStream: TStream): Boolean;
var
  LValue: Byte;
begin
  LValue := ReadByte(AStream);
  if LValue > 1 then
    raise EWarException.Create(SWarStreamFieldBad);
  Result := LValue = 1;
end;

class procedure TWarStreamFields.WriteWord(const AStream: TStream; AValue: Word);
begin
  AStream.WriteBuffer(AValue, SizeOf(AValue));
end;

class function TWarStreamFields.ReadWord(const AStream: TStream): Word;
begin
  AStream.ReadBuffer(Result, SizeOf(Result));
end;

class procedure TWarStreamFields.WriteInteger(const AStream: TStream; AValue: Integer);
begin
  AStream.WriteBuffer(AValue, SizeOf(AValue));
end;

class function TWarStreamFields.ReadInteger(const AStream: TStream): Integer;
begin
  AStream.ReadBuffer(Result, SizeOf(Result));
end;

class function TWarStreamFields.ReadIntegerIn(const AStream: TStream; AMinimum, AMaximum: Integer): Integer;
begin
  Result := ReadInteger(AStream);
  if (Result < AMinimum) or (Result > AMaximum) then
    raise EWarException.Create(SWarStreamFieldBad);
end;

class procedure TWarStreamFields.WriteCardinal(const AStream: TStream; AValue: Cardinal);
begin
  AStream.WriteBuffer(AValue, SizeOf(AValue));
end;

class function TWarStreamFields.ReadCardinal(const AStream: TStream): Cardinal;
begin
  AStream.ReadBuffer(Result, SizeOf(Result));
end;

class procedure TWarStreamFields.WriteSingle(const AStream: TStream; AValue: Single);
begin
  AStream.WriteBuffer(AValue, SizeOf(AValue));
end;

class function TWarStreamFields.ReadSingle(const AStream: TStream): Single;
begin
  AStream.ReadBuffer(Result, SizeOf(Result));
end;

class procedure TWarStreamFields.WriteDouble(const AStream: TStream; AValue: Double);
begin
  AStream.WriteBuffer(AValue, SizeOf(AValue));
end;

class function TWarStreamFields.ReadDouble(const AStream: TStream): Double;
begin
  AStream.ReadBuffer(Result, SizeOf(Result));
end;

class procedure TWarStreamFields.WriteAnsiString(const AStream: TStream; const AValue: AnsiString);
begin
  WriteInteger(AStream, Length(AValue));
  if Length(AValue) > 0 then
    AStream.WriteBuffer(AValue[1], Length(AValue));
end;

class function TWarStreamFields.ReadAnsiString(const AStream: TStream; AMaximumLength: Integer): AnsiString;
var
  LLength: Integer;
begin
  LLength := ReadIntegerIn(AStream, 0, AMaximumLength);
  SetLength(Result, LLength);
  if LLength > 0 then
    AStream.ReadBuffer(Result[1], LLength);
end;

class procedure TWarStreamFields.WriteBytes(const AStream: TStream; const AValue: TBytes);
begin
  WriteInteger(AStream, Length(AValue));
  if Length(AValue) > 0 then
    AStream.WriteBuffer(AValue[0], Length(AValue));
end;

class function TWarStreamFields.ReadBytes(const AStream: TStream; AMaximumLength: Integer): TBytes;
var
  LLength: Integer;
begin
  LLength := ReadIntegerIn(AStream, 0, AMaximumLength);
  SetLength(Result, LLength);
  if LLength > 0 then
    AStream.ReadBuffer(Result[0], LLength);
end;

end.

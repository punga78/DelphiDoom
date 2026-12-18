{******************************************************************************}
{                                                                              }
{  DelphiDoom: console library - the bytes of a cheat                          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Console.CheatSequenceReader;

{$I DelphiDoom.Console.inc}

interface

type
  /// <summary>Makes the sequence of a cheat from the constant array of the game (old get_cheatseq_string)</summary>
  TCheatSequenceReader = class
  public
    /// <summary>
    ///   The bytes up to the end mark $FF, which is not part of the sequence. The first byte is
    ///   always taken. Without the end mark the array is wrong
    /// </summary>
    class function FromBytes(const ABytes: array of Byte): AnsiString; static;
    /// <summary>
    ///   The same for the arrays of characters of the games (the get_cheatseq_string of m_cheat
    ///   with an array of AnsiChar)
    /// </summary>
    class function FromChars(const AChars: array of AnsiChar): AnsiString; static;
    /// <summary>
    ///   The same for a string with the end mark (the get_cheatseq_string of m_cheat with an
    ///   AnsiString). The old code read past the end of a string without the end mark
    /// </summary>
    class function FromString(const AText: AnsiString): AnsiString; static;
  end;

implementation

uses
  DelphiDoom.Console.Types;

const
  STheSequenceOfTheCheatHasNoEnd = 'The sequence of the cheat has no end mark';
  END_MARK = $FF;

{ TCheatSequenceReader }

class function TCheatSequenceReader.FromBytes(const ABytes: array of Byte): AnsiString;
var
  LIndex: Integer;
begin
  Result := '';
  LIndex := 0;
  repeat
    if LIndex > High(ABytes) then
      raise EConsoleException.Create(STheSequenceOfTheCheatHasNoEnd);
    Result := Result + AnsiChar(ABytes[LIndex]);
    Inc(LIndex);
    if LIndex > High(ABytes) then
      raise EConsoleException.Create(STheSequenceOfTheCheatHasNoEnd);
  until ABytes[LIndex] = END_MARK;
end;

class function TCheatSequenceReader.FromChars(const AChars: array of AnsiChar): AnsiString;
var
  LBytes: TArray<Byte>;
  LIndex: Integer;
begin
  SetLength(LBytes, Length(AChars));
  for LIndex := 0 to High(AChars) do
    LBytes[LIndex] := Ord(AChars[LIndex]);
  Result := FromBytes(LBytes);
end;

class function TCheatSequenceReader.FromString(const AText: AnsiString): AnsiString;
var
  LBytes: TArray<Byte>;
  LIndex: Integer;
begin
  SetLength(LBytes, Length(AText));
  for LIndex := 1 to Length(AText) do
    LBytes[LIndex - 1] := Ord(AText[LIndex]);
  Result := FromBytes(LBytes);
end;

end.
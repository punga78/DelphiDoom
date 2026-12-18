{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - TGuiSaveWriter and TGuiSaveReader                     }
{                                                                              }
{  The files of the save game of the guis (idFile in WriteToSaveGame and ReadFromSaveGame)}
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Gui.SaveStream;

interface

uses
  System.SysUtils, System.Classes;

type
  /// <summary>A save file that is damaged: it ends early, a length is negative or too big</summary>
  EGuiSaveException = class(Exception);

  /// <summary>
  ///   The writing side of the save game of the guis (idFile::Write of integers, floats and strings): little
  ///   endian, a string is its length as a 4 byte integer and its bytes.
  /// </summary>
  TGuiSaveWriter = class
  strict private
    FStream: TStream;
  public
    /// <summary>
    ///   Creates a writer over <c>AStream</c>, which is not owned and is written from its current position.
    /// </summary>
    constructor Create(const AStream: TStream);
    /// <summary>Writes the integer as 4 bytes, little endian.</summary>
    procedure WriteInt(const AValue: Integer);
    /// <summary>Writes the single as 4 bytes, little endian.</summary>
    procedure WriteFloat(const AValue: Single);
    /// <summary>Writes the boolean as one byte, 0 or 1.</summary>
    procedure WriteBool(const AValue: Boolean);
    /// <summary>
    ///   Writes the length of the string as a 4 byte integer followed by its bytes, without a terminator.
    /// </summary>
    procedure WriteString(const AValue: AnsiString);
  end;

  /// <summary>
  ///   The reading side. Input is not trusted: a read past the end, a length below zero or over <c>MaxStringLength</c>
  ///   raise <c>EGuiSaveException</c> (the original warns about a negative length and goes on to read through it).
  /// </summary>
  TGuiSaveReader = class
  strict private
    FStream: TStream;
  public
    const MaxStringLength = 1 shl 24;
    /// <summary>
    ///   Creates a reader over <c>AStream</c>, which is not owned and is read from its current position.
    /// </summary>
    constructor Create(const AStream: TStream);
    /// <summary>
    ///   Reads a 4 byte little endian integer. Raises <c>EGuiSaveException</c> if the stream ends first.
    /// </summary>
    function ReadInt: Integer;
    /// <summary>Reads a 4 byte single. Raises <c>EGuiSaveException</c> if the stream ends first.</summary>
    function ReadFloat: Single;
    /// <summary>
    ///   Reads one byte; any value other than 0 is true. Raises <c>EGuiSaveException</c> if the stream ends
    ///   first.
    /// </summary>
    function ReadBool: Boolean;
    /// <summary>
    ///   Reads a length and that many bytes. Raises <c>EGuiSaveException</c> if the length is negative, above
    ///   <c>MaxStringLength</c> (16 MB) or more than what is left in the stream.
    /// </summary>
    function ReadString: AnsiString;
  end;

implementation

const
  STheSaveGameHasAStringOfBytes = 'the save game has a string of %d bytes';
  STheSaveGameEndsInsideABoolean = 'the save game ends inside a boolean';
  STheSaveGameEndsInsideAFloat = 'the save game ends inside a float';
  STheSaveGameEndsInsideAnInteger = 'the save game ends inside an integer';

constructor TGuiSaveWriter.Create(const AStream: TStream);
begin
  inherited Create;
  FStream := AStream;
end;

procedure TGuiSaveWriter.WriteInt(const AValue: Integer);
begin
  FStream.WriteBuffer(AValue, SizeOf(AValue));
end;

procedure TGuiSaveWriter.WriteFloat(const AValue: Single);
begin
  FStream.WriteBuffer(AValue, SizeOf(AValue));
end;

procedure TGuiSaveWriter.WriteBool(const AValue: Boolean);
var
  LByte: Byte;
begin
  LByte := Ord(AValue);
  FStream.WriteBuffer(LByte, SizeOf(LByte));
end;

procedure TGuiSaveWriter.WriteString(const AValue: AnsiString);
begin
  WriteInt(Length(AValue));
  if Length(AValue) > 0 then
    FStream.WriteBuffer(AValue[1], Length(AValue));
end;

constructor TGuiSaveReader.Create(const AStream: TStream);
begin
  inherited Create;
  FStream := AStream;
end;

function TGuiSaveReader.ReadInt: Integer;
begin
  if FStream.Read(Result, SizeOf(Result)) <> SizeOf(Result) then
    raise EGuiSaveException.Create(STheSaveGameEndsInsideAnInteger);
end;

function TGuiSaveReader.ReadFloat: Single;
begin
  if FStream.Read(Result, SizeOf(Result)) <> SizeOf(Result) then
    raise EGuiSaveException.Create(STheSaveGameEndsInsideAFloat);
end;

function TGuiSaveReader.ReadBool: Boolean;
var
  LByte: Byte;
begin
  if FStream.Read(LByte, SizeOf(LByte)) <> SizeOf(LByte) then
    raise EGuiSaveException.Create(STheSaveGameEndsInsideABoolean);
  Result := LByte <> 0;
end;

function TGuiSaveReader.ReadString: AnsiString;
var
  LLength: Integer;
begin
  LLength := ReadInt;
  if (LLength < 0) or (LLength > MaxStringLength) or (FStream.Size - FStream.Position < LLength) then
    raise EGuiSaveException.CreateFmt(STheSaveGameHasAStringOfBytes, [LLength]);
  SetLength(Result, LLength);
  if LLength > 0 then
    FStream.ReadBuffer(Result[1], LLength);
end;

end.
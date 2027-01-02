{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the header of a save of the session   }
{                                                                              }
{  Port of Doom 3 (id Software): the header that framework\Session.cpp         }
{  writes in idSessionLocal::SaveGame and reads in LoadGame (game name,        }
{  version, map, persistent player info), with idFile::WriteString,            }
{  ReadString, WriteInt, ReadInt of framework\File.cpp and                     }
{  idDict::WriteToFileHandle, ReadFromFileHandle of idlib\Dict.cpp.            }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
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
unit DelphiDoom.Doom3.SaveGameHeader;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict;

type
  /// <summary>What the header of a save says</summary>
  TD3SaveGameHeaderFields = record
    /// <summary>GAME_NAME of the game that wrote it</summary>
    GameName: AnsiString;
    /// <summary>SAVEGAME_VERSION of the game that wrote it</summary>
    Version: Integer;
    /// <summary>mapSpawnData.serverInfo "si_map"</summary>
    MapName: AnsiString;
    /// <summary>The first byte after the header: the save of the game</summary>
    BodyOffset: Integer;
  end;

  /// <summary>
  ///   The header of a file of the saves of the session: <c>WriteString( GAME_NAME )</c> (a 32-bit length, little
  ///   endian, and the bytes without a terminator), <c>WriteInt( SAVEGAME_VERSION )</c>, <c>WriteString( si_map )</c>
  ///   and the persistent info of the MAX_ASYNC_CLIENTS players (<c>idDict::WriteToFileHandle</c>); the save of the
  ///   game follows
  /// </summary>
  // stile-ok: S05 il record dei campi letti e' usato solo dalla classe della testata
  TD3SaveGameHeader = class sealed
  public
    const
      /// <summary>GAME_NAME of framework\Licensee.h</summary>
      GAME_NAME = 'DOOM 3';
      /// <summary>
      ///   SAVEGAME_VERSION of framework\Licensee.h, with a number of the port: 17 and 16 are of the original game,
      ///   whose saves have another content, and 17 is also of the saves of the port up to 2027-01-01. WHOEVER CHANGES
      ///   WHAT ANY CLASS SAVES RAISES IT BY ONE: a save has no other mark of its format, and an old one would be read
      ///   wrong instead of being refused
      /// </summary>
      SAVEGAME_VERSION = 102;
      /// <summary>MAX_ASYNC_CLIENTS of framework\async\AsyncNetwork.h: the persistent infos written</summary>
      MAX_ASYNC_CLIENTS = 32;
    /// <summary>
    ///   The header of a save of the map with the persistent info of the players: <c>APlayerInfos[i]</c> for the
    ///   client i (nil or missing: an empty dictionary)
    /// </summary>
    class function Write(const AMapName: AnsiString; const APlayerInfos: array of TIdDict): TBytes; static;
    /// <summary>The first two fields of a header alone: the name of the game and the version</summary>
    class function WriteVersion: TBytes; static;
    /// <summary>
    ///   Reads the first two fields (<c>BodyOffset</c> is the byte after them); false when the bytes end before
    /// </summary>
    class function ReadVersion(const ABytes: TBytes; out AFields: TD3SaveGameHeaderFields): Boolean; static;
    /// <summary>
    ///   Reads a header; the persistent info of the client 0 goes into <c>APlayerInfo</c> (may be nil). False when the
    ///   bytes end before the header does (a file that is not a save)
    /// </summary>
    class function Read(const ABytes: TBytes; const APlayerInfo: TIdDict; out AFields: TD3SaveGameHeaderFields): Boolean;
      static;
    /// <summary>The version can be restored by this game: only its own</summary>
    class function CanRestoreVersion(const AVersion: Integer): Boolean; static;
    /// <summary>Why a save of that version is refused: the version found and the one this game reads</summary>
    class function VersionMismatchText(const AVersion: Integer): string; static;
  end;

implementation

uses
  DelphiDoom.IdLib.Core.Exceptions;

const
  SVersionMismatch = 'Savegame version mismatch: the save has version %d, this game reads only version %d';

procedure AppendBytes(var ABuffer: TBytes; const ABytes: TBytes);
var
  LStart: Integer;
begin
  if Length(ABytes) = 0 then
    Exit;
  LStart := Length(ABuffer);
  SetLength(ABuffer, LStart + Length(ABytes));
  Move(ABytes[0], ABuffer[LStart], Length(ABytes));
end;

function IntBytes(const AValue: Integer): TBytes;
begin
  // LittleLong
  SetLength(Result, 4);
  Result[0] := Byte(AValue and $FF);
  Result[1] := Byte((AValue shr 8) and $FF);
  Result[2] := Byte((AValue shr 16) and $FF);
  Result[3] := Byte((AValue shr 24) and $FF);
end;

function StringBytes(const AText: AnsiString): TBytes;
var
  LText: TBytes;
begin
  Result := IntBytes(Length(AText));
  SetLength(LText, Length(AText));
  if Length(AText) > 0 then
    Move(AText[1], LText[0], Length(AText));
  AppendBytes(Result, LText);
end;

function TryReadInt(const ABytes: TBytes; var APosition: Integer; out AValue: Integer): Boolean;
begin
  Result := APosition + 4 <= Length(ABytes);
  if not Result then
    Exit;
  AValue := Integer(Cardinal(ABytes[APosition]) or (Cardinal(ABytes[APosition + 1]) shl 8) or
    (Cardinal(ABytes[APosition + 2]) shl 16) or (Cardinal(ABytes[APosition + 3]) shl 24));
  Inc(APosition, 4);
end;

function TryReadString(const ABytes: TBytes; var APosition: Integer; out AText: AnsiString): Boolean;
var
  LLength: Integer;
begin
  AText := '';
  Result := TryReadInt(ABytes, APosition, LLength);
  // idFile::ReadString reads nothing for a negative length
  if not Result or (LLength <= 0) then
    Exit;
  Result := APosition + LLength <= Length(ABytes);
  if not Result then
    Exit;
  SetLength(AText, LLength);
  Move(ABytes[APosition], AText[1], LLength);
  Inc(APosition, LLength);
end;

{ TD3SaveGameHeader }

class function TD3SaveGameHeader.WriteVersion: TBytes;
begin
  Result := StringBytes(GAME_NAME);
  AppendBytes(Result, IntBytes(SAVEGAME_VERSION));
end;

class function TD3SaveGameHeader.ReadVersion(const ABytes: TBytes; out AFields: TD3SaveGameHeaderFields): Boolean;
begin
  AFields := Default(TD3SaveGameHeaderFields);
  Result := TryReadString(ABytes, AFields.BodyOffset, AFields.GameName) and
    TryReadInt(ABytes, AFields.BodyOffset, AFields.Version);
end;

class function TD3SaveGameHeader.Write(const AMapName: AnsiString; const APlayerInfos: array of TIdDict): TBytes;
var
  LClient: Integer;
  LEmpty: TIdDict;
begin
  Result := WriteVersion;
  AppendBytes(Result, StringBytes(AMapName));
  LEmpty := TIdDict.Create;
  try
    for LClient := 0 to MAX_ASYNC_CLIENTS - 1 do
      if (LClient < Length(APlayerInfos)) and Assigned(APlayerInfos[LClient]) then
        AppendBytes(Result, APlayerInfos[LClient].WriteToBytes)
      else
        AppendBytes(Result, LEmpty.WriteToBytes);
  finally
    LEmpty.Free;
  end;
end;

class function TD3SaveGameHeader.Read(const ABytes: TBytes; const APlayerInfo: TIdDict;
  out AFields: TD3SaveGameHeaderFields): Boolean;
var
  LPosition: Integer;
  LClient: Integer;
  LInfo: TIdDict;
begin
  Result := ReadVersion(ABytes, AFields);
  LPosition := AFields.BodyOffset;
  Result := Result and TryReadString(ABytes, LPosition, AFields.MapName);
  if not Result then
    Exit;
  LInfo := TIdDict.Create;
  try
    try
      for LClient := 0 to MAX_ASYNC_CLIENTS - 1 do
      begin
        LInfo.ReadFromBytes(ABytes, LPosition);
        if (LClient = 0) and Assigned(APlayerInfo) then
          APlayerInfo.Assign(LInfo);
      end;
    except
      // the bytes end inside a dictionary: not a save of the game
      on EIdLibException do
        Exit(False);
    end;
  finally
    LInfo.Free;
  end;
  AFields.BodyOffset := LPosition;
end;

class function TD3SaveGameHeader.CanRestoreVersion(const AVersion: Integer): Boolean;
begin
  Result := AVersion = SAVEGAME_VERSION;
end;

class function TD3SaveGameHeader.VersionMismatchText(const AVersion: Integer): string;
begin
  Result := Format(SVersionMismatch, [AVersion, SAVEGAME_VERSION]);
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the save of the game in a file        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.SaveGameFile;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Wad.Fs.Write.Intf, DelphiDoom.D3Game.Composition;

type
  /// <summary>
  ///   The save of <c>-savegame</c> and the restore of <c>-loadgame</c>: the save of the game
  ///   (<c>TD3GameComposition.CreateSaveGame</c>) in a file of the disk of the program, after the name of the game and
  ///   the version (the first two fields of <c>TD3SaveGameHeader</c>). The file is written only
  ///   when the whole save is made (a save that is refused writes nothing).
  /// </summary>
  TD3SaveGameFile = class
  strict private
    FDisk: IGameDisk;
    FWriter: IGameDiskWriter;
  public
    /// <summary>Over the disk that reads the save and the one that writes it</summary>
    constructor Create(const ADisk: IGameDisk; const AWriter: IGameDiskWriter);
    /// <summary>
    ///   The classes that keep the game from being saved, with the number of entities of each (one line each, the most
    ///   frequent first: <c>name count</c>); empty when the game can be saved
    /// </summary>
    class function UnsavedLines(const AGame: TD3GameComposition): TArray<string>; static;
    /// <summary>The bytes of the save of the game; raises ED3GameException when the game cannot be saved</summary>
    class function SaveBytes(const AGame: TD3GameComposition): TBytes; static;
    /// <summary>Restores the bytes of a save into the game that has just loaded the same map and spawned its player</summary>
    class procedure RestoreBytes(const AGame: TD3GameComposition; const ABytes: TBytes); static;
    /// <summary>
    ///   Saves the game in the file and returns its size in bytes; raises ED3GameException when the game cannot be
    ///   saved or the file cannot be written (nothing is written in the first case)
    /// </summary>
    function Save(const AGame: TD3GameComposition; const AFileName: string): Int64;
    /// <summary>
    ///   Restores the save of the file into the game that has just loaded the same map and spawned its player; raises
    ///   ED3GameException when the file is missing, damaged, of another version or of another map
    /// </summary>
    procedure Restore(const AGame: TD3GameComposition; const AFileName: string);
  end;

implementation

uses
  System.Classes, System.Generics.Collections, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.GameSaveGame,
  DelphiDoom.Doom3.SaveGameHeader;

const
  SUnsavedLine = '%s %d';
  SCannotWrite = 'the save file ''%s'' cannot be written';
  SNotFound = 'the save file ''%s'' was not found';
  SNotASave = 'the save file ''%s'' is not a save of this game, or it was written before the saves had a version';
  SOtherVersion = 'the save file ''%s'' cannot be restored. %s';

constructor TD3SaveGameFile.Create(const ADisk: IGameDisk; const AWriter: IGameDiskWriter);
begin
  inherited Create;
  if not Assigned(ADisk) then
    raise EArgumentNilException.Create('ADisk');
  if not Assigned(AWriter) then
    raise EArgumentNilException.Create('AWriter');
  FDisk := ADisk;
  FWriter := AWriter;
end;

class function TD3SaveGameFile.UnsavedLines(const AGame: TD3GameComposition): TArray<string>;
var
  LSaver: TD3GameSaveGame;
  LPair: TPair<AnsiString, Integer>;
  LLines: TList<string>;
begin
  LLines := TList<string>.Create;
  try
    LSaver := AGame.CreateSaveGame;
    try
      for LPair in LSaver.UnsavedClassCounts do
        LLines.Add(Format(SUnsavedLine, [string(LPair.Key), LPair.Value]));
    finally
      LSaver.Free;
    end;
    Result := LLines.ToArray;
  finally
    LLines.Free;
  end;
end;

class function TD3SaveGameFile.SaveBytes(const AGame: TD3GameComposition): TBytes;
var
  LSaver: TD3GameSaveGame;
  LBuffer: TMemoryStream;
begin
  LBuffer := TMemoryStream.Create;
  try
    LSaver := AGame.CreateSaveGame;
    try
      LSaver.Save(LBuffer);
    finally
      LSaver.Free;
    end;
    SetLength(Result, LBuffer.Size);
    if Length(Result) > 0 then
      Move(LBuffer.Memory^, Result[0], Length(Result));
  finally
    LBuffer.Free;
  end;
end;

class procedure TD3SaveGameFile.RestoreBytes(const AGame: TD3GameComposition; const ABytes: TBytes);
var
  LSaver: TD3GameSaveGame;
  LBuffer: TBytesStream;
begin
  LBuffer := TBytesStream.Create(ABytes);
  try
    LSaver := AGame.CreateSaveGame;
    try
      LSaver.Restore(LBuffer);
    finally
      LSaver.Free;
    end;
  finally
    LBuffer.Free;
  end;
end;

function TD3SaveGameFile.Save(const AGame: TD3GameComposition; const AFileName: string): Int64;
var
  LBytes: TBytes;
  LFile: TStream;
begin
  LBytes := TD3SaveGameHeader.WriteVersion + SaveBytes(AGame);
  LFile := FWriter.OpenWrite(AFileName, False);
  if not Assigned(LFile) then
    raise ED3GameException.CreateFmt(SCannotWrite, [AFileName]);
  try
    if Length(LBytes) > 0 then
      LFile.WriteBuffer(LBytes[0], Length(LBytes));
  finally
    LFile.Free;
  end;
  Result := Length(LBytes);
end;

procedure TD3SaveGameFile.Restore(const AGame: TD3GameComposition; const AFileName: string);
var
  LBytes: TBytes;
  LFile: TStream;
  LFields: TD3SaveGameHeaderFields;
begin
  LFile := FDisk.OpenRead(AFileName);
  if not Assigned(LFile) then
    raise ED3GameException.CreateFmt(SNotFound, [AFileName]);
  try
    SetLength(LBytes, LFile.Size);
    if Length(LBytes) > 0 then
      LFile.ReadBuffer(LBytes[0], Length(LBytes));
  finally
    LFile.Free;
  end;
  if not TD3SaveGameHeader.ReadVersion(LBytes, LFields) or (LFields.GameName <> TD3SaveGameHeader.GAME_NAME) then
    raise ED3GameException.CreateFmt(SNotASave, [AFileName]);
  if not TD3SaveGameHeader.CanRestoreVersion(LFields.Version) then
    raise ED3GameException.CreateFmt(SOtherVersion, [AFileName,
      TD3SaveGameHeader.VersionMismatchText(LFields.Version)]);
  RestoreBytes(AGame, Copy(LBytes, LFields.BodyOffset, MaxInt));
end;

end.

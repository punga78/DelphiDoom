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
  System.SysUtils, DelphiDoom.D3Game.Composition;

type
  /// <summary>
  ///   The save of <c>-savegame</c> and the restore of <c>-loadgame</c>: the save of the game
  ///   (<c>TD3GameComposition.CreateSaveGame</c>) in a file of the disk. The file is written only when the whole
  ///   save is made (a save refused writes nothing).
  /// </summary>
  TD3SaveGameFile = class sealed
  public
    /// <summary>
    ///   The classes that keep the game from being saved, with the number of entities of each (one line each, the most
    ///   frequent first: <c>name count</c>); empty when the game can be saved
    /// </summary>
    class function UnsavedLines(const AGame: TD3GameComposition): TArray<string>; static;
    /// <summary>
    ///   Saves the game in the file and returns its size in bytes; raises ED3GameException when the game cannot be
    ///   saved (the file is not touched)
    /// </summary>
    class function Save(const AGame: TD3GameComposition; const AFileName: string): Int64; static;
    /// <summary>
    ///   Restores the save of the file into the game that has just loaded the same map and spawned its player; raises
    ///   when the file is missing, damaged or of another map
    /// </summary>
    class procedure Restore(const AGame: TD3GameComposition; const AFileName: string); static;
  end;

implementation

uses
  System.Classes, System.Generics.Collections, DelphiDoom.D3Game.GameSaveGame;

const
  SUnsavedLine = '%s %d';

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

class function TD3SaveGameFile.Save(const AGame: TD3GameComposition; const AFileName: string): Int64;
var
  LSaver: TD3GameSaveGame;
  LStream: TMemoryStream;
begin
  LStream := TMemoryStream.Create;
  try
    LSaver := AGame.CreateSaveGame;
    try
      LSaver.Save(LStream);
    finally
      LSaver.Free;
    end;
    LStream.SaveToFile(AFileName);
    Result := LStream.Size;
  finally
    LStream.Free;
  end;
end;

class procedure TD3SaveGameFile.Restore(const AGame: TD3GameComposition; const AFileName: string);
var
  LSaver: TD3GameSaveGame;
  LStream: TMemoryStream;
begin
  LStream := TMemoryStream.Create;
  try
    LStream.LoadFromFile(AFileName);
    LSaver := AGame.CreateSaveGame;
    try
      LSaver.Restore(LStream);
    finally
      LSaver.Free;
    end;
  finally
    LStream.Free;
  end;
end;

end.

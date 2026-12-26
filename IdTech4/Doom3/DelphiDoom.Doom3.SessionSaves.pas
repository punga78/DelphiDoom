{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the saves of the session              }
{                                                                              }
{  Port of Doom 3 (id Software): framework\Session.cpp (GetAutoSaveName,       }
{  ScrubSaveGameFileName, the checks and the file of SaveGame, the file of     }
{  LoadGame). Based on the Doom 3 GPL Source Code (id Software).               }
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
unit DelphiDoom.Doom3.SessionSaves;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Decl.Intf, DelphiDoom.D3Host.Intf, DelphiDoom.D3Host.Session.Intf,
  DelphiDoom.D3Game.Composition, DelphiDoom.Doom3.Files;

type
  /// <summary>The game that is loaded, nil when there is none</summary>
  TD3SaveGameSource = reference to function: TD3GameComposition;

  /// <summary>The declarations, nil before the engine has them</summary>
  TD3SaveDeclSource = reference to function: IDeclFinder;

  /// <summary>common->GetLanguageDict()->GetString</summary>
  TD3SaveLanguage = reference to function(const AId: AnsiString): AnsiString;

  /// <summary>
  ///   <c>ID3SessionSaves</c> of the program: the save of the game (<c>TD3SaveGameFile</c>) in
  ///   <c>savegames/&lt;name&gt;.save</c> of <c>fs_savepath</c>, the name scrubbed as ScrubSaveGameFileName does. A
  ///   game that cannot be saved (a dead player, a class that is not saved) writes nothing and says why with
  ///   DPrintf. Not ported: the header of the file (game name, version, map, persistent player info: the map
  ///   restored is the one of the session and the player is given what he brought into it), the description file,
  ///   the screenshot, the pause of the sound world, the free space of the drive.
  /// </summary>
  TD3SessionSaves = class(TInterfacedObject, ID3SessionSaves)
  strict private
    FFiles: TD3EngineFiles;
    FGame: TD3SaveGameSource;
    FDecls: TD3SaveDeclSource;
    FLanguage: TD3SaveLanguage;
    FPrinter: ID3Printer;
    FSaved: Integer;
    FRefused: Integer;
    FLoaded: Integer;
    function FileName(const ASaveName: AnsiString): AnsiString;
    function TryReadSave(const ASaveName: AnsiString; out ABytes: TBytes): Boolean;
    procedure DPrintf(const AText: string);
  public
    /// <summary>
    ///   Over the files of the engine (not owned), the game, the declarations and the dictionary of the language;
    ///   <c>APrinter</c> may be nil. EArgumentNilException when the others are nil
    /// </summary>
    constructor Create(const AFiles: TD3EngineFiles; const AGame: TD3SaveGameSource; const ADecls: TD3SaveDeclSource;
      const ALanguage: TD3SaveLanguage; const APrinter: ID3Printer);
    /// <summary>ScrubSaveGameFileName: every character a file name cannot have, and every space, becomes '_'</summary>
    class function ScrubSaveGameFileName(const ASaveName: AnsiString): AnsiString; static;
    /// <summary>
    ///   GetAutoSaveName: <c>^3AutoSave:^0 </c> and the name of the mapDef of the map (translated), or the map itself;
    ///   <c>maps/</c> is not part of the name of a mapDef
    /// </summary>
    function GetAutoSaveName(const AMapName: AnsiString): AnsiString;
    /// <summary>The checks of SaveGame (a game, a live player), then the file; false when nothing was written</summary>
    function SaveGame(const ASaveName: AnsiString; const AAutosave: Boolean): Boolean;
    /// <summary>The file of the save is there</summary>
    function CanLoadGame(const ASaveName: AnsiString): Boolean;
    /// <summary>The file into the game just loaded; ED3GameException when it is missing or damaged</summary>
    procedure RestoreGame(const ASaveName: AnsiString);
    /// <summary>The saves written</summary>
    property Saved: Integer read FSaved;
    /// <summary>The saves refused (nothing written)</summary>
    property Refused: Integer read FRefused;
    /// <summary>The saves restored</summary>
    property Loaded: Integer read FLoaded;
  end;

implementation

uses
  DelphiDoom.IdLib.IdLibFileData, DelphiDoom.Decl.Types, DelphiDoom.Decl.EntityDef, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.Entity, DelphiDoom.Doom3.SaveGameFile;

const
  SSaveFolder = 'savegames/';
  SSaveExtension = '.save';
  SSavePathCVar = 'fs_savepath';
  SAutoSavePrefix = '^3AutoSave:^0 ';
  SMapFolder = 'maps/';
  // the characters that ScrubSaveGameFileName turns into '_'
  JUNK: set of AnsiChar = ['''', '"', ',', '.', '~', '!', '@', '#', '$', '%', '^', '&', '*', '(', ')', '[', ']',
    '{', '}', '<', '>', '\', '|', '/', '=', '?', '+', ';', ':', '-'];
  SNotPlaying = 'Not playing a game.';
  SDead = 'You must be alive to save the game';
  SRefused = 'the game cannot be saved as ''%s'': %s';
  SWriteFailed = 'Failed to open save file ''%s''';
  SMissing = 'Couldn''t open savegame file %s';

constructor TD3SessionSaves.Create(const AFiles: TD3EngineFiles; const AGame: TD3SaveGameSource;
  const ADecls: TD3SaveDeclSource; const ALanguage: TD3SaveLanguage; const APrinter: ID3Printer);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  if not Assigned(ADecls) then
    raise EArgumentNilException.Create('ADecls');
  if not Assigned(ALanguage) then
    raise EArgumentNilException.Create('ALanguage');
  FFiles := AFiles;
  FGame := AGame;
  FDecls := ADecls;
  FLanguage := ALanguage;
  FPrinter := APrinter;
end;

class function TD3SessionSaves.ScrubSaveGameFileName(const ASaveName: AnsiString): AnsiString;
var
  LName: AnsiString;
  LIndex: Integer;
  LChar: AnsiChar;
begin
  // RemoveColors (^ and a digit), StripFileExtension
  LName := '';
  LIndex := 1;
  while LIndex <= Length(ASaveName) do
  begin
    if (ASaveName[LIndex] = '^') and (LIndex < Length(ASaveName)) and (ASaveName[LIndex + 1] in ['0'..'9']) then
      Inc(LIndex, 2)
    else
    begin
      LName := LName + ASaveName[LIndex];
      Inc(LIndex);
    end;
  end;
  LIndex := Length(LName);
  while (LIndex > 0) and not (LName[LIndex] in ['.', '/', '\']) do
    Dec(LIndex);
  if (LIndex > 0) and (LName[LIndex] = '.') then
    SetLength(LName, LIndex - 1);
  Result := '';
  for LChar in LName do
    if (LChar in JUNK) or (Ord(LChar) >= 128) or (LChar = ' ') then
      Result := Result + '_'
    else
      Result := Result + LChar;
end;

function TD3SessionSaves.GetAutoSaveName(const AMapName: AnsiString): AnsiString;
var
  LMap: AnsiString;
  LFinder: IDeclFinder;
  LDef: IDeclEntityDef;
begin
  LMap := AMapName;
  if SameText(string(Copy(LMap, 1, Length(SMapFolder))), SMapFolder) then
    LMap := Copy(LMap, Length(SMapFolder) + 1, MaxInt);
  LFinder := FDecls();
  if Assigned(LFinder) and Supports(LFinder.FindType(DECL_MAPDEF, LMap, False), IDeclEntityDef, LDef) then
    LMap := FLanguage(LDef.GetDict.GetString('name', LMap));
  // Fixme: Localization
  Result := SAutoSavePrefix + LMap;
end;

function TD3SessionSaves.FileName(const ASaveName: AnsiString): AnsiString;
begin
  Result := SSaveFolder + ScrubSaveGameFileName(ASaveName) + SSaveExtension;
end;

procedure TD3SessionSaves.DPrintf(const AText: string);
begin
  if Assigned(FPrinter) then
    FPrinter.DPrintf(AnsiString(AText) + #10);
end;

function TD3SessionSaves.SaveGame(const ASaveName: AnsiString; const AAutosave: Boolean): Boolean;
var
  LGame: TD3GameComposition;
  LPlayer: TD3Entity;
  LBytes: TBytes;
begin
  Result := False;
  LGame := FGame();
  if not Assigned(LGame) then
  begin
    DPrintf(SNotPlaying);
    Exit;
  end;
  // the persistent info of the player is what the original asks: his health
  LPlayer := LGame.Game.GetLocalPlayer;
  if Assigned(LPlayer) and (LPlayer.Health <= 0) then
  begin
    DPrintf(SDead);
    Exit;
  end;
  try
    LBytes := TD3SaveGameFile.SaveBytes(LGame);
  except
    on E: ED3GameException do
    begin
      Inc(FRefused);
      DPrintf(Format(SRefused, [string(ASaveName), E.Message]));
      Exit;
    end;
  end;
  if not FFiles.WriteFile(FileName(ASaveName), LBytes) then
  begin
    DPrintf(Format(SWriteFailed, [string(FileName(ASaveName))]));
    Exit;
  end;
  Inc(FSaved);
  Result := True;
end;

function TD3SessionSaves.TryReadSave(const ASaveName: AnsiString; out ABytes: TBytes): Boolean;
var
  LFile: TIdLibFileData;
begin
  // the save path only, as the original opens savegames/ of the game folder
  Result := FFiles.TryReadFile(FFiles.RelativePathToOSPath(FileName(ASaveName), SSavePathCVar), True, LFile);
  ABytes := LFile.Data;
end;

function TD3SessionSaves.CanLoadGame(const ASaveName: AnsiString): Boolean;
var
  LBytes: TBytes;
begin
  Result := Assigned(FGame()) and TryReadSave(ASaveName, LBytes) and (Length(LBytes) > 0);
  if not Result then
    DPrintf(Format(SMissing, [string(FileName(ASaveName))]));
end;

procedure TD3SessionSaves.RestoreGame(const ASaveName: AnsiString);
var
  LBytes: TBytes;
begin
  if not TryReadSave(ASaveName, LBytes) then
    raise ED3GameException.CreateFmt(SMissing, [string(FileName(ASaveName))]);
  TD3SaveGameFile.RestoreBytes(FGame(), LBytes);
  Inc(FLoaded);
end;

end.

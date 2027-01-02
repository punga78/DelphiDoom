{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the saves of the session              }
{                                                                              }
{  Port of Doom 3 (id Software): framework\Session.cpp (GetAutoSaveName,       }
{  ScrubSaveGameFileName, SaveGame: the checks, the header, the file, the      }
{  screenshot and the description; LoadGame: the header and the file).         }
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
unit DelphiDoom.Doom3.SessionSaves;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.Decl.Intf, DelphiDoom.D3Host.Intf,
  DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Game.Composition, DelphiDoom.Doom3.Files,
  DelphiDoom.Doom3.SaveScreenshot.Intf;

type
  /// <summary>The game that is loaded, nil when there is none</summary>
  TD3SaveGameSource = reference to function: TD3GameComposition;

  /// <summary>The declarations, nil before the engine has them</summary>
  TD3SaveDeclSource = reference to function: IDeclFinder;

  /// <summary>common->GetLanguageDict()->GetString</summary>
  TD3SaveLanguage = reference to function(const AId: AnsiString): AnsiString;

  /// <summary>What the program is told after a save or a restore: the name of the save and the game</summary>
  TD3SaveObserver = reference to procedure(const ASaveName: AnsiString; const AGame: TD3GameComposition);

  /// <summary>
  ///   <c>ID3SessionSaves</c> of the program: the save of the game in <c>savegames/&lt;name&gt;.save</c> of
  ///   <c>fs_savepath</c> (the name scrubbed as ScrubSaveGameFileName does) after the header of the session (game name,
  ///   version, map, persistent info of the players: <c>TD3SaveGameHeader</c>), and the description
  ///   <c>savegames/&lt;name&gt;.txt</c> (the name, the name of the map, the screenshot of an autosave). A game that
  ///   cannot be saved (a dead player, a class that is not saved) writes nothing and says why with DPrintf. The
  ///   persistent info written in the header is what the next map load gives the player (mapSpawnData), also when a
  ///   save is opened. The screenshot of a save that is not an autosave (<c>savegames/&lt;name&gt;.tga</c>, after the save and
  ///   before the description) comes from <c>Screenshot</c>, which the program gives while it has a renderer: without
  ///   one (-headless) no .tga is written, as CaptureRenderToFile without OpenGL. Not ported: the pause of the sound
  ///   world, the free space of the drive, the message boxes; the warnings of the original are DPrintf lines.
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
    FOnSaved: TD3SaveObserver;
    FOnRestored: TD3SaveObserver;
    FScreenshot: ID3SaveScreenshot;
    FScreenshots: Integer;
    function FileName(const ASaveName, AExtension: AnsiString): AnsiString;
    function MapTitle(const AMapName: AnsiString): AnsiString;
    function TryReadSave(const ASaveName: AnsiString; out ABytes: TBytes): Boolean;
    procedure GivePersistentInfo(const AGame: TD3GameComposition; const AInfo: TIdDict);
    procedure DPrintf(const AText: string);
    procedure Printf(const AText: string);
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
    ///   The text of the description: the unclean save name on line 1 (<c>\</c> and <c>"</c> escaped), the name of the
    ///   map on line 2, the screenshot on line 3, each between quotes
    /// </summary>
    class function DescriptionText(const ASaveName, AMapTitle, AScreenshot: AnsiString): AnsiString; static;
    /// <summary>The screenshot of an autosave: <c>guis/assets/autosave/</c> and the map without path and extension</summary>
    class function AutosaveScreenshot(const AMapName: AnsiString): AnsiString; static;
    /// <summary>
    ///   <c>si_map</c> of the header: the map of the session without <c>maps/</c> (the original adds it in
    ///   ExecuteMapChange)
    /// </summary>
    class function ServerMapName(const AMapName: AnsiString): AnsiString; static;
    /// <summary>The map the session loads for the <c>si_map</c> of a header: <c>maps/</c> and the name</summary>
    class function SessionMapName(const AServerMap: AnsiString): AnsiString; static;
    /// <summary>
    ///   GetAutoSaveName: <c>^3AutoSave:^0 </c> and the name of the mapDef of the map (translated), or the map itself;
    ///   <c>maps/</c> is not part of the name of a mapDef
    /// </summary>
    function GetAutoSaveName(const AMapName: AnsiString): AnsiString;
    /// <summary>
    ///   The checks of SaveGame (a game, a live player), then the header and the game in the file and the description;
    ///   false when nothing was written (or the description could not be written)
    /// </summary>
    function SaveGame(const ASaveName, AMapName: AnsiString; const AAutosave: Boolean): Boolean;
    /// <summary>
    ///   The header of the file: the map and whether the version can be restored (a save of another version is printed
    ///   as refused: the session starts its map from the beginning); the persistent info of the player goes to the next
    ///   map load. False when there is no game, the file is missing or is not a save of DOOM 3
    /// </summary>
    function OpenSaveGame(const ASaveName: AnsiString; out AMapName: AnsiString; out ACanRestore: Boolean): Boolean;
    /// <summary>
    ///   The game of the file into the game just loaded; ED3GameException when it is missing, damaged or of another
    ///   version
    /// </summary>
    procedure RestoreGame(const ASaveName: AnsiString);
    /// <summary>The saves written</summary>
    property Saved: Integer read FSaved;
    /// <summary>The saves refused (nothing written)</summary>
    property Refused: Integer read FRefused;
    /// <summary>The saves restored</summary>
    property Loaded: Integer read FLoaded;
    /// <summary>Called after a save that is not an autosave was written (nil: nothing)</summary>
    property OnSaved: TD3SaveObserver read FOnSaved write FOnSaved;
    /// <summary>Called after a save was restored (nil: nothing)</summary>
    property OnRestored: TD3SaveObserver read FOnRestored write FOnRestored;
    /// <summary>
    ///   The screenshot of the saves that are not autosaves (nil: none, the default). The program sets it while its
    ///   renderer lives and takes it back before the renderer goes
    /// </summary>
    property Screenshot: ID3SaveScreenshot read FScreenshot write FScreenshot;
    /// <summary>The screenshots written</summary>
    property Screenshots: Integer read FScreenshots;
  end;

implementation

uses
  DelphiDoom.IdLib.IdLibFileData, DelphiDoom.Decl.Types, DelphiDoom.Decl.EntityDef,
  DelphiDoom.D3Host.SaveGameNames, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.MapChange,
  DelphiDoom.Doom3.SaveGameFile, DelphiDoom.Doom3.SaveGameHeader;

const
  SSavePathCVar = 'fs_savepath';
  SAutoSavePrefix = '^3AutoSave:^0 ';
  SMapFolder = 'maps/';
  SAutosaveScreenshots = 'guis/assets/autosave/';
  SDescriptionLine = '"%s"'#10;
  SNotPlaying = 'Not playing a game.';
  SDead = 'You must be alive to save the game';
  SRefused = 'the game cannot be saved as ''%s'': %s';
  SWriteFailed = 'Failed to open save file ''%s''';
  SDescriptionFailed = 'Failed to open description file ''%s''';
  SMissing = 'Couldn''t open savegame file %s';
  SInvalid = 'Attempted to load an invalid savegame: %s';
  SAbortedLoad = '%s. Starting the level from the beginning with the persistent data of the player';
  SVersionLoaded = 'loading a v%d savegame';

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
begin
  Result := TD3SaveGameNames.Scrub(ASaveName);
end;

class function TD3SessionSaves.DescriptionText(const ASaveName, AMapTitle, AScreenshot: AnsiString): AnsiString;
var
  LDescription: AnsiString;
begin
  LDescription := AnsiString(StringReplace(string(ASaveName), '\', '\\', [rfReplaceAll]));
  LDescription := AnsiString(StringReplace(string(LDescription), '"', '\"', [rfReplaceAll]));
  Result := AnsiString(Format(SDescriptionLine, [string(LDescription)]) + Format(SDescriptionLine, [string(AMapTitle)]) +
    Format(SDescriptionLine, [string(AScreenshot)]));
end;

class function TD3SessionSaves.AutosaveScreenshot(const AMapName: AnsiString): AnsiString;
var
  LIndex: Integer;
  LName: AnsiString;
begin
  // StripPath, StripFileExtension
  LName := AMapName;
  for LIndex := Length(LName) downto 1 do
    if LName[LIndex] in ['/', '\'] then
    begin
      LName := Copy(LName, LIndex + 1, MaxInt);
      Break;
    end;
  Result := SAutosaveScreenshots + TD3SaveGameNames.StripFileExtension(LName);
end;

class function TD3SessionSaves.ServerMapName(const AMapName: AnsiString): AnsiString;
begin
  Result := AMapName;
  if SameText(string(Copy(Result, 1, Length(SMapFolder))), SMapFolder) then
    Result := Copy(Result, Length(SMapFolder) + 1, MaxInt);
end;

class function TD3SessionSaves.SessionMapName(const AServerMap: AnsiString): AnsiString;
begin
  Result := AServerMap;
  if (Result <> '') and not SameText(string(Copy(Result, 1, Length(SMapFolder))), SMapFolder) then
    Result := SMapFolder + Result;
end;

function TD3SessionSaves.MapTitle(const AMapName: AnsiString): AnsiString;
var
  LMap: AnsiString;
  LFinder: IDeclFinder;
  LDef: IDeclEntityDef;
begin
  // si_map of the original has no maps/ (ExecuteMapChange adds it); the map of the session has it
  LMap := ServerMapName(AMapName);
  Result := LMap;
  LFinder := FDecls();
  if Assigned(LFinder) and Supports(LFinder.FindType(DECL_MAPDEF, LMap, False), IDeclEntityDef, LDef) then
    Result := FLanguage(LDef.GetDict.GetString('name', LMap));
end;

function TD3SessionSaves.GetAutoSaveName(const AMapName: AnsiString): AnsiString;
begin
  // Fixme: Localization
  Result := SAutoSavePrefix + MapTitle(AMapName);
end;

function TD3SessionSaves.FileName(const ASaveName, AExtension: AnsiString): AnsiString;
begin
  Result := TD3SaveGameNames.FileName(ScrubSaveGameFileName(ASaveName), AExtension);
end;

procedure TD3SessionSaves.DPrintf(const AText: string);
begin
  if Assigned(FPrinter) then
    FPrinter.DPrintf(AnsiString(AText) + #10);
end;

procedure TD3SessionSaves.Printf(const AText: string);
begin
  if Assigned(FPrinter) then
    FPrinter.Printf(AnsiString(AText) + #10);
end;

procedure TD3SessionSaves.GivePersistentInfo(const AGame: TD3GameComposition; const AInfo: TIdDict);
begin
  // mapSpawnData.persistentPlayerInfo of the session: what the next map load gives the player
  if Assigned(AInfo) and (AGame.Loader is TD3MapChange) then
    (AGame.Loader as TD3MapChange).Info.Assign(AInfo);
end;

function TD3SessionSaves.SaveGame(const ASaveName, AMapName: AnsiString; const AAutosave: Boolean): Boolean;
var
  LGame: TD3GameComposition;
  LPlayer: TD3Entity;
  LBytes: TBytes;
  LFile: TBytes;
  LInfos: array[0..TD3SaveGameHeader.MAX_ASYNC_CLIENTS - 1] of TIdDict;
  LClient: Integer;
  LScreenshot: AnsiString;
  LDescription: AnsiString;
  LTga: TBytes;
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
  // the header: game name, version, map, persistent player info (the dictionaries are of the game)
  for LClient := 0 to High(LInfos) do
  begin
    LInfos[LClient] := nil;
    if LClient < D3_MAX_CLIENTS then
      LInfos[LClient] := LGame.Game.GetPersistentPlayerInfo(LClient);
  end;
  LFile := TD3SaveGameHeader.Write(ServerMapName(AMapName), LInfos);
  SetLength(LFile, Length(LFile) + Length(LBytes));
  if Length(LBytes) > 0 then
    Move(LBytes[0], LFile[Length(LFile) - Length(LBytes)], Length(LBytes));
  if not FFiles.WriteFile(FileName(ASaveName, TD3SaveGameNames.SAVE_EXTENSION), LFile) then
  begin
    DPrintf(Format(SWriteFailed, [string(FileName(ASaveName, TD3SaveGameNames.SAVE_EXTENSION))]));
    Exit;
  end;
  GivePersistentInfo(LGame, LInfos[0]);
  Inc(FSaved);
  // Write screenshot (no pixels without a renderer: CaptureRenderToFile returns without OpenGL)
  if not AAutosave and Assigned(FScreenshot) and FScreenshot.Capture(LTga) and
    FFiles.WriteFile(FileName(ASaveName, TD3SaveGameNames.SCREENSHOT_EXTENSION), LTga) then
    Inc(FScreenshots);
  if AAutosave then
    LScreenshot := AutosaveScreenshot(AMapName)
  else
    LScreenshot := '';
  LDescription := DescriptionText(ASaveName, MapTitle(AMapName), LScreenshot);
  if not FFiles.WriteFile(FileName(ASaveName, TD3SaveGameNames.DESCRIPTION_EXTENSION), BytesOf(LDescription)) then
  begin
    DPrintf(Format(SDescriptionFailed, [string(FileName(ASaveName, TD3SaveGameNames.DESCRIPTION_EXTENSION))]));
    Exit;
  end;
  Result := True;
  if not AAutosave and Assigned(FOnSaved) then
    FOnSaved(ASaveName, LGame);
end;

function TD3SessionSaves.TryReadSave(const ASaveName: AnsiString; out ABytes: TBytes): Boolean;
var
  LFile: TIdLibFileData;
begin
  // the save path only, as the original opens savegames/ of the game folder
  Result := FFiles.TryReadFile(FFiles.RelativePathToOSPath(FileName(ASaveName, TD3SaveGameNames.SAVE_EXTENSION),
    SSavePathCVar), True, LFile);
  ABytes := LFile.Data;
end;

function TD3SessionSaves.OpenSaveGame(const ASaveName: AnsiString; out AMapName: AnsiString;
  out ACanRestore: Boolean): Boolean;
var
  LGame: TD3GameComposition;
  LBytes: TBytes;
  LInfo: TIdDict;
  LFields: TD3SaveGameHeaderFields;
begin
  AMapName := '';
  ACanRestore := False;
  Result := False;
  LGame := FGame();
  if not Assigned(LGame) or not TryReadSave(ASaveName, LBytes) or (Length(LBytes) = 0) then
  begin
    DPrintf(Format(SMissing, [string(FileName(ASaveName, TD3SaveGameNames.SAVE_EXTENSION))]));
    Exit;
  end;
  LInfo := TIdDict.Create;
  try
    // if this isn't a savegame for the correct game, abort loadgame
    if not TD3SaveGameHeader.Read(LBytes, LInfo, LFields) or (LFields.GameName <> TD3SaveGameHeader.GAME_NAME) then
    begin
      DPrintf(Format(SInvalid, [string(FileName(ASaveName, TD3SaveGameNames.SAVE_EXTENSION))]));
      Exit;
    end;
    // check the version, if it doesn't match, cancel the loadgame, but still load the map with the persistant
    // playerInfo from the header so that the player doesn't lose too much progress
    ACanRestore := TD3SaveGameHeader.CanRestoreVersion(LFields.Version);
    // (the original says it only to a developer: the player would see the level start again without a reason)
    if not ACanRestore then
      Printf(Format(SAbortedLoad, [TD3SaveGameHeader.VersionMismatchText(LFields.Version)]));
    DPrintf(Format(SVersionLoaded, [LFields.Version]));
    GivePersistentInfo(LGame, LInfo);
    AMapName := SessionMapName(LFields.MapName);
    Result := True;
  finally
    LInfo.Free;
  end;
end;

procedure TD3SessionSaves.RestoreGame(const ASaveName: AnsiString);
var
  LBytes: TBytes;
  LFields: TD3SaveGameHeaderFields;
begin
  if not TryReadSave(ASaveName, LBytes) then
    raise ED3GameException.CreateFmt(SMissing, [string(FileName(ASaveName, TD3SaveGameNames.SAVE_EXTENSION))]);
  if not TD3SaveGameHeader.Read(LBytes, nil, LFields) then
    raise ED3GameException.CreateFmt(SInvalid, [string(FileName(ASaveName, TD3SaveGameNames.SAVE_EXTENSION))]);
  if not TD3SaveGameHeader.CanRestoreVersion(LFields.Version) then
    raise ED3GameException.Create(TD3SaveGameHeader.VersionMismatchText(LFields.Version));
  TD3SaveGameFile.RestoreBytes(FGame(), Copy(LBytes, LFields.BodyOffset, MaxInt));
  Inc(FLoaded);
  if Assigned(FOnRestored) then
    FOnRestored(ASaveName, FGame());
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the saves of the session }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.SessionSaves;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Doom3.Files, DelphiDoom.Doom3.SessionSaves;

type
  /// <summary>
  ///   TD3SessionSaves without a game: the file name of ScrubSaveGameFileName, the autosave name of a map without a
  ///   mapDef, a save refused when no game is loaded, a restore with no file
  /// </summary>
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3SessionSaves = class
  strict private
    FFiles: TD3EngineFiles;
    FFilesRef: IInterface;
    FSaves: TD3SessionSaves;
    FSavesRef: IInterface;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The colours go, the extension goes, the junk and the spaces become '_'</summary>
    [Test]
    [TestCase('autosave', '^3AutoSave:^0 Mars City,AutoSave__Mars_City')]
    [TestCase('estensione', 'quick.save,quick')]
    [TestCase('percorso', 'game/mars_city1,game_mars_city1')]
    [TestCase('semplice', 'slot1,slot1')]
    [TestCase('coloreLettera', '^aColor one,Color_one')]
    [TestCase('estensioneDopoCartella', 'a.b/c,a')]
    procedure DovrebbePulireIlNomeComeScrubSaveGameFileName(const AName, AExpected: string);
    /// <summary>The three quoted lines of the description, the backslash and the quote of the name escaped</summary>
    [Test]
    procedure LaDescrizioneDovrebbeAvereTreRigheTraVirgolette;
    /// <summary>The screenshot of an autosave: the map without the path and the extension</summary>
    [Test]
    [TestCase('mappa', 'game/mars_city1,guis/assets/autosave/mars_city1')]
    [TestCase('conCartella', 'maps/game/mc_underground.map,guis/assets/autosave/mc_underground')]
    procedure LaSchermataDellAutosaveDovrebbeEssereQuellaDellaMappa(const AMap, AExpected: string);
    /// <summary>si_map of the header has no maps/, as in the original; the session loads it with maps/</summary>
    [Test]
    [TestCase('conMaps', 'maps/game/mars_city1,game/mars_city1,maps/game/mars_city1')]
    [TestCase('senzaMaps', 'game/a,game/a,maps/game/a')]
    procedure LaMappaDellaTestataDovrebbeEssereSenzaMaps(const AMap, AServerMap, ASessionMap: string);
    /// <summary>Without a mapDef the name of the autosave is the map, without maps/</summary>
    [Test]
    procedure SenzaMapDefIlNomeDellAutosaveDovrebbeEssereLaMappa;
    /// <summary>No game: nothing is saved and nothing can be loaded</summary>
    [Test]
    procedure SenzaGiocoNonDovrebbeSalvareNeCaricare;
    /// <summary>EArgumentNilException for the files, the game, the declarations, the language</summary>
    [Test]
    procedure SenzaDipendenzeDovrebbeSollevareUnEccezione;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Intf, DelphiDoom.D3Game.Composition;

procedure TTestDoom3SessionSaves.Setup;
begin
  FFiles := TD3EngineFiles.Create(nil, nil);
  FFilesRef := FFiles as IInterface;
  FSaves := TD3SessionSaves.Create(FFiles,
    function: TD3GameComposition
    begin
      Result := nil;
    end,
    function: IDeclFinder
    begin
      Result := nil;
    end,
    function(const AId: AnsiString): AnsiString
    begin
      Result := 'lang ' + AId;
    end, nil);
  FSavesRef := FSaves as IInterface;
end;

procedure TTestDoom3SessionSaves.TearDown;
begin
  FSavesRef := nil;
  FFilesRef := nil;
end;

procedure TTestDoom3SessionSaves.DovrebbePulireIlNomeComeScrubSaveGameFileName(const AName, AExpected: string);
begin
  Assert.AreEqual(AExpected, string(TD3SessionSaves.ScrubSaveGameFileName(AnsiString(AName))));
end;

procedure TTestDoom3SessionSaves.SenzaMapDefIlNomeDellAutosaveDovrebbeEssereLaMappa;
begin
  Assert.AreEqual('^3AutoSave:^0 game/mars_city1', string(FSaves.GetAutoSaveName('maps/game/mars_city1')));
  Assert.AreEqual('^3AutoSave:^0 game/b', string(FSaves.GetAutoSaveName('game/b')));
end;

procedure TTestDoom3SessionSaves.SenzaGiocoNonDovrebbeSalvareNeCaricare;
var
  LMap: AnsiString;
  LCanRestore: Boolean;
begin
  Assert.IsFalse(FSaves.SaveGame('slot1', 'game/a', False));
  Assert.IsFalse(FSaves.OpenSaveGame('slot1', LMap, LCanRestore));
  Assert.AreEqual('', string(LMap));
  Assert.AreEqual(0, FSaves.Saved);
end;

procedure TTestDoom3SessionSaves.LaDescrizioneDovrebbeAvereTreRigheTraVirgolette;
begin
  Assert.AreEqual('"a\"b\\c"'#10'"Mars City"'#10'""'#10,
    string(TD3SessionSaves.DescriptionText('a"b\c', 'Mars City', '')));
  Assert.AreEqual('"^3AutoSave:^0 Mars City"'#10'"Mars City"'#10'"guis/assets/autosave/mars_city1"'#10,
    string(TD3SessionSaves.DescriptionText('^3AutoSave:^0 Mars City', 'Mars City', 'guis/assets/autosave/mars_city1')));
end;

procedure TTestDoom3SessionSaves.LaSchermataDellAutosaveDovrebbeEssereQuellaDellaMappa(const AMap, AExpected: string);
begin
  Assert.AreEqual(AExpected, string(TD3SessionSaves.AutosaveScreenshot(AnsiString(AMap))));
end;

procedure TTestDoom3SessionSaves.LaMappaDellaTestataDovrebbeEssereSenzaMaps(const AMap, AServerMap,
  ASessionMap: string);
begin
  Assert.AreEqual(AServerMap, string(TD3SessionSaves.ServerMapName(AnsiString(AMap))));
  Assert.AreEqual(ASessionMap, string(TD3SessionSaves.SessionMapName(AnsiString(AServerMap))));
  Assert.AreEqual('', string(TD3SessionSaves.SessionMapName('')), 'no map in the header');
end;

procedure TTestDoom3SessionSaves.SenzaDipendenzeDovrebbeSollevareUnEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3SessionSaves.Create(nil, nil, nil, nil, nil).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3SessionSaves.Create(FFiles, nil, nil, nil, nil).Free;
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3SessionSaves);

end.

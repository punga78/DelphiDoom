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
    procedure DovrebbePulireIlNomeComeScrubSaveGameFileName(const AName, AExpected: string);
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
begin
  Assert.IsFalse(FSaves.SaveGame('slot1', False));
  Assert.IsFalse(FSaves.CanLoadGame('slot1'));
  Assert.AreEqual(0, FSaves.Saved);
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

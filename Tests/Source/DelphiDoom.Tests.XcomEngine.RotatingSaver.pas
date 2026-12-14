{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the saver that keeps the older copies of the      }
{  quick save and of the autosaves (issue 215), with a fake folder and saver   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomEngine.RotatingSaver;

interface

uses
  System.SysUtils, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.XcomEngine.Session.Intf,
  DelphiDoom.XcomEngine.SaveCatalog.Intf, DelphiDoom.XcomEngine.SaveInfo, DelphiDoom.XcomEngine.Language;

type
  /// <summary>A folder of saves in memory: name and content</summary>
  TFakeSaveFolder = class(TInterfacedObject, IXcomSaveCatalog)
  strict private
    FFiles: TDictionary<string, string>;
    FRefuseRename: Boolean;
  public
    /// <summary>An empty folder</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Not used by the saver</summary>
    function List(ALanguage: TXcomLanguage; AAutoQuick: Boolean): TArray<TXcomSaveInfo>;
    /// <summary>Removes a file</summary>
    function DeleteSave(const AFileName: string): Boolean;
    /// <summary>True when the file is there</summary>
    function SaveExists(const AFileName: string): Boolean;
    /// <summary>Renames over the new name; False when told to refuse</summary>
    function RenameSave(const AOldName, ANewName: string): Boolean;
    /// <summary>Plain order</summary>
    function NameBefore(const AFirst, ASecond: string): Boolean;
    /// <summary>The content of a file; empty when there is none</summary>
    function Content(const AFileName: string): string;
    /// <summary>Name and content of every file</summary>
    property Files: TDictionary<string, string> read FFiles;
    /// <summary>As a file locked by another program</summary>
    property RefuseRename: Boolean read FRefuseRename write FRefuseRename;
  end;

  /// <summary>A saver that writes the next content into the fake folder, or fails</summary>
  TFakeFolderSaver = class(TInterfacedObject, IXcomSavedGameSaver)
  strict private
    FFolder: TFakeSaveFolder;
    FName: string;
  public
    Fails: Boolean;
    Text: string;
    Ironman: Boolean;
    /// <summary>Writes into AFolder</summary>
    constructor Create(AFolder: TFakeSaveFolder);
    /// <summary>The field Ironman</summary>
    function IsIronman: Boolean;
    /// <summary>Keeps the name</summary>
    procedure SetName(const AName: string);
    /// <summary>The name kept</summary>
    function GetName: string;
    /// <summary>Writes Text into the folder, or raises when Fails</summary>
    procedure SaveGame(const AFileName: string);
    /// <summary>Not used</summary>
    procedure AbandonGame;
  end;

  [TestFixture]
  [Category('xcom-engine')]
  TTestXcomRotatingSaver = class
  strict private
    FFolder: TFakeSaveFolder;
    FFolderRef: IXcomSaveCatalog;
    FInner: TFakeFolderSaver;
    FSaver: IXcomSavedGameSaver;
    FEnabled: Boolean;
    procedure Save(const AFileName, AText: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SpentaDovrebbeSovrascrivereComePrima;
    [Test]
    procedure DovrebbeTenereIDueSalvataggiPrecedentiEPerdereIlPiuVecchio;
    [Test]
    procedure NonDovrebbeToccareISalvataggiDellUtente;
    [Test]
    procedure UnSalvataggioConNomeDellUtenteNonRuota;
    [Test]
    procedure SeIlSalvataggioFallisceLUltimoDovrebbeRestareAlSuoPosto;
    [Test]
    procedure SeNonSiPuoSpostareNonDovrebbeSovrascrivere;
    [Test]
    procedure DovrebbeInoltrareIlRestoAlSalvatore;
  end;

implementation

uses
  DelphiDoom.XcomEngine.RotatingSaver, DelphiDoom.XcomEngine.Types;

const
  QUICK = '_quick_.asav';
  SNoSpace = 'no space';

{ TFakeSaveFolder }

constructor TFakeSaveFolder.Create;
begin
  inherited Create;
  FFiles := TDictionary<string, string>.Create;
end;

destructor TFakeSaveFolder.Destroy;
begin
  FFiles.Free;
  inherited Destroy;
end;

function TFakeSaveFolder.List(ALanguage: TXcomLanguage; AAutoQuick: Boolean): TArray<TXcomSaveInfo>;
begin
  Result := nil;
end;

function TFakeSaveFolder.DeleteSave(const AFileName: string): Boolean;
begin
  Result := FFiles.ContainsKey(AFileName);
  FFiles.Remove(AFileName);
end;

function TFakeSaveFolder.SaveExists(const AFileName: string): Boolean;
begin
  Result := FFiles.ContainsKey(AFileName);
end;

function TFakeSaveFolder.RenameSave(const AOldName, ANewName: string): Boolean;
begin
  Result := not FRefuseRename and FFiles.ContainsKey(AOldName);
  if Result then
  begin
    FFiles.AddOrSetValue(ANewName, FFiles[AOldName]);
    FFiles.Remove(AOldName);
  end;
end;

function TFakeSaveFolder.NameBefore(const AFirst, ASecond: string): Boolean;
begin
  Result := AFirst < ASecond;
end;

function TFakeSaveFolder.Content(const AFileName: string): string;
begin
  if not FFiles.TryGetValue(AFileName, Result) then
    Result := '';
end;

{ TFakeFolderSaver }

constructor TFakeFolderSaver.Create(AFolder: TFakeSaveFolder);
begin
  inherited Create;
  FFolder := AFolder;
end;

function TFakeFolderSaver.IsIronman: Boolean;
begin
  Result := Ironman;
end;

procedure TFakeFolderSaver.SetName(const AName: string);
begin
  FName := AName;
end;

function TFakeFolderSaver.GetName: string;
begin
  Result := FName;
end;

procedure TFakeFolderSaver.SaveGame(const AFileName: string);
begin
  if Fails then
    raise EXcomEngineException.Create(SNoSpace);
  FFolder.Files.AddOrSetValue(AFileName, Text);
end;

procedure TFakeFolderSaver.AbandonGame;
begin
end;

{ TTestXcomRotatingSaver }

procedure TTestXcomRotatingSaver.Setup;
begin
  FFolder := TFakeSaveFolder.Create;
  FFolderRef := FFolder;
  FInner := TFakeFolderSaver.Create(FFolder);
  FEnabled := True;
  FSaver := TXcomRotatingSavedGameSaver.Create(FInner, FFolderRef,
    function: Boolean
    begin
      Result := FEnabled;
    end);
end;

procedure TTestXcomRotatingSaver.TearDown;
begin
  FSaver := nil;
  FInner := nil;
  FFolderRef := nil;
end;

procedure TTestXcomRotatingSaver.Save(const AFileName, AText: string);
begin
  FInner.Text := AText;
  FSaver.SaveGame(AFileName);
end;

procedure TTestXcomRotatingSaver.SpentaDovrebbeSovrascrivereComePrima;
begin
  FEnabled := False;
  Save(QUICK, 'uno');
  Save(QUICK, 'due');
  Assert.AreEqual('due', FFolder.Content(QUICK));
  Assert.AreEqual(1, Integer(FFolder.Files.Count));
end;

procedure TTestXcomRotatingSaver.DovrebbeTenereIDueSalvataggiPrecedentiEPerdereIlPiuVecchio;
begin
  Save(QUICK, 'uno');
  Save(QUICK, 'due');
  Save(QUICK, 'tre');
  Save(QUICK, 'quattro');
  Assert.AreEqual('quattro', FFolder.Content(QUICK));
  Assert.AreEqual('tre', FFolder.Content('_quick_.1.asav'));
  Assert.AreEqual('due', FFolder.Content('_quick_.2.asav'));
  Assert.AreEqual(3, Integer(FFolder.Files.Count));
end;

procedure TTestXcomRotatingSaver.NonDovrebbeToccareISalvataggiDellUtente;
begin
  FFolder.Files.Add('_quick_.sav', 'utente');
  FFolder.Files.Add('_quick_.1.sav', 'utente 1');
  FFolder.Files.Add('partita.sav', 'ironman');
  FFolder.Files.Add('_autogeo_.asav', 'altro slot');
  Save(QUICK, 'uno');
  Save(QUICK, 'due');
  Save(QUICK, 'tre');
  Assert.AreEqual('utente', FFolder.Content('_quick_.sav'));
  Assert.AreEqual('utente 1', FFolder.Content('_quick_.1.sav'));
  Assert.AreEqual('ironman', FFolder.Content('partita.sav'));
  Assert.AreEqual('altro slot', FFolder.Content('_autogeo_.asav'));
end;

procedure TTestXcomRotatingSaver.UnSalvataggioConNomeDellUtenteNonRuota;
begin
  Save('partita.sav', 'uno');
  Save('partita.sav', 'due');
  Assert.AreEqual('due', FFolder.Content('partita.sav'));
  Assert.AreEqual(1, Integer(FFolder.Files.Count));
end;

procedure TTestXcomRotatingSaver.SeIlSalvataggioFallisceLUltimoDovrebbeRestareAlSuoPosto;
begin
  Save(QUICK, 'uno');
  FInner.Fails := True;
  Assert.WillRaise(
    procedure
    begin
      Save(QUICK, 'due');
    end, EXcomEngineException);
  Assert.AreEqual('uno', FFolder.Content(QUICK));
end;

procedure TTestXcomRotatingSaver.SeNonSiPuoSpostareNonDovrebbeSovrascrivere;
begin
  Save(QUICK, 'uno');
  FFolder.RefuseRename := True;
  Assert.WillRaise(
    procedure
    begin
      Save(QUICK, 'due');
    end, EXcomEngineException);
  Assert.AreEqual('uno', FFolder.Content(QUICK));
end;

procedure TTestXcomRotatingSaver.DovrebbeInoltrareIlRestoAlSalvatore;
begin
  FInner.Ironman := True;
  Assert.IsTrue(FSaver.IsIronman);
  FSaver.SetName('nome');
  Assert.AreEqual('nome', FSaver.GetName);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomRotatingSaver);

end.

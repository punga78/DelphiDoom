{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the maker of the HD pack of sprites (issue 217):  }
{  geometric frames made in the test, files kept in memory                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.HdPackBuilder;

interface

uses
  System.SysUtils, System.IOUtils, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.Xcom.Types,
  DelphiDoom.Xcom.Image, DelphiDoom.Xcom.Palette, DelphiDoom.XcomEngine.Intf,
  DelphiDoom.XcomEngine.HdPackBuilder;

type
  /// <summary>The files of a pack kept in memory</summary>
  // stile-ok: S05 the fake of the files is only of this fixture
  TPackFiles = class(TInterfacedObject, IXcomFileSystem)
  strict private
    FFiles: TDictionary<string, TBytes>;
  public
    /// <summary>No files</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>How many files were written</summary>
    function Count: Integer;
    /// <summary>IXcomFileSystem.FileExists</summary>
    function FileExists(const APath: string): Boolean;
    /// <summary>IXcomFileSystem.FolderExists</summary>
    function FolderExists(const APath: string): Boolean;
    /// <summary>IXcomFileSystem.ReadAll</summary>
    function ReadAll(const APath: string): TBytes;
    /// <summary>IXcomFileSystem.WriteAll</summary>
    procedure WriteAll(const APath: string; const ABytes: TBytes);
    /// <summary>IXcomFileSystem.FolderContents</summary>
    function FolderContents(const AFolder, AExtension: string): TArray<string>;
  end;

  [TestFixture]
  [Category('XcomHd')]
  // stile-ok: S05 the fixture and its fake files
  TTestXcomHdPackBuilder = class
  strict private
    FFiles: IXcomFileSystem;
    FMemory: TPackFiles;
    FBuilder: TXcomHdPackBuilder;
    function MakeFrame(const APixels: TBytes): TXcomImage;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    [TestCase('terreno', 'TERRAIN\port01.pck,PORT01')]
    [TestCase('barre dritte', 'TERRAIN/XBASES01.PCK,XBASES01')]
    [TestCase('set', 'UFOGRAPH\cursor.pck,CURSOR.PCK')]
    [TestCase('senza cartella', 'SMOKE.PCK,SMOKE.PCK')]
    procedure IlNomeDelSetDovrebbeEssereQuelloDelGioco(const AFile, AExpected: string);
    [Test]
    procedure DovrebbeScrivereUnPngPerFotogrammaColSuoIndiceESaltareIVuoti;
    [Test]
    procedure IlPngScrittoDovrebbeEssereLettoDalDecodificatoreDelPacchetto;
    [Test]
    procedure NonDovrebbeSovrascrivereUnFileCheCeGia;
    [Test]
    procedure UnFotogrammaSenzaPaletteDovrebbeSollevare;
    [Test]
    procedure UnaDipendenzaNilDovrebbeSollevare;
  end;

implementation

uses
  DelphiDoom.Png.Provider, DelphiDoom.XcomSurface.Hd.Intf, DelphiDoom.XcomEngine.HdPngDecoder;

const
  FOLDER = 'pack';
  SET_NAME = 'CUBE.PCK';

constructor TPackFiles.Create;
begin
  inherited Create;
  FFiles := TDictionary<string, TBytes>.Create;
end;

destructor TPackFiles.Destroy;
begin
  FFiles.Free;
  inherited Destroy;
end;

function TPackFiles.Count: Integer;
begin
  Result := FFiles.Count;
end;

function TPackFiles.FileExists(const APath: string): Boolean;
begin
  Result := FFiles.ContainsKey(APath);
end;

function TPackFiles.FolderExists(const APath: string): Boolean;
begin
  Result := False;
end;

function TPackFiles.ReadAll(const APath: string): TBytes;
begin
  Result := FFiles[APath];
end;

procedure TPackFiles.WriteAll(const APath: string; const ABytes: TBytes);
begin
  FFiles.AddOrSetValue(APath, ABytes);
end;

function TPackFiles.FolderContents(const AFolder, AExtension: string): TArray<string>;
begin
  Result := nil;
end;

procedure TTestXcomHdPackBuilder.Setup;
begin
  FMemory := TPackFiles.Create;
  FFiles := FMemory;
  FBuilder := TXcomHdPackBuilder.Create(FFiles, TPngProvider.Client, FOLDER);
end;

procedure TTestXcomHdPackBuilder.TearDown;
begin
  FBuilder.Free;
  FFiles := nil;
end;

function TTestXcomHdPackBuilder.MakeFrame(const APixels: TBytes): TXcomImage;
begin
  // a square of 2 x 2: color 1 is red
  Result := TXcomImage.Create(2, 2);
  Result.Pixels := APixels;
  Result.HasPalette := True;
  Result.Palette := TXcomPalette.Create(XCOM_PALETTE_COLORS);
  Result.Palette.Colors[1].Red := 200;
  Result.Palette.Colors[1].Green := 100;
  Result.Palette.Colors[1].Blue := 50;
end;

procedure TTestXcomHdPackBuilder.IlNomeDelSetDovrebbeEssereQuelloDelGioco(const AFile, AExpected: string);
begin
  Assert.AreEqual(AExpected, TXcomHdPackBuilder.SetNameOf(AFile));
end;

procedure TTestXcomHdPackBuilder.DovrebbeScrivereUnPngPerFotogrammaColSuoIndiceESaltareIVuoti;
var
  LTally: TXcomHdPackTally;
begin
  LTally := FBuilder.Add(SET_NAME, [MakeFrame([1, 1, 1, 1]), MakeFrame([0, 0, 0, 0]), MakeFrame([1, 0, 0, 1])], 2,
    False);
  Assert.AreEqual(2, LTally.Written);
  Assert.AreEqual(1, LTally.Empty);
  Assert.AreEqual(0, LTally.Kept);
  Assert.AreEqual(2, FMemory.Count);
  // the layout TXcomHdDiskFiles reads: <folder>\<set>\<index>.png
  Assert.IsTrue(FFiles.FileExists(TPath.Combine(TPath.Combine(FOLDER, SET_NAME), '0.png')));
  Assert.IsTrue(FFiles.FileExists(TPath.Combine(TPath.Combine(FOLDER, SET_NAME), '2.png')));
end;

procedure TTestXcomHdPackBuilder.IlPngScrittoDovrebbeEssereLettoDalDecodificatoreDelPacchetto;
var
  LDecoder: IXcomHdDecoder;
  LPixels: TArray<Cardinal>;
  LReason: string;
  LPixel: Cardinal;
begin
  FBuilder.Add(SET_NAME, [MakeFrame([1, 1, 1, 1])], 3, False);
  LDecoder := TXcomHdPngDecoder.Create(TPngProvider.Client);
  Assert.IsTrue(LDecoder.Decode(FFiles.ReadAll(TPath.Combine(TPath.Combine(FOLDER, SET_NAME), '0.png')), 2, 2, 3,
    LPixels, LReason), LReason);
  Assert.AreEqual(36, Integer(Length(LPixels)));
  for LPixel in LPixels do
    Assert.AreEqual(Cardinal($FFC86432), LPixel);
end;

procedure TTestXcomHdPackBuilder.NonDovrebbeSovrascrivereUnFileCheCeGia;
var
  LRetouched: string;
  LDrawn: string;
  LTally: TXcomHdPackTally;
begin
  LRetouched := TPath.Combine(TPath.Combine(FOLDER, SET_NAME), '0.png');
  LDrawn := TPath.Combine(TPath.Combine(FOLDER, SET_NAME), '1.svg');
  FFiles.WriteAll(LRetouched, [7]);
  FFiles.WriteAll(LDrawn, [8]);
  LTally := FBuilder.Add(SET_NAME, [MakeFrame([1, 1, 1, 1]), MakeFrame([1, 1, 1, 1])], 2, False);
  Assert.AreEqual(2, LTally.Kept);
  Assert.AreEqual(0, LTally.Written);
  Assert.AreEqual(2, FMemory.Count);
  Assert.AreEqual(1, Integer(Length(FFiles.ReadAll(LRetouched))));
end;

procedure TTestXcomHdPackBuilder.UnFotogrammaSenzaPaletteDovrebbeSollevare;
var
  LFrame: TXcomImage;
begin
  LFrame := MakeFrame([1, 1, 1, 1]);
  LFrame.HasPalette := False;
  Assert.WillRaise(
    procedure
    begin
      FBuilder.Add(SET_NAME, [LFrame], 2, False);
    end, EArgumentException);
end;

procedure TTestXcomHdPackBuilder.UnaDipendenzaNilDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TXcomHdPackBuilder.Create(nil, TPngProvider.Client, FOLDER);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TXcomHdPackBuilder.Create(FFiles, nil, FOLDER);
    end, EArgumentNilException);
end;

end.

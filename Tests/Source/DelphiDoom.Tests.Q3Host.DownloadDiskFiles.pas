{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the files of a download    }
{  on the disk (folders that the test makes and removes: no file of the game)   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.DownloadDiskFiles;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, System.IOUtils, DUnitX.TestFramework, DelphiDoom.Q3Host.Download.Intf,
  DelphiDoom.Q3Host.Download.DiskFiles;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3DownloadDiskFiles = class
  strict private
    FRoot: string;
    FHome: string;
    FBase: string;
    FFiles: IQ3DownloadFiles;
    procedure WriteText(const APath, AText: string);
    function ReadText(AStream: TStream): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLeggereDallaCartellaDiCasa;
    [Test]
    procedure DovrebbeLeggereDallaCartellaBaseSeNonCeInCasa;
    [Test]
    procedure DovrebbePreferireLaCartellaDiCasaAQuellaBase;
    [Test]
    procedure DovrebbeDareNilPerUnFileCheNonCe;
    [Test]
    [TestCase('vuoto', '')]
    [TestCase('risalita', '../fuori.pk3')]
    [TestCase('risalita nel mezzo', 'baseq3/../fuori.pk3')]
    [TestCase('disco', 'c:fuori.pk3')]
    [TestCase('barra rovescia', 'baseq3\x.pk3')]
    [TestCase('percorso assoluto', '/baseq3/x.pk3')]
    procedure DovrebbeRifiutareUnNomeCheNonESemplice(const AName: string);
    [Test]
    procedure DovrebbeFareLaTemporaneaInCasaCreandoLeCartelle;
    [Test]
    procedure DovrebbeRifiutareDiCreareUnaTemporaneaConUnNomeNonSemplice;
    [Test]
    procedure DovrebbeSpostareLaTemporaneaAlNomeVero;
    [Test]
    procedure DovrebbeSostituireIlFileCheCeGia;
    [Test]
    procedure NonDovrebbeConfermareSenzaTemporanea;
    [Test]
    procedure NonDovrebbeConfermareUnNomeNonSemplice;
    [Test]
    procedure DovrebbeScartareLaTemporanea;
    [Test]
    procedure DovrebbeTollerareLoScartoSenzaTemporaneaOConNomeNonSemplice;
    [Test]
    procedure DovrebbeDireSeIlFileEsisteSoloInCasa;
  end;

implementation

procedure TTestQ3DownloadDiskFiles.Setup;
begin
  FRoot := TPath.Combine(TPath.GetTempPath, 'dd_q3dl_' + TGUID.NewGuid.ToString.Replace('{', '').Replace('}', ''));
  FHome := TPath.Combine(FRoot, 'home');
  FBase := TPath.Combine(FRoot, 'base');
  TDirectory.CreateDirectory(FHome);
  TDirectory.CreateDirectory(FBase);
  FFiles := TQ3DownloadDiskFiles.Create(FHome, FBase);
end;

procedure TTestQ3DownloadDiskFiles.TearDown;
begin
  FFiles := nil;
  if TDirectory.Exists(FRoot) then
    TDirectory.Delete(FRoot, True);
end;

procedure TTestQ3DownloadDiskFiles.WriteText(const APath, AText: string);
begin
  TDirectory.CreateDirectory(ExtractFilePath(APath));
  TFile.WriteAllText(APath, AText);
end;

function TTestQ3DownloadDiskFiles.ReadText(AStream: TStream): string;
var
  LBytes: TBytes;
begin
  SetLength(LBytes, AStream.Size);
  AStream.Position := 0;
  if Length(LBytes) > 0 then
    AStream.ReadBuffer(LBytes[0], Length(LBytes));
  Result := TEncoding.UTF8.GetString(LBytes);
end;

procedure TTestQ3DownloadDiskFiles.DovrebbeLeggereDallaCartellaDiCasa;
var
  LStream: TStream;
  LSize: Int64;
begin
  WriteText(TPath.Combine(FHome, 'baseq3\a.pk3'), 'casa');
  LStream := FFiles.OpenRead('baseq3/a.pk3', LSize);
  try
    Assert.IsNotNull(LStream);
    Assert.AreEqual(Int64(4), LSize);
    Assert.AreEqual('casa', ReadText(LStream));
  finally
    LStream.Free;
  end;
end;

procedure TTestQ3DownloadDiskFiles.DovrebbeLeggereDallaCartellaBaseSeNonCeInCasa;
var
  LStream: TStream;
  LSize: Int64;
begin
  WriteText(TPath.Combine(FBase, 'baseq3\b.pk3'), 'base!');
  LStream := FFiles.OpenRead('baseq3/b.pk3', LSize);
  try
    Assert.IsNotNull(LStream);
    Assert.AreEqual(Int64(5), LSize);
  finally
    LStream.Free;
  end;
end;

procedure TTestQ3DownloadDiskFiles.DovrebbePreferireLaCartellaDiCasaAQuellaBase;
var
  LStream: TStream;
  LSize: Int64;
begin
  WriteText(TPath.Combine(FBase, 'c.pk3'), 'base');
  WriteText(TPath.Combine(FHome, 'c.pk3'), 'casa');
  LStream := FFiles.OpenRead('c.pk3', LSize);
  try
    Assert.AreEqual('casa', ReadText(LStream));
  finally
    LStream.Free;
  end;
end;

procedure TTestQ3DownloadDiskFiles.DovrebbeDareNilPerUnFileCheNonCe;
var
  LSize: Int64;
begin
  Assert.IsNull(FFiles.OpenRead('baseq3/none.pk3', LSize));
  Assert.AreEqual(Int64(0), LSize);
end;

procedure TTestQ3DownloadDiskFiles.DovrebbeRifiutareUnNomeCheNonESemplice(const AName: string);
var
  LSize: Int64;
begin
  Assert.IsNull(FFiles.OpenRead(AName, LSize));
  Assert.IsNull(FFiles.CreateTemporary(AName));
  Assert.IsFalse(FFiles.Exists(AName));
  Assert.IsFalse(FFiles.Commit(AName));
end;

procedure TTestQ3DownloadDiskFiles.DovrebbeFareLaTemporaneaInCasaCreandoLeCartelle;
var
  LStream: TStream;
begin
  LStream := FFiles.CreateTemporary('baseq3/sub/d.pk3');
  try
    Assert.IsNotNull(LStream);
    LStream.WriteBuffer(TBytes.Create(1, 2, 3)[0], 3);
  finally
    LStream.Free;
  end;
  Assert.AreEqual(TPath.Combine(FHome, 'baseq3\sub\d.pk3.tmp'), FFiles.TemporaryPath('baseq3/sub/d.pk3'));
  Assert.IsTrue(TFile.Exists(FFiles.TemporaryPath('baseq3/sub/d.pk3')));
  Assert.IsFalse(FFiles.Exists('baseq3/sub/d.pk3'), 'not the real name yet');
end;

procedure TTestQ3DownloadDiskFiles.DovrebbeRifiutareDiCreareUnaTemporaneaConUnNomeNonSemplice;
begin
  Assert.IsNull(FFiles.CreateTemporary('../x.pk3'));
  Assert.IsFalse(TFile.Exists(TPath.Combine(FRoot, 'x.pk3.tmp')));
end;

procedure TTestQ3DownloadDiskFiles.DovrebbeSpostareLaTemporaneaAlNomeVero;
begin
  FFiles.CreateTemporary('e.pk3').Free;
  WriteText(FFiles.TemporaryPath('e.pk3'), 'nuovo');
  Assert.IsTrue(FFiles.Commit('e.pk3'));
  Assert.IsTrue(FFiles.Exists('e.pk3'));
  Assert.IsFalse(TFile.Exists(FFiles.TemporaryPath('e.pk3')));
  Assert.AreEqual('nuovo', TFile.ReadAllText(TPath.Combine(FHome, 'e.pk3')));
end;

procedure TTestQ3DownloadDiskFiles.DovrebbeSostituireIlFileCheCeGia;
begin
  WriteText(TPath.Combine(FHome, 'f.pk3'), 'vecchio');
  WriteText(FFiles.TemporaryPath('f.pk3'), 'nuovo');
  Assert.IsTrue(FFiles.Commit('f.pk3'));
  Assert.AreEqual('nuovo', TFile.ReadAllText(TPath.Combine(FHome, 'f.pk3')));
end;

procedure TTestQ3DownloadDiskFiles.NonDovrebbeConfermareSenzaTemporanea;
begin
  Assert.IsFalse(FFiles.Commit('g.pk3'));
end;

procedure TTestQ3DownloadDiskFiles.NonDovrebbeConfermareUnNomeNonSemplice;
begin
  Assert.IsFalse(FFiles.Commit('..\x.pk3'));
end;

procedure TTestQ3DownloadDiskFiles.DovrebbeScartareLaTemporanea;
begin
  WriteText(FFiles.TemporaryPath('h.pk3'), 'meta');
  FFiles.Discard('h.pk3');
  Assert.IsFalse(TFile.Exists(FFiles.TemporaryPath('h.pk3')));
end;

procedure TTestQ3DownloadDiskFiles.DovrebbeTollerareLoScartoSenzaTemporaneaOConNomeNonSemplice;
begin
  FFiles.Discard('none.pk3');
  FFiles.Discard('../x.pk3');
  Assert.IsFalse(FFiles.Exists('none.pk3'));
end;

procedure TTestQ3DownloadDiskFiles.DovrebbeDireSeIlFileEsisteSoloInCasa;
begin
  WriteText(TPath.Combine(FBase, 'i.pk3'), 'base');
  Assert.IsFalse(FFiles.Exists('i.pk3'), 'only the home folder counts');
  WriteText(TPath.Combine(FHome, 'i.pk3'), 'casa');
  Assert.IsTrue(FFiles.Exists('i.pk3'));
end;

end.

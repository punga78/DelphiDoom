{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the files of the HD pack of sprites in a folder   }
{  (issue 217)                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomSurface.HdDiskFiles;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomSurface.Hd.Intf, DelphiDoom.XcomSurface.HdDiskFiles;

type
  [TestFixture]
  [Category('XcomHd')]
  TTestXcomHdDiskFiles = class
  strict private
    FFolder: string;
    procedure WriteFile(const ARelative: string; AByte: Byte);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeElencareISetEGliIndiciDeiFileNumerati;
    [Test]
    procedure UnPngDovrebbeVincereSuUnSvgDelloStessoSprite;
    [Test]
    procedure UnaCartellaCheNonEsisteDovrebbeEssereUnPacchettoVuoto;
  end;

implementation

uses
  System.Classes, System.IOUtils;

procedure TTestXcomHdDiskFiles.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, 'DelphiDoomHd' + IntToStr(TThread.GetTickCount) + IntToStr(Random(1000000)));
  TDirectory.CreateDirectory(FFolder);
end;

procedure TTestXcomHdDiskFiles.TearDown;
begin
  if TDirectory.Exists(FFolder) then
    TDirectory.Delete(FFolder, True);
end;

procedure TTestXcomHdDiskFiles.WriteFile(const ARelative: string; AByte: Byte);
var
  LPath: string;
begin
  LPath := TPath.Combine(FFolder, ARelative);
  TDirectory.CreateDirectory(TPath.GetDirectoryName(LPath));
  TFile.WriteAllBytes(LPath, TBytes.Create(AByte));
end;

procedure TTestXcomHdDiskFiles.DovrebbeElencareISetEGliIndiciDeiFileNumerati;
var
  LFiles: IXcomHdFiles;
  LIndexes: TArray<Integer>;
  LExtension: string;
  LData: TBytes;
begin
  WriteFile('CURSOR.PCK\3.png', 3);
  WriteFile('CURSOR.PCK\12.svg', 12);
  WriteFile('CURSOR.PCK\readme.txt', 0);
  WriteFile('CURSOR.PCK\cursor.png', 0);
  WriteFile('EMPTY\notes.txt', 0);
  LFiles := TXcomHdDiskFiles.Create(FFolder);
  Assert.AreEqual(1, Integer(Length(LFiles.SetNames)));
  Assert.AreEqual('CURSOR.PCK', LFiles.SetNames[0]);
  LIndexes := LFiles.Indexes('cursor.pck');
  Assert.AreEqual(2, Integer(Length(LIndexes)));
  Assert.AreEqual(3, LIndexes[0]);
  Assert.AreEqual(12, LIndexes[1]);
  Assert.IsTrue(LFiles.TryRead('CURSOR.PCK', 12, LExtension, LData));
  Assert.AreEqual('svg', LExtension);
  Assert.AreEqual(Byte(12), LData[0]);
  Assert.IsFalse(LFiles.TryRead('CURSOR.PCK', 4, LExtension, LData));
end;

procedure TTestXcomHdDiskFiles.UnPngDovrebbeVincereSuUnSvgDelloStessoSprite;
var
  LFiles: IXcomHdFiles;
  LExtension: string;
  LData: TBytes;
begin
  WriteFile('SMOKE.PCK\1.svg', 1);
  WriteFile('SMOKE.PCK\1.png', 2);
  LFiles := TXcomHdDiskFiles.Create(FFolder);
  Assert.IsTrue(LFiles.TryRead('SMOKE.PCK', 1, LExtension, LData));
  Assert.AreEqual('png', LExtension);
  Assert.AreEqual(Byte(2), LData[0]);
end;

procedure TTestXcomHdDiskFiles.UnaCartellaCheNonEsisteDovrebbeEssereUnPacchettoVuoto;
var
  LFiles: IXcomHdFiles;
begin
  LFiles := TXcomHdDiskFiles.Create(TPath.Combine(FFolder, 'missing'));
  Assert.AreEqual(0, Integer(Length(LFiles.SetNames)));
  Assert.AreEqual(0, Integer(Length(LFiles.Indexes('CURSOR.PCK'))));
end;

end.

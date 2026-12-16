{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom engine library - the mod files on the map}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomEngine.FileMapModFiles;

interface

uses
  System.SysUtils, System.Classes, System.IOUtils, DUnitX.TestFramework, DelphiDoom.XcomEngine.Intf, DelphiDoom.XcomMod.ModFiles.Intf, DelphiDoom.XcomEngine.FileMap,
  DelphiDoom.XcomEngine.FileMapModFiles;

type
  [TestFixture]
  [Category('xcom-engine')]
  TTestXcomFileMapModFiles = class(TObject)
  strict private
    FRoot: string;
    FFiles: IXcomFileSystem;
    FMap: TXcomFileMap;
    FModFiles: IXcomModFiles;
  public
    /// <summary>A temporary root with a folder, a binary file and a YAML file</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the objects and removes the root</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The names inside a virtual folder, each one once</summary>
    [Test]
    procedure DovrebbeElencareIlContenutoDiUnaCartellaVirtuale;
    /// <summary>The bytes of a file of the map</summary>
    [Test]
    procedure DovrebbeLeggereIByteDiUnFile;
    /// <summary>A YAML file of the map is parsed</summary>
    [Test]
    procedure DovrebbeLeggereUnFileYaml;
  end;

implementation

uses
  DelphiDoom.Yaml.Factory, DelphiDoom.XcomEngine.DiskFileSystem;

{ TTestXcomFileMapModFiles }

procedure TTestXcomFileMapModFiles.Setup;
begin
  FRoot := TPath.Combine(TPath.GetTempPath, 'ddoom-filemap-' + IntToStr(TThread.GetTickCount64));
  TDirectory.CreateDirectory(TPath.Combine(FRoot, 'Ruleset'));
  TFile.WriteAllBytes(TPath.Combine(FRoot, 'Ruleset\a.bin'), TBytes.Create(1, 2, 3, 4));
  TFile.WriteAllText(TPath.Combine(FRoot, 'Ruleset\b.rul'), 'key: 42');
  FFiles := TXcomDiskFileSystem.Create;
  FMap := TXcomFileMap.Create(FFiles);
  FMap.AddRoot(FRoot);
  FModFiles := TXcomFileMapModFiles.Create(FMap, TYamlFactory.CreateDiskParser);
end;

procedure TTestXcomFileMapModFiles.TearDown;
begin
  FModFiles := nil;
  FMap.Free;
  FFiles := nil;
  TDirectory.Delete(FRoot, True);
end;

procedure TTestXcomFileMapModFiles.DovrebbeElencareIlContenutoDiUnaCartellaVirtuale;
var
  LNames: TArray<string>;
begin
  LNames := FModFiles.FolderContents('Ruleset');
  Assert.AreEqual(2, Integer(Length(LNames)));
  Assert.AreNotEqual(LNames[0], LNames[1]);
end;

procedure TTestXcomFileMapModFiles.DovrebbeLeggereIByteDiUnFile;
begin
  Assert.AreEqual(4, Integer(Length(FModFiles.LoadBytes('Ruleset/a.bin'))));
end;

procedure TTestXcomFileMapModFiles.DovrebbeLeggereUnFileYaml;
begin
  Assert.IsTrue(FModFiles.LoadYaml('Ruleset/b.rul').IsDefined);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomFileMapModFiles);

end.
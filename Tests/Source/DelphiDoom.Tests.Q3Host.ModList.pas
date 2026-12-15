{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - FS_GetModList on folders  }
{  made in a temporary folder (empty .pk3 files; answers worked out by hand on }
{  files.c and the Sys_ListFiles of win_main.c)                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ModList;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3ModList = class
  strict private
    FRoot: string;
    FHome: string;
    FBase: string;
    procedure MakeFolder(const APath, AName: string; APak: Boolean; const ADescription: TBytes = nil);
    function List(ABufferSize: Integer; out ACount: Integer): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlRiordinoDiWindowsDovrebbeAndareDalPiuGrandeETenereIPrefissi;
    [Test]
    procedure UnaModDovrebbeAvereUnPk3ENonEssereIlGiocoDiBase;
    [Test]
    procedure LaDescrizioneDovrebbeEssereIPrimi48ByteFinoAlloZero;
    [Test]
    procedure LaCartellaDiCasaDovrebbeVenirePrimaESenzaDoppioni;
    [Test]
    procedure IlBufferDovrebbeFermareLaListaComeNelC;
    [Test]
    procedure SenzaModNonDovrebbeScrivereNulla;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Q3Host.ModList, DelphiDoom.Q3Host.ModList.Intf;

procedure TTestQ3ModList.Setup;
begin
  FRoot := TPath.Combine(TPath.GetTempPath, 'q3modlist_' + TGUID.NewGuid.ToString);
  FHome := TPath.Combine(FRoot, 'home');
  FBase := TPath.Combine(FRoot, 'base');
  TDirectory.CreateDirectory(FHome);
  TDirectory.CreateDirectory(FBase);
  MakeFolder(FBase, 'baseoa', True);
end;

procedure TTestQ3ModList.TearDown;
begin
  if TDirectory.Exists(FRoot) then
    TDirectory.Delete(FRoot, True);
end;

procedure TTestQ3ModList.MakeFolder(const APath, AName: string; APak: Boolean; const ADescription: TBytes);
var
  LFolder: string;
begin
  LFolder := TPath.Combine(APath, AName);
  TDirectory.CreateDirectory(LFolder);
  if APak then
    TFile.WriteAllBytes(TPath.Combine(LFolder, 'pak0.pk3'), nil);
  if Assigned(ADescription) then
    TFile.WriteAllBytes(TPath.Combine(LFolder, 'description.txt'), ADescription);
end;

// the buffer with its zeros as '|'
function TTestQ3ModList.List(ABufferSize: Integer; out ACount: Integer): string;
var
  LPaths: TQ3ModListPaths;
  LList: IQ3HostModList;
  LBytes: TBytes;
  LIndex: Integer;
begin
  LPaths := Default(TQ3ModListPaths);
  LPaths.HomePath := FHome;
  LPaths.BasePath := FBase;
  LPaths.BaseGame := 'baseoa';
  LList := TQ3ModList.Create(TGameDisk.Create, LPaths);
  LBytes := LList.ModList(ABufferSize, ACount);
  Result := '';
  for LIndex := 0 to High(LBytes) do
    if LBytes[LIndex] = 0 then
      Result := Result + '|'
    else
      Result := Result + Char(LBytes[LIndex]);
end;

procedure TTestQ3ModList.IlRiordinoDiWindowsDovrebbeAndareDalPiuGrandeETenereIPrefissi;
var
  LNames: TArray<string>;
begin
  LNames := ['abc', 'ab', 'b', 'B', 'a'];
  TQ3ModList.SortAsWindows(LNames);
  // by hand: 'b' (98) > 'a' (97) > 'B' (66); abc, ab and a are equal within the shorter name and are not swapped
  Assert.AreEqual('b,abc,ab,a,B', string.Join(',', LNames));
end;

procedure TTestQ3ModList.UnaModDovrebbeAvereUnPk3ENonEssereIlGiocoDiBase;
var
  LCount: Integer;
begin
  MakeFolder(FBase, 'missionpack', True);
  MakeFolder(FBase, 'nopaks', False);
  MakeFolder(FBase, '.hidden', True);
  Assert.AreEqual('missionpack|missionpack|', List(4096, LCount));
  Assert.AreEqual(1, LCount);
end;

procedure TTestQ3ModList.LaDescrizioneDovrebbeEssereIPrimi48ByteFinoAlloZero;
var
  LCount: Integer;
  LLong: TBytes;
  LIndex: Integer;
begin
  SetLength(LLong, 60);
  for LIndex := 0 to High(LLong) do
    LLong[LIndex] := Ord('A') + LIndex mod 26;
  MakeFolder(FBase, 'long', True, LLong);
  MakeFolder(FBase, 'zero', True, TEncoding.ANSI.GetBytes('Team'#0'Arena'));
  // an empty description.txt is as no file: the name of the folder
  MakeFolder(FBase, 'empty', True, TBytes.Create());
  TFile.WriteAllBytes(TPath.Combine(TPath.Combine(FBase, 'empty'), 'description.txt'), nil);
  // descending: zero, long, empty
  Assert.AreEqual('zero|Team|long|' + TEncoding.ANSI.GetString(LLong, 0, 48) + '|empty|empty|', List(4096, LCount));
  Assert.AreEqual(3, LCount);
end;

procedure TTestQ3ModList.LaCartellaDiCasaDovrebbeVenirePrimaESenzaDoppioni;
var
  LCount: Integer;
begin
  // a mod whose paks are only in the home path, and a folder of the base path that is also in the home path
  MakeFolder(FHome, 'amod', True);
  MakeFolder(FHome, 'Shared', False, TEncoding.ANSI.GetBytes('From home'));
  MakeFolder(FBase, 'shared', True, TEncoding.ANSI.GetBytes('From base'));
  MakeFolder(FBase, 'zmod', True);
  // home first (Shared, amod: 'a' > 'S'? 97 > 83, so amod first), then base (zmod, shared dropped, baseoa dropped);
  // the paks of Shared are in the base path, its description is the one of the home path
  Assert.AreEqual('amod|amod|Shared|From home|zmod|zmod|', List(4096, LCount));
  Assert.AreEqual(3, LCount);
end;

procedure TTestQ3ModList.IlBufferDovrebbeFermareLaListaComeNelC;
var
  LCount: Integer;
begin
  MakeFolder(FBase, 'm1', True, TEncoding.ANSI.GetBytes('One'));
  MakeFolder(FBase, 'm2', True, TEncoding.ANSI.GetBytes('Two'));
  // m2 first: 0 + 3 + 1 + 4 + 1 = 9 must be less than the size; then 7 + 3 + 1 + 4 + 1 = 16
  Assert.AreEqual('', List(9, LCount));
  Assert.AreEqual(0, LCount);
  Assert.AreEqual('m2|Two|', List(10, LCount));
  Assert.AreEqual(1, LCount);
  Assert.AreEqual('m2|Two|', List(16, LCount));
  Assert.AreEqual('m2|Two|m1|One|', List(17, LCount));
  Assert.AreEqual(2, LCount);
end;

procedure TTestQ3ModList.SenzaModNonDovrebbeScrivereNulla;
var
  LCount: Integer;
begin
  Assert.AreEqual('', List(4096, LCount));
  Assert.AreEqual(0, LCount);
end;

end.

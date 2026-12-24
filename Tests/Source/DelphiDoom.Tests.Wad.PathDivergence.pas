{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Wad library - where the two rules of the paths     }
{  differ                                                                      }
{                                                                              }
{  The PAK file system of the engine (TPakIndex and TPakPathResolver, used     }
{  through w_pak) and the file system of id Tech 4 (TGameFileSystem) answer    }
{  differently to the same name (issue #251): these tests pin why one cannot   }
{  replace the other.                                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Wad.PathDivergence;

{$I DelphiDoom.Wad.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Wad.Pak.Types, DelphiDoom.Wad.Pak.Intf,
  DelphiDoom.Wad.PakPathResolver.Intf, DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Intf,
  DelphiDoom.Tests.Wad.MemoryDisk;

type
  [TestFixture]
  [Category('wad')]
  TTestWadPathDivergence = class(TObject)
  strict private
    FIndex: IPakIndex;
    FResolver: IPakPathResolver;
    FDisk: IGameDisk;
    FSystem: IGameFileSystem;
    function EngineFinds(const AName: string; const ADiskFile: string; out AFromDisk: Boolean): Boolean;
    function GameText(const APath: string): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure IlMotoreDovrebbeTrovarePerNomeCortoEIlGiocoNo;
    [Test]
    procedure IlMotoreDovrebbeIgnorareIlFileNellaCartellaDelGioco;
    [Test]
    procedure IlMotoreDovrebbePassareAlDiscoIDuePuntiEIlGiocoRifiutarli;
  end;

implementation

uses
  DelphiDoom.Wad.Pak.Index, DelphiDoom.Wad.Pak.PathResolver, DelphiDoom.Wad.Fs.Factory;

{ TTestWadPathDivergence }

procedure TTestWadPathDivergence.Setup;
var
  LDisk: TMemoryGameDisk;
  LSettings: TGameFsSettings;
begin
  FIndex := TPakIndex.Create;
  FIndex.Add('docs/readme.txt', 'pak0.pk4', 0, 0, 1);
  FResolver := TPakPathResolver.Create(FIndex);

  LDisk := TMemoryGameDisk.Create;
  FDisk := LDisk;
  LDisk.AddFile('C:\game\base\pak0.pk4', TMemoryZip.Make(['docs/readme.txt'], ['packed']));
  LDisk.AddText('C:\game\base\docs\readme.txt', 'loose');
  LSettings := Default(TGameFsSettings);
  LSettings.BasePath := 'C:\game';
  FSystem := TGameFileSystemFactory.CreateWithDisk(FDisk, LSettings);
  FSystem.Startup;
end;

procedure TTestWadPathDivergence.TearDown;
begin
  FSystem := nil;
  FDisk := nil;
  FResolver := nil;
  FIndex := nil;
end;

function TTestWadPathDivergence.EngineFinds(const AName: string; const ADiskFile: string;
  out AFromDisk: Boolean): Boolean;
var
  LFromDisk: Boolean;
begin
  LFromDisk := False;
  Result := FResolver.Resolve(AName, TPakLookupMode.Full, nil, '',
    function(const APath: string): Boolean
    begin
      Result := APath = ADiskFile;
      LFromDisk := LFromDisk or Result;
    end,
    function(AIndex: Integer): Boolean
    begin
      Result := True;
    end);
  AFromDisk := LFromDisk;
end;

function TTestWadPathDivergence.GameText(const APath: string): string;
var
  LData: TBytes;
begin
  if not FSystem.ReadFile(APath, LData) then
    Exit('');
  Result := TEncoding.ANSI.GetString(LData);
end;

procedure TTestWadPathDivergence.IlMotoreDovrebbeTrovarePerNomeCortoEIlGiocoNo;
var
  LFromDisk: Boolean;
begin
  Assert.IsTrue(EngineFinds('readme.txt', '', LFromDisk));
  Assert.AreEqual('', GameText('readme.txt'));
end;

procedure TTestWadPathDivergence.IlMotoreDovrebbeIgnorareIlFileNellaCartellaDelGioco;
var
  LFromDisk: Boolean;
begin
  // the loose file is under the game folder: the engine asks the disk for the name as given only
  Assert.IsTrue(EngineFinds('docs\readme.txt', 'C:\game\base\docs\readme.txt', LFromDisk));
  Assert.IsFalse(LFromDisk);
  Assert.AreEqual('loose', GameText('docs/readme.txt'));
end;

procedure TTestWadPathDivergence.IlMotoreDovrebbePassareAlDiscoIDuePuntiEIlGiocoRifiutarli;
var
  LFromDisk: Boolean;
begin
  Assert.IsTrue(EngineFinds('..\secret.txt', '..\secret.txt', LFromDisk));
  Assert.IsTrue(LFromDisk);
  Assert.AreEqual('', GameText('..\secret.txt'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestWadPathDivergence);

end.

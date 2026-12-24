{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the file system of the engine
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.Files;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Doom3.Files, DelphiDoom.Console.IdTech4.Factory,
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.Tests.Wad.MemoryWriteDisk;

type
  /// <summary>The folders of the cvars over a disk in memory</summary>
  [TestFixture]
  [Category('Doom3')]
  TTestD3EngineFiles = class
  strict private
    FDisk: TMemoryWriteDisk;
    FFiles: TD3EngineFiles;
    FReference: IInterface;
    FConsole: TIdTech4Console;
    FLog: IIdLibLog;
    procedure StartUp;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeNonTrovareNullaPrimaDiInit;
    [Test]
    procedure DovrebbeLeggereUnFileDelPercorsoBase;
    [Test]
    procedure DovrebbeNonTrovareUnFileMancante;
    [Test]
    procedure DovrebbeLeggereUnFileDalPercorsoDelSistema;
    [Test]
    procedure DovrebbeAprireUnFileDaLeggereSoloSeEsiste;
    [Test]
    procedure DovrebbeAprireUnFileEsplicitoSoloSeEsiste;
    [Test]
    procedure DovrebbeScrivereNelPercorsoDeiSalvataggi;
    [Test]
    procedure DovrebbeAprireUnFileDaScrivereEChiuderlo;
    [Test]
    procedure DovrebbeCombinareIlPercorsoConIlCvarRichiesto;
    [Test]
    procedure DovrebbeNonEsserePiuInizializzatoDopoShutdown;
  end;

implementation

uses
  DelphiDoom.Console.CVar.Types, DelphiDoom.D3Host.Intf, DelphiDoom.IdLib.IdLibFileData,
  DelphiDoom.Wad.Fs.Intf, DelphiDoom.Tests.IdLib.Fakes;

procedure TTestD3EngineFiles.Setup;

  procedure Declare(const AName, AValue: AnsiString);
  begin
    FConsole.CVars.Register(TCVarDefinition.Create(AName, AValue, CVAR_SYSTEM, ''));
  end;

begin
  FDisk := TMemoryWriteDisk.Create;
  FFiles := TD3EngineFiles.Create(FDisk, FDisk);
  FReference := FFiles as IInterface;
  FDisk.AddText('c:\game\base\script\a.script', 'abc');
  FDisk.AddText('c:\other\note.txt', 'hello');
  FLog := TIdLibLogRecorder.Create;
  FConsole := TIdTech4Console.Create(FLog);
  FConsole.Init;
  Declare('fs_basepath', 'c:\game');
  Declare('fs_savepath', 'c:\save');
  FFiles.Attach(FConsole.CVars);
end;

procedure TTestD3EngineFiles.TearDown;
begin
  FFiles.Shutdown(False);
  FReference := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLog := nil;
end;

procedure TTestD3EngineFiles.StartUp;
begin
  FFiles.Init;
end;

procedure TTestD3EngineFiles.DovrebbeNonTrovareNullaPrimaDiInit;
var
  LData: TIdLibFileData;
begin
  Assert.IsFalse(FFiles.IsInitialized);
  Assert.IsFalse(FFiles.TryReadFile('script/a.script', False, LData));
  Assert.IsFalse(FFiles.WriteFile('x.txt', TBytes.Create(1)));
  Assert.IsNull(FFiles.OpenFileWrite('x.txt', ''));
end;

procedure TTestD3EngineFiles.DovrebbeLeggereUnFileDelPercorsoBase;
var
  LData: TIdLibFileData;
begin
  StartUp;
  Assert.IsTrue(FFiles.TryReadFile('script/a.script', False, LData));
  Assert.AreEqual('abc', TEncoding.ANSI.GetString(LData.Data));
end;

procedure TTestD3EngineFiles.DovrebbeNonTrovareUnFileMancante;
var
  LData: TIdLibFileData;
begin
  StartUp;
  Assert.IsFalse(FFiles.TryReadFile('script/missing.script', False, LData));
  Assert.IsFalse(FFiles.TryReadFile('c:\other\missing.txt', True, LData));
end;

procedure TTestD3EngineFiles.DovrebbeLeggereUnFileDalPercorsoDelSistema;
var
  LData: TIdLibFileData;
begin
  Assert.IsTrue(FFiles.TryReadFile('c:\other\note.txt', True, LData));
  Assert.AreEqual('hello', TEncoding.ANSI.GetString(LData.Data));
  Assert.AreEqual('c:\other\note.txt', string(LData.FullPath));
end;

procedure TTestD3EngineFiles.DovrebbeAprireUnFileDaLeggereSoloSeEsiste;
var
  LFile: ID3CommonFile;
  LBuffer: array[0..7] of Byte;
begin
  StartUp;
  Assert.IsNull(FFiles.OpenFileRead('script/missing.script'));
  LFile := FFiles.OpenFileRead('script/a.script');
  Assert.IsNotNull(LFile);
  Assert.AreEqual(3, LFile.Read(LBuffer, 8));
end;

procedure TTestD3EngineFiles.DovrebbeAprireUnFileEsplicitoSoloSeEsiste;
var
  LFile: ID3CommonFile;
  LBuffer: array[0..7] of Byte;
begin
  Assert.IsNull(FFiles.OpenExplicitFileRead('c:\other\missing.txt'));
  LFile := FFiles.OpenExplicitFileRead('c:\other\note.txt');
  Assert.IsNotNull(LFile);
  Assert.AreEqual(5, LFile.Read(LBuffer, 8));
end;

procedure TTestD3EngineFiles.DovrebbeScrivereNelPercorsoDeiSalvataggi;
var
  LData: TIdLibFileData;
begin
  StartUp;
  Assert.IsTrue(FFiles.WriteFile('out.txt', BytesOf(AnsiString('xy'))));
  Assert.IsTrue(FFiles.TryReadFile('out.txt', False, LData));
  Assert.AreEqual('xy', TEncoding.ANSI.GetString(LData.Data));
  Assert.IsTrue(string(LData.FullPath).ToLower.StartsWith('c:\save'), string(LData.FullPath));
end;

procedure TTestD3EngineFiles.DovrebbeAprireUnFileDaScrivereEChiuderlo;
var
  LFile: ID3CommonFile;
  LByte: Byte;
  LData: TIdLibFileData;
begin
  StartUp;
  LByte := Ord('z');
  LFile := FFiles.OpenFileWrite('log.txt', 'fs_savepath');
  Assert.IsNotNull(LFile);
  Assert.AreEqual(1, LFile.Write(LByte, 1));
  FFiles.CloseFile(LFile);
  FFiles.CloseFile(nil);
  LFile := nil;
  Assert.IsTrue(FFiles.TryReadFile('log.txt', False, LData));
  Assert.AreEqual('z', TEncoding.ANSI.GetString(LData.Data));
end;

procedure TTestD3EngineFiles.DovrebbeCombinareIlPercorsoConIlCvarRichiesto;
begin
  Assert.AreEqual('c:\game\a.txt', string(FFiles.RelativePathToOSPath('a.txt', 'fs_basepath')));
  Assert.AreEqual('c:\save\a.txt', string(FFiles.RelativePathToOSPath('a.txt', 'fs_savepath')));
  StartUp;
  Assert.IsTrue(string(FFiles.RelativePathToOSPath('a.txt', 'fs_savepath')).ToLower.StartsWith('c:\save'));
end;

procedure TTestD3EngineFiles.DovrebbeNonEsserePiuInizializzatoDopoShutdown;
begin
  StartUp;
  Assert.IsTrue(FFiles.IsInitialized);
  Assert.IsNotNull(FFiles.FileSystem);
  FFiles.Shutdown(False);
  Assert.IsFalse(FFiles.IsInitialized);
  Assert.IsNull(FFiles.FileSystem);
end;

end.

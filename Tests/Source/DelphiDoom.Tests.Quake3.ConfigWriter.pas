{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - q3config.cfg                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ConfigWriter;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Generics.Collections, DelphiDoom.Console.Q3.Factory,
  DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Write.Intf,
  DelphiDoom.Quake3.Config.Writer, DelphiDoom.Tests.Quake3.InputRig;

type
  /// <summary>Keeps the files written, in memory; a file is opened empty</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeFileWriter = class(TInterfacedObject, IGameFileWriter)
  strict private
    FFiles: TDictionary<string, AnsiString>;
    FRefuses: Boolean;
    FOpened: Integer;
  public
    /// <summary>Starts with no file</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Adds bytes to a file</summary>
    procedure Append(const AName: string; const AText: AnsiString);
    /// <summary>The text of a file, empty when it was never opened</summary>
    function Text(const AName: string): string;
    /// <inheritdoc/>
    function OpenFileWrite(const ARelativePath: string;
      ABase: TGameWriteBase = TGameWriteBase.SavePath): IGameWriteFile;
    /// <inheritdoc/>
    function OpenFileAppend(const ARelativePath: string; ASync: Boolean = False;
      ABase: TGameWriteBase = TGameWriteBase.SavePath): IGameWriteFile;
    /// <inheritdoc/>
    function WriteFile(const ARelativePath: string; const AData: TBytes;
      ABase: TGameWriteBase = TGameWriteBase.SavePath): Integer;
    /// <inheritdoc/>
    procedure RemoveFile(const ARelativePath: string);
    /// <inheritdoc/>
    function RelativePathToOSPath(const ARelativePath: string; ABase: TGameWriteBase = TGameWriteBase.SavePath): string;
    /// <summary>No file can be opened</summary>
    property Refuses: Boolean read FRefuses write FRefuses;
    /// <summary>How many times a file was asked for</summary>
    property Opened: Integer read FOpened;
  end;

  /// <summary>A file of the fake writer</summary>
  // stile-ok: S05 finto usato solo da questa fixture
  TQ3FakeWriteFile = class(TInterfacedObject, IGameWriteFile)
  strict private
    FOwner: TQ3FakeFileWriter;
    FName: string;
  public
    /// <summary>A file of AOwner</summary>
    constructor Create(const AOwner: TQ3FakeFileWriter; const AName: string);
    /// <inheritdoc/>
    function GetName: string;
    /// <inheritdoc/>
    function GetFullPath: string;
    /// <inheritdoc/>
    function GetLength: Int64;
    /// <inheritdoc/>
    function GetIsAppend: Boolean;
    /// <inheritdoc/>
    function Write(const ABytes: TBytes): Integer;
    /// <inheritdoc/>
    function WriteText(const AText: AnsiString): Integer;
    /// <inheritdoc/>
    procedure Flush;
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 la fixture e i suoi finti
  TTestQ3ConfigWriter = class
  strict private
    FRig: TQ3InputRig;
    FConsole: TQ3Console;
    FFiles: TQ3FakeFileWriter;
    FFilesKeeper: IGameFileWriter;
    FWriter: TQ3ConfigWriter;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlFileDovrebbeAvereBindPerNumeroDiTastoEPoiLeCvarArchiviate;
    [Test]
    procedure SenzaCambiamentiNonDovrebbeScrivere;
    [Test]
    procedure UnBindDovrebbeFarScrivereUnaVoltaSola;
    [Test]
    procedure UnaCvarArchiviataCambiataDovrebbeFarScrivere;
    [Test]
    procedure UnaCvarNonArchiviataNonDovrebbeFarScrivere;
    [Test]
    procedure UnDiscoCheRifiutaDovrebbeDirlo;
    [Test]
    procedure WriteConfigDovrebbeAggiungereLEstensione;
    [Test]
    procedure WriteConfigSenzaNomeDovrebbeDareLUso;
    [Test]
    procedure RieseguitoAllAvvioDovrebbeRidareIBind;
  end;

implementation

uses
  DelphiDoom.Console.Q3.Types;

{ TQ3FakeFileWriter }

constructor TQ3FakeFileWriter.Create;
begin
  inherited Create;
  FFiles := TDictionary<string, AnsiString>.Create;
end;

destructor TQ3FakeFileWriter.Destroy;
begin
  FFiles.Free;
  inherited Destroy;
end;

procedure TQ3FakeFileWriter.Append(const AName: string; const AText: AnsiString);
begin
  FFiles[AName] := FFiles[AName] + AText;
end;

function TQ3FakeFileWriter.Text(const AName: string): string;
var
  LText: AnsiString;
begin
  Result := '';
  if FFiles.TryGetValue(AName, LText) then
    Result := string(LText);
end;

function TQ3FakeFileWriter.OpenFileWrite(const ARelativePath: string; ABase: TGameWriteBase): IGameWriteFile;
begin
  Inc(FOpened);
  Result := nil;
  if FRefuses then
    Exit;
  FFiles.AddOrSetValue(ARelativePath, '');
  Result := TQ3FakeWriteFile.Create(Self, ARelativePath);
end;

function TQ3FakeFileWriter.OpenFileAppend(const ARelativePath: string; ASync: Boolean;
  ABase: TGameWriteBase): IGameWriteFile;
begin
  Result := nil;
end;

function TQ3FakeFileWriter.WriteFile(const ARelativePath: string; const AData: TBytes; ABase: TGameWriteBase): Integer;
begin
  Result := -1;
end;

procedure TQ3FakeFileWriter.RemoveFile(const ARelativePath: string);
begin
  FFiles.Remove(ARelativePath);
end;

function TQ3FakeFileWriter.RelativePathToOSPath(const ARelativePath: string; ABase: TGameWriteBase): string;
begin
  Result := ARelativePath;
end;

{ TQ3FakeWriteFile }

constructor TQ3FakeWriteFile.Create(const AOwner: TQ3FakeFileWriter; const AName: string);
begin
  inherited Create;
  FOwner := AOwner;
  FName := AName;
end;

function TQ3FakeWriteFile.GetName: string;
begin
  Result := FName;
end;

function TQ3FakeWriteFile.GetFullPath: string;
begin
  Result := FName;
end;

function TQ3FakeWriteFile.GetLength: Int64;
begin
  Result := Length(FOwner.Text(FName));
end;

function TQ3FakeWriteFile.GetIsAppend: Boolean;
begin
  Result := False;
end;

function TQ3FakeWriteFile.Write(const ABytes: TBytes): Integer;
begin
  Result := 0;
end;

function TQ3FakeWriteFile.WriteText(const AText: AnsiString): Integer;
begin
  FOwner.Append(FName, AText);
  Result := Length(AText);
end;

procedure TQ3FakeWriteFile.Flush;
begin
end;

{ TTestQ3ConfigWriter }

procedure TTestQ3ConfigWriter.Setup;
begin
  FRig := TQ3InputRig.Create;
  FConsole := FRig.Console;
  FFiles := TQ3FakeFileWriter.Create;
  FFilesKeeper := FFiles;
  FWriter := TQ3ConfigWriter.Create(FConsole.CVars, FRig.Keys, FFiles, FConsole.Arguments, FRig.Host);
  FWriter.Register(FConsole.Commands);
end;

procedure TTestQ3ConfigWriter.TearDown;
begin
  FWriter.Free;
  FFilesKeeper := nil;
  FRig.Free;
end;

procedure TTestQ3ConfigWriter.IlFileDovrebbeAvereBindPerNumeroDiTastoEPoiLeCvarArchiviate;
begin
  FRig.Command('bind w +forward');
  FRig.Command('bind SPACE +moveup');
  FRig.Command('bind x "weapon 1;say ciao"');
  FRig.Command('bind y a');
  FRig.Command('unbind y');
  FConsole.CVars.Get('prima', '1', Q3_CVAR_ARCHIVE);
  FConsole.CVars.Get('nascosta', '9', 0);
  FConsole.CVars.Get('seconda', '2', Q3_CVAR_ARCHIVE);
  // cvar_vars: the newest variable first
  Assert.AreEqual('// generated by quake, do not modify'#10'unbindall'#10 +
    'bind SPACE "+moveup"'#10'bind w "+forward"'#10'bind x "weapon 1;say ciao"'#10 +
    'seta seconda "2"'#10'seta prima "1"'#10, string(FWriter.ConfigText));
end;

procedure TTestQ3ConfigWriter.SenzaCambiamentiNonDovrebbeScrivere;
begin
  FRig.Command('bind w +forward');
  FWriter.ForgetChanges;
  FWriter.WriteConfiguration;
  Assert.AreEqual<Integer>(0, FFiles.Opened);
end;

procedure TTestQ3ConfigWriter.UnBindDovrebbeFarScrivereUnaVoltaSola;
begin
  FRig.Command('bind w +back');
  FWriter.WriteConfiguration;
  FWriter.WriteConfiguration;
  Assert.AreEqual<Integer>(1, FFiles.Opened);
  Assert.IsTrue(FFiles.Text('q3config.cfg').Contains('bind w "+back"'), FFiles.Text('q3config.cfg'));
end;

procedure TTestQ3ConfigWriter.UnaCvarArchiviataCambiataDovrebbeFarScrivere;
begin
  FConsole.CVars.Get('sensitivity', '5', Q3_CVAR_ARCHIVE);
  FWriter.ForgetChanges;
  FRig.Command('set sensitivity 8');
  FWriter.WriteConfiguration;
  Assert.IsTrue(FFiles.Text('q3config.cfg').Contains('seta sensitivity "8"'), FFiles.Text('q3config.cfg'));
end;

procedure TTestQ3ConfigWriter.UnaCvarNonArchiviataNonDovrebbeFarScrivere;
begin
  FConsole.CVars.Get('cl_anglespeedkey', '1.5', 0);
  FWriter.ForgetChanges;
  FRig.Command('set cl_anglespeedkey 2');
  FWriter.WriteConfiguration;
  Assert.AreEqual<Integer>(0, FFiles.Opened);
end;

procedure TTestQ3ConfigWriter.UnDiscoCheRifiutaDovrebbeDirlo;
begin
  FFiles.Refuses := True;
  FRig.Command('bind w +back');
  FWriter.WriteConfiguration;
  Assert.IsTrue(FRig.Host.Output.Contains('Couldn''t write q3config.cfg.'), FRig.Host.Output);
end;

procedure TTestQ3ConfigWriter.WriteConfigDovrebbeAggiungereLEstensione;
begin
  FRig.Command('writeconfig mio');
  Assert.IsTrue(FFiles.Text('mio.cfg').StartsWith('// generated by quake'), FRig.Host.Output);
  Assert.IsTrue(FRig.Host.Output.Contains('Writing mio.cfg.'), FRig.Host.Output);
end;

procedure TTestQ3ConfigWriter.WriteConfigSenzaNomeDovrebbeDareLUso;
begin
  FRig.Command('writeconfig');
  Assert.AreEqual<Integer>(0, FFiles.Opened);
  Assert.IsTrue(FRig.Host.Output.Contains('Usage: writeconfig <filename>'), FRig.Host.Output);
end;

procedure TTestQ3ConfigWriter.RieseguitoAllAvvioDovrebbeRidareIBind;
var
  LText: AnsiString;
begin
  FRig.Startup;
  FRig.Command('bind x +moveup');
  FRig.Command('unbind d');
  LText := FWriter.ConfigText;
  FRig.Command('unbindall');
  FRig.Host.AddFile('q3config.cfg', LText);
  FRig.Startup;
  Assert.AreEqual('+moveup', FRig.Binding(Ord('x')));
  // the file starts with "unbindall", so a key of the program that was freed stays free
  Assert.AreEqual('', FRig.Binding(Ord('d')));
  Assert.AreEqual('+forward', FRig.Binding(Ord('w')));
  Assert.AreEqual('', FRig.Host.Unhandled);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ConfigWriter);

end.

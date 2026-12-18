{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - FS_ConditionalRestart on the   }
{  registry of the services                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.FileSystemCondition;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Q3Host.Pak.Intf,
  DelphiDoom.Quake3.Restart.Intf;

type
  /// <summary>The checksums of the paks as far as the feed goes; a new feed writes "feed N"</summary>
  TQ3FakeFeedPaks = class(TInterfacedObject, IQ3PakChecksums)
  strict private
    FCalls: TStrings;
    FFeed: Integer;
  public
    /// <summary>ACalls is not owned; AFeed is the feed the paks start with</summary>
    constructor Create(ACalls: TStrings; AFeed: Integer);
    /// <inheritdoc/>
    procedure SetChecksumFeed(AFeed: Integer);
    /// <inheritdoc/>
    function GetChecksumFeed: Integer;
    /// <inheritdoc/>
    procedure ClearReferences(AFlags: Integer);
    /// <summary>Nothing</summary>
    procedure NoteFileRead(const AName: AnsiString; const APack: IGamePack);
    /// <summary>Always False</summary>
    function Touch(const AName: AnsiString): Boolean;
    /// <summary>Empty</summary>
    function LoadedChecksums: AnsiString;
    /// <summary>Empty</summary>
    function LoadedNames: AnsiString;
    /// <summary>Empty</summary>
    function LoadedPureChecksums: AnsiString;
    /// <summary>Empty</summary>
    function ReferencedChecksums: AnsiString;
    /// <summary>Empty</summary>
    function ReferencedNames: AnsiString;
    /// <summary>Empty</summary>
    function ReferencedPureChecksums: AnsiString;
    /// <summary>Always False</summary>
    function FileIsInPak(const AName: AnsiString; out APureChecksum: Integer): Boolean;
  end;

  [TestFixture]
  [Category('Quake3')]
  // stile-ok: S05 il finto e' usato solo da questa fixture
  TTestQ3FileSystemCondition = class
  strict private
    FCalls: TStringList;
    FRegistry: IQ3RestartRegistry;
    FCondition: IQ3FileSystemRestarter;
    function Calls: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LoStessoFeedNonDovrebbeRiavviareIlFileSystem;
    [Test]
    procedure UnFeedNuovoDovrebbeFermareCambiareIlFeedERiavviare;
    [Test]
    procedure SenzaRegistroOChecksumDovrebbeSollevare;
  end;

implementation

uses
  DelphiDoom.Quake3.Restart.Registry, DelphiDoom.Quake3.Restart.Condition, DelphiDoom.Tests.Quake3.RestartFakes;

constructor TQ3FakeFeedPaks.Create(ACalls: TStrings; AFeed: Integer);
begin
  inherited Create;
  FCalls := ACalls;
  FFeed := AFeed;
end;

procedure TQ3FakeFeedPaks.SetChecksumFeed(AFeed: Integer);
begin
  FCalls.Add('feed ' + IntToStr(AFeed));
  FFeed := AFeed;
end;

function TQ3FakeFeedPaks.GetChecksumFeed: Integer;
begin
  Result := FFeed;
end;

procedure TQ3FakeFeedPaks.ClearReferences(AFlags: Integer);
begin
  FCalls.Add('clear ' + IntToStr(AFlags));
end;

procedure TQ3FakeFeedPaks.NoteFileRead(const AName: AnsiString; const APack: IGamePack);
begin
end;

function TQ3FakeFeedPaks.Touch(const AName: AnsiString): Boolean;
begin
  Result := False;
end;

function TQ3FakeFeedPaks.LoadedChecksums: AnsiString;
begin
  Result := '';
end;

function TQ3FakeFeedPaks.LoadedNames: AnsiString;
begin
  Result := '';
end;

function TQ3FakeFeedPaks.LoadedPureChecksums: AnsiString;
begin
  Result := '';
end;

function TQ3FakeFeedPaks.ReferencedChecksums: AnsiString;
begin
  Result := '';
end;

function TQ3FakeFeedPaks.ReferencedNames: AnsiString;
begin
  Result := '';
end;

function TQ3FakeFeedPaks.ReferencedPureChecksums: AnsiString;
begin
  Result := '';
end;

function TQ3FakeFeedPaks.FileIsInPak(const AName: AnsiString; out APureChecksum: Integer): Boolean;
begin
  APureChecksum := 0;
  Result := False;
end;

{ TTestQ3FileSystemCondition }

procedure TTestQ3FileSystemCondition.Setup;
begin
  FCalls := TStringList.Create;
  FRegistry := TQ3RestartRegistry.Create;
  FRegistry.Add(TQ3RestartStage.FileSystem, TQ3FakeRestartable.Create('fs', FCalls));
  FCondition := TQ3FileSystemCondition.Create(FRegistry, TQ3FakeFeedPaks.Create(FCalls, 1234));
end;

procedure TTestQ3FileSystemCondition.TearDown;
begin
  FCondition := nil;
  FRegistry := nil;
  FreeAndNil(FCalls);
end;

function TTestQ3FileSystemCondition.Calls: string;
begin
  Result := string.Join(',', FCalls.ToStringArray);
end;

procedure TTestQ3FileSystemCondition.LoStessoFeedNonDovrebbeRiavviareIlFileSystem;
begin
  Assert.IsFalse(FCondition.ConditionalRestart(1234));
  Assert.AreEqual('', Calls);
  Assert.AreEqual<Integer>(0, FRegistry.Startups(TQ3RestartStage.FileSystem));
end;

procedure TTestQ3FileSystemCondition.UnFeedNuovoDovrebbeFermareCambiareIlFeedERiavviare;
begin
  Assert.IsTrue(FCondition.ConditionalRestart(-77));
  // FS_Restart: FS_Shutdown, fs_checksumFeed, FS_Startup
  Assert.AreEqual('down fs,feed -77,up fs', Calls);
  Assert.AreEqual<Integer>(1, FRegistry.Shutdowns(TQ3RestartStage.FileSystem));
  Assert.AreEqual<Integer>(1, FRegistry.Startups(TQ3RestartStage.FileSystem));
  // the feed is now the one of the file system: nothing more
  Assert.IsFalse(FCondition.ConditionalRestart(-77));
  Assert.AreEqual<Integer>(1, FRegistry.Startups(TQ3RestartStage.FileSystem));
end;

procedure TTestQ3FileSystemCondition.SenzaRegistroOChecksumDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3FileSystemCondition.Create(nil, TQ3FakeFeedPaks.Create(FCalls, 0)).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TQ3FileSystemCondition.Create(FRegistry, nil).Free;
    end, EArgumentNilException);
end;

end.

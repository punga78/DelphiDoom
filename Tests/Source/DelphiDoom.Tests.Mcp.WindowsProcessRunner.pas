{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - avvio di un programma vero (DUnitX)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.WindowsProcessRunner;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.IOUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.GameRun.Types,
  DelphiDoom.Mcp.ProcessRunner.Intf;

type
  /// <summary>
  ///   L'esecutore vero con il cmd.exe di Windows (nessuna finestra: CREATE_NO_WINDOW). La scadenza
  ///   non e' provata qui: vorrebbe un programma che aspetta, cioe' un'attesa nel test
  /// </summary>
  [TestFixture]
  [Category('Mcp')]
  TTestMcpWindowsProcessRunner = class
  strict private
    FFolder: string;
    FRunner: IMcpProcessRunner;
    function Request(const AArguments: TArray<string>): TMcpProcessRequest;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareIlCodiceDiUscita;
    [Test]
    procedure DovrebbeScrivereLUscitaNelFileConLAmbienteDato;
    [Test]
    procedure DovrebbeDareErroreSeIlProgrammaNonCe;
  end;

implementation

uses
  DelphiDoom.Mcp.WindowsProcessRunner;

{ TTestMcpWindowsProcessRunner }

procedure TTestMcpWindowsProcessRunner.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, 'mcp-proc ' + TGUID.NewGuid.ToString);
  TDirectory.CreateDirectory(FFolder);
  FRunner := TMcpWindowsProcessRunner.Create;
end;

procedure TTestMcpWindowsProcessRunner.TearDown;
begin
  FRunner := nil;
  TDirectory.Delete(FFolder, True);
end;

function TTestMcpWindowsProcessRunner.Request(const AArguments: TArray<string>): TMcpProcessRequest;
begin
  Result := Default(TMcpProcessRequest);
  Result.Executable := GetEnvironmentVariable('ComSpec');
  Result.Arguments := AArguments;
  Result.WorkingFolder := FFolder;
  Result.StandardOutputFile := TPath.Combine(FFolder, 'uscita.txt');
  Result.StandardErrorFile := TPath.Combine(FFolder, 'errori.txt');
  Result.TimeoutMilliseconds := 30000;
end;

procedure TTestMcpWindowsProcessRunner.DovrebbeDareIlCodiceDiUscita;
var
  LResult: TMcpProcessResult;
begin
  LResult := FRunner.Run(Request(['/c', 'exit', '7']));
  Assert.IsFalse(LResult.TimedOut);
  Assert.AreEqual(Cardinal(7), LResult.ExitCode);
end;

procedure TTestMcpWindowsProcessRunner.DovrebbeScrivereLUscitaNelFileConLAmbienteDato;
var
  LRequest: TMcpProcessRequest;
begin
  LRequest := Request(['/c', 'echo', '%DDMCP_PROVA%']);
  LRequest.Environment := ['DDMCP_PROVA=valore della prova'];
  Assert.AreEqual(Cardinal(0), FRunner.Run(LRequest).ExitCode);
  Assert.AreEqual('valore della prova', Trim(TFile.ReadAllText(LRequest.StandardOutputFile)));
end;

procedure TTestMcpWindowsProcessRunner.DovrebbeDareErroreSeIlProgrammaNonCe;
var
  LRequest: TMcpProcessRequest;
begin
  LRequest := Request([]);
  LRequest.Executable := TPath.Combine(FFolder, 'manca.exe');
  Assert.WillRaise(
    procedure
    begin
      FRunner.Run(LRequest);
    end, EMcpToolException);
end;

end.

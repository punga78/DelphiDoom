{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - file inclusi dagli script                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.WorkspaceIncludes;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Workspace.Intf;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpWorkspaceIncludes = class
  strict private
    FBase: string;
    FRoot: string;
    FReadOnly: string;
    FWorkspace: IMcpWorkspace;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCercareNelleCartelleInOrdine;
    [Test]
    procedure DovrebbeLeggereDaUnaCartellaDiSolaLettura;
    [Test]
    procedure DovrebbeNonUscireDallAreaDiLavoro;
    [Test]
    procedure DovrebbeDareFalsoSeIlFileManca;
    [Test]
    procedure DovrebbeNonLeggereUnFileTroppoGrande;
  end;

implementation

uses
  System.IOUtils,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Factory,
  DelphiDoom.Mcp.ScriptIncludes.Intf,
  DelphiDoom.Mcp.WorkspaceIncludes;

{ TTestMcpWorkspaceIncludes }

procedure TTestMcpWorkspaceIncludes.Setup;
var
  LOptions: TMcpOptions;
begin
  FBase := TPath.Combine(TPath.GetTempPath, 'mcp-includes-' + TGUID.NewGuid.ToString);
  FRoot := TPath.Combine(FBase, 'work');
  FReadOnly := TPath.Combine(FBase, 'acc');
  TDirectory.CreateDirectory(TPath.Combine(FRoot, 'scripts'));
  TDirectory.CreateDirectory(TPath.Combine(FRoot, 'lib'));
  TDirectory.CreateDirectory(FReadOnly);
  TFile.WriteAllText(TPath.Combine(FRoot, 'lib\defs.acs'), 'lib');
  TFile.WriteAllText(TPath.Combine(FRoot, 'scripts\defs.acs'), 'scripts');
  TFile.WriteAllText(TPath.Combine(FReadOnly, 'common.acs'), 'common');
  TFile.WriteAllText(TPath.Combine(FBase, 'secret.acs'), 'secret');
  LOptions := Default(TMcpOptions);
  LOptions.WorkspaceRoot := FRoot;
  LOptions.ReadOnlyRoots := [FReadOnly];
  FWorkspace := TMcpFactory.CreateWorkspace(LOptions);
end;

procedure TTestMcpWorkspaceIncludes.TearDown;
begin
  FWorkspace := nil;
  TDirectory.Delete(FBase, True);
end;

procedure TTestMcpWorkspaceIncludes.DovrebbeCercareNelleCartelleInOrdine;
var
  LIncludes: IMcpScriptIncludes;
  LText: TBytes;
begin
  LIncludes := TMcpWorkspaceIncludes.Create(FWorkspace, ['scripts\', 'lib'], MCP_MAX_WRITE_BYTES);
  Assert.IsTrue(LIncludes.TryLoad('defs.acs', LText));
  Assert.AreEqual('scripts', TEncoding.ANSI.GetString(LText));
  LIncludes := TMcpWorkspaceIncludes.Create(FWorkspace, ['', 'lib'], MCP_MAX_WRITE_BYTES);
  Assert.IsTrue(LIncludes.TryLoad('defs.acs', LText));
  Assert.AreEqual('lib', TEncoding.ANSI.GetString(LText));
end;

procedure TTestMcpWorkspaceIncludes.DovrebbeLeggereDaUnaCartellaDiSolaLettura;
var
  LIncludes: IMcpScriptIncludes;
  LText: TBytes;
begin
  LIncludes := TMcpWorkspaceIncludes.Create(FWorkspace, ['scripts', FReadOnly], MCP_MAX_WRITE_BYTES);
  Assert.IsTrue(LIncludes.TryLoad('common.acs', LText));
  Assert.AreEqual('common', TEncoding.ANSI.GetString(LText));
end;

procedure TTestMcpWorkspaceIncludes.DovrebbeNonUscireDallAreaDiLavoro;
var
  LIncludes: IMcpScriptIncludes;
  LText: TBytes;
begin
  LIncludes := TMcpWorkspaceIncludes.Create(FWorkspace, ['scripts', FBase], MCP_MAX_WRITE_BYTES);
  Assert.IsFalse(LIncludes.TryLoad('..\..\secret.acs', LText));
  Assert.IsFalse(LIncludes.TryLoad('secret.acs', LText));
  Assert.IsFalse(LIncludes.TryLoad(TPath.Combine(FBase, 'secret.acs'), LText));
  Assert.IsFalse(LIncludes.TryLoad('NUL', LText));
end;

procedure TTestMcpWorkspaceIncludes.DovrebbeDareFalsoSeIlFileManca;
var
  LIncludes: IMcpScriptIncludes;
  LText: TBytes;
begin
  LIncludes := TMcpWorkspaceIncludes.Create(FWorkspace, ['scripts'], MCP_MAX_WRITE_BYTES);
  Assert.IsFalse(LIncludes.TryLoad('missing.acs', LText));
  Assert.IsFalse(LIncludes.TryLoad('', LText));
end;

procedure TTestMcpWorkspaceIncludes.DovrebbeNonLeggereUnFileTroppoGrande;
var
  LIncludes: IMcpScriptIncludes;
  LText: TBytes;
begin
  LIncludes := TMcpWorkspaceIncludes.Create(FWorkspace, ['scripts'], 3);
  Assert.IsFalse(LIncludes.TryLoad('defs.acs', LText));
end;

end.

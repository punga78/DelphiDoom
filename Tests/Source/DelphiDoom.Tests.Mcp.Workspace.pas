{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - controllo dei percorsi (DUnitX)           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.Workspace;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.IOUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.Workspace;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpWorkspace = class
  strict private
    FBase: string;
    FRoot: string;
    FSibling: string;
    FReadOnly: string;
    FWorkspace: IMcpWorkspace;
    procedure AssertWriteRefused(const APath: string);
    procedure AssertReadRefused(const APath: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRisolvereUnPercorsoRelativoNellaCartella;
    [Test]
    procedure DovrebbeAccettareLeBarreNormali;
    [Test]
    procedure DovrebbeAccettareUnPercorsoAssolutoDentro;
    [Test]
    procedure DovrebbeAccettareDuePuntiCheRestanoDentro;
    [TestCase('padre', '..\fuori.wad')]
    [TestCase('padre con barre', '../fuori.wad')]
    [TestCase('padre in mezzo', 'a\..\..\fuori.wad')]
    [TestCase('vuoto', '')]
    [TestCase('relativo al disco', 'C:fuori.wad')]
    [TestCase('flusso alternativo', 'mappa.wad:nascosto')]
    [TestCase('unc', '\\server\condivisa\x.wad')]
    [TestCase('dispositivo', '\\?\C:\x.wad')]
    [TestCase('dispositivo con barre', '//./C:/x.wad')]
    [TestCase('radice del disco', '\x.wad')]
    [TestCase('con', 'CON')]
    [TestCase('nul con estensione', 'NUL.wad')]
    [TestCase('com1 in cartella', 'sub\com1.txt')]
    [TestCase('lpt9 minuscolo', 'lpt9')]
    [TestCase('punto finale', 'mappa.wad.')]
    [TestCase('spazio finale', 'mappa.wad ')]
    [TestCase('jolly', 'mappe\*.wad')]
    [TestCase('carattere di controllo', 'a'#9'b.wad')]
    [TestCase('la cartella stessa', '.')]
    procedure DovrebbeRifiutareLaScrittura(const APath: string);
    [Test]
    procedure DovrebbeRifiutareUnPercorsoAssolutoFuori;
    [Test]
    procedure DovrebbeRifiutareLaCartellaConLoStessoPrefisso;
    [Test]
    procedure DovrebbeLeggereDallaCartellaDiSolaLettura;
    [Test]
    procedure DovrebbeRifiutareLaScritturaNellaCartellaDiSolaLettura;
    [Test]
    procedure DovrebbeRifiutareLaLetturaFuoriDaOgniCartella;
    [Test]
    procedure DovrebbeRifiutareUnaCartellaCheNonEsiste;
    [Test]
    procedure DovrebbeMostrareIlPercorsoRelativo;
  end;

implementation

{ TTestMcpWorkspace }

procedure TTestMcpWorkspace.Setup;
begin
  FBase := TPath.Combine(TPath.GetTempPath, 'mcp-test-' + TGUID.NewGuid.ToString);
  FRoot := TPath.Combine(FBase, 'work');
  FSibling := TPath.Combine(FBase, 'work2');
  FReadOnly := TPath.Combine(FBase, 'iwad');
  TDirectory.CreateDirectory(FRoot);
  TDirectory.CreateDirectory(FSibling);
  TDirectory.CreateDirectory(FReadOnly);
  FWorkspace := TMcpWorkspace.Create(FRoot, [FReadOnly]);
end;

procedure TTestMcpWorkspace.TearDown;
begin
  FWorkspace := nil;
  TDirectory.Delete(FBase, True);
end;

procedure TTestMcpWorkspace.AssertWriteRefused(const APath: string);
begin
  Assert.WillRaise(
    procedure
    begin
      FWorkspace.ResolveForWrite(APath);
    end, EMcpPathException, APath);
end;

procedure TTestMcpWorkspace.AssertReadRefused(const APath: string);
begin
  Assert.WillRaise(
    procedure
    begin
      FWorkspace.ResolveForRead(APath);
    end, EMcpPathException, APath);
end;

procedure TTestMcpWorkspace.DovrebbeRisolvereUnPercorsoRelativoNellaCartella;
begin
  Assert.AreEqual(TPath.Combine(FRoot, 'mappe\uno.wad'), FWorkspace.ResolveForWrite('mappe\uno.wad'));
  Assert.AreEqual(TPath.Combine(FRoot, 'uno.wad'), FWorkspace.ResolveForRead('uno.wad'));
end;

procedure TTestMcpWorkspace.DovrebbeAccettareLeBarreNormali;
begin
  Assert.AreEqual(TPath.Combine(FRoot, 'mappe\uno.wad'), FWorkspace.ResolveForWrite('mappe/uno.wad'));
end;

procedure TTestMcpWorkspace.DovrebbeAccettareUnPercorsoAssolutoDentro;
begin
  Assert.AreEqual(TPath.Combine(FRoot, 'uno.wad'),
    FWorkspace.ResolveForWrite(TPath.Combine(FRoot, 'uno.wad')));
end;

procedure TTestMcpWorkspace.DovrebbeAccettareDuePuntiCheRestanoDentro;
begin
  Assert.AreEqual(TPath.Combine(FRoot, 'uno.wad'), FWorkspace.ResolveForWrite('a\b\..\..\uno.wad'));
end;

procedure TTestMcpWorkspace.DovrebbeRifiutareLaScrittura(const APath: string);
begin
  AssertWriteRefused(APath);
end;

procedure TTestMcpWorkspace.DovrebbeRifiutareUnPercorsoAssolutoFuori;
begin
  AssertWriteRefused(TPath.Combine(FBase, 'fuori.wad'));
  AssertWriteRefused(TPath.Combine(TPath.GetTempPath, 'fuori.wad'));
end;

procedure TTestMcpWorkspace.DovrebbeRifiutareLaCartellaConLoStessoPrefisso;
begin
  // C:\...\work2\x.wad comincia con C:\...\work ma non sta in work
  AssertWriteRefused(TPath.Combine(FSibling, 'x.wad'));
  AssertWriteRefused('..\work2\x.wad');
  AssertReadRefused(TPath.Combine(FSibling, 'x.wad'));
end;

procedure TTestMcpWorkspace.DovrebbeLeggereDallaCartellaDiSolaLettura;
begin
  Assert.AreEqual(TPath.Combine(FReadOnly, 'doom.wad'),
    FWorkspace.ResolveForRead(TPath.Combine(FReadOnly, 'doom.wad')));
end;

procedure TTestMcpWorkspace.DovrebbeRifiutareLaScritturaNellaCartellaDiSolaLettura;
var
  LInner: string;
  LWorkspace: IMcpWorkspace;
begin
  AssertWriteRefused(TPath.Combine(FReadOnly, 'doom.wad'));
  // una cartella di sola lettura dentro l'area di lavoro resta di sola lettura
  LInner := TPath.Combine(FRoot, 'iwad');
  TDirectory.CreateDirectory(LInner);
  LWorkspace := TMcpWorkspace.Create(FRoot, [LInner]);
  Assert.WillRaise(
    procedure
    begin
      LWorkspace.ResolveForWrite('iwad\doom.wad');
    end, EMcpPathException);
  Assert.AreEqual(TPath.Combine(LInner, 'doom.wad'), LWorkspace.ResolveForRead('iwad\doom.wad'));
end;

procedure TTestMcpWorkspace.DovrebbeRifiutareLaLetturaFuoriDaOgniCartella;
begin
  AssertReadRefused('..\fuori.wad');
  AssertReadRefused(TPath.Combine(FBase, 'fuori.wad'));
  AssertReadRefused('NUL');
end;

procedure TTestMcpWorkspace.DovrebbeRifiutareUnaCartellaCheNonEsiste;
begin
  Assert.WillRaise(
    procedure
    begin
      TMcpWorkspace.Create(TPath.Combine(FBase, 'manca'), []);
    end, EMcpPathException);
  Assert.WillRaise(
    procedure
    begin
      TMcpWorkspace.Create(FRoot, [TPath.Combine(FBase, 'manca')]);
    end, EMcpPathException);
end;

procedure TTestMcpWorkspace.DovrebbeMostrareIlPercorsoRelativo;
begin
  Assert.AreEqual('mappe\uno.wad', FWorkspace.DisplayPath(TPath.Combine(FRoot, 'mappe\uno.wad')));
  Assert.AreEqual(TPath.Combine(FReadOnly, 'doom.wad'),
    FWorkspace.DisplayPath(TPath.Combine(FReadOnly, 'doom.wad')));
end;

end.

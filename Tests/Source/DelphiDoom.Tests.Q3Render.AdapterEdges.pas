{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the host adapter on    }
{  the edges: dependencies that are nil, the tables that the maker makes        }
{  without a system, and the calls that go nowhere without a renderer of R1     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.AdapterEdges;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Logging.Intf, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Q3Host.ClientRecordingRenderer, DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Intf,
  DelphiDoom.Q3Render.Host.Tables, DelphiDoom.Q3Render.Host.Adapter, DelphiDoom.Tests.Q3Render.Support;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3HostRendererAdapterEdges = class
  strict private
    FFiles: TMemoryFiles;
    FKeep: IQ3RenderFiles;
    FSystem: IQ3RenderSystem;
    FInner: IQ3HostRenderer;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeRifiutareUnRendererInternoNil;
    [Test]
    procedure DovrebbeRifiutareUnRegistroDiShaderNil;
    [Test]
    procedure DovrebbeRifiutareUnRegistroDiModelliNil;
    [Test]
    procedure DovrebbeRifiutareUnCaricatoreDiMondiNil;
    [Test]
    procedure DovrebbeRifiutareTabelleSenzaSistemaAlRiavvio;
    [Test]
    procedure DovrebbeContareIRiavviConIlFabbricatoreDelleTabelle;
    [Test]
    procedure SenzaRendererDiR1LeChiamateDelFotogrammaNonDovrebberoFareNulla;
    [Test]
    procedure DovrebbeDareZeroComeNumeroDiRiavviPrimaDelPrimo;
  end;

implementation

procedure TTestQ3HostRendererAdapterEdges.Setup;
begin
  FFiles := TMemoryFiles.Create;
  FKeep := FFiles;
  FSystem := TTestSupport.BuildSystem(FKeep, []);
  FInner := TQ3RecordingRenderer.Create;
end;

procedure TTestQ3HostRendererAdapterEdges.DovrebbeRifiutareUnRendererInternoNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3HostRendererAdapter.Create(nil, FSystem.Shaders, FSystem.Models, FSystem.WorldLoader, nil);
    end, EArgumentNilException);
end;

procedure TTestQ3HostRendererAdapterEdges.DovrebbeRifiutareUnRegistroDiShaderNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3HostRendererAdapter.Create(FInner, nil, FSystem.Models, FSystem.WorldLoader, nil);
    end, EArgumentNilException);
end;

procedure TTestQ3HostRendererAdapterEdges.DovrebbeRifiutareUnRegistroDiModelliNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3HostRendererAdapter.Create(FInner, FSystem.Shaders, nil, FSystem.WorldLoader, nil);
    end, EArgumentNilException);
end;

procedure TTestQ3HostRendererAdapterEdges.DovrebbeRifiutareUnCaricatoreDiMondiNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3HostRendererAdapter.Create(FInner, FSystem.Shaders, FSystem.Models, nil, nil);
    end, EArgumentNilException);
end;

procedure TTestQ3HostRendererAdapterEdges.DovrebbeRifiutareTabelleSenzaSistemaAlRiavvio;
var
  LAdapter: TQ3HostRendererAdapter;
  LKeeper: IQ3HostRenderer;
begin
  LAdapter := TQ3HostRendererAdapter.Create(FInner, FSystem.Shaders, FSystem.Models, FSystem.WorldLoader, nil);
  LKeeper := LAdapter;
  LAdapter.AttachTables(
    function: TQ3RenderTables
    begin
      Result := Default(TQ3RenderTables);
    end, FSystem);
  Assert.WillRaise(
    procedure
    begin
      LAdapter.Startup;
    end, EQ3RenderException);
  Assert.AreEqual(0, LAdapter.StartupCount, 'a restart that failed is not counted');
end;

procedure TTestQ3HostRendererAdapterEdges.DovrebbeContareIRiavviConIlFabbricatoreDelleTabelle;
var
  LAdapter: TQ3HostRendererAdapter;
  LKeeper: IQ3HostRenderer;
  LSystem: IQ3RenderSystem;
begin
  LAdapter := TQ3HostRendererAdapter.Create(FInner, FSystem.Shaders, FSystem.Models, FSystem.WorldLoader, nil);
  LKeeper := LAdapter;
  LSystem := FSystem;
  LAdapter.AttachTables(
    function: TQ3RenderTables
    begin
      Result := Default(TQ3RenderTables);
      Result.System := LSystem;
    end, FSystem);
  LAdapter.Startup;
  LAdapter.Startup;
  Assert.AreEqual(2, LAdapter.StartupCount);
end;

procedure TTestQ3HostRendererAdapterEdges.SenzaRendererDiR1LeChiamateDelFotogrammaNonDovrebberoFareNulla;
var
  LAdapter: TQ3HostRendererAdapter;
  LKeeper: IQ3HostRenderer;
  LTotals: TQ3RenderTotals;
begin
  LAdapter := TQ3HostRendererAdapter.Create(FInner, FSystem.Shaders, FSystem.Models, FSystem.WorldLoader, nil);
  LKeeper := LAdapter;
  LAdapter.BeginFrame;
  LAdapter.SetPicColor([1, 1, 1, 1]);
  LAdapter.StretchRaw(0, 0, 10, 10, 1, 1, [0], 0, True);
  LAdapter.EndFrame('frame');
  LAdapter.AbortFrame;
  LAdapter.Shutdown;
  LTotals := LAdapter.Totals;
  Assert.AreEqual(0, LTotals.Frames);
  Assert.IsNull(LAdapter.Renderer);
end;

procedure TTestQ3HostRendererAdapterEdges.DovrebbeDareZeroComeNumeroDiRiavviPrimaDelPrimo;
var
  LAdapter: TQ3HostRendererAdapter;
  LKeeper: IQ3HostRenderer;
begin
  LAdapter := TQ3HostRendererAdapter.Create(FInner, FSystem.Shaders, FSystem.Models, FSystem.WorldLoader, nil);
  LKeeper := LAdapter;
  Assert.AreEqual(0, LAdapter.StartupCount);
  // without a maker the tables stay and the start is not counted
  LAdapter.Startup;
  Assert.AreEqual(0, LAdapter.StartupCount);
end;

end.

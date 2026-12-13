{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - TD3ViewApplication, with its level files and loop  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.Application;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Doom3.View.Screen.Intf,
  DelphiDoom.Tests.Wad.MemoryDisk, DelphiDoom.Tests.Doom3.View.FakeScreen;

type
  /// <summary>The viewer from the command line to the frames, without a window</summary>
  [TestFixture]
  [Category('Doom3View')]
  TTestD3ViewApplication = class
  strict private
    FDisk: TMemoryGameDisk;
    FDiskRef: IGameDisk;
    FScreen: TD3ViewFakeScreen;
    FScreenRef: ID3ViewScreen;
    FOutput: TStringBuilder;
    function Run(const AArguments: TArray<string>; const AWithScreen: Boolean): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeMostrareLaMappaFinoAllUscita;
    [Test]
    procedure DovrebbeUscireSenzaDisegnareSeLaFinestraSiChiude;
    [Test]
    procedure DovrebbeUscireConErroreSeLaMappaNonEsiste;
    [Test]
    procedure DovrebbeRifiutarsiSenzaSchermo;
  end;

implementation

uses
  DelphiDoom.Clock.ManualClock, DelphiDoom.Doom3.Types, DelphiDoom.Doom3.View.Application,
  DelphiDoom.Tests.Doom3.View.Data;

procedure TTestD3ViewApplication.Setup;
begin
  FDisk := TD3ViewTestData.CreateDisk;
  FDiskRef := FDisk;
  FScreen := TD3ViewFakeScreen.Create(2);
  FScreenRef := FScreen;
  FOutput := TStringBuilder.Create;
end;

procedure TTestD3ViewApplication.TearDown;
begin
  FreeAndNil(FOutput);
  FScreenRef := nil;
  FDiskRef := nil;
end;

function TTestD3ViewApplication.Run(const AArguments: TArray<string>; const AWithScreen: Boolean): Integer;
var
  LEnvironment: TD3EngineEnvironment;
  LOutput: TStringBuilder;
  LScreen: ID3ViewScreen;
  LOpener: TD3ViewScreenOpener;
begin
  LOutput := FOutput;
  LScreen := FScreenRef;
  LEnvironment := Default(TD3EngineEnvironment);
  LEnvironment.Clock := TManualClock.Create;
  LEnvironment.Disk := FDiskRef;
  LEnvironment.Output :=
    procedure(const AText: string)
    begin
      LOutput.Append(AText);
    end;
  LEnvironment.BasePath := TD3ViewTestData.BASE_PATH;
  LOpener := nil;
  if AWithScreen then
    LOpener :=
      function(const ATitle: string; const AWidth, AHeight: Integer): ID3ViewScreen
      begin
        Result := LScreen;
      end;
  Result := TD3ViewApplication.Run(AArguments, LEnvironment, LOpener);
end;

procedure TTestD3ViewApplication.DovrebbeMostrareLaMappaFinoAllUscita;
begin
  Assert.AreEqual(D3_EXIT_OK, Run(['-viewmap', '+map', 'a'], True), FOutput.ToString);
  Assert.AreEqual(2, FScreen.Draws);
  Assert.AreEqual(1, FScreen.Uploads);
  Assert.AreEqual(2, FScreen.SceneTriangles);
  Assert.AreEqual(180.0, Double(FScreen.LastPose.Yaw), 0.001);
  Assert.IsTrue(FOutput.ToString.Contains('materials: 2, textured: 1, flat color: 1, triangles: 2'),
    FOutput.ToString);
  Assert.IsTrue(FOutput.ToString.Contains('flat color: textures/t/decal'), FOutput.ToString);
end;

procedure TTestD3ViewApplication.DovrebbeUscireSenzaDisegnareSeLaFinestraSiChiude;
begin
  FScreen.Closed := True;
  Assert.AreEqual(D3_EXIT_OK, Run(['-viewmap', '+map', 'a'], True), FOutput.ToString);
  Assert.AreEqual(0, FScreen.Draws);
  Assert.AreEqual(0, FScreen.Uploads);
end;

procedure TTestD3ViewApplication.DovrebbeUscireConErroreSeLaMappaNonEsiste;
begin
  Assert.AreEqual(D3_EXIT_FAILURE, Run(['-viewmap', '+map', 'none'], True), FOutput.ToString);
  Assert.IsTrue(FOutput.ToString.Contains('Can''t find maps/none.proc'), FOutput.ToString);
end;

procedure TTestD3ViewApplication.DovrebbeRifiutarsiSenzaSchermo;
begin
  Assert.AreEqual(D3_EXIT_USAGE, Run(['-viewmap', '+map', 'a'], False));
  Assert.IsTrue(FOutput.ToString.Contains('usage:'), FOutput.ToString);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3ViewApplication);

end.

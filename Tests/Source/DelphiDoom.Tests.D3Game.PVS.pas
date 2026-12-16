{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idPVS (the sets)            }
{                                                                              }
{  Expected values worked out by hand from Pvs.cpp, plus the properties the sets must}
{  have (every area sees itself, closed portals only take areas away).        }
{  Parity with the C++: DelphiDoom.Tests.D3Game.PVS.Parity.                   }
{                                                                             }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PVS;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.PVS.Types, DelphiDoom.D3Game.PVS.Intf, DelphiDoom.Tests.D3Game.PVS.Printer;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePVS = class
  strict private
    FWorld: ID3RenderWorld;
    FPrinter: TD3PVSTestPrinter;
    FPrinterRef: ID3GamePrinter;
    FPVS: ID3PVS;
    procedure MakePVS(const AWorld: ID3RenderWorld);
    function VisibleAreas(const AHandle: TD3PVSHandle): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeFareUnaRigaPerOgniAreaEVederePropriaArea;
    [Test]
    procedure DovrebbeStampareLeCifreDelCalcolo;
    [Test]
    procedure DovrebbeVedereTuttoInUnaMappaSenzaPortali;
    [Test]
    procedure DovrebbeVedereLeAreeAttraversoIPortaliAperti;
    [Test]
    procedure DovrebbeTogliereLeAreeDietroUnPortaleChiuso;
    [Test]
    procedure DovrebbeIgnorareIPortaliChiusiConTuttiIPortaliAperti;
    [Test]
    procedure DovrebbeDareSoloLeAreeCollegateConLeAreeConnesse;
    [Test]
    procedure DovrebbeNonVedereNienteFuoriDallaMappa;
    [Test]
    procedure DovrebbeUnireLeAreeDiUnaScatola;
    [Test]
    procedure DovrebbeUnireDueInsiemiCorrenti;
    [Test]
    procedure DovrebbeFermarsiAlNonoInsiemeCorrente;
    [Test]
    procedure DovrebbeRifiutareUnaManigliaLiberataOSconosciuta;
    [Test]
    procedure DovrebbeRispondereAPuntiEAreeDelBersaglio;
    [Test]
    procedure DovrebbeNonFareNienteSenzaAree;
    [Test]
    procedure DovrebbeCalcolareDiNuovoDopoShutdown;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.PVS,
  DelphiDoom.Tests.D3Game.PVS.Replay;

const
  // two rooms side by side and a third behind the second, joined by two portals
  SLine = 'mapProcFile003'#10 +
    'model { "_area0" 0 }'#10 +
    'model { "_area1" 0 }'#10 +
    'model { "_area2" 0 }'#10 +
    'interAreaPortals { 3 2'#10 +
    '4 0 1 ( 128 0 0 ) ( 128 128 0 ) ( 128 128 128 ) ( 128 0 128 )'#10 +
    '4 1 2 ( 256 0 0 ) ( 256 128 0 ) ( 256 128 128 ) ( 256 0 128 )'#10 +
    '}'#10#10 +
    'nodes { 2'#10 +
    '( 1 0 0 -128 ) 1 -1'#10 +
    '( 1 0 0 -256 ) -3 -2'#10 +
    '}'#10;
  // one room: no portals
  SSingle = 'mapProcFile003'#10 +
    'model { "_area0" 0 }'#10 +
    'nodes { 1'#10 +
    '( 1 0 0 0 ) -1 -1'#10 +
    '}'#10;

function PointAt(const AX, AY, AZ: Single): TIdVec3;
begin
  Result.SetValues(AX, AY, AZ);
end;

{ TTestD3GamePVS }

procedure TTestD3GamePVS.Setup;
begin
  FPrinter := TD3PVSTestPrinter.Create;
  FPrinterRef := FPrinter;
  MakePVS(TD3PVSReplay.WorldFromProc(SLine, 'line'));
end;

procedure TTestD3GamePVS.TearDown;
begin
  FPVS := nil;
  FWorld := nil;
  FPrinterRef := nil;
end;

procedure TTestD3GamePVS.MakePVS(const AWorld: ID3RenderWorld);
begin
  FWorld := AWorld;
  FPVS := TD3PVS.Create(FWorld, FPrinterRef);
  FPVS.Init;
end;

function TTestD3GamePVS.VisibleAreas(const AHandle: TD3PVSHandle): string;
var
  LArea: Integer;
begin
  Result := '';
  for LArea := 0 to FPVS.NumAreas - 1 do
    if FPVS.InCurrentPVS(AHandle, LArea) then
      Result := Result + IntToStr(LArea);
end;

procedure TTestD3GamePVS.DovrebbeFareUnaRigaPerOgniAreaEVederePropriaArea;
var
  LArea, LOther: Integer;
  LHandle, LOtherHandle: TD3PVSHandle;
begin
  Assert.IsTrue(FPVS.IsReady);
  Assert.AreEqual(3, FPVS.NumAreas);
  for LArea := 0 to 2 do
  begin
    LHandle := FPVS.SetupCurrentPVS(LArea, D3_PVS_ALL_PORTALS_OPEN);
    Assert.IsTrue(FPVS.InCurrentPVS(LHandle, LArea), 'the area sees itself');
    // the sets are symmetric on this map
    for LOther := 0 to 2 do
    begin
      LOtherHandle := FPVS.SetupCurrentPVS(LOther, D3_PVS_ALL_PORTALS_OPEN);
      Assert.AreEqual(FPVS.InCurrentPVS(LHandle, LOther), FPVS.InCurrentPVS(LOtherHandle, LArea));
      FPVS.FreeCurrentPVS(LOtherHandle);
    end;
    FPVS.FreeCurrentPVS(LHandle);
  end;
end;

procedure TTestD3GamePVS.DovrebbeStampareLeCifreDelCalcolo;
begin
  // 3 areas, 4 bytes a row, 2 portals seen from both sides (4 in all); every room sees the other two
  Assert.Contains(FPrinter.Text, '    3 areas'#10);
  Assert.Contains(FPrinter.Text, '    4 portals'#10);
  Assert.Contains(FPrinter.Text, '    3 areas visible on average'#10);
  Assert.Contains(FPrinter.Text, '   12 bytes PVS data'#10);
  Assert.Contains(FPrinter.Text, 'bytes passage memory used to build PVS');
  Assert.AreEqual('', FPrinter.Warnings);
end;

procedure TTestD3GamePVS.DovrebbeVedereTuttoInUnaMappaSenzaPortali;
var
  LHandle: TD3PVSHandle;
begin
  MakePVS(TD3PVSReplay.WorldFromProc(SSingle, 'single'));
  Assert.AreEqual(1, FPVS.NumAreas);
  LHandle := FPVS.SetupCurrentPVS(0);
  Assert.IsTrue(FPVS.InCurrentPVS(LHandle, 0));
  Assert.IsTrue(FPVS.InCurrentPVS(LHandle, PointAt(1, 1, 1)));
  Assert.Contains(FPrinter.Text, '    0 areas visible on average'#10);
  FPVS.FreeCurrentPVS(LHandle);
end;

procedure TTestD3GamePVS.DovrebbeVedereLeAreeAttraversoIPortaliAperti;
var
  LHandle: TD3PVSHandle;
begin
  // the portals face each other: the first room sees the third through the second
  LHandle := FPVS.SetupCurrentPVS(0);
  Assert.AreEqual('012', VisibleAreas(LHandle));
  FPVS.FreeCurrentPVS(LHandle);
  LHandle := FPVS.SetupCurrentPVS(PointAt(300, 50, 50));
  Assert.AreEqual('012', VisibleAreas(LHandle));
  FPVS.FreeCurrentPVS(LHandle);
end;

procedure TTestD3GamePVS.DovrebbeTogliereLeAreeDietroUnPortaleChiuso;
var
  LHandle: TD3PVSHandle;
begin
  // the portal between the second and the third room
  FWorld.Portals.SetPortalState(2, D3_PS_BLOCK_VIEW);
  LHandle := FPVS.SetupCurrentPVS(0);
  Assert.AreEqual('01', VisibleAreas(LHandle));
  FPVS.FreeCurrentPVS(LHandle);
  LHandle := FPVS.SetupCurrentPVS(2);
  Assert.AreEqual('2', VisibleAreas(LHandle));
  FPVS.FreeCurrentPVS(LHandle);
end;

procedure TTestD3GamePVS.DovrebbeIgnorareIPortaliChiusiConTuttiIPortaliAperti;
var
  LHandle: TD3PVSHandle;
begin
  FWorld.Portals.SetPortalState(1, D3_PS_BLOCK_ALL);
  FWorld.Portals.SetPortalState(2, D3_PS_BLOCK_ALL);
  LHandle := FPVS.SetupCurrentPVS(0, D3_PVS_ALL_PORTALS_OPEN);
  Assert.AreEqual('012', VisibleAreas(LHandle));
  FPVS.FreeCurrentPVS(LHandle);
  LHandle := FPVS.SetupCurrentPVS(0, D3_PVS_NORMAL);
  Assert.AreEqual('0', VisibleAreas(LHandle));
  FPVS.FreeCurrentPVS(LHandle);
end;

procedure TTestD3GamePVS.DovrebbeDareSoloLeAreeCollegateConLeAreeConnesse;
var
  LHandle: TD3PVSHandle;
begin
  FWorld.Portals.SetPortalState(1, D3_PS_BLOCK_VIEW);
  // every area the open portals reach, whatever the sight lines
  LHandle := FPVS.SetupCurrentPVS(2, D3_PVS_CONNECTED_AREAS);
  Assert.AreEqual('12', VisibleAreas(LHandle));
  FPVS.FreeCurrentPVS(LHandle);
  LHandle := FPVS.SetupCurrentPVS(0, D3_PVS_CONNECTED_AREAS);
  Assert.AreEqual('0', VisibleAreas(LHandle));
  FPVS.FreeCurrentPVS(LHandle);
end;

procedure TTestD3GamePVS.DovrebbeNonVedereNienteFuoriDallaMappa;
var
  LHandle: TD3PVSHandle;
begin
  LHandle := FPVS.SetupCurrentPVS(-1);
  Assert.AreEqual('', VisibleAreas(LHandle));
  Assert.IsFalse(FPVS.InCurrentPVS(LHandle, PointAt(10, 10, 10)));
  FPVS.FreeCurrentPVS(LHandle);
  LHandle := FPVS.SetupCurrentPVS(3);
  Assert.AreEqual('', VisibleAreas(LHandle));
  FPVS.FreeCurrentPVS(LHandle);
end;

procedure TTestD3GamePVS.DovrebbeUnireLeAreeDiUnaScatola;
var
  LHandle: TD3PVSHandle;
  LAreas: TArray<Integer>;
begin
  FWorld.Portals.SetPortalState(1, D3_PS_BLOCK_ALL);
  // a box over the first and the second room: the sets of both
  LHandle := FPVS.SetupCurrentPVS(PointAt(100, 10, 10), PointAt(150, 20, 20));
  Assert.AreEqual('012', VisibleAreas(LHandle));
  FPVS.FreeCurrentPVS(LHandle);
  // the areas of the box, in the order of the world
  LAreas := nil;
  Assert.AreEqual(2, FPVS.GetPVSAreas(PointAt(100, 10, 10), PointAt(150, 20, 20), LAreas, 16));
  Assert.AreEqual(0, FPVS.GetPVSArea(PointAt(10, 10, 10)));
  Assert.AreEqual(1, FPVS.GetPVSArea(PointAt(200, 10, 10)));
end;

procedure TTestD3GamePVS.DovrebbeUnireDueInsiemiCorrenti;
var
  LHandle1, LHandle2, LMerged: TD3PVSHandle;
begin
  FWorld.Portals.SetPortalState(1, D3_PS_BLOCK_ALL);
  FWorld.Portals.SetPortalState(2, D3_PS_BLOCK_ALL);
  LHandle1 := FPVS.SetupCurrentPVS(0);
  LHandle2 := FPVS.SetupCurrentPVS(2);
  LMerged := FPVS.MergeCurrentPVS(LHandle1, LHandle2);
  Assert.AreEqual('02', VisibleAreas(LMerged));
  Assert.AreEqual('0', VisibleAreas(LHandle1));
  Assert.AreEqual('2', VisibleAreas(LHandle2));
  FPVS.FreeCurrentPVS(LMerged);
  FPVS.FreeCurrentPVS(LHandle2);
  FPVS.FreeCurrentPVS(LHandle1);
end;

procedure TTestD3GamePVS.DovrebbeFermarsiAlNonoInsiemeCorrente;
var
  LIndex: Integer;
  LHandles: array[0..D3_MAX_CURRENT_PVS - 1] of TD3PVSHandle;
  LHandle: TD3PVSHandle;
begin
  for LIndex := 0 to D3_MAX_CURRENT_PVS - 1 do
    LHandles[LIndex] := FPVS.SetupCurrentPVS(0);
  Assert.WillRaise(
    procedure
    begin
      FPVS.SetupCurrentPVS(0);
    end, ED3GameException);
  // a freed one is reused
  FPVS.FreeCurrentPVS(LHandles[3]);
  LHandle := FPVS.SetupCurrentPVS(1);
  Assert.AreEqual(3, LHandle.I);
  for LIndex := 0 to D3_MAX_CURRENT_PVS - 1 do
    if LIndex <> 3 then
      FPVS.FreeCurrentPVS(LHandles[LIndex]);
  FPVS.FreeCurrentPVS(LHandle);
end;

procedure TTestD3GamePVS.DovrebbeRifiutareUnaManigliaLiberataOSconosciuta;
var
  LHandle, LUnknown: TD3PVSHandle;
begin
  LHandle := FPVS.SetupCurrentPVS(1);
  FPVS.FreeCurrentPVS(LHandle);
  // the hash of the area 1 is still there, but the slot is not the same set: a handle with a wrong hash is refused
  LUnknown := LHandle;
  LUnknown.H := 12345;
  Assert.WillRaise(
    procedure
    begin
      FPVS.FreeCurrentPVS(LUnknown);
    end, ED3GameException);
  LUnknown.I := 9;
  Assert.WillRaise(
    procedure
    begin
      FPVS.InCurrentPVS(LUnknown, 0);
    end, ED3GameException);
end;

procedure TTestD3GamePVS.DovrebbeRispondereAPuntiEAreeDelBersaglio;
var
  LHandle: TD3PVSHandle;
  LAreas: TArray<Integer>;
begin
  FWorld.Portals.SetPortalState(1, D3_PS_BLOCK_ALL);
  LHandle := FPVS.SetupCurrentPVS(0);
  Assert.IsTrue(FPVS.InCurrentPVS(LHandle, PointAt(10, 10, 10)));
  Assert.IsFalse(FPVS.InCurrentPVS(LHandle, PointAt(200, 10, 10)));
  Assert.IsFalse(FPVS.InCurrentPVS(LHandle, 1));
  Assert.IsFalse(FPVS.InCurrentPVS(LHandle, -1));
  Assert.IsFalse(FPVS.InCurrentPVS(LHandle, 3));
  Assert.IsTrue(FPVS.InCurrentPVS(LHandle, PointAt(100, 10, 10), PointAt(150, 20, 20)));
  Assert.IsFalse(FPVS.InCurrentPVS(LHandle, PointAt(140, 10, 10), PointAt(150, 20, 20)));
  LAreas := TArray<Integer>.Create(2, 1, 0);
  Assert.IsTrue(FPVS.InCurrentPVS(LHandle, LAreas, 3));
  Assert.IsFalse(FPVS.InCurrentPVS(LHandle, LAreas, 2));
  FPVS.FreeCurrentPVS(LHandle);
end;

procedure TTestD3GamePVS.DovrebbeNonFareNienteSenzaAree;
var
  LPVS: ID3PVS;
  LHandle: TD3PVSHandle;
begin
  // not initialised: no area, no set
  LPVS := TD3PVS.Create(FWorld, FPrinterRef);
  Assert.IsFalse(LPVS.IsReady);
  LHandle := LPVS.SetupCurrentPVS(0);
  Assert.IsFalse(LPVS.InCurrentPVS(LHandle, 0));
  LPVS.FreeCurrentPVS(LHandle);
end;

procedure TTestD3GamePVS.DovrebbeCalcolareDiNuovoDopoShutdown;
begin
  FPVS.Shutdown;
  Assert.IsFalse(FPVS.IsReady);
  FPVS.Init;
  Assert.IsTrue(FPVS.IsReady);
  Assert.AreEqual(3, FPVS.NumAreas);
end;

end.

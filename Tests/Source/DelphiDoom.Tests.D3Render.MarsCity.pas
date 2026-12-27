{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the D3Render library on the real mars_city1           }
{                                                                              }
{  Reads maps/game/mars_city1.proc and .map from pak000.pk4 of Doom 3, in the  }
{  folder of DELPHIDOOM_DOOM3_BASE or in Reference\_dati\doom3\base of a       }
{  parent folder (never in the repository). Without the data the tests pass    }
{  saying so. The values are checked as invariants and printed on the          }
{  console: there is no C++ oracle.                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.MarsCity;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.World.Intf;

type
  [TestFixture]
  [Category('D3Render')]
  [Category('RealData')]
  TTestD3RenderMarsCity = class
  strict private
    class var FWorld: ID3RenderWorld;
    class var FStart: TIdVec3;
    class var FYaw: Single;
    class var FTried: Boolean;
    class function Load: Boolean; static;
    function ViewAreas(const AYaw: Single): TArray<Integer>;
    function WidestYaw: Single;
  public
    /// <summary>The folder of pak000.pk4, '' if there is none</summary>
    class function Base: string; static;
    /// <summary>The origin of the first info_player_start in the text of a .map</summary>
    class function PlayerStart(const AMap: AnsiString): TIdVec3; static;
    [SetupFixture]
    procedure SetupFixture;
    [TearDownFixture]
    procedure TearDownFixture;
    [Test]
    procedure DovrebbeLeggereAreeEPortaliCoerenti;
    [Test]
    procedure DovrebbeMettereIlPuntoDiPartenzaInUnArea;
    [Test]
    procedure DovrebbeVedereLeAreeDallaPartenza;
    [Test]
    procedure DovrebbeTogliereUnaStanzaChiudendoUnPortale;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, System.Zip, System.Math, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Factory, DelphiDoom.Tests.IdLib.Fakes,
  DelphiDoom.Tests.D3Render.Sample;

const
  SNoData = 'Doom 3 data not found (pak000.pk4): test skipped';
  SPak = 'pak000.pk4';
  SProc = 'maps/game/mars_city1.proc';
  SMapFile = 'maps/game/mars_city1.map';
  SMapName = 'maps/game/mars_city1';
  SPlayerStart = '"classname" "info_player_start"';
  // pm_normalviewheight of the player
  EYE_HEIGHT = 68;

function ReadEntry(const AZip: TZipFile; const AName: string): AnsiString;
var
  LBytes: TBytes;
begin
  AZip.Read(AName, LBytes);
  SetString(Result, PAnsiChar(@LBytes[0]), Length(LBytes));
end;

function KeyValue(const AText: AnsiString; const AFrom: Integer; const AKey: AnsiString): string;
var
  LPos, LEnd, LStart: Integer;
  LNeedle: AnsiString;
begin
  Result := '';
  LNeedle := '"' + AKey + '" "';
  LEnd := Pos(AnsiString('}'), AText, AFrom);
  LStart := AFrom;
  // the keys of an entity come before its first brush
  LPos := Pos(LNeedle, AText, LStart);
  if (LPos = 0) or ((LEnd > 0) and (LPos > LEnd)) then
    Exit;
  LPos := LPos + Length(LNeedle);
  LEnd := Pos(AnsiString('"'), AText, LPos);
  Result := string(Copy(AText, LPos, LEnd - LPos));
end;

function HasArea(const AAreas: TArray<Integer>; const AArea: Integer): Boolean;
var
  LArea: Integer;
begin
  for LArea in AAreas do
    if LArea = AArea then
      Exit(True);
  Result := False;
end;

{ TTestD3RenderMarsCity }

class function TTestD3RenderMarsCity.Base: string;
var
  LCurrent, LParent: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_DOOM3_BASE');
  if (Result <> '') and TFile.Exists(TPath.Combine(Result, SPak)) then
    Exit;
  Result := '';
  LCurrent := ExtractFilePath(ParamStr(0));
  while LCurrent <> '' do
  begin
    if TFile.Exists(TPath.Combine(LCurrent, 'Reference\_dati\doom3\base\' + SPak)) then
      Exit(TPath.Combine(LCurrent, 'Reference\_dati\doom3\base'));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

class function TTestD3RenderMarsCity.PlayerStart(const AMap: AnsiString): TIdVec3;
var
  LPos: Integer;
  LParts: TArray<string>;
  LFormat: TFormatSettings;
begin
  LFormat := TFormatSettings.Invariant;
  LPos := Pos(AnsiString(SPlayerStart), AMap);
  Assert.IsTrue(LPos > 0, 'no info_player_start');
  // back to the opening brace of the entity
  while (LPos > 1) and (AMap[LPos] <> '{') do
    Dec(LPos);
  LParts := KeyValue(AMap, LPos, 'origin').Split([' '], TStringSplitOptions.ExcludeEmpty);
  Result := TIdVec3.Create(StrToFloat(LParts[0], LFormat), StrToFloat(LParts[1], LFormat),
    StrToFloat(LParts[2], LFormat));
end;

class function TTestD3RenderMarsCity.Load: Boolean;
var
  LZip: TZipFile;
  LFilesObject: TIdLibMemoryFileSystem;
  LFiles: IIdLibFileSystem;
  LMap: AnsiString;
  LPos: Integer;
  LParts: TArray<string>;
  LFormat: TFormatSettings;
begin
  if FTried then
    Exit(Assigned(FWorld));
  FTried := True;
  if Base = '' then
    Exit(False);
  LFilesObject := TIdLibMemoryFileSystem.Create;
  LFiles := LFilesObject;
  LZip := TZipFile.Create;
  try
    LZip.Open(TPath.Combine(Base, SPak), zmRead);
    LFilesObject.SetFile(SProc, ReadEntry(LZip, SProc));
    LMap := ReadEntry(LZip, SMapFile);
  finally
    LZip.Free;
  end;
  FWorld := TD3RenderFactory.CreateWorld(LFiles, nil);
  Assert.IsTrue(FWorld.InitFromMap(SMapName));

  // the first info_player_start of the map: origin and angle
  LFormat := TFormatSettings.Invariant;
  LPos := Pos(AnsiString(SPlayerStart), LMap);
  Assert.IsTrue(LPos > 0, 'no info_player_start');
  // back to the opening brace of the entity
  while (LPos > 1) and (LMap[LPos] <> '{') do
    Dec(LPos);
  LParts := KeyValue(LMap, LPos, 'origin').Split([' '], TStringSplitOptions.ExcludeEmpty);
  FStart := TIdVec3.Create(StrToFloat(LParts[0], LFormat), StrToFloat(LParts[1], LFormat),
    StrToFloat(LParts[2], LFormat));
  FYaw := StrToFloatDef(KeyValue(LMap, LPos, 'angle'), 0, LFormat);
  System.Writeln(System.SysUtils.Format(
    'mars_city1: %d areas, %d portals, %d entity defs; info_player_start at %.1f %.1f %.1f angle %.1f',
    [FWorld.Areas.NumAreas, FWorld.Portals.NumPortals, FWorld.Defs.NumEntityDefs, FStart.X, FStart.Y, FStart.Z,
    FYaw], TFormatSettings.Invariant));
  Result := True;
end;

procedure TTestD3RenderMarsCity.SetupFixture;
begin
  FTried := False;
  FWorld := nil;
end;

procedure TTestD3RenderMarsCity.TearDownFixture;
begin
  FWorld := nil;
end;

function TTestD3RenderMarsCity.ViewAreas(const AYaw: Single): TArray<Integer>;
var
  LEye: TIdVec3;
begin
  LEye := FStart;
  LEye.Z := LEye.Z + EYE_HEIGHT;
  Result := FWorld.Views.FindView(TD3RenderSample.View(LEye, AYaw)).Areas;
end;

function TTestD3RenderMarsCity.WidestYaw: Single;
var
  LStep, LCount, LBest: Integer;
begin
  // the one of eight directions that sees the most areas (the first on a tie)
  Result := 0;
  LBest := -1;
  for LStep := 0 to 7 do
  begin
    LCount := Length(ViewAreas(LStep * 45));
    System.Writeln(Format('mars_city1: yaw %d sees %d areas', [LStep * 45, LCount]));
    if LCount > LBest then
    begin
      LBest := LCount;
      Result := LStep * 45;
    end;
  end;
end;

procedure TTestD3RenderMarsCity.DovrebbeLeggereAreeEPortaliCoerenti;
var
  LArea, LPortal, LTotal: Integer;
  LExit: TD3ExitPortal;
begin
  if not Load then
  begin
    Assert.Pass(SNoData);
    Exit;
  end;
  Assert.IsTrue(FWorld.Areas.NumAreas > 1);
  Assert.IsTrue(FWorld.Portals.NumPortals > 0);
  // one model per area, put at load time in the first handles
  Assert.AreEqual(FWorld.Areas.NumAreas, FWorld.Defs.NumEntityDefs);
  LTotal := 0;
  for LArea := 0 to FWorld.Areas.NumAreas - 1 do
    for LPortal := 0 to FWorld.Areas.NumPortalsInArea(LArea) - 1 do
    begin
      LExit := FWorld.Areas.GetPortal(LArea, LPortal);
      Assert.AreEqual(LArea, LExit.Areas[0]);
      Assert.IsTrue((LExit.Areas[1] >= 0) and (LExit.Areas[1] < FWorld.Areas.NumAreas));
      Assert.IsTrue((LExit.PortalHandle >= 1) and (LExit.PortalHandle <= FWorld.Portals.NumPortals));
      Inc(LTotal);
    end;
  // every portal is seen from both its areas
  Assert.AreEqual(2 * FWorld.Portals.NumPortals, LTotal);
end;

procedure TTestD3RenderMarsCity.DovrebbeMettereIlPuntoDiPartenzaInUnArea;
var
  LArea: Integer;
  LPoint: TIdVec3;
begin
  if not Load then
  begin
    Assert.Pass(SNoData);
    Exit;
  end;
  LPoint := FStart;
  LPoint.Z := LPoint.Z + EYE_HEIGHT;
  LArea := FWorld.Areas.PointInArea(LPoint);
  System.Writeln(Format('mars_city1: the eye of info_player_start is in area %d', [LArea]));
  Assert.IsTrue((LArea >= 0) and (LArea < FWorld.Areas.NumAreas));
  // far out of the map is solid
  Assert.AreEqual(-1, FWorld.Areas.PointInArea(TIdVec3.Create(100000, 100000, 100000)));
end;

procedure TTestD3RenderMarsCity.DovrebbeVedereLeAreeDallaPartenza;
var
  LAreas: TArray<Integer>;
  LEye: TIdVec3;
  LArea: Integer;
begin
  if not Load then
  begin
    Assert.Pass(SNoData);
    Exit;
  end;
  LEye := FStart;
  LEye.Z := LEye.Z + EYE_HEIGHT;
  LArea := FWorld.Areas.PointInArea(LEye);
  LAreas := ViewAreas(FYaw);
  System.Writeln(Format('mars_city1: %d areas seen from info_player_start (of %d)',
    [Length(LAreas), FWorld.Areas.NumAreas]));
  Assert.IsTrue(Length(LAreas) > 0);
  Assert.IsTrue(Length(LAreas) < FWorld.Areas.NumAreas, 'the portals cull nothing');
  Assert.IsTrue(HasArea(LAreas, LArea), 'the area of the eye');
end;

procedure TTestD3RenderMarsCity.DovrebbeTogliereUnaStanzaChiudendoUnPortale;
var
  LBase, LClosed, LAgain: TArray<Integer>;
  LHandle, LFound, LIndex: Integer;
  LYaw: Single;
begin
  if not Load then
  begin
    Assert.Pass(SNoData);
    Exit;
  end;
  LYaw := WidestYaw;
  LBase := ViewAreas(LYaw);
  LFound := 0;
  LClosed := nil;
  for LHandle := 1 to FWorld.Portals.NumPortals do
  begin
    FWorld.Portals.SetPortalState(LHandle, D3_PS_BLOCK_VIEW);
    LClosed := ViewAreas(LYaw);
    FWorld.Portals.SetPortalState(LHandle, D3_PS_BLOCK_NONE);
    if Length(LClosed) < Length(LBase) then
    begin
      LFound := LHandle;
      Break;
    end;
  end;
  Assert.IsTrue(LFound > 0, 'no portal takes a room out of the view');
  System.Writeln(Format('mars_city1: closing portal %d leaves %d areas of %d', [LFound, Length(LClosed), Length(LBase)]));
  // every area left was already seen
  for LIndex := 0 to High(LClosed) do
    Assert.IsTrue(HasArea(LBase, LClosed[LIndex]));
  // opened again the view is the same as before
  LAgain := ViewAreas(LYaw);
  Assert.AreEqual(Integer(Length(LBase)), Integer(Length(LAgain)));
  for LIndex := 0 to High(LBase) do
    Assert.AreEqual(LBase[LIndex], LAgain[LIndex]);
end;

end.

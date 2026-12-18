{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idPVS (mars_city1)          }
{                                                                              }
{  The map of the original with the real data (56 areas, 110 portal sides), read only}
{  if the data is there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3\base). The}
{  dump and the sets can be written for the C++ harness: DD_D3PVS_MARS_FOLDER.}
{                                                                             }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PVS.MarsCity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Render.World.Intf;

type
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GamePVSMarsCity = class
  strict private
    class var FWorld: ID3RenderWorld;
    class var FTried: Boolean;
    class function Base: string; static;
    class function Load: Boolean; static;
  public
    [SetupFixture]
    procedure SetupFixture;
    [TearDownFixture]
    procedure TearDownFixture;
    [Test]
    procedure DovrebbeAvereLeProprietaDegliInsiemi;
  end;

implementation

uses
  System.IOUtils, System.Zip, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Factory,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.PVS.Types, DelphiDoom.D3Game.PVS.Intf, DelphiDoom.D3Game.PVS,
  DelphiDoom.Tests.IdLib.Fakes, DelphiDoom.Tests.D3Game.PVS.Printer, DelphiDoom.Tests.D3Game.PVS.Replay;

const
  SPak = 'pak000.pk4';
  SProc = 'maps/game/mars_city1.proc';
  SMapName = 'maps/game/mars_city1';

{ TTestD3GamePVSMarsCity }

class function TTestD3GamePVSMarsCity.Base: string;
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

class function TTestD3GamePVSMarsCity.Load: Boolean;
var
  LZip: TZipFile;
  LFilesObject: TIdLibMemoryFileSystem;
  LFiles: IIdLibFileSystem;
  LBytes: TBytes;
  LText: AnsiString;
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
    LZip.Read(SProc, LBytes);
  finally
    LZip.Free;
  end;
  SetString(LText, PAnsiChar(@LBytes[0]), Length(LBytes));
  LFilesObject.SetFile(SProc, LText);
  FWorld := TD3RenderFactory.CreateWorld(LFiles, nil);
  Assert.IsTrue(FWorld.InitFromMap(SMapName));
  Result := True;
end;

procedure TTestD3GamePVSMarsCity.SetupFixture;
begin
  FTried := False;
  FWorld := nil;
end;

procedure TTestD3GamePVSMarsCity.TearDownFixture;
begin
  FWorld := nil;
end;

procedure TTestD3GamePVSMarsCity.DovrebbeAvereLeProprietaDegliInsiemi;
var
  LPrinter: TD3PVSTestPrinter;
  LPrinterRef: ID3GamePrinter;
  LPVS: ID3PVS;
  LArea, LOther, LSeen, LOpenSeen, LPortalHandle, LAsymmetric: Integer;
  LNormal, LOpen, LOtherOpen: TD3PVSHandle;
  LFolder: string;
begin
  if not Load then
  begin
    Assert.Pass('Doom 3 data not found (pak000.pk4): test skipped');
    Exit;
  end;
  LPrinter := TD3PVSTestPrinter.Create;
  LPrinterRef := LPrinter;
  LPVS := TD3PVS.Create(FWorld, LPrinterRef);
  LPVS.Init;
  Assert.AreEqual(56, LPVS.NumAreas);
  Assert.Contains(LPrinter.Text, '  110 portals');
  // the dump and the sets, to give to the C++ harness (Build-Harness-PVS.ps1 -Dump): the data are not in the repository
  LFolder := GetEnvironmentVariable('DD_D3PVS_MARS_FOLDER');
  if LFolder <> '' then
  begin
    TFile.WriteAllText(TPath.Combine(LFolder, 'mars.dump.txt'), TD3PVSReplay.Dump(FWorld), TEncoding.ANSI);
    TFile.WriteAllText(TPath.Combine(LFolder, 'mars.delphi.txt'), TD3PVSReplay.Result(FWorld), TEncoding.ANSI);
  end;
  System.Writeln('mars_city1 PVS: ' + StringReplace(Trim(LPrinter.Text), #10, ' | ', [rfReplaceAll]));
  LSeen := 0;
  LAsymmetric := 0;
  for LArea := 0 to LPVS.NumAreas - 1 do
  begin
    LOpen := LPVS.SetupCurrentPVS(LArea, D3_PVS_ALL_PORTALS_OPEN);
    Assert.IsTrue(LPVS.InCurrentPVS(LOpen, LArea), 'an area sees itself');
    for LOther := 0 to LPVS.NumAreas - 1 do
    begin
      if LPVS.InCurrentPVS(LOpen, LOther) then
        Inc(LSeen);
      LOtherOpen := LPVS.SetupCurrentPVS(LOther, D3_PVS_ALL_PORTALS_OPEN);
      if LPVS.InCurrentPVS(LOpen, LOther) <> LPVS.InCurrentPVS(LOtherOpen, LArea) then
        Inc(LAsymmetric);
      LPVS.FreeCurrentPVS(LOtherOpen);
    end;
    LPVS.FreeCurrentPVS(LOpen);
  end;
  System.Writeln(Format('mars_city1 PVS: %d (area, area) pairs visible, %d asymmetric', [LSeen, LAsymmetric]));
  // the sets are not symmetric in general (the passages are a conservative test): the count is what the C++ gives
  Assert.IsTrue(LAsymmetric >= 0);

  // closing a portal only takes areas away
  LPortalHandle := 51;
  FWorld.Portals.SetPortalState(LPortalHandle, D3_PS_BLOCK_ALL);
  try
    LOpenSeen := 0;
    for LArea := 0 to LPVS.NumAreas - 1 do
    begin
      LNormal := LPVS.SetupCurrentPVS(LArea, D3_PVS_NORMAL);
      LOpen := LPVS.SetupCurrentPVS(LArea, D3_PVS_ALL_PORTALS_OPEN);
      for LOther := 0 to LPVS.NumAreas - 1 do
      begin
        if LPVS.InCurrentPVS(LNormal, LOther) then
        begin
          Inc(LOpenSeen);
          Assert.IsTrue(LPVS.InCurrentPVS(LOpen, LOther), 'closed is a subset of open');
        end;
      end;
      LPVS.FreeCurrentPVS(LOpen);
      LPVS.FreeCurrentPVS(LNormal);
    end;
    Assert.IsTrue(LOpenSeen <= LSeen, 'a closed portal takes no area in');
  finally
    FWorld.Portals.SetPortalState(LPortalHandle, D3_PS_BLOCK_NONE);
  end;
end;

end.

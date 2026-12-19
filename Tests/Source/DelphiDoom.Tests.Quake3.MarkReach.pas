{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the marks of cgame on oa_dm1   }
{  (RE_MarkFragments): the server of the process for 300 frames with two bots }
{  and the client with cgame, on the files of OpenArena 0.8.8 (ignored if they }
{  are not there). The shadows of the players under their feet (cg_shadows 1)  }
{  and the marks of the shots ask the renderer for fragments of the world     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.MarkReach;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils;

type
  [TestFixture]
  [Category('Quake3')]
  [Category('OpenArena')]
  TTestQ3MarkReach = class
  strict private
    FOutput: TStringBuilder;
    FHome: string;
    function OpenArenaFolder: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure CgameDovrebbeAvereIFrammentiDeiSegniSulMondo;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.Intf, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter,
  DelphiDoom.Quake3.Types, DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory,
  DelphiDoom.Quake3.DedicatedServer, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Skip,
  DelphiDoom.Q3Render.Host.Adapter;

{ TTestQ3MarkReach }

procedure TTestQ3MarkReach.Setup;
begin
  FOutput := TStringBuilder.Create;
  // qagame writes its files (games.log): never in the folder of the machine
  FHome := TPath.Combine(TPath.GetTempPath, 'ddq3marks_' + TGUID.NewGuid.ToString.Substring(1, 8));
end;

procedure TTestQ3MarkReach.TearDown;
begin
  FOutput.Free;
  if TDirectory.Exists(FHome) then
    TDirectory.Delete(FHome, True);
end;

function TTestQ3MarkReach.OpenArenaFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result = '') or not TDirectory.Exists(Result) then
    Result := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (Result = '') or not TFile.Exists(TPath.Combine(Result, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
end;

procedure TTestQ3MarkReach.CgameDovrebbeAvereIFrammentiDeiSegniSulMondo;
var
  LServer: TQ3DedicatedServer;
  LOptions: TQ3ProgramOptions;
  LError: string;
  LClock: IClock;
  LAdapter: TQ3HostRendererAdapter;
  LCalls, LPolys: Integer;
  LSummary: string;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_basepath', OpenArenaFolder, '-fs_homepath', FHome,
    '+set', 'g_gametype', '0', '+set', 'sv_maxclients', '8', '+map', 'oa_dm1', '+addbot', 'Sarge', '3',
    '+addbot', 'Major', '3', '-frames', '300', '-cgame'], LOptions, LError), LError);
  LClock := TManualClock.Create;
  LServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      FOutput.Append(AText);
    end);
  try
    Assert.AreEqual(Q3_EXIT_OK, LServer.Run, FOutput.ToString);
    LAdapter := LServer.Parts.CgameRendererIntf as TQ3HostRendererAdapter;
    LCalls := LServer.Parts.CgameRenderer.CallCount('MarkFragments');
    LPolys := LServer.Parts.CgameRenderer.CallCount('AddPolyToScene');
    // the other calls the adapter leaves to the recorder (the census of the client counts them)
    LSummary := Format('MarkFragments %d, answered %d, fragments %d, AddPolyToScene %d, LightForPoint %d, ' +
      'RegisterFont %d, RemapShader %d', [LCalls, LAdapter.MarkCalls, LAdapter.MarkFragmentCount, LPolys,
      LServer.Parts.CgameRenderer.CallCount('LightForPoint'), LServer.Parts.CgameRenderer.CallCount('RegisterFont'),
      LServer.Parts.CgameRenderer.CallCount('RemapShader')]);
    TDUnitX.CurrentRunner.Log(TLogLevel.Information, LSummary);
    // the numbers of the documents (docs\QUAKE3_CENSIMENTO.md) come from here
    if GetEnvironmentVariable('DELPHIDOOM_Q3_MARKS_OUT') <> '' then
      TFile.WriteAllText(GetEnvironmentVariable('DELPHIDOOM_Q3_MARKS_OUT'), LSummary);
    Assert.IsTrue(LCalls > 0, 'cgame asks for marks (the shadow of the player under the feet): ' + LSummary);
    Assert.AreEqual(LCalls, LAdapter.MarkCalls, 'every call has the world and the renderer of R1 behind: ' + LSummary);
    Assert.IsTrue(LAdapter.MarkFragmentCount > 0, 'fragments on the world: ' + LSummary);
    Assert.IsTrue(LPolys > 0, 'the marks go to the scene as polygons: ' + LSummary);
    Assert.IsFalse(FOutput.ToString.Contains('Com_Error'), FOutput.ToString);
    Assert.IsFalse(FOutput.ToString.Contains('Fatal'), FOutput.ToString);
  finally
    LServer.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3MarkReach);

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the mirrors of oa_dm2 in a     }
{  game between two programs across a network in memory: a server with two    }
{  bots and a client with a window, a context and a sound output that are      }
{  fakes, on the files of OpenArena 0.8.8 (ignored if they are not there).     }
{  cgame of OpenArena adds the RT_PORTALSURFACE entities of the                }
{  misc_portal_surface of the map; the front end of the client must find the   }
{  surfaces of the mirror (textures/proto2/mirrorfloor) and render the view    }
{  through them when it is on the screen. One scene out of 30 with the entity   }
{  of a mirror, with a view through it or not, is a case of                    }
{  Tests\Data\Q3Render\portal.oa_dm2.live.cases.txt, that TTestQ3PortalParity  }
{  replays against the real C: the C gives a view for the same cases           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.NetPortal;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Clock.Intf, DelphiDoom.Quake3.DedicatedServer,
  DelphiDoom.Tests.Quake3.UdpFake, DelphiDoom.Tests.Quake3.PcmOutputFake, DelphiDoom.GameHost.Audio.Intf,
  DelphiDoom.Q3Render.Backend.Gl.Api, DelphiDoom.Tests.Q3Render.GlApiFake;

type
  /// <summary>
  ///   A server (10.0.0.1) with two bots and a client with a window (10.0.0.2) as two programs stepped in turns on
  ///   one manual clock, with the views of the front end of the client seen on their way to the backend
  /// </summary>
  [TestFixture]
  [Category('Quake3')]
  [Category('OpenArena')]
  TTestQ3NetPortal = class
  strict private
    FNetwork: TQ3FakeUdpNetwork;
    FClock: IClock;
    FServer: TQ3DedicatedServer;
    FClient: TQ3DedicatedServer;
    FServerOutput: TStringBuilder;
    FClientOutput: TStringBuilder;
    FHome: string;
    FSoundOutput: TQ3FakePcmOutput;
    FSoundOutputIntf: IGameHostPcmOutput;
    FCases: TStringList;
    FGlApi: TQ3FakeGlApi;
    FGlApiIntf: IQ3GlApi;
    function OpenArenaFolder: string;
    procedure CreateBoth;
    procedure Step(AFrames: Integer);
    function Both: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlClientDovrebbeVedereGliSpecchiDiOaDm2ComeIlC;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Quake3.Types,
  DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory, DelphiDoom.Quake3.DummyClient,
  DelphiDoom.Quake3.Screen.Intf, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Q3Render.Host.Adapter,
  DelphiDoom.Q3Render.Scene.Types, DelphiDoom.Q3Render.Scene.FrontEnd, DelphiDoom.Tests.Quake3.ScreenFake,
  DelphiDoom.Tests.Q3Render.GlContextFake, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Skip;

const
  // the frames of the game, and one scene with the entity of a mirror out of so many is a case of the oracle
  MAXIMUM_FRAMES = 3000;
  CASE_EVERY = 30;
  // the views through a mirror of the C (portalgen.c) for those cases
  CASE_VIEWS = 17;
  // ByteToDir(0), the axis 0 of the entity of a mirror (eventParm 0), as CG_Portal makes it: the same of portalgen.c
  MIRROR_AXIS_TEXT = ' bf06964f 00000000 3f59c444 ';

procedure TTestQ3NetPortal.Setup;
begin
  FNetwork := TQ3FakeUdpNetwork.Create;
  FClock := TManualClock.Create;
  FServerOutput := TStringBuilder.Create;
  FClientOutput := TStringBuilder.Create;
  FSoundOutput := TQ3FakePcmOutput.Create;
  FSoundOutputIntf := FSoundOutput;
  FCases := TStringList.Create;
  // qagame and q3config.cfg: never in the folders of the machine
  FHome := TPath.Combine(TPath.GetTempPath, 'ddq3netportal_' + TGUID.NewGuid.ToString.Substring(1, 8));
end;

procedure TTestQ3NetPortal.TearDown;
begin
  FreeAndNil(FClient);
  FreeAndNil(FServer);
  FGlApiIntf := nil;
  FSoundOutputIntf := nil;
  FCases.Free;
  FClientOutput.Free;
  FServerOutput.Free;
  FClock := nil;
  FNetwork.Free;
  if TDirectory.Exists(FHome) then
    TDirectory.Delete(FHome, True);
end;

function TTestQ3NetPortal.OpenArenaFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result = '') or not TDirectory.Exists(Result) then
    Result := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (Result = '') or not TFile.Exists(TPath.Combine(Result, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
end;

procedure TTestQ3NetPortal.CreateBoth;
var
  LFolder, LError: string;
  LOptions: TQ3ProgramOptions;
  LScreen: IQ3Screen;
begin
  LFolder := OpenArenaFolder;
  // sv_pure 0: the recorded cases are the game of a server that is not pure (with "cp" the player spawns elsewhere)
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_homepath', TPath.Combine(FHome, '1'), '-fs_basepath', LFolder,
    '-noclient', '-listen', '+set', 'sv_pure', '0', '+set', 'g_gametype', '0', '+set', 'sv_maxclients', '8', '+map',
    'oa_dm2',
    '+addbot', 'Sarge', '3', '+addbot', 'Major', '3'], LOptions, LError), LError);
  FServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(FClock),
    procedure(AText: string)
    begin
      FServerOutput.Append(AText);
    end, nil, nil, nil, FNetwork.Machine(1));
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_homepath', TPath.Combine(FHome, '2'), '-fs_basepath', LFolder,
    '-cgame', '-glwindow', '+connect', '10.0.0.1'], LOptions, LError), LError);
  // the calls of the backend arrive here: the clip plane of the views through a mirror among them
  FGlApi := TQ3FakeGlApi.Create;
  FGlApiIntf := FGlApi;
  LScreen := TQ3FakeScreen.Create(TQ3FakeGlContext.Create(FGlApiIntf));
  FClient := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(FClock),
    procedure(AText: string)
    begin
      FClientOutput.Append(AText);
    end,
    function(const AEvents: IGameHostEventSink): IQ3Screen
    begin
      Result := LScreen;
    end, nil, FSoundOutputIntf, FNetwork.Machine(2));
end;

procedure TTestQ3NetPortal.Step(AFrames: Integer);
var
  LFrame: Integer;
begin
  for LFrame := 1 to AFrames do
  begin
    FServer.Parts.Loop.RunFrame;
    FClient.Parts.Loop.RunFrame;
  end;
end;

function TTestQ3NetPortal.Both: string;
begin
  Result := 'server: ' + FServerOutput.ToString + sLineBreak + 'client: ' + FClientOutput.ToString;
end;

function Bits(const AValue: Single): string;
var
  LCopy: Single;
begin
  LCopy := AValue;
  Result := LowerCase(IntToHex(PCardinal(@LCopy)^, 8));
end;

// a case of portalgen.c for the scene: the refdef and the portal entities, the rest of the scene left out
function CaseOf(const ARefDef: TQ3RefDef; const AEntities: TArray<TQ3RefEntity>): string;
var
  LBuilder: TStringBuilder;
  LIndex, LAxis, LComponent, LPortals: Integer;
begin
  LBuilder := TStringBuilder.Create;
  try
    LBuilder.Append('view');
    for LComponent := 0 to 2 do
      LBuilder.Append(' ').Append(Bits(ARefDef.ViewOrigin[LComponent]));
    for LAxis := 0 to 2 do
      for LComponent := 0 to 2 do
        LBuilder.Append(' ').Append(Bits(ARefDef.ViewAxis[LAxis][LComponent]));
    LPortals := 0;
    for LIndex := 0 to High(AEntities) do
      if AEntities[LIndex].ReType = RT_PORTALSURFACE then
        Inc(LPortals);
    LBuilder.Append(Format(' %s %s %d %d %d 0 0 0 %d', [Bits(ARefDef.FovX), Bits(ARefDef.FovY), ARefDef.Width,
      ARefDef.Height, ARefDef.Time, LPortals]));
    for LIndex := 0 to High(AEntities) do
      if AEntities[LIndex].ReType = RT_PORTALSURFACE then
      begin
        for LComponent := 0 to 2 do
          LBuilder.Append(' ').Append(Bits(AEntities[LIndex].Origin[LComponent]));
        for LComponent := 0 to 2 do
          LBuilder.Append(' ').Append(Bits(AEntities[LIndex].OldOrigin[LComponent]));
        for LAxis := 0 to 2 do
          for LComponent := 0 to 2 do
            LBuilder.Append(' ').Append(Bits(AEntities[LIndex].Axis[LAxis][LComponent]));
        LBuilder.Append(Format(' %d %d %d', [AEntities[LIndex].OldFrame, AEntities[LIndex].Frame,
          AEntities[LIndex].SkinNum]));
      end;
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

procedure TTestQ3NetPortal.IlClientDovrebbeVedereGliSpecchiDiOaDm2ComeIlC;
var
  LFrame, LPortalEntities, LPortalViews, LPortalSurfaces, LViewsBefore, LIndex: Integer;
  LAdapter: TQ3HostRendererAdapter;
  LFront: TQ3FrontEnd;
  LPrevious: TQ3DrawSurfsEvent;
  LCases, LExpected: TStringList;
  LSummary, LCasesFile, LLine: string;
  LMirrorAxes, LSceneMirror: Boolean;
  LCasesWithView, LClipPlanesBefore, LMirrorScenes: Integer;
begin
  CreateBoth;
  LFrame := 0;
  while (LFrame < 400) and ((FClient.Parts.Dummy.Phase <> TQ3DummyClientPhase.Playing) or
    (FClient.Parts.Dummy.Snapshots < 5)) do
  begin
    Step(1);
    Inc(LFrame);
  end;
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient.Parts.Dummy.Phase), Both);
  LAdapter := FClient.Parts.CgameRendererIntf as TQ3HostRendererAdapter;
  Assert.IsTrue(Assigned(LAdapter.Renderer), 'the client draws with the renderer of R1');
  LFront := LAdapter.Renderer.Front;
  LPortalEntities := 0;
  LPortalViews := 0;
  LPortalSurfaces := 0;
  LMirrorAxes := True;
  LSceneMirror := False;
  LCasesWithView := 0;
  LMirrorScenes := 0;
  LClipPlanesBefore := FGlApi.Count('ClipPlane');
  LCases := FCases;
  LViewsBefore := LFront.Stats.PortalViews;
  LPrevious := LFront.OnDrawSurfs;
  LFront.OnDrawSurfs :=
    procedure(const AView: TQ3FrontViewParms; const ARefDef: TQ3RefDef; const ASurfaces: TArray<TQ3DrawSurf>;
      const AEntities: TArray<TQ3RefEntity>; const APolys: TArray<TQ3ScenePoly>;
      const ADlights: TArray<TQ3DynamicLight>)
    var
      LEntity: Integer;
      LCase: string;
      LPortals: Boolean;
    begin
      if AView.IsPortal then
      begin
        // the view through a mirror comes before the main view of its scene
        Inc(LPortalViews);
        Inc(LPortalSurfaces, Length(ASurfaces));
        LSceneMirror := True;
      end
      else if (ARefDef.RdFlags and RDF_NOWORLDMODEL) = 0 then
      begin
        LPortals := False;
        for LEntity := 0 to High(AEntities) do
          if AEntities[LEntity].ReType = RT_PORTALSURFACE then
          begin
            Inc(LPortalEntities);
            LPortals := True;
          end;
        // the scenes with the entity of a mirror are the cases of the oracle, with a view through it or not
        if LPortals then
          Inc(LMirrorScenes);
        if LPortals and (LMirrorScenes mod CASE_EVERY = 1) then
        begin
          LCase := CaseOf(ARefDef, AEntities);
          LCases.Add(LCase);
          LMirrorAxes := LMirrorAxes and LCase.Contains(MIRROR_AXIS_TEXT);
          if LSceneMirror then
            Inc(LCasesWithView);
        end;
        LSceneMirror := False;
      end;
      LPrevious(AView, ARefDef, ASurfaces, AEntities, APolys, ADlights);
    end;
  try
    // the client goes at com_maxfps, the server at sv_fps: the client looks around where it was put
    LFrame := 0;
    while LFrame < MAXIMUM_FRAMES do
    begin
      Step(1);
      Inc(LFrame);
    end;
  finally
    LFront.OnDrawSurfs := LPrevious;
  end;
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient.Parts.Dummy.Phase), Both);
  LSummary := Format('frames %d, cases %d (%d with a view), portal entities %d, portal surfaces %d, ' +
    'portal views %d with %d drawSurfs, offscreen %d, no entity %d', [LFrame, FCases.Count, LCasesWithView, LPortalEntities, LFront.Stats.PortalSurfaces, LPortalViews,
    LPortalSurfaces, LFront.Portal.Stats.Offscreen, LFront.Portal.Stats.NoPortalEntity]);
  TDUnitX.CurrentRunner.Log(TLogLevel.Information, LSummary);
  // the cases of Tests\Data\Q3Render\portal.oa_dm2.live.cases.txt come from here
  if GetEnvironmentVariable('DELPHIDOOM_Q3_NETPORTAL_OUT') <> '' then
    FCases.SaveToFile(GetEnvironmentVariable('DELPHIDOOM_Q3_NETPORTAL_OUT'));
  Assert.IsTrue(LPortalEntities > 0, 'cgame adds the entities of the mirrors: ' + LSummary);
  Assert.IsTrue(LFront.Stats.PortalSurfaces > 0, 'the mirror surfaces are in the lists: ' + LSummary);
  Assert.IsTrue(LPortalViews > 0, 'the views through a mirror: ' + LSummary);
  Assert.AreEqual(LPortalViews, LFront.Stats.PortalViews - LViewsBefore, LSummary);
  Assert.IsTrue(LMirrorAxes, 'the entities of the mirrors of cgame are the ones portalgen.c makes');
  // the cases with a view through the mirror are as many as the C gives for them (portal.oa_dm2.live.golden.txt)
  Assert.AreEqual(CASE_VIEWS, LCasesWithView, LSummary);
  // the backend clipped every view through a mirror to the mirror
  Assert.AreEqual(LPortalViews, FGlApi.Count('ClipPlane') - LClipPlanesBefore, 'glClipPlane per view: ' + LSummary);
  // the game is the same at every run (manual clock): the views are the cases that the oracle answered
  LCasesFile := TTestFiles.FindFileUp('Tests\Data\Q3Render\portal.oa_dm2.live.cases.txt');
  Assert.IsTrue(LCasesFile <> '', 'portal.oa_dm2.live.cases.txt must be there');
  LExpected := TStringList.Create;
  try
    for LLine in TFile.ReadAllLines(LCasesFile) do
      if LLine.StartsWith('view ') then
        LExpected.Add(LLine);
    Assert.AreEqual(LExpected.Count, FCases.Count, LSummary);
    for LIndex := 0 to LExpected.Count - 1 do
      Assert.AreEqual(LExpected[LIndex], FCases[LIndex], Format('case %d', [LIndex]));
  finally
    LExpected.Free;
  end;
  Assert.IsFalse(FClientOutput.ToString.Contains('Com_Error'), Both);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3NetPortal);

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the views through a   }
{  portal or a mirror against the real C                                       }
{                                                                              }
{  Tests\Data\Q3Render\portal.<map>.golden.txt is the output of the REAL       }
{  tr_main.c (R_SortDrawSurfs, R_MirrorViewBySurface, SurfIsOffscreen,         }
{  R_GetPortalOrientations), tr_world.c and tr_bsp.c of Quake III              }
{  (Tools\Verifica\254\build-portal.sh, bcc32c, x87 at 24 bits) for the cases  }
{  of portal.<map>.cases.txt, on maps/oa_dm1.bsp (a mirror) and maps/oa_dm3.bsp }
{  (two portals with a swinging camera) of OpenArena 0.8.8, and on the frames  }
{  of maps/oa_dm2.bsp in which the client of Tests.Quake3.NetPortal had the    }
{  entity of a mirror (portal.oa_dm2.live.cases.txt): one block per           }
{  R_AddDrawSurfCmd, the view through the portal first. The test runs the same }
{  cases through TQ3FrontEnd with the shader table of portalgen.c. Ignored     }
{  when OpenArena is not there                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.PortalParity;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Q3Render')]
  [Category('OpenArena')]
  TTestQ3PortalParity = class
  strict private
    procedure CheckMap(const AMap, ACases: string; AExpectedPortalViews: Integer);
  public
    [Test]
    procedure LoSpecchioDiOaDm1DovrebbeDareLeVisteDelC;
    [Test]
    procedure IPortaliConLaCameraDiOaDm3DovrebberoDareLeVisteDelC;
    [Test]
    procedure GliSpecchiVistiDalClientInOaDm2DovrebberoDareLeVisteDelC;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Collision.Q3.Types,
  DelphiDoom.Decl.Q3Shader.Types, DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Scene.Types,
  DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Factory, DelphiDoom.Q3Render.Scene.FrontEnd,
  DelphiDoom.Q3Render.View.Portal, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.Q3Render.Support;

type
  /// <summary>
  ///   The shaders of portalgen.c: shader k of the file (the first with its name; table index k + 1) has cullType
  ///   k mod 3, sort SS_OPAQUE and the sorted index P + (k * 3) mod 8 + 1; the portal shader p of the spec has
  ///   cullType 0, sort SS_PORTAL, its range and the sorted index 1 + p
  /// </summary>
  TPortalFakeShaders = class(TInterfacedObject, IQ3ShaderTable)
  strict private
    FNames: TArray<AnsiString>;
    FPortalNames: TArray<AnsiString>;
    FPortalRanges: TArray<Single>;
    FLightmaps: Integer;
    function PortalIndex(const AName: AnsiString): Integer;
    function PortalEntry(APortal: Integer): TQ3ShaderEntry;
  public
    constructor Create(const ANames, APortalNames: TArray<AnsiString>; const APortalRanges: TArray<Single>);
    function FindShader(const AName: AnsiString; ALightmapIndex: Integer; AMipRawImage: Boolean = True): Integer;
    function GetEntry(AIndex: Integer): TQ3ShaderEntry;
    function SortedIndexOf(AIndex: Integer): Integer;
    function GetSortedEntry(ASortedIndex: Integer): TQ3ShaderEntry;
    function GetSortedShader(ASortedIndex: Integer): Integer;
    function Count: Integer;
    procedure SetLightmapCount(ACount: Integer);
    function GetLightmapCount: Integer;
  end;

constructor TPortalFakeShaders.Create(const ANames, APortalNames: TArray<AnsiString>;
  const APortalRanges: TArray<Single>);
begin
  inherited Create;
  FNames := ANames;
  FPortalNames := APortalNames;
  FPortalRanges := APortalRanges;
end;

function TPortalFakeShaders.PortalIndex(const AName: AnsiString): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FPortalNames) do
    if FPortalNames[LIndex] = AName then
      Exit(LIndex);
  Result := -1;
end;

function TPortalFakeShaders.PortalEntry(APortal: Integer): TQ3ShaderEntry;
begin
  Result := Default(TQ3ShaderEntry);
  Result.Name := FPortalNames[APortal];
  Result.Data.Sort := SS_PORTAL;
  Result.Data.CullType := ctFrontSided;
  Result.Data.PortalRange := FPortalRanges[APortal];
  Result.SortedIndex := 1 + APortal;
end;

function TPortalFakeShaders.FindShader(const AName: AnsiString; ALightmapIndex: Integer;
  AMipRawImage: Boolean): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FNames) do
    if FNames[LIndex] = AName then
      Exit(LIndex + 1);
  Result := 0;
end;

function TPortalFakeShaders.GetEntry(AIndex: Integer): TQ3ShaderEntry;
var
  LPortal: Integer;
begin
  Result := Default(TQ3ShaderEntry);
  Result.Data.Sort := SS_OPAQUE;
  if (AIndex < 1) or (AIndex > Length(FNames)) then
    Exit;
  LPortal := PortalIndex(FNames[AIndex - 1]);
  if LPortal >= 0 then
    Exit(PortalEntry(LPortal));
  Result.Name := FNames[AIndex - 1];
  Result.Data.CullType := TQ3CullType((AIndex - 1) mod 3);
  Result.SortedIndex := Length(FPortalNames) + ((AIndex - 1) * 3) mod 8 + 1;
end;

function TPortalFakeShaders.SortedIndexOf(AIndex: Integer): Integer;
begin
  Result := GetEntry(AIndex).SortedIndex;
end;

function TPortalFakeShaders.GetSortedEntry(ASortedIndex: Integer): TQ3ShaderEntry;
begin
  if (ASortedIndex >= 1) and (ASortedIndex <= Length(FPortalNames)) then
    Exit(PortalEntry(ASortedIndex - 1));
  Result := GetEntry(0);
end;

function TPortalFakeShaders.GetSortedShader(ASortedIndex: Integer): Integer;
begin
  Result := 0;
end;

function TPortalFakeShaders.Count: Integer;
begin
  Result := Length(FNames) + 1;
end;

procedure TPortalFakeShaders.SetLightmapCount(ACount: Integer);
begin
  FLightmaps := ACount;
end;

function TPortalFakeShaders.GetLightmapCount: Integer;
begin
  Result := FLightmaps;
end;

function Bits(const AValue: Single): string;
var
  LCopy: Single;
begin
  LCopy := AValue;
  Result := LowerCase(IntToHex(PCardinal(@LCopy)^, 8));
end;

function Numbers(const AValues: array of Single): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to High(AValues) do
    Result := Result + ' ' + Bits(AValues[LIndex]);
end;

/// <summary>The words of a case, read in order</summary>
type
  TCaseReader = record
    Words: TArray<string>;
    Position: Integer;
    function NextFloat: Single;
    function NextInteger: Integer;
  end;

function TCaseReader.NextFloat: Single;
var
  LBits: Cardinal;
begin
  LBits := Cardinal(StrToInt64('$' + Words[Position]));
  Inc(Position);
  Result := PSingle(@LBits)^;
end;

function TCaseReader.NextInteger: Integer;
begin
  Result := StrToInt(Words[Position]);
  Inc(Position);
end;

procedure WriteView(const AView: TQ3FrontViewParms; const ASurfaces: TArray<TQ3DrawSurf>; ALines: TStrings);
var
  LIndex: Integer;
  LClip: TQ3PortalClipPlane;
begin
  ALines.Add(Format('cmd %d %d', [Ord(AView.IsPortal), Ord(AView.IsMirror)]));
  ALines.Add('or' + Numbers([AView.Orientation.Origin[0], AView.Orientation.Origin[1], AView.Orientation.Origin[2],
    AView.Orientation.Axis[0][0], AView.Orientation.Axis[0][1], AView.Orientation.Axis[0][2],
    AView.Orientation.Axis[1][0], AView.Orientation.Axis[1][1], AView.Orientation.Axis[1][2],
    AView.Orientation.Axis[2][0], AView.Orientation.Axis[2][1], AView.Orientation.Axis[2][2]]));
  ALines.Add('pvs' + Numbers([AView.PvsOrigin[0], AView.PvsOrigin[1], AView.PvsOrigin[2]]));
  ALines.Add('plane' + Numbers([AView.PortalPlane.Normal[0], AView.PortalPlane.Normal[1], AView.PortalPlane.Normal[2],
    AView.PortalPlane.Dist]));
  LClip := TQ3PortalView.ClipPlane(AView);
  ALines.Add('clip' + Numbers([LClip[0], LClip[1], LClip[2], LClip[3]]));
  for LIndex := 0 to 3 do
    ALines.Add(Format('frustum %d', [LIndex]) + Numbers([AView.Frustum[LIndex].Normal[0],
      AView.Frustum[LIndex].Normal[1], AView.Frustum[LIndex].Normal[2], AView.Frustum[LIndex].Dist]));
  ALines.Add('proj' + Numbers(AView.ProjectionMatrix));
  ALines.Add('zfar' + Numbers([AView.ZFar]));
  ALines.Add('visbounds' + Numbers([AView.VisBounds[0][0], AView.VisBounds[0][1], AView.VisBounds[0][2],
    AView.VisBounds[1][0], AView.VisBounds[1][1], AView.VisBounds[1][2]]));
  ALines.Add(Format('count %d', [Length(ASurfaces)]));
  for LIndex := 0 to High(ASurfaces) do
    ALines.Add(Format('d %s %d', [LowerCase(IntToHex(ASurfaces[LIndex].Sort, 8)), ASurfaces[LIndex].Surface.Index]));
end;

/// <summary>One case: a front end with the cvars of the case, the refdef and the portal entities</summary>
function RunCase(const AWorld: IQ3RenderWorld; const AShaders: IQ3ShaderTable; const AModels: IQ3ModelRegistry;
  const ALine: string; ALines: TStrings): Integer;
var
  LReader: TCaseReader;
  LRefDef: TQ3RefDef;
  LEntity: TQ3RefEntity;
  LSettings: TQ3RenderSettings;
  LFront: TQ3FrontEnd;
  LIdentity: TQ3HandleMapper;
  LAxis, LComponent, LEntities, LIndex: Integer;
  LLines: TStrings;
begin
  LReader.Words := ALine.Split([' ']);
  LReader.Position := 1;
  LRefDef := Default(TQ3RefDef);
  for LComponent := 0 to 2 do
    LRefDef.ViewOrigin[LComponent] := LReader.NextFloat;
  for LAxis := 0 to 2 do
    for LComponent := 0 to 2 do
      LRefDef.ViewAxis[LAxis][LComponent] := LReader.NextFloat;
  LRefDef.FovX := LReader.NextFloat;
  LRefDef.FovY := LReader.NextFloat;
  LRefDef.Width := LReader.NextInteger;
  LRefDef.Height := LReader.NextInteger;
  LRefDef.Time := LReader.NextInteger;
  LSettings := TQ3RenderSettings.Defaults;
  LSettings.NoPortals := LReader.NextInteger <> 0;
  LSettings.PortalOnly := LReader.NextInteger <> 0;
  LSettings.FastSky := LReader.NextInteger <> 0;
  LEntities := LReader.NextInteger;
  LIdentity :=
    function(AHandle: Integer): Integer
    begin
      Result := AHandle;
    end;
  LLines := ALines;
  LFront := TQ3FrontEnd.Create(AShaders, AModels, LIdentity, LIdentity, LSettings);
  try
    LFront.SetWorld(AWorld);
    LFront.ClearScene;
    for LIndex := 1 to LEntities do
    begin
      LEntity := Default(TQ3RefEntity);
      LEntity.ReType := RT_PORTALSURFACE;
      for LComponent := 0 to 2 do
        LEntity.Origin[LComponent] := LReader.NextFloat;
      for LComponent := 0 to 2 do
        LEntity.OldOrigin[LComponent] := LReader.NextFloat;
      for LAxis := 0 to 2 do
        for LComponent := 0 to 2 do
          LEntity.Axis[LAxis][LComponent] := LReader.NextFloat;
      LEntity.OldFrame := LReader.NextInteger;
      LEntity.Frame := LReader.NextInteger;
      LEntity.SkinNum := LReader.NextInteger;
      LFront.AddRefEntity(LEntity);
    end;
    LFront.OnDrawSurfs :=
      procedure(const AView: TQ3FrontViewParms; const ARefDef: TQ3RefDef; const ASurfaces: TArray<TQ3DrawSurf>;
        const AEntities: TArray<TQ3RefEntity>; const APolys: TArray<TQ3ScenePoly>;
        const ADlights: TArray<TQ3DynamicLight>)
      begin
        WriteView(AView, ASurfaces, LLines);
      end;
    LFront.RenderScene(LRefDef);
    Result := LFront.Stats.PortalViews;
  finally
    LFront.Free;
  end;
end;

procedure TTestQ3PortalParity.CheckMap(const AMap, ACases: string; AExpectedPortalViews: Integer);
var
  LFolder, LSpecFile, LCasesFile, LGoldenFile: string;
  LFiles: IGameFileSystem;
  LSystem: IQ3RenderSystem;
  LWorld: IQ3RenderWorld;
  LShaders: IQ3ShaderTable;
  LSpec, LCases, LActual, LGolden: TStringList;
  LLine: string;
  LWords: TArray<string>;
  LPortalNames: TArray<AnsiString>;
  LPortalRanges: TArray<Single>;
  LNumber, LViews: Integer;
begin
  LFolder := TTestSupport.OpenArenaFolder;
  LSpecFile := TTestFiles.FindFileUp('Tests\Data\Q3Render\portal.' + AMap + '.spec.txt');
  LCasesFile := TTestFiles.FindFileUp('Tests\Data\Q3Render\portal.' + ACases + '.cases.txt');
  LGoldenFile := TTestFiles.FindFileUp('Tests\Data\Q3Render\portal.' + ACases + '.golden.txt');
  Assert.IsTrue((LSpecFile <> '') and (LCasesFile <> '') and (LGoldenFile <> ''), 'the portal data of ' + AMap);
  LFiles := TTestSupport.OpenArenaFiles(LFolder, 'baseoa');
  LSpec := TStringList.Create;
  LCases := TStringList.Create;
  LActual := TStringList.Create;
  try
    LSpec.LoadFromFile(LSpecFile);
    for LLine in LSpec do
    begin
      LWords := LLine.Split([' ']);
      if (Length(LWords) = 3) and (LWords[0] = 'portalshader') then
      begin
        LPortalNames := LPortalNames + [AnsiString(LWords[1])];
        LPortalRanges := LPortalRanges + [Single(StrToFloat(LWords[2], TFormatSettings.Invariant))];
      end;
    end;
    LSystem := TQ3RenderFactory.CreateSystem(LFiles);
    LWorld := LSystem.WorldLoader.Load(AnsiString('maps/' + AMap + '.bsp'));
    Assert.IsTrue(Assigned(LWorld), AMap + ' must load');
    LShaders := TPortalFakeShaders.Create(LWorld.ShaderNames, LPortalNames, LPortalRanges);
    LCases.LoadFromFile(LCasesFile);
    LNumber := 0;
    LViews := 0;
    for LLine in LCases do
      if LLine.StartsWith('view ') then
      begin
        LActual.Add(Format('case %d', [LNumber]));
        Inc(LViews, RunCase(LWorld, LShaders, LSystem.Models, LLine, LActual));
        Inc(LNumber);
      end;
    if GetEnvironmentVariable('DELPHIDOOM_Q3RENDER_PORTAL_OUT') <> '' then
      LActual.SaveToFile(GetEnvironmentVariable('DELPHIDOOM_Q3RENDER_PORTAL_OUT') + '.' + ACases);
    LGolden := TTestFiles.Lines(LGoldenFile);
    try
      TTestGolden.AssertSameLines(LGolden, LActual);
    finally
      LGolden.Free;
    end;
    Assert.AreEqual(AExpectedPortalViews, LViews, 'the views through a portal of ' + AMap);
  finally
    LSpec.Free;
    LCases.Free;
    LActual.Free;
    LFiles.Shutdown;
  end;
end;

procedure TTestQ3PortalParity.LoSpecchioDiOaDm1DovrebbeDareLeVisteDelC;
begin
  CheckMap('oa_dm1', 'oa_dm1', 10);
end;

procedure TTestQ3PortalParity.IPortaliConLaCameraDiOaDm3DovrebberoDareLeVisteDelC;
begin
  CheckMap('oa_dm3', 'oa_dm3', 14);
end;

// 100 scenes of the client of TTestQ3NetPortal (Tests.Quake3) with the entities of the mirrors that cgame of
// OpenArena made: 17 of them have a view through a mirror for the client, and for the C the same 17
procedure TTestQ3PortalParity.GliSpecchiVistiDalClientInOaDm2DovrebberoDareLeVisteDelC;
begin
  CheckMap('oa_dm2', 'oa_dm2.live', 17);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3PortalParity);

end.

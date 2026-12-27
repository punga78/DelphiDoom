{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the flow of the lights through the portals            }
{                                                                              }
{  Parity with the real R_CreateLightRefs, FlowLightThroughPortals and         }
{  FloodLightThroughArea_r of Doom 3 on the portals and nodes read by the real }
{  ParseInterAreaPortals and ParseNodes, compiled with bcc32c by               }
{  Tools\Verifica\255\Build-Harness-Light.ps1 (Tests\Data\D3Render\lightflow).}
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.LightFlowParity;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Classes, DUnitX.TestFramework;

type
  /// <summary>
  ///   Every scenario of Tests\Data\D3Render\lightflow\scenarios run by the render world gives the lines the real
  ///   C++ wrote in the golden: for every light its area references in the order of AddLightRefToArea (an area
  ///   reached through two chains of portals twice) and the area of its origin. Integers only: equal.
  ///   <para><c>RunScenario</c> is also used by the test of mars_city1, which writes its scenario outside the
  ///   repository.</para>
  /// </summary>
  [TestFixture]
  [Category('D3Render')]
  TTestD3RenderLightFlowParity = class
  public
    /// <summary>
    ///   The lines LIGHT, REF and AREA of a scenario with <c>light</c> blocks over the .proc it names (relative to
    ///   the scenario, or absolute)
    /// </summary>
    class procedure RunScenario(const AFileName: string; const ALines: TStrings); static;
    /// <summary>Compares the golden lines with the actual ones; the message names the first difference</summary>
    class procedure CompareLines(const AGolden, AActual: TStrings); static;
    [Test]
    [TestCase('quattro stanze ad anello', 'ring')]
    procedure DovrebbeDareLeRigheDelCpp(const AName: string);
    [Test]
    procedure DovrebbeDareDueRiferimentiAllAreaRaggiuntaDaDueParti;
    [Test]
    procedure DovrebbeSpingereNellAlberoSenzaIlFlusso;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Render.Settings.Intf,
  DelphiDoom.D3Render.Factory, DelphiDoom.D3Render.SurfaceModel, DelphiDoom.Tests.IdLib.Fakes,
  DelphiDoom.Tests.D3Render.FakeMaterials;

const
  DATA_PATH = '..\..\..\..\Tests\Data\D3Render\lightflow';
  SMapName = 'maps/flow';
  SProcName = 'maps/flow.proc';
  SNoShadowsMaterial = 'noshadows';
  SBadLine = 'riga sconosciuta: %s';
  SNoProc = 'scenario senza proc';
  SMissingLine = 'riga %d mancante: %s';
  SDifferentLine = 'riga %d%satteso: %s%sottenuto: %s';
  SLineCount = 'numero di righe';

type
  TFlowLight = record
    Parms: TD3RenderLightParms;
    Prelight: Boolean;
    Casts: Boolean;
  end;

function DataFolder: string;
begin
  Result := TPath.GetFullPath(TPath.Combine(TPath.GetDirectoryName(ParamStr(0)), DATA_PATH));
end;

function Num(const AText: string): Single;
begin
  Result := StrToFloat(AText, TFormatSettings.Invariant);
end;

function Vec(const AParts: TArray<string>; const AFirst: Integer): TIdVec3;
begin
  Result := TIdVec3.Create(Num(AParts[AFirst]), Num(AParts[AFirst + 1]), Num(AParts[AFirst + 2]));
end;

function NewLight: TFlowLight;
begin
  Result := Default(TFlowLight);
  Result.Parms.Axis := TIdMat3.Identity;
  Result.Casts := True;
end;

procedure ReadLightLine(var ALight: TFlowLight; const AParts: TArray<string>; const ALine: string);
var
  LKey: string;
begin
  LKey := AParts[0];
  if LKey = 'point' then
    ALight.Parms.PointLight := AParts[1] <> '0'
  else if LKey = 'parallel' then
    ALight.Parms.Parallel := AParts[1] <> '0'
  else if LKey = 'prelight' then
    ALight.Prelight := AParts[1] <> '0'
  else if LKey = 'casts' then
    ALight.Casts := AParts[1] <> '0'
  else if LKey = 'axis' then
    ALight.Parms.Axis := TIdMat3.Create(Num(AParts[1]), Num(AParts[2]), Num(AParts[3]), Num(AParts[4]),
      Num(AParts[5]), Num(AParts[6]), Num(AParts[7]), Num(AParts[8]), Num(AParts[9]))
  else if LKey = 'origin' then
    ALight.Parms.Origin := Vec(AParts, 1)
  else if LKey = 'radius' then
    ALight.Parms.LightRadius := Vec(AParts, 1)
  else if LKey = 'center' then
    ALight.Parms.LightCenter := Vec(AParts, 1)
  else if LKey = 'target' then
    ALight.Parms.Target := Vec(AParts, 1)
  else if LKey = 'right' then
    ALight.Parms.Right := Vec(AParts, 1)
  else if LKey = 'up' then
    ALight.Parms.Up := Vec(AParts, 1)
  else if LKey = 'start' then
    ALight.Parms.Start := Vec(AParts, 1)
  else if LKey = 'end' then
    ALight.Parms.EndPoint := Vec(AParts, 1)
  else
    raise Exception.CreateFmt(SBadLine, [ALine]);
end;

function ReadAnsi(const AFileName: string): AnsiString;
var
  LBytes: TBytes;
begin
  LBytes := TFile.ReadAllBytes(AFileName);
  SetString(Result, PAnsiChar(PByte(LBytes)), Length(LBytes));
end;

{ TTestD3RenderLightFlowParity }

class procedure TTestD3RenderLightFlowParity.RunScenario(const AFileName: string; const ALines: TStrings);
var
  LText: TStringList;
  LLine, LProcFile: string;
  LParts: TArray<string>;
  LLights: TList<TFlowLight>;
  LLight: TFlowLight;
  LFilesObject: TIdLibMemoryFileSystem;
  LFiles: IIdLibFileSystem;
  LMaterialsObject: TD3FakeMaterials;
  LMaterials: ID3RenderMaterials;
  LInfo: TD3MaterialInfo;
  LWorld: ID3RenderWorld;
  LPrelight: ID3RenderModel;
  LIndex, LHandle, LArea: Integer;
begin
  LText := TStringList.Create;
  LLights := TList<TFlowLight>.Create;
  try
    LText.LoadFromFile(AFileName);
    LProcFile := '';
    LLight := NewLight;
    for LLine in LText do
    begin
      if (Trim(LLine) = '') or LLine.StartsWith('#') then
        Continue;
      LParts := Trim(LLine).Split([' '], TStringSplitOptions.ExcludeEmpty);
      if LParts[0] = 'proc' then
      begin
        LProcFile := Trim(Copy(Trim(LLine), 6, MaxInt));
        if not TPath.IsPathRooted(LProcFile) then
          LProcFile := TPath.Combine(TPath.GetDirectoryName(AFileName), LProcFile);
      end
      else if LParts[0] = 'light' then
      begin
        LLights.Add(LLight);
        LLight := NewLight;
      end
      else
      begin
        // the parameters of the light started by the last 'light' line
        if LLights.Count = 0 then
          raise Exception.CreateFmt(SBadLine, [LLine]);
        LLight := LLights.Last;
        ReadLightLine(LLight, LParts, LLine);
        LLights[LLights.Count - 1] := LLight;
        LLight := NewLight;
      end;
    end;
    if LProcFile = '' then
      raise Exception.Create(SNoProc);

    LFilesObject := TIdLibMemoryFileSystem.Create;
    LFiles := LFilesObject;
    LFilesObject.SetFile(SProcName, ReadAnsi(LProcFile));
    LMaterialsObject := TD3FakeMaterials.Create;
    LMaterials := LMaterialsObject;
    LInfo := TD3FakeMaterials.Info(SNoShadowsMaterial, 0, TD3MaterialCoverage.Opaque);
    LInfo.LightCastsShadows := False;
    LMaterialsObject.SetMaterial(LInfo);
    LWorld := TD3RenderFactory.CreateWorld(LFiles, nil, LMaterials);
    Assert.IsTrue(LWorld.InitFromMap(SMapName));
    LPrelight := TD3SurfaceModel.Create('_prelight_flow', nil);

    for LIndex := 0 to LLights.Count - 1 do
    begin
      LLight := LLights[LIndex];
      if LLight.Prelight then
        LLight.Parms.PrelightModel := LPrelight;
      if not LLight.Casts then
        LLight.Parms.Shader := SNoShadowsMaterial;
      LHandle := LWorld.Defs.AddLightDef(LLight.Parms);
      ALines.Add(Format('LIGHT %d', [LIndex]));
      for LArea in LWorld.Defs.LightAreas(LHandle) do
        ALines.Add(Format('REF %d', [LArea]));
      ALines.Add(Format('AREA %d', [LWorld.Defs.LightArea(LHandle)]));
    end;
  finally
    LLights.Free;
    LText.Free;
  end;
end;

class procedure TTestD3RenderLightFlowParity.CompareLines(const AGolden, AActual: TStrings);
var
  LIndex: Integer;
begin
  for LIndex := 0 to AGolden.Count - 1 do
  begin
    Assert.IsTrue(LIndex < AActual.Count, Format(SMissingLine, [LIndex + 1, AGolden[LIndex]]));
    Assert.AreEqual(AGolden[LIndex], AActual[LIndex], Format(SDifferentLine, [LIndex + 1, sLineBreak,
      AGolden[LIndex], sLineBreak, AActual[LIndex]]));
  end;
  Assert.AreEqual(AGolden.Count, AActual.Count, SLineCount);
end;

procedure TTestD3RenderLightFlowParity.DovrebbeDareLeRigheDelCpp(const AName: string);
var
  LGolden, LActual: TStringList;
begin
  LGolden := TStringList.Create;
  LActual := TStringList.Create;
  try
    LGolden.LoadFromFile(TPath.Combine(DataFolder, 'golden\' + AName + '.golden.txt'));
    RunScenario(TPath.Combine(DataFolder, 'scenarios\' + AName + '.scn'), LActual);
    CompareLines(LGolden, LActual);
  finally
    LActual.Free;
    LGolden.Free;
  end;
end;

procedure TTestD3RenderLightFlowParity.DovrebbeDareDueRiferimentiAllAreaRaggiuntaDaDueParti;
var
  LLines: TStringList;
  LFirst, LLast: Integer;
  LRefs: string;
  LIndex: Integer;
begin
  // the first light of the ring: from area 0 through area 3 into area 2, then through area 1 into area 2 again
  // (the portals of an area are in the inverse order of the file), as worked out by hand from the source
  LLines := TStringList.Create;
  try
    RunScenario(TPath.Combine(DataFolder, 'scenarios\ring.scn'), LLines);
    LFirst := LLines.IndexOf('LIGHT 0');
    LLast := LLines.IndexOf('LIGHT 1');
    LRefs := '';
    for LIndex := LFirst + 1 to LLast - 2 do
      LRefs := LRefs + Copy(LLines[LIndex], 5, MaxInt) + ' ';
    Assert.AreEqual('0 3 2 1 2 ', LRefs);
    Assert.AreEqual('AREA 0', LLines[LLast - 1]);
  finally
    LLines.Free;
  end;
end;

procedure TTestD3RenderLightFlowParity.DovrebbeSpingereNellAlberoSenzaIlFlusso;
var
  LFilesObject: TIdLibMemoryFileSystem;
  LFiles: IIdLibFileSystem;
  LWorld: ID3RenderWorld;
  LSettings: ID3RenderSettings;
  LParms: TD3RenderLightParms;
  LFlow, LPush: TArray<Integer>;
begin
  // r_useLightPortalFlow 0: the prelight light of the ring is pushed down the tree like any other (four areas, once)
  LFilesObject := TIdLibMemoryFileSystem.Create;
  LFiles := LFilesObject;
  LFilesObject.SetFile(SProcName, ReadAnsi(TPath.Combine(DataFolder, 'scenarios\ring.proc')));
  LWorld := TD3RenderFactory.CreateWorld(LFiles, nil);
  Assert.IsTrue(LWorld.InitFromMap(SMapName));
  Assert.IsTrue(Supports(LWorld, ID3RenderSettings, LSettings));
  Assert.IsTrue(LSettings.UseLightPortalFlow);
  LParms := Default(TD3RenderLightParms);
  LParms.Axis := TIdMat3.Identity;
  LParms.PointLight := True;
  LParms.Origin := TIdVec3.Create(64, 64, 48);
  LParms.LightRadius := TIdVec3.Create(400, 400, 400);
  LParms.PrelightModel := TD3SurfaceModel.Create('_prelight_flow', nil);
  LFlow := LWorld.Defs.LightAreas(LWorld.Defs.AddLightDef(LParms));
  LSettings.SetUseLightPortalFlow(False);
  LPush := LWorld.Defs.LightAreas(LWorld.Defs.AddLightDef(LParms));
  Assert.AreEqual(5, Integer(Length(LFlow)));
  Assert.AreEqual(4, Integer(Length(LPush)));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderLightFlowParity);

end.

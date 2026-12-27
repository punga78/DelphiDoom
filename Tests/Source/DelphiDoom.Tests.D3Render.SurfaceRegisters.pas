{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the registers of the surfaces and lights of a view     }
{                                                                              }
{  The frontend side (which parameters, time and globals every surface is      }
{  evaluated with, the reference shader) on the sample rooms with a recording  }
{  material; the material side (TD3DeclMaterial) on materials of the           }
{  declaration manager. Expected values worked out by hand from R_AddDrawSurf, }
{  R_LinkLightSurf and R_AddLightSurfaces: the evaluation itself is the one   }
{  of IdTech4\Decl, which has its parity on the real Material.cpp.             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.SurfaceRegisters;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Decl.Intf, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Material.Intf, DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.MaterialRegisters.Intf;

type
  /// <summary>
  ///   A material whose registers are what it was evaluated with: the time, the four first parameters and the first
  ///   global. As a reference shader it gives 42 as the parameter 0
  /// </summary>
  TD3RecordingRegisterMaterial = class(TInterfacedObject, ID3RenderMaterial, ID3RenderMaterialRegisters)
  strict private
    FInfo: TD3MaterialInfo;
  public
    /// <summary>A plain opaque material with that name</summary>
    constructor Create(const AName: AnsiString);
    /// <inheritdoc/>
    function Info: TD3MaterialInfo;
    /// <inheritdoc/>
    function AddsLight(const AShaderParms: TD3ShaderParms; const ATime: Single): Boolean;
    /// <inheritdoc/>
    function EvaluateRegisters(const AShaderParms: TD3ShaderParms; const AGlobalParms: TD3GlobalShaderParms;
      const ATime: Single): TArray<Single>;
    /// <inheritdoc/>
    function ReferenceShaderParms(const AShaderParms: TD3ShaderParms; const AGlobalParms: TD3GlobalShaderParms;
      const ATime: Single): TD3ShaderParms;
    /// <inheritdoc/>
    function EvaluateLightRegisters(const AShaderParms: TD3ShaderParms; const AGlobalParms: TD3GlobalShaderParms;
      const ATime: Single; out ARegisters: TArray<Single>): Boolean;
  end;

  /// <summary>Every name is a recording material</summary>
  // stile-ok: S05 i finti stanno con la sola fixture che li usa
  TD3RecordingRegisterMaterials = class(TInterfacedObject, ID3RenderMaterials)
  public
    /// <inheritdoc/>
    function FindMaterial(const AName: AnsiString): ID3RenderMaterial;
  end;

  [TestFixture]
  [Category('D3Render')]
  // stile-ok: S05 i finti stanno con la sola fixture che li usa
  TTestD3RenderSurfaceRegisters = class
  strict private
    function Scene(const AReference: AnsiString): TD3SceneResult;
    function DeclMaterial(const AText, AName: AnsiString; out AManager: IDeclManager): ID3RenderMaterialRegisters;
  public
    [Test]
    procedure OgniSuperficieDovrebbeAvereIRegistriConIParametriDellEntitaEIlTempoDellaVista;
    [Test]
    procedure IlMaterialeDiRiferimentoDovrebbeDareIPrimiParametri;
    [Test]
    procedure IlTempoDellaVistaDovrebbeEssereInSecondiASingolaPrecisione;
    [Test]
    procedure IRegistriDelMaterialeDovrebberoValutareLeEspressioni;
    [Test]
    procedure IlMaterialeDovrebbeLeggereSoloGlobal0Global7DaiDodiciParametri;
    [Test]
    procedure IlRiferimentoDovrebbePrendereIColoriDelPrimoStadio;
    [Test]
    procedure UnaLuceDovrebbeAzzerareIColoriSottoUnMillesimo;
    [Test]
    procedure UnaLuceSpentaNonDovrebbeAggiungereLuce;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Decl.Types, DelphiDoom.Decl.Material.Types,
  DelphiDoom.Decl.Source.Memory, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Material.Intf,
  DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Render.Scenes.Intf, DelphiDoom.D3Render.Factory,
  DelphiDoom.D3Render.FixedMaterial, DelphiDoom.D3Render.ViewSetup, DelphiDoom.Tests.D3Render.Sample;

const
  VIEW_TIME = 1500;
  GLOBAL0 = 7.0;
  CINEMATIC_OFFSET = 2.5;
  REFERENCE_PARM = 42.0;
  TOLERANCE = 1E-6;

{ TD3RecordingRegisterMaterial }

constructor TD3RecordingRegisterMaterial.Create(const AName: AnsiString);
begin
  inherited Create;
  FInfo := TD3FixedMaterial.OpaqueInfo(AName);
end;

function TD3RecordingRegisterMaterial.Info: TD3MaterialInfo;
begin
  Result := FInfo;
end;

function TD3RecordingRegisterMaterial.AddsLight(const AShaderParms: TD3ShaderParms; const ATime: Single): Boolean;
begin
  Result := True;
end;

function TD3RecordingRegisterMaterial.EvaluateRegisters(const AShaderParms: TD3ShaderParms;
  const AGlobalParms: TD3GlobalShaderParms; const ATime: Single): TArray<Single>;
begin
  Result := [ATime, AShaderParms[0], AShaderParms[1], AShaderParms[2], AShaderParms[3], AGlobalParms[0],
    AGlobalParms[D3_SHADERPARM_CINEMATIC_TIME]];
end;

function TD3RecordingRegisterMaterial.ReferenceShaderParms(const AShaderParms: TD3ShaderParms;
  const AGlobalParms: TD3GlobalShaderParms; const ATime: Single): TD3ShaderParms;
begin
  Result := AShaderParms;
  Result[0] := REFERENCE_PARM;
end;

function TD3RecordingRegisterMaterial.EvaluateLightRegisters(const AShaderParms: TD3ShaderParms;
  const AGlobalParms: TD3GlobalShaderParms; const ATime: Single; out ARegisters: TArray<Single>): Boolean;
begin
  ARegisters := EvaluateRegisters(AShaderParms, AGlobalParms, ATime);
  Result := True;
end;

{ TD3RecordingRegisterMaterials }

function TD3RecordingRegisterMaterials.FindMaterial(const AName: AnsiString): ID3RenderMaterial;
begin
  Result := TD3RecordingRegisterMaterial.Create(AName);
end;

{ TTestD3RenderSurfaceRegisters }

function TTestD3RenderSurfaceRegisters.Scene(const AReference: AnsiString): TD3SceneResult;
var
  LWorld: ID3RenderWorld;
  LScenes: ID3RenderScenes;
  LView: TD3RenderView;
  LParms: TD3RenderEntityParms;
  LHandle: Integer;
begin
  LWorld := TD3RenderFactory.CreateWorld(TD3RenderSample.Files, nil, TD3RecordingRegisterMaterials.Create);
  Assert.IsTrue(LWorld.InitFromMap('maps/rooms'));
  Assert.IsTrue(Supports(LWorld, ID3RenderScenes, LScenes));
  // the models of the areas: shader parameters 0..3 at 1
  for LHandle := 0 to LWorld.Defs.NumEntityDefs - 1 do
    if LWorld.Defs.GetRenderEntity(LHandle, LParms) then
    begin
      LParms.ShaderParms[1] := 0.25;
      LParms.ReferenceShader := AReference;
      LWorld.Defs.UpdateEntityDef(LHandle, LParms);
    end;
  LView := TD3RenderSample.View(TIdVec3.Create(64, 64, 32), 0);
  LView.Time := VIEW_TIME;
  LView.ShaderParms[0] := GLOBAL0;
  LView.ShaderParms[D3_SHADERPARM_CINEMATIC_TIME] := CINEMATIC_OFFSET;
  Result := LScenes.RenderScene(LView);
end;

procedure TTestD3RenderSurfaceRegisters.OgniSuperficieDovrebbeAvereIRegistriConIParametriDellEntitaEIlTempoDellaVista;
var
  LScene: TD3SceneResult;
  LSurface: TD3DrawSurf;
begin
  LScene := Scene('');
  Assert.IsTrue(Length(LScene.DrawSurfs) > 0);
  for LSurface in LScene.DrawSurfs do
  begin
    Assert.AreEqual(7, Integer(Length(LSurface.ShaderRegisters)));
    Assert.AreEqual(1.5, Double(LSurface.ShaderRegisters[0]), TOLERANCE, 'time');
    Assert.AreEqual(1.0, Double(LSurface.ShaderRegisters[1]), TOLERANCE, 'parm0');
    Assert.AreEqual(0.25, Double(LSurface.ShaderRegisters[2]), TOLERANCE, 'parm1');
    Assert.AreEqual(GLOBAL0, Double(LSurface.ShaderRegisters[5]), TOLERANCE, 'global0');
    Assert.AreEqual(CINEMATIC_OFFSET, Double(LSurface.ShaderRegisters[6]), TOLERANCE, 'shaderParms[11] of the view');
  end;
end;

procedure TTestD3RenderSurfaceRegisters.IlMaterialeDiRiferimentoDovrebbeDareIPrimiParametri;
var
  LScene: TD3SceneResult;
  LSurface: TD3DrawSurf;
begin
  LScene := Scene('lights/flash');
  Assert.IsTrue(Length(LScene.DrawSurfs) > 0);
  for LSurface in LScene.DrawSurfs do
  begin
    Assert.AreEqual(REFERENCE_PARM, Double(LSurface.ShaderRegisters[1]), TOLERANCE, 'parm0 of the reference');
    Assert.AreEqual(0.25, Double(LSurface.ShaderRegisters[2]), TOLERANCE, 'parm1 kept');
  end;
end;

procedure TTestD3RenderSurfaceRegisters.IlTempoDellaVistaDovrebbeEssereInSecondiASingolaPrecisione;
var
  LView: TD3RenderView;
  LSetup: TD3ViewSetup;
  LTime, LExpected, LActual: Single;
const
  MS_TO_SECONDS: Single = 0.001;
begin
  // floatTime = renderView.time * 0.001f: the float 0.001, not the double
  LView := TD3RenderSample.View(TIdVec3.Create(64, 64, 32), 0);
  LView.Time := 123457;
  LSetup := TD3ViewSetup.Create(LView);
  try
    LTime := 123457;
    LExpected := LTime * MS_TO_SECONDS;
    LActual := LSetup.FloatTime;
    Assert.AreEqual(PCardinal(@LExpected)^, PCardinal(@LActual)^);
  finally
    LSetup.Free;
  end;
end;

function TTestD3RenderSurfaceRegisters.DeclMaterial(const AText, AName: AnsiString;
  out AManager: IDeclManager): ID3RenderMaterialRegisters;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('materials/test.mtr', AText);
  AManager := TDeclFactory.CreateStandardManager(LSource, nil, False);
  AManager.GetRegistry.RegisterDeclFolder('materials', '.mtr', DECL_MATERIAL);
  Assert.IsTrue(Supports(TD3RenderFactory.CreateDeclMaterials(AManager).FindMaterial(AName),
    ID3RenderMaterialRegisters, Result));
end;

function StageColor(const AManager: IDeclManager; const AName: AnsiString; const AStage, AColor: Integer): Integer;
var
  LMaterial: IDeclMaterial;
begin
  Assert.IsTrue(Supports(AManager.FindType(DECL_MATERIAL, AName, False), IDeclMaterial, LMaterial));
  Result := LMaterial.GetStage(AStage).ColorRegisters[AColor];
end;

procedure TTestD3RenderSurfaceRegisters.IRegistriDelMaterialeDovrebberoValutareLeEspressioni;
var
  LManager: IDeclManager;
  LMaterial: ID3RenderMaterialRegisters;
  LParms: TD3ShaderParms;
  LGlobals: TD3GlobalShaderParms;
  LRegisters: TArray<Single>;
begin
  LMaterial := DeclMaterial('textures/pulse { { blend add map _white red parm0 * 2 green time blue global1 } }'#10,
    'textures/pulse', LManager);
  LParms := Default(TD3ShaderParms);
  LParms[0] := 3;
  LGlobals := Default(TD3GlobalShaderParms);
  LGlobals[1] := 0.5;
  LRegisters := LMaterial.EvaluateRegisters(LParms, LGlobals, 2.25);
  Assert.AreEqual(6.0, Double(LRegisters[StageColor(LManager, 'textures/pulse', 0, 0)]), TOLERANCE);
  Assert.AreEqual(2.25, Double(LRegisters[StageColor(LManager, 'textures/pulse', 0, 1)]), TOLERANCE);
  Assert.AreEqual(0.5, Double(LRegisters[StageColor(LManager, 'textures/pulse', 0, 2)]), TOLERANCE);
end;

procedure TTestD3RenderSurfaceRegisters.IlMaterialeDovrebbeLeggereSoloGlobal0Global7DaiDodiciParametri;
var
  LManager: IDeclManager;
  LMaterial: ID3RenderMaterialRegisters;
  LGlobals: TD3GlobalShaderParms;
  LRegisters: TArray<Single>;
begin
  LMaterial := DeclMaterial('textures/g7 { { blend add map _white red global7 green global0 blue parm11 } }'#10,
    'textures/g7', LManager);
  Assert.AreEqual(12, Integer(Length(LGlobals)));
  LGlobals := Default(TD3GlobalShaderParms);
  LGlobals[0] := 1;
  LGlobals[7] := 3;
  // shaderParms[8..11] of the view are not registers: they must not shift or overwrite global0..7
  LGlobals[8] := 8;
  LGlobals[11] := 99;
  LRegisters := LMaterial.EvaluateRegisters(Default(TD3ShaderParms), LGlobals, 0);
  Assert.AreEqual(3.0, Double(LRegisters[StageColor(LManager, 'textures/g7', 0, 0)]), TOLERANCE);
  Assert.AreEqual(1.0, Double(LRegisters[StageColor(LManager, 'textures/g7', 0, 1)]), TOLERANCE);
  Assert.AreEqual(0.0, Double(LRegisters[StageColor(LManager, 'textures/g7', 0, 2)]), TOLERANCE);
end;

procedure TTestD3RenderSurfaceRegisters.IlRiferimentoDovrebbePrendereIColoriDelPrimoStadio;
var
  LManager: IDeclManager;
  LMaterial: ID3RenderMaterialRegisters;
  LParms, LResult: TD3ShaderParms;
begin
  LMaterial := DeclMaterial('lights/flash { { map _white red parm0 * 3 green 0.5 blue parm2 } }'#10,
    'lights/flash', LManager);
  LParms := Default(TD3ShaderParms);
  LParms[0] := 2;
  LParms[2] := 0.75;
  LParms[3] := 9;
  LResult := LMaterial.ReferenceShaderParms(LParms, Default(TD3GlobalShaderParms), 0);
  Assert.AreEqual(6.0, Double(LResult[0]), TOLERANCE);
  Assert.AreEqual(0.5, Double(LResult[1]), TOLERANCE);
  Assert.AreEqual(0.75, Double(LResult[2]), TOLERANCE);
  // the fourth parameter is the one of the entity (only three colours are copied)
  Assert.AreEqual(9.0, Double(LResult[3]), TOLERANCE);
end;

procedure TTestD3RenderSurfaceRegisters.UnaLuceDovrebbeAzzerareIColoriSottoUnMillesimo;
var
  LManager: IDeclManager;
  LMaterial: ID3RenderMaterialRegisters;
  LParms: TD3ShaderParms;
  LRegisters: TArray<Single>;
begin
  LMaterial := DeclMaterial('lights/dim { { map _white red parm0 green parm1 blue parm2 } }'#10, 'lights/dim',
    LManager);
  LParms := Default(TD3ShaderParms);
  LParms[0] := 0.0005;
  LParms[1] := 0.5;
  LParms[2] := 0.002;
  Assert.IsTrue(LMaterial.EvaluateLightRegisters(LParms, Default(TD3GlobalShaderParms), 0, LRegisters));
  Assert.AreEqual(0.0, Double(LRegisters[StageColor(LManager, 'lights/dim', 0, 0)]), 0, 'snapped');
  Assert.AreEqual(0.5, Double(LRegisters[StageColor(LManager, 'lights/dim', 0, 1)]), TOLERANCE);
  Assert.AreEqual(0.002, Double(LRegisters[StageColor(LManager, 'lights/dim', 0, 2)]), TOLERANCE);
end;

procedure TTestD3RenderSurfaceRegisters.UnaLuceSpentaNonDovrebbeAggiungereLuce;
var
  LManager: IDeclManager;
  LMaterial: ID3RenderMaterialRegisters;
  LParms: TD3ShaderParms;
  LRegisters: TArray<Single>;
begin
  LMaterial := DeclMaterial('lights/off { { map _white red parm0 green parm0 blue parm0 } }'#10, 'lights/off',
    LManager);
  LParms := Default(TD3ShaderParms);
  LParms[0] := 0.0001;
  Assert.IsFalse(LMaterial.EvaluateLightRegisters(LParms, Default(TD3GlobalShaderParms), 0, LRegisters));
  Assert.AreEqual(0.0, Double(LRegisters[StageColor(LManager, 'lights/off', 0, 0)]), 0);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3RenderSurfaceRegisters);

end.

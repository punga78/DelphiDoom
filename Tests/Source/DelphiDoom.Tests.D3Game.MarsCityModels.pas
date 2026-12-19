{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the static models and the    }
{  particles of the effects of mars_city1 in the render world (the real data)  }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. After one second of  }
{  game the entities with an .ase or .lwo model have their static model and    }
{  the func_fx that restart (fx/sparks.fx: model "sparks.prt") have their      }
{  particle model, with particles alive in a view from the effect.             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityModels;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.D3Render.ModelResolver.Intf;

type
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCityModels = class
  strict private
    type
      /// <summary>The models of a list read by a resolver and what they have</summary>
      TModelTotals = record
        Models, Defaults, Surfaces, Vertexes, Indexes: Integer;
      end;
  strict private
    class function Base: string; static;
    class function OriginOf(const AEntity: TObject): TIdVec3; static;
    class function StaticResolver(const AFiles: IIdLibFileSystem;
      const AFinder: IDeclFinder): ID3RenderModelResolver; static;
    class function SumModelList(const AResolver: ID3RenderModelResolver): TModelTotals; static;
  public
    /// <summary>
    ///   Every entity with a model of a file is presented with its static model (no default cube) and the effect
    ///   tim_func_fx_14 has its particle model, with particles alive in a view from it
    /// </summary>
    [Test]
    procedure DovrebbePresentareIModelliStaticiELeParticelleDegliEffetti;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Generics.Collections, DelphiDoom.Clock.ManualClock,
  DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter, DelphiDoom.Geometry.Vec3,
  DelphiDoom.Geometry.Mat3, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.ScreenRect, DelphiDoom.D3Render.Defs.Intf, DelphiDoom.D3Render.Scenes.Intf,
  DelphiDoom.D3Render.EntityHandles.Intf, DelphiDoom.D3Render.ParticleModel.Intf,
  DelphiDoom.D3Render.ParticleSurface.Intf, DelphiDoom.D3Render.StaticFileModel.Intf, DelphiDoom.D3Game.Entity,
  DelphiDoom.Doom3.Types, DelphiDoom.Doom3.Engine, DelphiDoom.Doom3.StaticFileModels,
  DelphiDoom.Models.Source.Intf, DelphiDoom.Models.Static.Types, DelphiDoom.Models.Manager.Intf,
  DelphiDoom.Models.Manager.Factory, DelphiDoom.D3Game.ModelFileSource, DelphiDoom.D3Render.ModelSurfaces.Intf,
  DelphiDoom.D3Render.StaticFileFactory, DelphiDoom.Tests.Shared.Files;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SEffect = 'tim_func_fx_14';
  // one second at 16 ms a frame: the effects that restart started at the spawn and play for 2.5 s
  START_FRAMES = 60;
  // the effects of the map that restart (restart 6, 2 and 2)
  RESTARTING_EFFECTS = 3;
  // the particles of an effect are around its origin
  MAX_EFFECT_DISTANCE = 1.0;
  // the list and the totals of DelphiDoom.Tests.Models.StaticDoom3Data (Framework\Formati\Models\CLAUDE.md)
  SModelArea = 'Models\static';
  SModelList = 'mars_city1.models.txt';
  LIST_MODELS = 154;
  LIST_SURFACES = 365;
  LIST_VERTEXES = 40004;
  LIST_INDEXES = 86559;

// a manager without materials (as the parity of the library) or the one of Doom3 -headless
class function TTestD3GameMarsCityModels.StaticResolver(const AFiles: IIdLibFileSystem;
  const AFinder: IDeclFinder): ID3RenderModelResolver;
var
  LSource: IModelFileSource;
  LManager: IRenderModelManager;
begin
  if Assigned(AFinder) then
    Exit(TD3StaticFileModels.CreateModelResolver(AFiles, AFinder, nil));
  LSource := TD3ModelFileSource.Create(AFiles);
  LManager := TRenderModelManagerFactory.CreateManager(LSource,
    TRenderModelManagerFactory.CreateStandardLoaders(LSource, TStaticLoadOptions.Default, nil, nil, nil), nil);
  LManager.Init;
  Result := TD3StaticFileFactory.CreateModelResolver(LManager, nil);
end;

class function TTestD3GameMarsCityModels.SumModelList(const AResolver: ID3RenderModelResolver): TModelTotals;
var
  LNames: TStringList;
  LName: string;
  LModel: ID3RenderModel;
  LStatic: ID3StaticFileModel;
  LSurfaces: ID3RenderModelSurfaces;
begin
  Result := Default(TModelTotals);
  LNames := TTestFiles.Lines(TTestFiles.DataFile(SModelArea, SModelList));
  try
    for LName in LNames do
    begin
      if LName.Trim = '' then
        Continue;
      LModel := AResolver.FindModel(AnsiString(LName.Trim));
      if not Supports(LModel, ID3StaticFileModel, LStatic) or not Supports(LModel, ID3RenderModelSurfaces,
        LSurfaces) then
        Continue;
      Inc(Result.Models);
      if LStatic.IsDefaultModel then
        Inc(Result.Defaults);
      Inc(Result.Surfaces, LSurfaces.NumSurfaces);
      Inc(Result.Vertexes, LStatic.NumVertexes);
      Inc(Result.Indexes, LStatic.NumIndexes);
    end;
  finally
    LNames.Free;
  end;
end;

class function TTestD3GameMarsCityModels.Base: string;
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
    if TFile.Exists(TPath.Combine(LCurrent, 'Reference\_dati\doom3\' + SPak)) then
      Exit(TPath.Combine(LCurrent, 'Reference\_dati\doom3'));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

// the physics is an interface: read in a function of its own, the reference goes before the engine frees the entity
class function TTestD3GameMarsCityModels.OriginOf(const AEntity: TObject): TIdVec3;
begin
  Result := TD3Entity(AEntity).GetPhysics.GetOrigin;
end;

procedure TTestD3GameMarsCityModels.DovrebbePresentareIModelliStaticiELeParticelleDegliEffetti;
var
  LBase, LSave: string;
  LOutput: TStringBuilder;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
  LIndex, LHandle, LStaticEntities, LDefaultModels, LEffectHandle, LSurfaces, LParticles: Integer;
  LDefs: ID3RenderDefs;
  LHandles: ID3RenderEntityHandles;
  LScenes: ID3RenderScenes;
  LParms: TD3RenderEntityParms;
  LStatic: ID3StaticFileModel;
  LModels: TList<Pointer>;
  LEffect: TD3Entity;
  LOrigin: TIdVec3;
  LView: TD3RenderView;
  LScene: TD3SceneResult;
  LSurface: TD3DrawSurf;
  LParticleSurface: ID3ParticleSurface;
  LTotals: TModelTotals;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255models' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  LOutput := TStringBuilder.Create;
  LModels := TList<Pointer>.Create;
  try
    LEnvironment := Default(TD3EngineEnvironment);
    LEnvironment.Clock := TManualClock.Create;
    LEnvironment.Disk := TGameDisk.Create;
    LEnvironment.DiskWriter := TGameDiskWriter.Create;
    LEnvironment.Output :=
      procedure(const AText: string)
      begin
        LOutput.Append(AText);
      end;
    LEnvironment.BasePath := LBase;
    LEnvironment.SavePath := LSave;
    LEngine := TD3Engine.Create(LEnvironment);
    try
      LEngine.Init(['+set', 'fs_basepath', AnsiString(LBase), '+set', 'fs_savepath', AnsiString(LSave), '+map', SMap]);
      for LIndex := 1 to START_FRAMES do
        LEngine.RunFrame;
      Assert.IsNotNull(LEngine.Game, LOutput.ToString);
      LDefs := LEngine.Game.Game.RenderWorld.Defs;
      Assert.IsTrue(Supports(LEngine.Game.Game.RenderWorld, ID3RenderEntityHandles, LHandles));
      Assert.IsTrue(Supports(LEngine.Game.Game.RenderWorld, ID3RenderScenes, LScenes));

      // the static models of the files
      LStaticEntities := 0;
      LDefaultModels := 0;
      for LHandle := 0 to LDefs.NumEntityDefs - 1 do
        if LHandles.IsEntityDef(LHandle) and LDefs.GetRenderEntity(LHandle, LParms) and
          Supports(LParms.Model, ID3StaticFileModel, LStatic) then
        begin
          Inc(LStaticEntities);
          if not LModels.Contains(Pointer(LStatic)) then
          begin
            LModels.Add(Pointer(LStatic));
            if LStatic.IsDefaultModel then
              Inc(LDefaultModels);
          end;
        end;
      LStatic := nil;
      System.Writeln(Format('mars_city1: %d entities with a static model of a file, %d distinct models, ' +
        '%d default cubes', [LStaticEntities, LModels.Count, LDefaultModels]));
      Assert.IsTrue(LStaticEntities > 0, 'static models');
      Assert.AreEqual(0, LDefaultModels, 'default cubes');
      Assert.AreEqual(0, LEngine.Game.Presenter.Stats.OtherModels, 'models without a render model');

      // the 154 models that the entities of the map name, through the resolver over a manager without materials: the
      // totals of the parity of Framework\Formati\Models (no back sides)
      LTotals := SumModelList(StaticResolver(LEngine.Files, nil));
      System.Writeln(Format('mars_city1, the model list without materials: %d models (%d default), %d surfaces, ' +
        '%d vertexes, %d indexes', [LTotals.Models, LTotals.Defaults, LTotals.Surfaces, LTotals.Vertexes,
        LTotals.Indexes]));
      Assert.AreEqual(LIST_MODELS, LTotals.Models);
      Assert.AreEqual(0, LTotals.Defaults);
      Assert.AreEqual(LIST_SURFACES, LTotals.Surfaces);
      Assert.AreEqual(LIST_VERTEXES, LTotals.Vertexes);
      Assert.AreEqual(LIST_INDEXES, LTotals.Indexes);
      // the same with the material declarations of the game, as Doom3 -headless: the back sides are added
      LTotals := SumModelList(StaticResolver(LEngine.Files, LEngine.DeclManager));
      System.Writeln(Format('mars_city1, the model list with the materials: %d models (%d default), %d surfaces, ' +
        '%d vertexes, %d indexes', [LTotals.Models, LTotals.Defaults, LTotals.Surfaces, LTotals.Vertexes,
        LTotals.Indexes]));
      Assert.AreEqual(LIST_MODELS, LTotals.Models);
      Assert.IsTrue(LTotals.Surfaces >= LIST_SURFACES);

      // the particles of the effect
      Assert.IsNotNull(LEngine.Game.FxRenderStats);
      Assert.AreEqual(RESTARTING_EFFECTS, LEngine.Game.FxRenderStats.GetAdded, 'definitions of the effects');
      LEffect := LEngine.Game.Game.FindEntity(SEffect);
      Assert.IsNotNull(LEffect, SEffect);
      LOrigin := OriginOf(LEffect);
      LEffectHandle := -1;
      for LHandle := 0 to LDefs.NumEntityDefs - 1 do
        if LHandles.IsEntityDef(LHandle) and LDefs.GetRenderEntity(LHandle, LParms) and
          Supports(LParms.Model, ID3ParticleRenderModel) and
          ((LParms.Origin - TGeoVec3.Make(LOrigin.X, LOrigin.Y, LOrigin.Z)).Length < MAX_EFFECT_DISTANCE) then
          LEffectHandle := LHandle;
      Assert.IsTrue(LEffectHandle >= 0, 'the particle model of the effect');

      // a view from the effect, looking down (the sparks fall)
      LView := Default(TD3RenderView);
      LView.ViewOrigin := TGeoVec3.Make(LOrigin.X, LOrigin.Y, LOrigin.Z);
      LView.InitialViewAreaOrigin := LView.ViewOrigin;
      LView.ViewAxis := TGeoMat3.Make(0, 0, -1, 0, 1, 0, 1, 0, 0);
      LView.FovX := 90;
      LView.FovY := 90;
      LView.Viewport := TD3ScreenRect.Make(0, 0, 639, 479);
      LView.ZNear := D3_DEFAULT_ZNEAR;
      LView.Time := LEngine.Game.Game.GetTime;
      LScene := LScenes.RenderScene(LView);
      LSurfaces := 0;
      LParticles := 0;
      for LSurface in LScene.DrawSurfs do
        if (LSurface.EntityHandle = LEffectHandle) and Supports(LSurface.Ambient, ID3ParticleSurface,
          LParticleSurface) then
        begin
          Inc(LSurfaces);
          Inc(LParticles, LParticleSurface.NumParticles);
        end;
      LParticleSurface := nil;
      System.Writeln(Format('mars_city1: %s has %d particle surfaces in a view from it, %d particles alive',
        [SEffect, LSurfaces, LParticles]));
      Assert.IsTrue(LSurfaces > 0, 'particle surfaces of the effect');
      Assert.IsTrue(LParticles > 0, 'particles alive');
    finally
      LHandles := nil;
      LScenes := nil;
      LDefs := nil;
      LEngine.Free;
    end;
  finally
    LModels.Free;
    LOutput.Free;
    TDirectory.Delete(LSave, True);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityModels);

end.

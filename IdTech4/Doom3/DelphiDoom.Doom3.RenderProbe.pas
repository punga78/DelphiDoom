{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - a probe of the render world           }
{                                                                              }
{  Puts the lights and the models of the entities of the game in the render    }
{  world as idLight::PresentLightDefChange, idEntity::Present and the model     }
{  callback of idAnimatedEntity do (game\Light.cpp, game\Entity.cpp,           }
{  game\AnimatedEntity) and runs the frontend from the eye of the player:     }
{  based on the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software    }
{  LLC, a ZeniMax Media company. This unit is derived from the Doom 3 GPL      }
{  source code and is therefore available under the GNU General Public         }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.RenderProbe;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Core.Intf, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Materials.Intf,
  DelphiDoom.Doom3.RenderProbe.Types;

type
  /// <summary>
  ///   A probe of the render world of the game for the summary of the program, not the Present of the game (which
  ///   is not ported): it adds, once, a definition for every light that is not hidden (renderLight of the entity,
  ///   moved with its physics; the axis of <c>light_rotation</c>, <c>rotation</c> or <c>angle</c>; the prelight
  ///   model <c>_prelight_NAME</c>) and for every entity that is not hidden whose model is a model of the .proc or
  ///   an MD5 model of its modelDef (posed by the frame its animator makes now), at the visual transform of the
  ///   entity, then renders eight views from the eye of the local player and counts. The light material is the one
  ///   named, also when it is not declared (the original then takes the default light). It does not free the
  ///   definitions: the render world goes with the map.
  /// </summary>
  TD3RenderProbe = class
  strict private
    FGame: TD3GameLocal;
    FMaterials: ID3RenderMaterials;
    FLog: IIdLibLog;
    FMd5Handles: TList<Integer>;
    FMd5Models: TDictionary<Pointer, ID3RenderModel>;
    FResult: TD3RenderProbeResult;
    procedure AddLights;
    procedure AddModels;
    procedure RenderViews;
  public
    /// <summary>Over the game (not owned), the materials of the render world, a log for the MD5 models (nil)</summary>
    constructor Create(const AGame: TD3GameLocal; const AMaterials: ID3RenderMaterials; const ALog: IIdLibLog);
    destructor Destroy; override;
    /// <summary>Adds the definitions and renders; without a render world or a player the result is zero</summary>
    function Run: TD3RenderProbeResult;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Scanner.IdDict, DelphiDoom.Models.Anim.Intf, DelphiDoom.Models.Md5.Intf,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Light, DelphiDoom.D3Game.RenderLight,
  DelphiDoom.D3Game.AnimatedEntity, DelphiDoom.D3Render.ScreenRect, DelphiDoom.D3Render.World.Intf,
  DelphiDoom.D3Render.Scenes.Intf, DelphiDoom.D3Render.ModelFactory;

const
  SPrelightPrefix = '_prelight_';
  SIdentity = '1 0 0 0 1 0 0 0 1';
  // pm_normalviewheight of the player
  EYE_HEIGHT = 68;
  NUM_VIEWS = 8;

function ToGeo(const AVector: TIdVec3): TGeoVec3;
begin
  Result := TGeoVec3.Make(AVector.X, AVector.Y, AVector.Z);
end;

function ToGeoAxis(const AMatrix: TIdMat3): TGeoMat3;
begin
  Result := TGeoMat3.Make(AMatrix.Rows[0].X, AMatrix.Rows[0].Y, AMatrix.Rows[0].Z, AMatrix.Rows[1].X,
    AMatrix.Rows[1].Y, AMatrix.Rows[1].Z, AMatrix.Rows[2].X, AMatrix.Rows[2].Y, AMatrix.Rows[2].Z);
end;

// the rotation of a light in full form, or the single angle form (ParseSpawnArgsToRenderLight)
function LightAxis(const AArgs: TIdDict): TGeoMat3;
var
  LMatrix: TIdMat3;
  LYaw: Single;
begin
  if AArgs.GetMatrix('light_rotation', SIdentity, LMatrix) or AArgs.GetMatrix('rotation', SIdentity, LMatrix) then
    Exit(ToGeoAxis(LMatrix));
  LYaw := DegToRad(AArgs.GetFloat('angle', '0'));
  Result := TGeoMat3.Make(Cos(LYaw), Sin(LYaw), 0, -Sin(LYaw), Cos(LYaw), 0, 0, 0, 1);
end;

{ TD3RenderProbe }

constructor TD3RenderProbe.Create(const AGame: TD3GameLocal; const AMaterials: ID3RenderMaterials;
  const ALog: IIdLibLog);
begin
  inherited Create;
  FGame := AGame;
  FMaterials := AMaterials;
  FLog := ALog;
  FMd5Handles := TList<Integer>.Create;
  FMd5Models := TDictionary<Pointer, ID3RenderModel>.Create;
end;

destructor TD3RenderProbe.Destroy;
begin
  FMd5Models.Free;
  FMd5Handles.Free;
  inherited Destroy;
end;

procedure TD3RenderProbe.AddLights;
var
  LNumber, LIndex: Integer;
  LEntity: TD3Entity;
  LLight: TD3RenderLight;
  LParms: TD3RenderLightParms;
  LLocal: TIdVec3;
  LName: AnsiString;
  LScenes: ID3RenderScenes;
begin
  if not Supports(FGame.RenderWorld, ID3RenderScenes, LScenes) then
    Exit;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FGame.Entities[LNumber];
    if not (LEntity is TD3Light) or LEntity.IsHidden then
      Continue;
    LLight := TD3Light(LEntity).RenderLight;
    LParms := Default(TD3RenderLightParms);
    // PresentLightDefChange: the light origin follows the physics of the entity
    LLocal := LLight.Origin - LEntity.SpawnArgs.GetVector('origin', '0 0 0');
    LParms.Origin := ToGeo(LEntity.GetPhysics.GetOrigin + LLocal * LEntity.GetPhysics.GetAxis);
    LParms.Axis := LightAxis(LEntity.SpawnArgs);
    LParms.PointLight := LLight.PointLight;
    LParms.Parallel := LLight.Parallel;
    LParms.NoShadows := LLight.NoShadows;
    LParms.LightRadius := ToGeo(LLight.Radius);
    LParms.LightCenter := ToGeo(LLight.Center);
    LParms.Target := ToGeo(LLight.Target);
    LParms.Right := ToGeo(LLight.Right);
    LParms.Up := ToGeo(LLight.Up);
    LParms.Start := ToGeo(LLight.StartPoint);
    LParms.EndPoint := ToGeo(LLight.EndPoint);
    for LIndex := 0 to Min(High(LParms.ShaderParms), High(LLight.ShaderParms)) do
      LParms.ShaderParms[LIndex] := LLight.ShaderParms[LIndex];
    LParms.Shader := LLight.Shader;
    // see if an optimized shadow volume exists (idLight::Spawn)
    LName := LEntity.GetName;
    if LName <> '' then
      LParms.PrelightModel := LScenes.FindProcModel(SPrelightPrefix + LName);
    FGame.RenderWorld.Defs.AddLightDef(LParms);
    if not LParms.PointLight then
      Inc(FResult.ProjectedLights)
    else
    begin
      Inc(FResult.Lights);
      if Assigned(LParms.PrelightModel) then
        Inc(FResult.PrelightLights);
    end;
  end;
end;

procedure TD3RenderProbe.AddModels;
var
  LNumber, LJoint, LElement: Integer;
  LEntity: TD3Entity;
  LParms: TD3RenderEntityParms;
  LModel: ID3RenderModel;
  LModelDef: IModelDef;
  LMd5: IMd5Model;
  LAnimated: TD3AnimatedEntity;
  LScenes: ID3RenderScenes;
  LHandle: Integer;
  LPlayer: TD3Entity;
begin
  if not Supports(FGame.RenderWorld, ID3RenderScenes, LScenes) then
    Exit;
  LPlayer := FGame.GetLocalPlayer;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FGame.Entities[LNumber];
    // the player is the eye of the views (its body is suppressed in its own view)
    if not Assigned(LEntity) or (LEntity = LPlayer) or LEntity.IsHidden or
      (LEntity.SpawnArgs.GetString('model') = '') then
      Continue;
    LParms := Default(TD3RenderEntityParms);
    LModel := nil;
    LModelDef := nil;
    if LEntity is TD3AnimatedEntity then
    begin
      LAnimated := TD3AnimatedEntity(LEntity);
      if Assigned(LAnimated.Animator) then
        LModelDef := LAnimated.Animator.ModelDef;
    end
    else
      LAnimated := nil;
    if Assigned(LModelDef) and Assigned(LModelDef.Model) then
    begin
      // the model callback: the frame of the animator now, the joints in the space of the model
      LMd5 := LModelDef.Model;
      if not FMd5Models.TryGetValue(Pointer(LMd5), LModel) then
      begin
        LModel := TD3RenderModelFactory.CreateMd5Model(LMd5, FMaterials, FLog);
        FMd5Models.Add(Pointer(LMd5), LModel);
      end;
      LAnimated.Animator.CreateFrame(FGame.GetTime, False);
      SetLength(LParms.Joints, Length(LAnimated.Animator.Joints));
      for LJoint := 0 to High(LParms.Joints) do
        for LElement := 0 to 11 do
          LParms.Joints[LJoint][LElement] := LAnimated.Animator.Joints[LJoint].M[LElement];
      // the bounds of the animation, when the entity has animated (else those of the reference pose of the model)
      if not LAnimated.ModelBounds.IsCleared then
      begin
        LParms.Bounds := LAnimated.ModelBounds;
        LParms.HasCallback := True;
      end;
    end
    else
    begin
      LModel := LScenes.FindProcModel(LEntity.SpawnArgs.GetString('model'));
      if Assigned(LModel) and LModel.IsStaticWorldModel then
        Continue;
    end;
    if not Assigned(LModel) then
    begin
      Inc(FResult.OtherModels);
      Continue;
    end;
    LEntity.UpdateModelTransform;
    LParms.Model := LModel;
    LParms.Origin := ToGeo(LEntity.RenderOrigin);
    LParms.Axis := ToGeoAxis(LEntity.RenderAxis);
    for LElement := 0 to D3_MAX_ENTITY_SHADER_PARMS - 1 do
      LParms.ShaderParms[LElement] := LEntity.GetShaderParm(LElement);
    LHandle := FGame.RenderWorld.Defs.AddEntityDef(LParms);
    if Length(LParms.Joints) > 0 then
    begin
      FMd5Handles.Add(LHandle);
      Inc(FResult.Md5Models);
    end
    else
      Inc(FResult.InlineModels);
  end;
end;

procedure TD3RenderProbe.RenderViews;
var
  LScenes: ID3RenderScenes;
  LPlayer: TD3Entity;
  LEye: TGeoVec3;
  LView: TD3RenderView;
  LScene: TD3SceneResult;
  LLight: TD3SceneLight;
  LSurface: TD3DrawSurf;
  LStep: Integer;
  LYaw, LSin, LCos: Single;
begin
  LPlayer := FGame.GetLocalPlayer;
  if not Assigned(LPlayer) or not Supports(FGame.RenderWorld, ID3RenderScenes, LScenes) then
    Exit;
  LEye := ToGeo(LPlayer.GetPhysics.GetOrigin);
  LEye.Z := LEye.Z + EYE_HEIGHT;
  for LStep := 0 to NUM_VIEWS - 1 do
  begin
    LYaw := DegToRad(LStep * 360 / NUM_VIEWS);
    LSin := Sin(LYaw);
    LCos := Cos(LYaw);
    LView := Default(TD3RenderView);
    LView.ViewOrigin := LEye;
    LView.InitialViewAreaOrigin := LEye;
    // forward, left, up
    LView.ViewAxis := TGeoMat3.Make(LCos, LSin, 0, -LSin, LCos, 0, 0, 0, 1);
    LView.FovX := 90;
    LView.FovY := 90;
    LView.Viewport := TD3ScreenRect.Make(0, 0, 639, 479);
    LView.ZNear := D3_DEFAULT_ZNEAR;
    LView.Time := FGame.GetTime;
    LScene := LScenes.RenderScene(LView);
    Inc(FResult.Views);
    Inc(FResult.AmbientSurfaces, Length(LScene.DrawSurfs));
    Inc(FResult.ViewLights, Length(LScene.ViewLights));
    for LLight in LScene.ViewLights do
    begin
      for LSurface in LLight.GlobalInteractions + LLight.LocalInteractions + LLight.TranslucentInteractions do
      begin
        Inc(FResult.LightSurfaces);
        if LSurface.HasGeometry then
        begin
          Inc(FResult.LightSurfacesWithTriangles);
          Inc(FResult.LitIndexes, Length(LSurface.LightTris.Indexes));
        end;
      end;
      for LSurface in LLight.GlobalShadows + LLight.LocalShadows do
      begin
        Inc(FResult.Shadows);
        if FMd5Handles.Contains(LSurface.EntityHandle) then
          Inc(FResult.Md5Shadows);
        if not LSurface.HasGeometry then
          Continue;
        Inc(FResult.ShadowVolumes);
        if LSurface.EntityHandle = D3_WORLD_SPACE then
          Inc(FResult.PrelightShadows)
        else if LSurface.ShadowVolume.UsesAmbientVertexes then
          Inc(FResult.TurboShadows)
        else
          Inc(FResult.StaticShadows);
      end;
    end;
  end;
  FResult.Interactions := LScenes.NumInteractions;
end;

function TD3RenderProbe.Run: TD3RenderProbeResult;
begin
  FResult := Default(TD3RenderProbeResult);
  if Assigned(FGame.RenderWorld) then
  begin
    AddLights;
    AddModels;
    RenderViews;
  end;
  Result := FResult;
end;

end.

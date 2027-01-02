{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the entities presented to the renderer    }
{                                                                              }
{  Port of what idEntity::Present, idLight::PresentLightDefChange, the model    }
{  callback of idAnimatedEntity and ParseSpawnArgsToRenderEntity /             }
{  ParseSpawnArgsToRenderLight give the render world (game\Entity.cpp,        }
{  game\Light.cpp, game\AnimatedEntity, game\GameEdit.cpp) of the Doom 3 GPL   }
{  Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.RenderPresenter;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.RenderModels.Intf, DelphiDoom.D3Game.FramePresenter.Intf,
  DelphiDoom.D3Game.RenderPresentation.Types, DelphiDoom.D3Game.RenderPresentation.Intf,
  DelphiDoom.D3Game.EntityRenderModels.Intf;

type
  /// <summary>
  ///   Presents the entities of the game to its render world after every frame, as idEntity::Present and
  ///   idLight::Present do at the end of their think: a light that is not hidden is a light definition (the origin
  ///   follows its physics, the axis of <c>light_rotation</c>, <c>rotation</c> or <c>angle</c>, the prelight model
  ///   <c>_prelight_NAME</c> of the .proc), an entity that is not hidden and whose model is a model of the .proc
  ///   (other than the areas) or an MD5 mesh of its modelDef (posed by its animator, the joints of the frame of the
  ///   game) is an entity definition; the model is the <c>model</c> key, for the head of an actor (idAFAttachment)
  ///   the model SetBody gave it, for a beam (idBeam) <c>_BEAM</c>. A definition is added the first time, updated
  ///   when what it gives the world changes, freed when the entity hides or goes away.
  ///   <para>Differences from the original: the think flag TH_UPDATEVISUALS of the entities is not ported, so the
  ///   change is found by comparing the parameters (an animated entity changes when its animator makes a new frame);
  ///   the animator makes the frame of every animated entity at every frame (the original only for those in view);
  ///   the player is presented only with the model of its animations (<c>g_playerScript 1</c>), suppressed in its own
  ///   view (viewID = number + 1), and the models that are not of the .proc or MD5 (LWO, ASE, particles) are not
  ///   presented.
  ///   The remote view of an entity with <c>cameraTarget</c> is the eye and axis of the physics of the target (fov
  ///   120, the time of the game) in every frame (the original only while the entity is in the PVS of the player);
  ///   the aim at a <c>target_null</c> of Event_UpdateCameraTarget is not ported.
  ///   The game is not owned and must outlive the presenter; the presenter is counted by reference (its three
  ///   contracts are the same object; the game holds it as ID3EntityRenderModels).</para>
  /// </summary>
  TD3RenderPresenter = class(TInterfacedObject, ID3FramePresenter, ID3RenderPresentation, ID3EntityRenderModels)
  strict private
    type
      TSlot = record
        SpawnId: Integer;
        LightHandle: Integer;
        LightParms: TD3RenderLightParms;
        ModelHandle: Integer;
        ModelParms: TD3RenderEntityParms;
        Md5: Boolean;
      end;
  strict private
    FGame: TD3GameLocal;
    FModels: ID3RenderModels;
    FMaterials: ID3RenderMaterials;
    FSlots: TArray<TSlot>;
    FStats: TD3RenderPresentStats;
    procedure FreeSlot(const ANumber: Integer);
    procedure PresentLight(const ANumber: Integer; const AEntity: TD3Entity);
    procedure PresentModel(const ANumber: Integer; const AEntity: TD3Entity);
    function LightParms(const AEntity: TD3Entity; out AParms: TD3RenderLightParms): Boolean;
    function ModelParms(const AEntity: TD3Entity; out AParms: TD3RenderEntityParms; out AMd5, AFound,
      ANewFrame: Boolean): Boolean;
    class function SameLight(const AOld, ANew: TD3RenderLightParms): Boolean; static;
    class function SameModel(const AOld, ANew: TD3RenderEntityParms): Boolean; static;
    class function SameRemoteView(const AOld, ANew: TD3RenderEntityParms): Boolean; static;
    function RemoteView(const AEntity: TD3Entity; out AView: TD3RenderView): Boolean;
    class function SameShaderParms(const AOld, ANew: TD3ShaderParms): Boolean; static;
    class function ModelName(const AEntity: TD3Entity): AnsiString; static;
    function PlayerAnimator(const AEntity: TD3Entity): TObject;
  public
    /// <summary>
    ///   Over the game (not owned), the render models of the MD5 meshes and the materials of the render world they
    ///   are made with
    /// </summary>
    constructor Create(const AGame: TD3GameLocal; const AModels: ID3RenderModels;
      const AMaterials: ID3RenderMaterials);
    /// <summary>Presents every entity of the game (after a frame); nothing without a render world</summary>
    procedure PresentFrame;
    /// <summary>Frees every definition the presentation made (before the map goes away)</summary>
    procedure FreeAll;
    /// <summary>Forgets the definitions without freeing them (the render world was loaded again)</summary>
    procedure Reset;
    /// <summary>The entity definition is the one of an MD5 model</summary>
    function IsMd5Handle(const AHandle: Integer): Boolean;
    /// <summary>What the presentation put in the world (counted at the last frame) and the calls it made</summary>
    function Stats: TD3RenderPresentStats;
    /// <summary>
    ///   The entity definition of an entity number (modelDefHandle, the origin and axis presented, an MD5 model is
    ///   made per change); false if there is none
    /// </summary>
    function FindEntityModel(const AEntityNumber: Integer; out AModel: TD3EntityRenderModel): Boolean;
  end;

implementation

uses
  System.SysUtils, System.Math,
  DelphiDoom.Scanner.IdDict, DelphiDoom.Models.Anim.Intf, DelphiDoom.Models.Md5.Intf, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.Light, DelphiDoom.D3Game.RenderLight, DelphiDoom.D3Game.AnimatedEntity, DelphiDoom.D3Game.AFAttachment,
  DelphiDoom.D3Render.Scenes.Intf, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Models.Anim.Animator, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.PlayerBodyModel.Intf,
  DelphiDoom.D3Game.Beam, DelphiDoom.D3Game.BrittleFracture, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.SecurityCamera;

const
  SPrelightPrefix = '_prelight_';
  SIdentity = '1 0 0 0 1 0 0 0 1';

function ToGeo(const AVector: TIdVec3): TIdVec3;
begin
  Result := TIdVec3.Create(AVector.X, AVector.Y, AVector.Z);
end;

function ToGeoAxis(const AMatrix: TIdMat3): TIdMat3;
begin
  Result := TIdMat3.Create(AMatrix.Rows[0].X, AMatrix.Rows[0].Y, AMatrix.Rows[0].Z, AMatrix.Rows[1].X,
    AMatrix.Rows[1].Y, AMatrix.Rows[1].Z, AMatrix.Rows[2].X, AMatrix.Rows[2].Y, AMatrix.Rows[2].Z);
end;

// the rotation of a light in full form, or the single angle form (ParseSpawnArgsToRenderLight)
function LightAxis(const AArgs: TIdDict): TIdMat3;
var
  LMatrix: TIdMat3;
  LYaw: Single;
begin
  if AArgs.GetMatrix('light_rotation', SIdentity, LMatrix) or AArgs.GetMatrix('rotation', SIdentity, LMatrix) then
    Exit(ToGeoAxis(LMatrix));
  LYaw := DegToRad(AArgs.GetFloat('angle', '0'));
  Result := TIdMat3.Create(Cos(LYaw), Sin(LYaw), 0, -Sin(LYaw), Cos(LYaw), 0, 0, 0, 1);
end;

{ TD3RenderPresenter }

constructor TD3RenderPresenter.Create(const AGame: TD3GameLocal; const AModels: ID3RenderModels;
  const AMaterials: ID3RenderMaterials);
begin
  inherited Create;
  FGame := AGame;
  FModels := AModels;
  FMaterials := AMaterials;
  Reset;
end;

procedure TD3RenderPresenter.Reset;
var
  LNumber: Integer;
begin
  SetLength(FSlots, D3_MAX_GENTITIES);
  for LNumber := 0 to High(FSlots) do
  begin
    FSlots[LNumber] := Default(TSlot);
    FSlots[LNumber].SpawnId := -1;
    FSlots[LNumber].LightHandle := -1;
    FSlots[LNumber].ModelHandle := -1;
  end;
  FStats := Default(TD3RenderPresentStats);
end;

function TD3RenderPresenter.FindEntityModel(const AEntityNumber: Integer;
  out AModel: TD3EntityRenderModel): Boolean;
begin
  AModel := Default(TD3EntityRenderModel);
  AModel.Handle := -1;
  if (AEntityNumber < 0) or (AEntityNumber > High(FSlots)) or (FSlots[AEntityNumber].ModelHandle < 0) then
    Exit(False);
  AModel.Handle := FSlots[AEntityNumber].ModelHandle;
  AModel.Origin := FSlots[AEntityNumber].ModelParms.Origin;
  AModel.Axis := FSlots[AEntityNumber].ModelParms.Axis;
  AModel.Cached := FSlots[AEntityNumber].Md5;
  Result := True;
end;

procedure TD3RenderPresenter.FreeSlot(const ANumber: Integer);
begin
  if FSlots[ANumber].LightHandle >= 0 then
  begin
    FGame.RenderWorld.Defs.FreeLightDef(FSlots[ANumber].LightHandle);
    Inc(FStats.LightFrees);
  end;
  if FSlots[ANumber].ModelHandle >= 0 then
  begin
    FGame.RenderWorld.Defs.FreeEntityDef(FSlots[ANumber].ModelHandle);
    Inc(FStats.EntityFrees);
  end;
  FSlots[ANumber] := Default(TSlot);
  FSlots[ANumber].SpawnId := -1;
  FSlots[ANumber].LightHandle := -1;
  FSlots[ANumber].ModelHandle := -1;
end;

procedure TD3RenderPresenter.FreeAll;
var
  LNumber: Integer;
begin
  if Assigned(FGame.RenderWorld) then
    for LNumber := 0 to High(FSlots) do
      FreeSlot(LNumber);
  Reset;
end;

class function TD3RenderPresenter.SameShaderParms(const AOld, ANew: TD3ShaderParms): Boolean;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(AOld) do
    if AOld[LIndex] <> ANew[LIndex] then
      Exit(False);
  Result := True;
end;

class function TD3RenderPresenter.SameLight(const AOld, ANew: TD3RenderLightParms): Boolean;
begin
  Result := AOld.Origin.Compare(ANew.Origin) and AOld.Axis.Compare(ANew.Axis) and
    (AOld.PointLight = ANew.PointLight) and (AOld.Parallel = ANew.Parallel) and (AOld.NoShadows = ANew.NoShadows) and
    AOld.LightRadius.Compare(ANew.LightRadius) and AOld.LightCenter.Compare(ANew.LightCenter) and
    AOld.Target.Compare(ANew.Target) and AOld.Right.Compare(ANew.Right) and AOld.Up.Compare(ANew.Up) and
    AOld.Start.Compare(ANew.Start) and AOld.EndPoint.Compare(ANew.EndPoint) and (AOld.Shader = ANew.Shader) and
    SameShaderParms(AOld.ShaderParms, ANew.ShaderParms) and (AOld.PrelightModel = ANew.PrelightModel);
end;

class function TD3RenderPresenter.SameModel(const AOld, ANew: TD3RenderEntityParms): Boolean;
begin
  Result := (AOld.Model = ANew.Model) and (AOld.HasCallback = ANew.HasCallback) and
    AOld.Bounds.Compare(ANew.Bounds) and AOld.Origin.Compare(ANew.Origin) and AOld.Axis.Compare(ANew.Axis) and
    SameShaderParms(AOld.ShaderParms, ANew.ShaderParms) and (AOld.CustomSkin = ANew.CustomSkin) and
    (AOld.NoShadow = ANew.NoShadow) and (AOld.CustomShader = ANew.CustomShader) and
    (AOld.Guis[0] = ANew.Guis[0]) and (AOld.Guis[1] = ANew.Guis[1]) and (AOld.Guis[2] = ANew.Guis[2]);
end;

class function TD3RenderPresenter.ModelName(const AEntity: TD3Entity): AnsiString;
begin
  // the head of an actor has its model from SetBody, not from a model key (idActor::SetupHead)
  if AEntity is TD3AFAttachment then
    Result := TD3AFAttachment(AEntity).ModelName
  // and idBeam has its model from SetModel( "_BEAM" )
  else if AEntity is TD3Beam then
    Result := TD3Beam(AEntity).ModelName
  // what SetModel gave it after the spawn (setModel of the scripts)
  else if AEntity.RenderModel <> '' then
    Result := AEntity.RenderModel
  else
    Result := AEntity.SpawnArgs.GetString('model');
end;

function TD3RenderPresenter.LightParms(const AEntity: TD3Entity; out AParms: TD3RenderLightParms): Boolean;
var
  LLight: TD3RenderLight;
  LLocal: TIdVec3;
  LName: AnsiString;
  LScenes: ID3RenderScenes;
  LIndex: Integer;
begin
  AParms := Default(TD3RenderLightParms);
  Result := (AEntity is TD3Light) and not AEntity.IsHidden;
  if not Result then
    Exit;
  LLight := TD3Light(AEntity).RenderLight;
  // PresentLightDefChange: the light origin follows the physics of the entity
  LLocal := LLight.Origin - AEntity.SpawnArgs.GetVector('origin', '0 0 0');
  AParms.Origin := ToGeo(AEntity.GetPhysics.GetOrigin + LLocal * AEntity.GetPhysics.GetAxis);
  AParms.Axis := LightAxis(AEntity.SpawnArgs);
  AParms.PointLight := LLight.PointLight;
  AParms.Parallel := LLight.Parallel;
  AParms.NoShadows := LLight.NoShadows;
  AParms.LightRadius := ToGeo(LLight.Radius);
  AParms.LightCenter := ToGeo(LLight.Center);
  AParms.Target := ToGeo(LLight.Target);
  AParms.Right := ToGeo(LLight.Right);
  AParms.Up := ToGeo(LLight.Up);
  AParms.Start := ToGeo(LLight.StartPoint);
  AParms.EndPoint := ToGeo(LLight.EndPoint);
  for LIndex := 0 to Min(High(AParms.ShaderParms), High(LLight.ShaderParms)) do
    AParms.ShaderParms[LIndex] := LLight.ShaderParms[LIndex];
  AParms.Shader := LLight.Shader;
  // see if an optimized shadow volume exists (idLight::Spawn)
  LName := AEntity.GetName;
  if (LName <> '') and Supports(FGame.RenderWorld, ID3RenderScenes, LScenes) then
    AParms.PrelightModel := LScenes.FindProcModel(SPrelightPrefix + LName);
end;

function TD3RenderPresenter.ModelParms(const AEntity: TD3Entity; out AParms: TD3RenderEntityParms; out AMd5, AFound,
  ANewFrame: Boolean): Boolean;
var
  LModelDef: IModelDef;
  LAnimator: TAnimator;
  LBounds: TGeoBounds;
  LScenes: ID3RenderScenes;
  LModel: ID3RenderModel;
  LJoint, LElement: Integer;
  LIsPlayer: Boolean;
begin
  AParms := Default(TD3RenderEntityParms);
  AMd5 := False;
  AFound := False;
  ANewFrame := False;
  // the player is the eye of the views: its body is presented only with the model of its animations
  LIsPlayer := AEntity = FGame.GetLocalPlayer;
  LAnimator := nil;
  if AEntity is TD3AnimatedEntity then
    LAnimator := TD3AnimatedEntity(AEntity).Animator
  else if LIsPlayer then
    LAnimator := TAnimator(PlayerAnimator(AEntity));
  Result := (not LIsPlayer or Assigned(LAnimator)) and not AEntity.IsHidden and (ModelName(AEntity) <> '');
  if not Result then
    Exit;
  LModel := nil;
  LModelDef := nil;
  if Assigned(LAnimator) then
    LModelDef := LAnimator.ModelDef;
  if Assigned(LModelDef) and Assigned(LModelDef.Model) and Assigned(FModels) then
  begin
    // the model callback: the frame of the animator now, the joints in the space of the model
    LModel := FModels.Md5Model(LModelDef.Model, FMaterials);
    ANewFrame := LAnimator.CreateFrame(FGame.GetTime, False);
    SetLength(AParms.Joints, Length(LAnimator.Joints));
    for LJoint := 0 to High(AParms.Joints) do
      for LElement := 0 to 11 do
        AParms.Joints[LJoint][LElement] := LAnimator.Joints[LJoint].M[LElement];
    AMd5 := Length(AParms.Joints) > 0;
    // the bounds of the animation, when the entity has animated (else those of the reference pose of the model); the
    // player has no UpdateAnimation here: the bounds of the animator at the time of the game
    if LIsPlayer then
      LAnimator.GetBounds(FGame.GetTime, LBounds)
    else
      LBounds := TD3AnimatedEntity(AEntity).ModelBounds;
    if not LBounds.IsCleared then
    begin
      AParms.Bounds := LBounds;
      AParms.HasCallback := True;
    end;
  end
  else if (AEntity is TD3BrittleFracture) and (TD3BrittleFracture(AEntity).Shards.Count > 0) then
  begin
    // idBrittleFracture::Present: the shards where they are, in the space of the world
    AFound := True;
    AParms.Model := TD3BrittleFracture(AEntity).ShardModel;
    AParms.Axis := TIdMat3.Identity;
    for LElement := 0 to D3_MAX_ENTITY_SHADER_PARMS - 1 do
      AParms.ShaderParms[LElement] := AEntity.GetShaderParm(LElement);
    Exit;
  end
  else if Supports(FGame.RenderWorld, ID3RenderScenes, LScenes) then
  begin
    LModel := LScenes.FindProcModel(ModelName(AEntity));
    // the models of the areas are in the world already (found, not presented)
    if Assigned(LModel) and LModel.IsStaticWorldModel then
    begin
      AFound := True;
      Exit(False);
    end;
  end;
  AFound := Assigned(LModel);
  if not AFound then
    Exit(False);
  AEntity.UpdateModelTransform;
  AParms.Model := LModel;
  AParms.Origin := ToGeo(AEntity.RenderOrigin);
  AParms.Axis := ToGeoAxis(AEntity.RenderAxis);
  for LElement := 0 to D3_MAX_ENTITY_SHADER_PARMS - 1 do
    AParms.ShaderParms[LElement] := AEntity.GetShaderParm(LElement);
  // renderEntity.customSkin: the skin of the spawn args, or of SetSkin (the default skin of a model def is not ported)
  AParms.CustomSkin := AEntity.CustomSkin;
  // renderEntity.noShadow, only of the AIs (preBurn); the key noshadows of the other entities is not presented
  AParms.NoShadow := (AEntity is TD3AI) and TD3AI(AEntity).NoShadow;
  // the guis of the entity by name (idEntity::Spawn: gui, gui2, gui3), seventh slice
  AParms.Guis[0] := AEntity.SpawnArgs.GetString('gui');
  AParms.Guis[1] := AEntity.SpawnArgs.GetString('gui2');
  AParms.Guis[2] := AEntity.SpawnArgs.GetString('gui3');
  // the camera target for remote render views (eighth slice)
  AParms.HasRemoteView := RemoteView(AEntity, AParms.RemoteView);
  // idPlayer::Spawn and Think: the body is not drawn, and casts no shadow (g_showPlayerShadow 0), in its own view
  if LIsPlayer then
  begin
    AParms.SuppressSurfaceInViewId := AEntity.EntityNumber + 1;
    AParms.SuppressShadowInViewId := AEntity.EntityNumber + 1;
  end;
end;

function TD3RenderPresenter.PlayerAnimator(const AEntity: TD3Entity): TObject;
var
  LBody: ID3PlayerBodyModel;
begin
  Result := nil;
  if (AEntity is TD3Player) and Supports(TD3Player(AEntity).Animation, ID3PlayerBodyModel, LBody) then
    Result := LBody.GetBodyAnimator;
end;

function TD3RenderPresenter.RemoteView(const AEntity: TD3Entity; out AView: TD3RenderView): Boolean;
var
  LName: AnsiString;
  LTarget: TD3Entity;
  LPhysics: ID3Physics;
begin
  AView := Default(TD3RenderView);
  LName := AEntity.SpawnArgs.GetString('cameraTarget');
  if LName = '' then
    Exit(False);
  LTarget := FGame.FindEntity(LName);
  if not Assigned(LTarget) then
    Exit(False);
  LPhysics := LTarget.GetPhysics;
  if not Assigned(LPhysics) then
    Exit(False);
  // idEntity::GetRenderView of the camera target
  AView.ViewOrigin := ToGeo(LPhysics.GetOrigin);
  AView.ViewAxis := ToGeoAxis(LPhysics.GetAxis);
  AView.FovX := 120;
  AView.FovY := 120;
  AView.ZNear := D3_DEFAULT_ZNEAR;
  AView.Time := FGame.GetTime;
  // idSecurityCamera::GetRenderView: along its own axis, from its own point and with its own field of view
  if LTarget is TD3SecurityCamera then
  begin
    TD3SecurityCamera(LTarget).GetCameraView(AView.ViewOrigin, AView.ViewAxis, AView.FovX);
    AView.FovY := AView.FovX;
  end;
  Result := True;
end;

class function TD3RenderPresenter.SameRemoteView(const AOld, ANew: TD3RenderEntityParms): Boolean;
begin
  Result := (AOld.HasRemoteView = ANew.HasRemoteView) and
    (not ANew.HasRemoteView or (AOld.RemoteView.ViewOrigin.Compare(ANew.RemoteView.ViewOrigin) and
    AOld.RemoteView.ViewAxis.Compare(ANew.RemoteView.ViewAxis) and (AOld.RemoteView.Time = ANew.RemoteView.Time)));
end;

procedure TD3RenderPresenter.PresentLight(const ANumber: Integer; const AEntity: TD3Entity);
var
  LParms: TD3RenderLightParms;
begin
  if not LightParms(AEntity, LParms) then
  begin
    // a light that hides frees its definition (idLight::FreeLightDef)
    if FSlots[ANumber].LightHandle >= 0 then
    begin
      FGame.RenderWorld.Defs.FreeLightDef(FSlots[ANumber].LightHandle);
      FSlots[ANumber].LightHandle := -1;
      Inc(FStats.LightFrees);
    end;
    Exit;
  end;
  if FSlots[ANumber].LightHandle < 0 then
  begin
    FSlots[ANumber].LightHandle := FGame.RenderWorld.Defs.AddLightDef(LParms);
    Inc(FStats.LightAdds);
  end
  else if not SameLight(FSlots[ANumber].LightParms, LParms) then
  begin
    FGame.RenderWorld.Defs.UpdateLightDef(FSlots[ANumber].LightHandle, LParms);
    Inc(FStats.LightUpdates);
  end;
  FSlots[ANumber].LightParms := LParms;
  if not LParms.PointLight then
  begin
    Inc(FStats.ProjectedLights);
    if Length(FGame.RenderWorld.Defs.LightAreas(FSlots[ANumber].LightHandle)) > 0 then
      Inc(FStats.ProjectedLightsInAreas);
  end
  else
  begin
    Inc(FStats.PointLights);
    if Assigned(LParms.PrelightModel) then
      Inc(FStats.PrelightLights);
  end;
end;

procedure TD3RenderPresenter.PresentModel(const ANumber: Integer; const AEntity: TD3Entity);
var
  LParms: TD3RenderEntityParms;
  LMd5, LFound, LNewFrame: Boolean;
begin
  if not ModelParms(AEntity, LParms, LMd5, LFound, LNewFrame) then
  begin
    // an entity with a model that has no render model here (LWO, ASE, particles)
    if not LFound and not AEntity.IsHidden and (AEntity <> FGame.GetLocalPlayer) and
      (ModelName(AEntity) <> '') then
      Inc(FStats.OtherModels);
    // a model that hides frees its definition (idEntity::FreeModelDef)
    if FSlots[ANumber].ModelHandle >= 0 then
    begin
      FGame.RenderWorld.Defs.FreeEntityDef(FSlots[ANumber].ModelHandle);
      FSlots[ANumber].ModelHandle := -1;
      Inc(FStats.EntityFrees);
    end;
    Exit;
  end;
  if FSlots[ANumber].ModelHandle < 0 then
  begin
    FSlots[ANumber].ModelHandle := FGame.RenderWorld.Defs.AddEntityDef(LParms);
    Inc(FStats.EntityAdds);
  end
  else if LNewFrame or not SameModel(FSlots[ANumber].ModelParms, LParms) or
    not SameRemoteView(FSlots[ANumber].ModelParms, LParms) then
  begin
    FGame.RenderWorld.Defs.UpdateEntityDef(FSlots[ANumber].ModelHandle, LParms);
    Inc(FStats.EntityUpdates);
  end;
  FSlots[ANumber].ModelParms := LParms;
  FSlots[ANumber].Md5 := LMd5;
  if LMd5 then
    Inc(FStats.Md5Models)
  else
    Inc(FStats.InlineModels);
  if LParms.CustomSkin <> '' then
    Inc(FStats.SkinnedModels);
end;

procedure TD3RenderPresenter.PresentFrame;
var
  LNumber, LSpawnId: Integer;
  LEntity: TD3Entity;
begin
  if not Assigned(FGame.RenderWorld) then
    Exit;
  FStats.PointLights := 0;
  FStats.PrelightLights := 0;
  FStats.ProjectedLights := 0;
  FStats.ProjectedLightsInAreas := 0;
  FStats.InlineModels := 0;
  FStats.Md5Models := 0;
  FStats.OtherModels := 0;
  FStats.SkinnedModels := 0;
  // an entity that went away, or a new one in its number, gives its definitions back first
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    if Assigned(FGame.Entities[LNumber]) then
      LSpawnId := FGame.SpawnIds[LNumber]
    else
      LSpawnId := -1;
    if FSlots[LNumber].SpawnId <> LSpawnId then
    begin
      FreeSlot(LNumber);
      FSlots[LNumber].SpawnId := LSpawnId;
    end;
  end;
  // the lights first, then the models (the order of the handles of the probe of the fourth slice)
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FGame.Entities[LNumber];
    if Assigned(LEntity) then
      PresentLight(LNumber, LEntity);
  end;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FGame.Entities[LNumber];
    if Assigned(LEntity) then
      PresentModel(LNumber, LEntity);
  end;
end;

function TD3RenderPresenter.Stats: TD3RenderPresentStats;
begin
  Result := FStats;
end;

function TD3RenderPresenter.IsMd5Handle(const AHandle: Integer): Boolean;
var
  LNumber: Integer;
begin
  for LNumber := 0 to High(FSlots) do
    if (FSlots[LNumber].ModelHandle = AHandle) and FSlots[LNumber].Md5 then
      Exit(True);
  Result := False;
end;

end.

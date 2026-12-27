{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - a light on a surface as primitive interactions }
{                                                                              }
{  Port of RB_CreateSingleDrawInteractions, RB_SubmittInteraction and         }
{  R_SetDrawInteraction (tr_render.cpp) and of                                 }
{  RB_BakeTextureMatrixIntoTexgen (draw_common.cpp) of the Doom 3 GPL Source   }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source  }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.SingleInteractions;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.InteractionSettings.Intf,
  DelphiDoom.D3Backend.InteractionImages.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ViewState,
  DelphiDoom.D3Backend.Interaction.Types;

type
  /// <summary>
  ///   Decomposes a light on a surface into primitive interactions: the space, the scissor and the depth hack of the
  ///   surface, the origins and the projection of the light in its space, then for every light stage that passes its
  ///   condition the bump, diffuse and specular stages of the surface, each new bump (or a second diffuse or
  ///   specular) submitting the interaction gathered so far. A submitted interaction without a bump is dropped, a
  ///   missing diffuse or specular is _black, and it is drawn only if a colour of a non black image is positive
  /// </summary>
  TD3SingleInteractions = class sealed
  strict private
    FDevice: ID3GlDevice;
    FBackendSettings: ID3BackendSettings;
    FSettings: ID3InteractionSettings;
    FImages: ID3BackendInteractionImages;
    FViewState: TD3BackendViewState;
    procedure Submit(var AInteraction: TD3DrawInteraction; const ADraw: TD3DrawInteractionProcedure);
    class procedure SetDrawInteraction(const AStage: TMaterialStage; const AImage: ID3BackendImage;
      const ARegisters: TArray<Single>; out AStageImage: ID3BackendImage;
      out AMatrix: TD3InteractionMatrix); overload; static;
    class procedure SetDrawInteraction(const AStage: TMaterialStage; const AImage: ID3BackendImage;
      const ARegisters: TArray<Single>; out AStageImage: ID3BackendImage; out AMatrix: TD3InteractionMatrix;
      out AColor: TD3Vector4); overload; static;
  public
    /// <summary>EArgumentNilException if a dependency is nil; the view state is not owned</summary>
    constructor Create(const ADevice: ID3GlDevice; const ABackendSettings: ID3BackendSettings;
      const ASettings: ID3InteractionSettings; const AImages: ID3BackendInteractionImages;
      const AViewState: TD3BackendViewState);
    /// <summary>
    ///   RB_CreateSingleDrawInteractions of ASurface lit by ALight (backEnd.vLight) in the view of the state; nothing
    ///   with r_skipInteractions or a surface without vertex cache. ED3BackendException for a light whose material is
    ///   not a light material
    /// </summary>
    procedure CreateInteractions(const ALight: TD3BackendLight; const ASurface: TD3BackendSurface;
      const ADraw: TD3DrawInteractionProcedure);
    /// <summary>
    ///   RB_BakeTextureMatrixIntoTexgen: the texture matrix AMatrix (backEnd.lightTextureMatrix) multiplied into S and
    ///   T of AProjection (Q and the falloff are read, not written)
    /// </summary>
    class procedure BakeTextureMatrix(var AProjection: array of TD3Vector4; const AMatrix: TD3Matrix4); static;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Geometry.Plane,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Transform,
  DelphiDoom.D3Render.MatrixProduct,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.LightMaterial.Intf,
  DelphiDoom.D3Backend.StageTexturing,
  DelphiDoom.D3Backend.DepthHack;

resourcestring
  SSingleDeviceNil = 'The interactions of a surface need a device';
  SSingleBackendSettingsNil = 'The interactions of a surface need the settings of the backend';
  SSingleSettingsNil = 'The interactions of a surface need their settings';
  SSingleImagesNil = 'The interactions of a surface need the images of the interactions';
  SSingleViewStateNil = 'The interactions of a surface need the state of the view';
  SSingleLightMaterial = 'RB_CreateSingleDrawInteractions: the shader %s of the light is not a light material';

{ TD3SingleInteractions }

constructor TD3SingleInteractions.Create(const ADevice: ID3GlDevice; const ABackendSettings: ID3BackendSettings;
  const ASettings: ID3InteractionSettings; const AImages: ID3BackendInteractionImages;
  const AViewState: TD3BackendViewState);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SSingleDeviceNil);
  if not Assigned(ABackendSettings) then
    raise EArgumentNilException.Create(SSingleBackendSettingsNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SSingleSettingsNil);
  if not Assigned(AImages) then
    raise EArgumentNilException.Create(SSingleImagesNil);
  if not Assigned(AViewState) then
    raise EArgumentNilException.Create(SSingleViewStateNil);
  FDevice := ADevice;
  FBackendSettings := ABackendSettings;
  FSettings := ASettings;
  FImages := AImages;
  FViewState := AViewState;
end;

class procedure TD3SingleInteractions.BakeTextureMatrix(var AProjection: array of TD3Vector4;
  const AMatrix: TD3Matrix4);
var
  LGenerator, LFinal: TD3Matrix4;
begin
  LGenerator[0] := AProjection[0][0];
  LGenerator[4] := AProjection[0][1];
  LGenerator[8] := AProjection[0][2];
  LGenerator[12] := AProjection[0][3];

  LGenerator[1] := AProjection[1][0];
  LGenerator[5] := AProjection[1][1];
  LGenerator[9] := AProjection[1][2];
  LGenerator[13] := AProjection[1][3];

  LGenerator[2] := 0;
  LGenerator[6] := 0;
  LGenerator[10] := 0;
  LGenerator[14] := 0;

  LGenerator[3] := AProjection[2][0];
  LGenerator[7] := AProjection[2][1];
  LGenerator[11] := AProjection[2][2];
  LGenerator[15] := AProjection[2][3];

  LFinal := TD3MatrixProduct.Multiply(LGenerator, AMatrix);

  AProjection[0][0] := LFinal[0];
  AProjection[0][1] := LFinal[4];
  AProjection[0][2] := LFinal[8];
  AProjection[0][3] := LFinal[12];

  AProjection[1][0] := LFinal[1];
  AProjection[1][1] := LFinal[5];
  AProjection[1][2] := LFinal[9];
  AProjection[1][3] := LFinal[13];
end;

class procedure TD3SingleInteractions.SetDrawInteraction(const AStage: TMaterialStage; const AImage: ID3BackendImage;
  const ARegisters: TArray<Single>; out AStageImage: ID3BackendImage; out AMatrix: TD3InteractionMatrix);
begin
  AStageImage := AImage;
  if AStage.Texture.HasMatrix then
  begin
    AMatrix[0][0] := ARegisters[AStage.Texture.Matrix[0, 0]];
    AMatrix[0][1] := ARegisters[AStage.Texture.Matrix[0, 1]];
    AMatrix[0][2] := 0;
    AMatrix[0][3] := ARegisters[AStage.Texture.Matrix[0, 2]];

    AMatrix[1][0] := ARegisters[AStage.Texture.Matrix[1, 0]];
    AMatrix[1][1] := ARegisters[AStage.Texture.Matrix[1, 1]];
    AMatrix[1][2] := 0;
    AMatrix[1][3] := ARegisters[AStage.Texture.Matrix[1, 2]];

    // we attempt to keep scrolls from generating incredibly large texture values, but
    // center rotations and center scales can still generate offsets that need to be > 1
    if (AMatrix[0][3] < -40) or (AMatrix[0][3] > 40) then
      AMatrix[0][3] := AMatrix[0][3] - Trunc(AMatrix[0][3]);
    if (AMatrix[1][3] < -40) or (AMatrix[1][3] > 40) then
      AMatrix[1][3] := AMatrix[1][3] - Trunc(AMatrix[1][3]);
  end
  else
  begin
    AMatrix[0][0] := 1;
    AMatrix[0][1] := 0;
    AMatrix[0][2] := 0;
    AMatrix[0][3] := 0;

    AMatrix[1][0] := 0;
    AMatrix[1][1] := 1;
    AMatrix[1][2] := 0;
    AMatrix[1][3] := 0;
  end;
end;

class procedure TD3SingleInteractions.SetDrawInteraction(const AStage: TMaterialStage; const AImage: ID3BackendImage;
  const ARegisters: TArray<Single>; out AStageImage: ID3BackendImage; out AMatrix: TD3InteractionMatrix;
  out AColor: TD3Vector4);
var
  LIndex: Integer;
begin
  SetDrawInteraction(AStage, AImage, ARegisters, AStageImage, AMatrix);
  for LIndex := 0 to 3 do
  begin
    AColor[LIndex] := ARegisters[AStage.ColorRegisters[LIndex]];
    // clamp here, so card with greater range don't look different.
    // we could perform overbrighting like we do for lights, but
    // it doesn't currently look worth it.
    if AColor[LIndex] < 0 then
      AColor[LIndex] := 0
    else if AColor[LIndex] > 1.0 then
      AColor[LIndex] := 1.0;
  end;
end;

procedure TD3SingleInteractions.Submit(var AInteraction: TD3DrawInteraction;
  const ADraw: TD3DrawInteractionProcedure);
begin
  if not Assigned(AInteraction.BumpImage) then
    Exit;

  // the images are changed in the interaction itself: a _black diffuse is not nil for the next diffuse stage
  if not Assigned(AInteraction.DiffuseImage) or FSettings.SkipDiffuse then
    AInteraction.DiffuseImage := FImages.BlackImage;
  if not Assigned(AInteraction.SpecularImage) or FSettings.SkipSpecular or AInteraction.AmbientLight then
    AInteraction.SpecularImage := FImages.BlackImage;
  if not Assigned(AInteraction.BumpImage) or FSettings.SkipBump then
    AInteraction.BumpImage := FImages.FlatNormalMap;

  // if we wouldn't draw anything, don't call the Draw function
  if (((AInteraction.DiffuseColor[0] > 0) or (AInteraction.DiffuseColor[1] > 0) or
    (AInteraction.DiffuseColor[2] > 0)) and (AInteraction.DiffuseImage <> FImages.BlackImage)) or
    (((AInteraction.SpecularColor[0] > 0) or (AInteraction.SpecularColor[1] > 0) or
    (AInteraction.SpecularColor[2] > 0)) and (AInteraction.SpecularImage <> FImages.BlackImage)) then
    ADraw(AInteraction);
end;

procedure TD3SingleInteractions.CreateInteractions(const ALight: TD3BackendLight; const ASurface: TD3BackendSurface;
  const ADraw: TD3DrawInteractionProcedure);
var
  LView: TD3BackendView;
  LSpace: TD3BackendSpace;
  LScissor: TD3ScreenRect;
  LLightMaterial: ID3BackendLightMaterial;
  LInteraction: TD3DrawInteraction;
  LOrigin: TIdVec3;
  LLightProject: array[0..3] of TD3Vector4;
  LPlane: TGeoPlane;
  LIndex, LLightStageIndex, LStageIndex: Integer;
  LLightStage, LStage: TMaterialStage;
  LLightColor: TD3Vector4;
  LSurfaceRegisters, LLightRegisters: TArray<Single>;
begin
  if FSettings.SkipInteractions or (ASurface.Geometry.AmbientCache = D3_NO_VERTEX_CACHE) then
    Exit;
  if not Supports(ALight.Material, ID3BackendLightMaterial, LLightMaterial) then
    raise ED3BackendException.CreateFmt(SSingleLightMaterial, [string(ALight.Material.Name)]);
  LView := FViewState.View;
  LSpace := LView.Spaces[ASurface.Space];
  LSurfaceRegisters := ASurface.ShaderRegisters;
  LLightRegisters := ALight.ShaderRegisters;

  // change the matrix and light projection vectors if needed
  if ASurface.Space <> FViewState.CurrentSpace then
  begin
    FViewState.CurrentSpace := ASurface.Space;
    FDevice.LoadMatrixf(@LSpace.ModelViewMatrix[0]);
  end;

  // change the scissor if needed
  if FBackendSettings.UseScissor and not FViewState.CurrentScissor.Equals(ASurface.ScissorRect) then
  begin
    LScissor := ASurface.ScissorRect;
    FViewState.CurrentScissor := LScissor;
    FDevice.Scissor(LView.Viewport.X1 + LScissor.X1, LView.Viewport.Y1 + LScissor.Y1,
      LScissor.X2 + 1 - LScissor.X1, LScissor.Y2 + 1 - LScissor.Y1);
  end;

  // hack depth range if needed
  if LSpace.WeaponDepthHack then
    TD3DepthHack.EnterWeapon(FDevice, LView);
  if LSpace.ModelDepthHack <> 0 then
    TD3DepthHack.EnterModel(FDevice, LView, LSpace.ModelDepthHack);

  // drawInteraction_t inter: the members a stage has not set yet are 0 (the original reads the stack)
  LInteraction := Default(TD3DrawInteraction);
  LInteraction.Geometry := ASurface.Geometry;
  LInteraction.LightFalloffImage := ALight.FalloffImage;

  LOrigin := TD3Transform.GlobalPointToLocal(LSpace.ModelMatrix, ALight.Parms.GlobalLightOrigin);
  LInteraction.LocalLightOrigin[0] := LOrigin.X;
  LInteraction.LocalLightOrigin[1] := LOrigin.Y;
  LInteraction.LocalLightOrigin[2] := LOrigin.Z;
  LOrigin := TD3Transform.GlobalPointToLocal(LSpace.ModelMatrix, LView.ViewOrigin);
  LInteraction.LocalViewOrigin[0] := LOrigin.X;
  LInteraction.LocalViewOrigin[1] := LOrigin.Y;
  LInteraction.LocalViewOrigin[2] := LOrigin.Z;
  LInteraction.LocalLightOrigin[3] := 0;
  LInteraction.LocalViewOrigin[3] := 1;
  LInteraction.AmbientLight := LLightMaterial.IsAmbientLight;

  // the base projections may be modified by texture matrix on light stages
  for LIndex := 0 to 3 do
  begin
    LPlane := TD3Transform.GlobalPlaneToLocal(LSpace.ModelMatrix, ALight.Parms.LightProject[LIndex]);
    LLightProject[LIndex][0] := LPlane.A;
    LLightProject[LIndex][1] := LPlane.B;
    LLightProject[LIndex][2] := LPlane.C;
    LLightProject[LIndex][3] := LPlane.D;
  end;

  for LLightStageIndex := 0 to ALight.Material.NumStages - 1 do
  begin
    LLightStage := ALight.Material.Stage(LLightStageIndex);

    // ignore stages that fail the condition
    if LLightRegisters[LLightStage.ConditionRegister] = 0 then
      Continue;

    LInteraction.LightImage := ALight.Material.StageImage(LLightStageIndex);

    for LIndex := 0 to 3 do
      LInteraction.LightProjection[LIndex] := LLightProject[LIndex];
    // now multiply the texgen by the light texture matrix
    if LLightStage.Texture.HasMatrix then
      BakeTextureMatrix(LInteraction.LightProjection,
        TD3StageTexturing.ShaderTextureMatrix(LLightRegisters, LLightStage.Texture));

    LInteraction.BumpImage := nil;
    LInteraction.SpecularImage := nil;
    LInteraction.DiffuseImage := nil;
    for LIndex := 0 to 3 do
    begin
      LInteraction.DiffuseColor[LIndex] := 0;
      LInteraction.SpecularColor[LIndex] := 0;
    end;

    // backEnd.lightScale is calculated so that lightColor[] will never exceed
    // tr.backEndRendererMaxLight
    LLightColor[0] := FViewState.LightScale * LLightRegisters[LLightStage.ColorRegisters[0]];
    LLightColor[1] := FViewState.LightScale * LLightRegisters[LLightStage.ColorRegisters[1]];
    LLightColor[2] := FViewState.LightScale * LLightRegisters[LLightStage.ColorRegisters[2]];
    LLightColor[3] := LLightRegisters[LLightStage.ColorRegisters[3]];

    // go through the individual stages
    for LStageIndex := 0 to ASurface.Material.NumStages - 1 do
    begin
      LStage := ASurface.Material.Stage(LStageIndex);
      case LStage.Lighting of
        TMaterialLighting.Ambient:
          // ignore ambient stages while drawing interactions
          ;
        TMaterialLighting.Bump:
          begin
            // ignore stage that fails the condition
            if LSurfaceRegisters[LStage.ConditionRegister] = 0 then
              Continue;
            // draw any previous interaction
            Submit(LInteraction, ADraw);
            LInteraction.DiffuseImage := nil;
            LInteraction.SpecularImage := nil;
            SetDrawInteraction(LStage, ASurface.Material.StageImage(LStageIndex), LSurfaceRegisters,
              LInteraction.BumpImage, LInteraction.BumpMatrix);
          end;
        TMaterialLighting.Diffuse:
          begin
            // ignore stage that fails the condition
            if LSurfaceRegisters[LStage.ConditionRegister] = 0 then
              Continue;
            if Assigned(LInteraction.DiffuseImage) then
              Submit(LInteraction, ADraw);
            SetDrawInteraction(LStage, ASurface.Material.StageImage(LStageIndex), LSurfaceRegisters,
              LInteraction.DiffuseImage, LInteraction.DiffuseMatrix, LInteraction.DiffuseColor);
            for LIndex := 0 to 3 do
              LInteraction.DiffuseColor[LIndex] := LInteraction.DiffuseColor[LIndex] * LLightColor[LIndex];
            LInteraction.VertexColor := LStage.VertexColor;
          end;
        TMaterialLighting.Specular:
          begin
            // ignore stage that fails the condition
            if LSurfaceRegisters[LStage.ConditionRegister] = 0 then
              Continue;
            if Assigned(LInteraction.SpecularImage) then
              Submit(LInteraction, ADraw);
            SetDrawInteraction(LStage, ASurface.Material.StageImage(LStageIndex), LSurfaceRegisters,
              LInteraction.SpecularImage, LInteraction.SpecularMatrix, LInteraction.SpecularColor);
            for LIndex := 0 to 3 do
              LInteraction.SpecularColor[LIndex] := LInteraction.SpecularColor[LIndex] * LLightColor[LIndex];
            LInteraction.VertexColor := LStage.VertexColor;
          end;
      end;
    end;

    // draw the final interaction
    Submit(LInteraction, ADraw);
  end;

  // unhack depth range if needed
  if LSpace.WeaponDepthHack or (LSpace.ModelDepthHack <> 0) then
    TD3DepthHack.Leave(FDevice, LView);
end;

end.

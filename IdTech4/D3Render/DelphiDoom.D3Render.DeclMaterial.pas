{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a declared material seen by the frontend  }
{                                                                              }
{  Port of the test of the light stages of R_AddLightSurfaces and of the       }
{  registers of R_AddDrawSurf (tr_light.cpp) over the material of             }
{  IdTech4\Decl, of the Doom 3 GPL Source Code.                                }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. This      }
{  unit is derived from the Doom 3 GPL source code and is therefore available  }
{  under the GNU General Public License, version 3 or (at your option) any     }
{  later version, with the additional terms of the Doom 3 Source Code License  }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DeclMaterial;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Decl.Material.Intf, DelphiDoom.Decl.Material.Types, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Material.Intf, DelphiDoom.D3Render.FogMaterial.Intf,
  DelphiDoom.D3Render.MaterialRegisters.Intf,
  DelphiDoom.D3Render.Decal.Types, DelphiDoom.D3Render.DecalMaterial.Intf;

type
  /// <summary>
  ///   A material of the declaration manager as the frontend reads it: the flags are taken once when it is made;
  ///   <c>AddsLight</c> evaluates the registers at every call (the global shader parameters of the view and the
  ///   sound are 0: the view has none)
  /// </summary>
  TD3DeclMaterial = class(TInterfacedObject, ID3RenderMaterial, ID3RenderFogMaterial, ID3RenderDecalMaterial,
    ID3RenderMaterialRegisters)
  strict private
    FMaterial: IDeclMaterial;
    FRegisters: IMaterialRegisters;
    FInfo: TD3MaterialInfo;
    FDecalInfo: TD3DecalInfo;
    function Evaluate(const AShaderParms: TD3ShaderParms; const AGlobalParms: TD3GlobalShaderParms;
      const ATime: Single): TArray<Single>;
    function TestLightStages(var ARegisters: TArray<Single>): Boolean;
    class function SubviewStages(const AMaterial: IDeclMaterial): TArray<TD3SubviewStage>; static;
    class function DecalInfoOf(const AInfo: TMaterialDecalInfo): TD3DecalInfo; static;
  public
    /// <summary>The frontend view of the material <c>AName</c>; the registers may be nil (no stage test)</summary>
    constructor Create(const AName: AnsiString; const AMaterial: IDeclMaterial; const ARegisters: IMaterialRegisters);
    /// <summary>The flags</summary>
    function Info: TD3MaterialInfo;
    /// <summary>The stage test of R_AddLightSurfaces</summary>
    function AddsLight(const AShaderParms: TD3ShaderParms; const ATime: Single): Boolean;
    /// <summary>The alpha of the color of stage 0 (PortalIsFoggedOut); 1 without registers or stages</summary>
    function FogAlpha(const AShaderParms: TD3ShaderParms; const ATime: Single): Single;
    /// <summary>GetDecalInfo</summary>
    function DecalInfo: TD3DecalInfo;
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

implementation

const
  // snap tiny values to zero to avoid lights showing up with the wrong color
  TINY_LIGHT: Single = 0.001;

{ TD3DeclMaterial }

constructor TD3DeclMaterial.Create(const AName: AnsiString; const AMaterial: IDeclMaterial;
  const ARegisters: IMaterialRegisters);
begin
  inherited Create;
  FMaterial := AMaterial;
  FRegisters := ARegisters;
  FInfo.Name := AName;
  FInfo.Sort := AMaterial.GetSort;
  case AMaterial.Coverage of
    TMaterialCoverage.Opaque:
      FInfo.Coverage := TD3MaterialCoverage.Opaque;
    TMaterialCoverage.Perforated:
      FInfo.Coverage := TD3MaterialCoverage.Perforated;
    TMaterialCoverage.Translucent:
      FInfo.Coverage := TD3MaterialCoverage.Translucent;
  else
    FInfo.Coverage := TD3MaterialCoverage.Bad;
  end;
  FInfo.IsDrawn := AMaterial.IsDrawn;
  FInfo.ReceivesLighting := AMaterial.ReceivesLighting;
  FInfo.SurfaceCastsShadow := AMaterial.SurfaceCastsShadow;
  FInfo.NoSelfShadow := AMaterial.TestMaterialFlag(MF_NOSELFSHADOW);
  FInfo.Spectrum := AMaterial.Spectrum;
  FInfo.LightCastsShadows := AMaterial.LightCastsShadows;
  FInfo.IsFogLight := AMaterial.IsFogLight;
  FInfo.IsBlendLight := AMaterial.IsBlendLight;
  FInfo.NoPortalFog := AMaterial.TestMaterialFlag(MF_NOPORTALFOG);
  FInfo.ReceivesLightingOnBackSides := AMaterial.TestMaterialFlag(MF_NOSELFSHADOW) or
    AMaterial.TestMaterialFlag(MF_NOSHADOWS);
  FInfo.LightEffectsBackSides := AMaterial.IsFogLight or AMaterial.IsAmbientLight or AMaterial.IsBlendLight;
  FInfo.ShouldCreateBackSides := AMaterial.ShouldCreateBackSides;
  FInfo.UseUnsmoothedTangents := AMaterial.UseUnsmoothedTangents;
  FInfo.HasDeform := AMaterial.Deform <> TMaterialDeform.None;
  FInfo.AllowOverlays := AMaterial.AllowOverlays;
  FInfo.EntityGui := AMaterial.GetEntityGui;
  FInfo.HasGlobalGui := AMaterial.HasGui and (AMaterial.GetEntityGui = 0);
  if FInfo.HasGlobalGui then
    FInfo.GlobalGuiName := AMaterial.GetGuiName;
  FInfo.HasSubview := AMaterial.HasSubview;
  FInfo.SubviewStages := SubviewStages(AMaterial);
  FDecalInfo := DecalInfoOf(AMaterial.GetDecalInfo);
end;

class function TD3DeclMaterial.SubviewStages(const AMaterial: IDeclMaterial): TArray<TD3SubviewStage>;
var
  LIndex: Integer;
  LKind: TD3SubviewKind;
  LTexture: TMaterialTextureStage;
begin
  Result := nil;
  for LIndex := 0 to AMaterial.GetNumStages - 1 do
  begin
    LTexture := AMaterial.GetStage(LIndex).Texture;
    case LTexture.Dynamic of
      TMaterialDynamicImage.RemoteRender:
        LKind := TD3SubviewKind.RemoteRender;
      TMaterialDynamicImage.MirrorRender:
        LKind := TD3SubviewKind.MirrorRender;
      TMaterialDynamicImage.XRayRender:
        LKind := TD3SubviewKind.XRayRender;
    else
      Continue;
    end;
    Result := Result + [TD3SubviewStage.Make(LKind, LIndex, LTexture.Width, LTexture.Height)];
  end;
end;

class function TD3DeclMaterial.DecalInfoOf(const AInfo: TMaterialDecalInfo): TD3DecalInfo;
var
  LIndex: Integer;
begin
  Result.StayTime := AInfo.StayTime;
  Result.FadeTime := AInfo.FadeTime;
  for LIndex := 0 to 3 do
  begin
    Result.Start[LIndex] := AInfo.Start[LIndex];
    Result.Finish[LIndex] := AInfo.Finish[LIndex];
  end;
end;

function TD3DeclMaterial.DecalInfo: TD3DecalInfo;
begin
  Result := FDecalInfo;
end;

function TD3DeclMaterial.Info: TD3MaterialInfo;
begin
  Result := FInfo;
end;

function TD3DeclMaterial.Evaluate(const AShaderParms: TD3ShaderParms; const AGlobalParms: TD3GlobalShaderParms;
  const ATime: Single): TArray<Single>;
var
  LInput: TMaterialEvaluationInput;
  LIndex: Integer;
begin
  LInput := Default(TMaterialEvaluationInput);
  LInput.Time := ATime;
  for LIndex := 0 to D3_MAX_ENTITY_SHADER_PARMS - 1 do
    LInput.Parms[LIndex] := AShaderParms[LIndex];
  // the expressions read global0..global7 only (Material.cpp: EXP_REG_GLOBAL0..7), the view has 12 parameters
  for LIndex := 0 to High(LInput.GlobalParms) do
    LInput.GlobalParms[LIndex] := AGlobalParms[LIndex];
  FRegisters.EvaluateRegisters(Result, LInput);
end;

function TD3DeclMaterial.EvaluateRegisters(const AShaderParms: TD3ShaderParms;
  const AGlobalParms: TD3GlobalShaderParms; const ATime: Single): TArray<Single>;
begin
  if not Assigned(FRegisters) then
    Exit(nil);
  Result := Evaluate(AShaderParms, AGlobalParms, ATime);
end;

function TD3DeclMaterial.ReferenceShaderParms(const AShaderParms: TD3ShaderParms;
  const AGlobalParms: TD3GlobalShaderParms; const ATime: Single): TD3ShaderParms;
var
  LRegisters: TArray<Single>;
  LStage: TMaterialStage;
  LIndex: Integer;
begin
  Result := AShaderParms;
  if not Assigned(FRegisters) or (FMaterial.GetNumStages = 0) then
    Exit;
  // evaluate the reference shader to find our shader parms
  LRegisters := Evaluate(AShaderParms, AGlobalParms, ATime);
  LStage := FMaterial.GetStage(0);
  for LIndex := 0 to 2 do
    Result[LIndex] := LRegisters[LStage.ColorRegisters[LIndex]];
end;

function TD3DeclMaterial.EvaluateLightRegisters(const AShaderParms: TD3ShaderParms;
  const AGlobalParms: TD3GlobalShaderParms; const ATime: Single; out ARegisters: TArray<Single>): Boolean;
begin
  ARegisters := nil;
  if not Assigned(FRegisters) then
    Exit(True);
  ARegisters := Evaluate(AShaderParms, AGlobalParms, ATime);
  Result := FInfo.IsFogLight or FInfo.IsBlendLight or TestLightStages(ARegisters);
end;

function TD3DeclMaterial.TestLightStages(var ARegisters: TArray<Single>): Boolean;
var
  LStageNum, LIndex: Integer;
  LStage: TMaterialStage;
begin
  for LStageNum := 0 to FMaterial.GetNumStages - 1 do
  begin
    LStage := FMaterial.GetStage(LStageNum);
    // ignore stages that fail the condition
    if ARegisters[LStage.ConditionRegister] = 0 then
      Continue;
    // snap tiny values to zero to avoid lights showing up with the wrong color
    for LIndex := 0 to 2 do
      if ARegisters[LStage.ColorRegisters[LIndex]] < TINY_LIGHT then
        ARegisters[LStage.ColorRegisters[LIndex]] := 0;
    if (ARegisters[LStage.ColorRegisters[0]] > 0) or (ARegisters[LStage.ColorRegisters[1]] > 0) or
      (ARegisters[LStage.ColorRegisters[2]] > 0) then
      Exit(True);
  end;
  // we went through all the stages and didn't find one that adds anything
  Result := False;
end;

function TD3DeclMaterial.FogAlpha(const AShaderParms: TD3ShaderParms; const ATime: Single): Single;
var
  LRegisters: TArray<Single>;
begin
  if not Assigned(FRegisters) or (FMaterial.GetNumStages = 0) then
    Exit(1);
  LRegisters := Evaluate(AShaderParms, Default(TD3GlobalShaderParms), ATime);
  Result := LRegisters[FMaterial.GetStage(0).ColorRegisters[3]];
end;

function TD3DeclMaterial.AddsLight(const AShaderParms: TD3ShaderParms; const ATime: Single): Boolean;
var
  LRegisters: TArray<Single>;
begin
  if not Assigned(FRegisters) then
    Exit(True);
  LRegisters := Evaluate(AShaderParms, Default(TD3GlobalShaderParms), ATime);
  Result := TestLightStages(LRegisters);
end;

end.

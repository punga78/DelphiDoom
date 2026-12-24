{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - a material of the declarations                 }
{                                                                              }
{  The members of idMaterial that the backend reads (Material.h), answered by  }
{  a material of IdTech4\Decl, with the image of every stage and the falloff   }
{  image of a light shader taken from the image manager as ParseMaterial does  }
{  (Material.cpp: lightFalloffImage with TF_DEFAULT, TR_CLAMP, TD_DEFAULT), of }
{  the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a      }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source code }
{  and is therefore available under the GNU General Public License, version 3 }
{  or (at your option) any later version, with the additional terms of the    }
{  Doom 3 Source Code License (Reference\doom3\COPYING.txt: preservation of    }
{  legal notices and trademarks, no use of the licensors' names for publicity, }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.DeclMaterial;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.Decl.Material.Intf,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.ImageResolver.Intf,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.LightMaterial.Intf,
  DelphiDoom.D3Backend.ShaderMaterial.Intf,
  DelphiDoom.D3Backend.MegaTexture.Intf,
  DelphiDoom.D3Backend.MegaTextureLoader.Intf,
  DelphiDoom.D3Backend.MegaTextureMaterial.Intf;

type
  /// <summary>
  ///   ID3BackendMaterial and ID3BackendLightMaterial over a material of the declarations. The images are asked of
  ///   the resolver once, when the material is made (a stage without a map, or one the resolver does not know, has no
  ///   image); without a resolver no stage has an image. The images of the fragment programs of a stage with
  ///   programs are asked in the same way (2026-12-20, slice 6: ID3BackendShaderMaterial), and the mega texture of a
  ///   megaTexture stage of the loader (2026-12-24: ID3BackendMegaTextureMaterial; without a loader no stage has one)
  /// </summary>
  TD3BackendDeclMaterial = class(TInterfacedObject, ID3BackendMaterial, ID3BackendLightMaterial,
    ID3BackendShaderMaterial, ID3BackendMegaTextureMaterial)
  strict private
    FName: AnsiString;
    FMaterial: IDeclMaterial;
    FStageImages: TArray<ID3BackendImage>;
    FFalloffImage: ID3BackendImage;
    FFragmentImages: TArray<TArray<ID3BackendImage>>;
    FMegaTextures: TArray<ID3MegaTexture>;
  public
    /// <summary>
    ///   The material <c>AMaterial</c> (EArgumentNilException if nil) with the name the backend asked for;
    ///   <c>AImages</c> may be nil; no mega texture
    /// </summary>
    constructor Create(const AName: AnsiString; const AMaterial: IDeclMaterial;
      const AImages: ID3BackendImageResolver); overload;
    /// <summary>
    ///   The same with the mega textures of the megaTexture stages made by <c>AMegaTextures</c> when the material is
    ///   made (as ParseStage does); <c>AMegaTextures</c> may be nil
    /// </summary>
    constructor Create(const AName: AnsiString; const AMaterial: IDeclMaterial;
      const AImages: ID3BackendImageResolver; const AMegaTextures: ID3MegaTextureLoader); overload;
    /// <summary>The name asked for</summary>
    function Name: AnsiString;
    /// <summary>idMaterial::IsDrawn</summary>
    function IsDrawn: Boolean;
    /// <summary>idMaterial::Coverage</summary>
    function Coverage: TMaterialCoverage;
    /// <summary>idMaterial::GetSort</summary>
    function Sort: Single;
    /// <summary>idMaterial::TestMaterialFlag</summary>
    function TestMaterialFlag(const AFlag: Integer): Boolean;
    /// <summary>idMaterial::GetPolygonOffset</summary>
    function PolygonOffset: Single;
    /// <summary>idMaterial::GetNumStages</summary>
    function NumStages: Integer;
    /// <summary>idMaterial::GetStage</summary>
    function Stage(const AIndex: Integer): TMaterialStage;
    /// <summary>The image of the stage, nil if none</summary>
    function StageImage(const AIndex: Integer): ID3BackendImage;
    /// <summary>idMaterial::IsAmbientLight</summary>
    function IsAmbientLight: Boolean;
    /// <summary>idMaterial::IsFogLight</summary>
    function IsFogLight: Boolean;
    /// <summary>idMaterial::IsBlendLight</summary>
    function IsBlendLight: Boolean;
    /// <summary>The falloff image of a light shader, nil if the material names none or the resolver has none</summary>
    function LightFalloffImage: ID3BackendImage;
    /// <summary>idMaterial::HasAmbient</summary>
    function HasAmbient: Boolean;
    /// <summary>idMaterial::IsPortalSky</summary>
    function IsPortalSky: Boolean;
    /// <summary>idMaterial::SuppressInSubview</summary>
    function SuppressInSubview: Boolean;
    /// <summary>idMaterial::GetCullType</summary>
    function CullType: TMaterialCullType;
    /// <summary>The index of the bump stage, -1 if none</summary>
    function BumpStageIndex: Integer;
    /// <summary>idMaterial::GetTexGenRegisters</summary>
    function TexGenRegister(const AIndex: Integer): Integer;
    /// <summary>The image of a fragment program of a stage, nil if none</summary>
    function FragmentProgramImage(const AStage, AImage: Integer): ID3BackendImage;
    /// <summary>The mega texture of a stage, nil if none</summary>
    function StageMegaTexture(const AStage: Integer): ID3MegaTexture;
    /// <summary>The material of the declarations</summary>
    property Material: IDeclMaterial read FMaterial;
  end;

implementation

uses
  System.SysUtils;

resourcestring
  SDeclMaterialNil = 'A material of the backend needs the material of the declarations';

{ TD3BackendDeclMaterial }

constructor TD3BackendDeclMaterial.Create(const AName: AnsiString; const AMaterial: IDeclMaterial;
  const AImages: ID3BackendImageResolver);
begin
  Create(AName, AMaterial, AImages, nil);
end;

constructor TD3BackendDeclMaterial.Create(const AName: AnsiString; const AMaterial: IDeclMaterial;
  const AImages: ID3BackendImageResolver; const AMegaTextures: ID3MegaTextureLoader);
var
  LIndex, LImage: Integer;
  LStage: TMaterialStage;
  LFalloff: TMaterialImageReference;
begin
  inherited Create;
  if not Assigned(AMaterial) then
    raise EArgumentNilException.Create(SDeclMaterialNil);
  FName := AName;
  FMaterial := AMaterial;
  SetLength(FStageImages, AMaterial.GetNumStages);
  SetLength(FFragmentImages, AMaterial.GetNumStages);
  SetLength(FMegaTextures, AMaterial.GetNumStages);
  if Assigned(AMegaTextures) then
    for LIndex := 0 to High(FMegaTextures) do
    begin
      LStage := AMaterial.GetStage(LIndex);
      // ParseStage: new idMegaTexture and InitFromMegaFile, in the order of the stages
      if LStage.NewStage.MegaTexture <> '' then
        FMegaTextures[LIndex] := AMegaTextures.Load(LStage.NewStage.MegaTexture);
    end;
  if not Assigned(AImages) then
    Exit;
  for LIndex := 0 to High(FStageImages) do
  begin
    LStage := AMaterial.GetStage(LIndex);
    if LStage.Texture.HasImage then
      FStageImages[LIndex] := AImages.ResolveImage(LStage.Texture.Image);
    if LStage.HasNewStage then
    begin
      SetLength(FFragmentImages[LIndex], LStage.NewStage.NumFragmentImages);
      // a fragmentMap index that the material skips is NULL in the original
      for LImage := 0 to LStage.NewStage.NumFragmentImages - 1 do
        if LStage.NewStage.FragmentImages[LImage].Name <> '' then
          FFragmentImages[LIndex][LImage] := AImages.ResolveImage(LStage.NewStage.FragmentImages[LImage]);
    end;
  end;
  if AMaterial.GetLightFalloffImageName <> '' then
  begin
    // ParseMaterial: ImageFromFile( str, TF_DEFAULT, false, TR_CLAMP, TD_DEFAULT )
    LFalloff := Default(TMaterialImageReference);
    LFalloff.Name := AMaterial.GetLightFalloffImageName;
    LFalloff.Filter := TMaterialTextureFilter.Default;
    LFalloff.RepeatMode := TMaterialTextureRepeat.Clamp;
    LFalloff.Depth := TMaterialTextureDepth.Default;
    LFalloff.CubeMap := TMaterialCubeMap.Flat2D;
    FFalloffImage := AImages.ResolveImage(LFalloff);
  end;
end;

function TD3BackendDeclMaterial.Name: AnsiString;
begin
  Result := FName;
end;

function TD3BackendDeclMaterial.IsDrawn: Boolean;
begin
  Result := FMaterial.IsDrawn;
end;

function TD3BackendDeclMaterial.Coverage: TMaterialCoverage;
begin
  Result := FMaterial.Coverage;
end;

function TD3BackendDeclMaterial.Sort: Single;
begin
  Result := FMaterial.GetSort;
end;

function TD3BackendDeclMaterial.TestMaterialFlag(const AFlag: Integer): Boolean;
begin
  Result := FMaterial.TestMaterialFlag(AFlag);
end;

function TD3BackendDeclMaterial.PolygonOffset: Single;
begin
  Result := FMaterial.GetPolygonOffset;
end;

function TD3BackendDeclMaterial.NumStages: Integer;
begin
  Result := Length(FStageImages);
end;

function TD3BackendDeclMaterial.Stage(const AIndex: Integer): TMaterialStage;
begin
  Result := FMaterial.GetStage(AIndex);
end;

function TD3BackendDeclMaterial.StageImage(const AIndex: Integer): ID3BackendImage;
begin
  Result := FStageImages[AIndex];
end;

function TD3BackendDeclMaterial.IsAmbientLight: Boolean;
begin
  Result := FMaterial.IsAmbientLight;
end;

function TD3BackendDeclMaterial.IsFogLight: Boolean;
begin
  Result := FMaterial.IsFogLight;
end;

function TD3BackendDeclMaterial.IsBlendLight: Boolean;
begin
  Result := FMaterial.IsBlendLight;
end;

function TD3BackendDeclMaterial.LightFalloffImage: ID3BackendImage;
begin
  Result := FFalloffImage;
end;

function TD3BackendDeclMaterial.HasAmbient: Boolean;
begin
  Result := FMaterial.HasAmbient;
end;

function TD3BackendDeclMaterial.IsPortalSky: Boolean;
begin
  Result := FMaterial.IsPortalSky;
end;

function TD3BackendDeclMaterial.SuppressInSubview: Boolean;
begin
  Result := FMaterial.SuppressInSubview;
end;

function TD3BackendDeclMaterial.CullType: TMaterialCullType;
begin
  Result := FMaterial.GetCullType;
end;

function TD3BackendDeclMaterial.BumpStageIndex: Integer;
begin
  Result := FMaterial.GetBumpStageIndex;
end;

function TD3BackendDeclMaterial.TexGenRegister(const AIndex: Integer): Integer;
begin
  Result := FMaterial.GetTexGenRegister(AIndex);
end;

function TD3BackendDeclMaterial.FragmentProgramImage(const AStage, AImage: Integer): ID3BackendImage;
begin
  if AImage < Length(FFragmentImages[AStage]) then
    Result := FFragmentImages[AStage][AImage]
  else
    Result := nil;
end;

function TD3BackendDeclMaterial.StageMegaTexture(const AStage: Integer): ID3MegaTexture;
begin
  Result := FMegaTextures[AStage];
end;

end.

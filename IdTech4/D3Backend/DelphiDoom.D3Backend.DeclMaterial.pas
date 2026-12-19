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
  DelphiDoom.D3Backend.LightMaterial.Intf;

type
  /// <summary>
  ///   ID3BackendMaterial and ID3BackendLightMaterial over a material of the declarations. The images are asked of
  ///   the resolver once, when the material is made (a stage without a map, or one the resolver does not know, has no
  ///   image); without a resolver no stage has an image
  /// </summary>
  TD3BackendDeclMaterial = class(TInterfacedObject, ID3BackendMaterial, ID3BackendLightMaterial)
  strict private
    FName: AnsiString;
    FMaterial: IDeclMaterial;
    FStageImages: TArray<ID3BackendImage>;
    FFalloffImage: ID3BackendImage;
  public
    /// <summary>
    ///   The material <c>AMaterial</c> (EArgumentNilException if nil) with the name the backend asked for;
    ///   <c>AImages</c> may be nil
    /// </summary>
    constructor Create(const AName: AnsiString; const AMaterial: IDeclMaterial;
      const AImages: ID3BackendImageResolver);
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
var
  LIndex: Integer;
  LStage: TMaterialStage;
  LFalloff: TMaterialImageReference;
begin
  inherited Create;
  if not Assigned(AMaterial) then
    raise EArgumentNilException.Create(SDeclMaterialNil);
  FName := AName;
  FMaterial := AMaterial;
  SetLength(FStageImages, AMaterial.GetNumStages);
  if not Assigned(AImages) then
    Exit;
  for LIndex := 0 to High(FStageImages) do
  begin
    LStage := AMaterial.GetStage(LIndex);
    if LStage.Texture.HasImage then
      FStageImages[LIndex] := AImages.ResolveImage(LStage.Texture.Image);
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

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - what to draw of a material                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.MaterialPicker;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Decl.Intf, DelphiDoom.Decl.Material.Intf, DelphiDoom.Decl.Material.Types,
  DelphiDoom.Doom3.View.Types;

type
  /// <summary>
  ///   Takes from a material the one image the viewer draws: the one of the diffuse stage, else of the first stage
  ///   that is not a bump or specular map, else the image of the editor
  /// </summary>
  TD3ViewMaterialPicker = class
  strict private
    FDecls: IDeclFinder;
    function ImageOfFile(const AName: AnsiString): string;
    function ImageOf(const AStage: TMaterialStage): string;
    function TryPickStage(const AMaterial: IDeclMaterial; out AStage: TMaterialStage; out AImage: string): Boolean;
  public
    /// <summary>Over the declarations; EArgumentNilException when nil</summary>
    constructor Create(const ADecls: IDeclFinder);
    /// <summary>What to draw for the material of a surface</summary>
    function Pick(const AName: AnsiString): TD3ViewMaterial;
  end;

implementation

uses
  DelphiDoom.Decl.Types, DelphiDoom.Doom3.View.ImageProgram;

constructor TD3ViewMaterialPicker.Create(const ADecls: IDeclFinder);
begin
  inherited Create;
  if not Assigned(ADecls) then
    raise EArgumentNilException.Create('ADecls');
  FDecls := ADecls;
end;

function TD3ViewMaterialPicker.ImageOfFile(const AName: AnsiString): string;
begin
  Result := TD3ViewImageProgram.FirstImage(string(AName));
  // the images the renderer makes (_white, _default, _currentRender) are not files
  if Result.StartsWith('_') then
    Result := '';
end;

function TD3ViewMaterialPicker.ImageOf(const AStage: TMaterialStage): string;
begin
  Result := '';
  if AStage.Texture.HasImage and (AStage.Texture.Image.CubeMap = TMaterialCubeMap.Flat2D) then
    Result := ImageOfFile(AStage.Texture.Image.Name);
end;

function TD3ViewMaterialPicker.TryPickStage(const AMaterial: IDeclMaterial; out AStage: TMaterialStage;
  out AImage: string): Boolean;
const
  // first the diffuse stages, then the plain ones
  WANTED: array[0..1] of TMaterialLighting = (TMaterialLighting.Diffuse, TMaterialLighting.Ambient);
var
  LLighting: TMaterialLighting;
  LIndex: Integer;
  LStage: TMaterialStage;
begin
  AStage := Default(TMaterialStage);
  AImage := '';
  for LLighting in WANTED do
    for LIndex := 0 to AMaterial.GetNumStages - 1 do
    begin
      LStage := AMaterial.GetStage(LIndex);
      if LStage.Lighting = LLighting then
      begin
        AImage := ImageOf(LStage);
        if AImage <> '' then
        begin
          AStage := LStage;
          Exit(True);
        end;
      end;
    end;
  Result := False;
end;

function TD3ViewMaterialPicker.Pick(const AName: AnsiString): TD3ViewMaterial;
var
  LMaterial: IDeclMaterial;
  LStage: TMaterialStage;
begin
  Result := Default(TD3ViewMaterial);
  Result.Visible := True;
  Result.BlendBits := GLS_SRCBLEND_SRC_ALPHA or GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA;
  if not Supports(FDecls.FindType(DECL_MATERIAL, AName), IDeclMaterial, LMaterial) then
    Exit;
  if not LMaterial.IsDrawn or LMaterial.IsPortalSky then
  begin
    Result.Visible := False;
    Exit;
  end;
  case LMaterial.Coverage of
    TMaterialCoverage.Perforated:
      Result.Mode := vdmAlphaTest;
    TMaterialCoverage.Translucent:
      Result.Mode := vdmBlended;
  else
    Result.Mode := vdmOpaque;
  end;
  Result.PolygonOffset := LMaterial.TestMaterialFlag(MF_POLYGONOFFSET) or (Result.Mode = vdmBlended);
  if TryPickStage(LMaterial, LStage, Result.ImageName) then
  begin
    Result.Clamp := LStage.Texture.Image.RepeatMode <> TMaterialTextureRepeat.Repeated;
    // a diffuse stage has no blend of its own; a plain one says how it goes over what is behind
    if (Result.Mode = vdmBlended) and (LStage.Lighting = TMaterialLighting.Ambient) then
      Result.BlendBits := LStage.DrawStateBits and (GLS_SRCBLEND_BITS or GLS_DSTBLEND_BITS);
  end
  else
    Result.ImageName := ImageOfFile(LMaterial.GetEditorImageName);
end;

end.

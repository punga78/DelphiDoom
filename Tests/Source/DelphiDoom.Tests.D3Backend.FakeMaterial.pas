{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - a material                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeMaterial;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.LightMaterial.Intf,
  DelphiDoom.D3Backend.ShaderMaterial.Intf;

type
  /// <summary>
  ///   ID3BackendMaterial, ID3BackendShaderMaterial and ID3BackendLightMaterial for the tests: the members are fields
  ///   set by the test, the stages are added. By default it has ambient stages, is front sided and has no bump stage
  /// </summary>
  TTestD3BackendMaterial = class(TInterfacedObject, ID3BackendMaterial, ID3BackendShaderMaterial,
    ID3BackendLightMaterial)
  strict private
    FName: AnsiString;
    FDrawn: Boolean;
    FCoverage: TMaterialCoverage;
    FSort: Single;
    FFlags: Integer;
    FPolygonOffset: Single;
    FStages: TArray<TMaterialStage>;
    FImages: TArray<ID3BackendImage>;
    FFragmentImages: TArray<TArray<ID3BackendImage>>;
    FHasAmbient: Boolean;
    FPortalSky: Boolean;
    FSuppressInSubview: Boolean;
    FCullType: TMaterialCullType;
    FBumpStage: Integer;
    FTexGenRegisters: array[0..3] of Integer;
    FFogLight: Boolean;
    FBlendLight: Boolean;
    FFalloffImage: ID3BackendImage;
    FAmbientLight: Boolean;
  public
    /// <summary>A material without stages</summary>
    constructor Create(const AName: AnsiString; const ADrawn: Boolean; const ACoverage: TMaterialCoverage;
      const ASort: Single; const AFlags: Integer; const APolygonOffset: Single);
    /// <summary>Adds a stage and its image (nil for none)</summary>
    procedure AddStage(const AStage: TMaterialStage; const AImage: ID3BackendImage);
    /// <summary>Changes the last stage added (its image stays)</summary>
    procedure ReplaceLastStage(const AStage: TMaterialStage);
    /// <summary>Adds an image of a fragment program to the last stage (nil for a NULL slot)</summary>
    procedure AddFragmentImage(const AImage: ID3BackendImage);
    /// <summary>The members of the shader passes</summary>
    procedure SetShaderMembers(const AHasAmbient, APortalSky, ASuppressInSubview: Boolean;
      const ACullType: TMaterialCullType; const ABumpStage: Integer);
    /// <summary>The registers of the texgen</summary>
    procedure SetTexGenRegisters(const AFirst, ASecond, AThird: Integer);
    /// <summary>The members of a light shader</summary>
    procedure SetLightMembers(const AFogLight, ABlendLight: Boolean; const AFalloffImage: ID3BackendImage);
    /// <summary>An ambient light (2026-12-20, slice 5: the interactions)</summary>
    procedure SetAmbientLight(const AValue: Boolean);
    /// <summary>The name</summary>
    function Name: AnsiString;
    /// <summary>Drawn</summary>
    function IsDrawn: Boolean;
    /// <summary>The coverage</summary>
    function Coverage: TMaterialCoverage;
    /// <summary>The sort</summary>
    function Sort: Single;
    /// <summary>The flags given</summary>
    function TestMaterialFlag(const AFlag: Integer): Boolean;
    /// <summary>The polygon offset</summary>
    function PolygonOffset: Single;
    /// <summary>The stages added</summary>
    function NumStages: Integer;
    /// <summary>A stage</summary>
    function Stage(const AIndex: Integer): TMaterialStage;
    /// <summary>The image of a stage</summary>
    function StageImage(const AIndex: Integer): ID3BackendImage;
    /// <summary>HasAmbient given</summary>
    function HasAmbient: Boolean;
    /// <summary>IsPortalSky given</summary>
    function IsPortalSky: Boolean;
    /// <summary>SuppressInSubview given</summary>
    function SuppressInSubview: Boolean;
    /// <summary>The cull type given</summary>
    function CullType: TMaterialCullType;
    /// <summary>The bump stage given, -1 by default</summary>
    function BumpStageIndex: Integer;
    /// <summary>The register of the texgen given</summary>
    function TexGenRegister(const AIndex: Integer): Integer;
    /// <summary>The image of a fragment program added</summary>
    function FragmentProgramImage(const AStage, AImage: Integer): ID3BackendImage;
    /// <summary>The ambient light given (not one by default)</summary>
    function IsAmbientLight: Boolean;
    /// <summary>The fog light given</summary>
    function IsFogLight: Boolean;
    /// <summary>The blend light given</summary>
    function IsBlendLight: Boolean;
    /// <summary>The falloff image given</summary>
    function LightFalloffImage: ID3BackendImage;
  end;

implementation

{ TTestD3BackendMaterial }

constructor TTestD3BackendMaterial.Create(const AName: AnsiString; const ADrawn: Boolean;
  const ACoverage: TMaterialCoverage; const ASort: Single; const AFlags: Integer; const APolygonOffset: Single);
begin
  inherited Create;
  FName := AName;
  FDrawn := ADrawn;
  FCoverage := ACoverage;
  FSort := ASort;
  FFlags := AFlags;
  FPolygonOffset := APolygonOffset;
  FHasAmbient := True;
  FCullType := TMaterialCullType.FrontSided;
  FBumpStage := -1;
end;

procedure TTestD3BackendMaterial.AddStage(const AStage: TMaterialStage; const AImage: ID3BackendImage);
begin
  FStages := FStages + [AStage];
  FImages := FImages + [AImage];
  SetLength(FFragmentImages, Length(FStages));
end;

procedure TTestD3BackendMaterial.ReplaceLastStage(const AStage: TMaterialStage);
begin
  FStages[High(FStages)] := AStage;
end;

procedure TTestD3BackendMaterial.AddFragmentImage(const AImage: ID3BackendImage);
begin
  FFragmentImages[High(FFragmentImages)] := FFragmentImages[High(FFragmentImages)] + [AImage];
end;

procedure TTestD3BackendMaterial.SetShaderMembers(const AHasAmbient, APortalSky, ASuppressInSubview: Boolean;
  const ACullType: TMaterialCullType; const ABumpStage: Integer);
begin
  FHasAmbient := AHasAmbient;
  FPortalSky := APortalSky;
  FSuppressInSubview := ASuppressInSubview;
  FCullType := ACullType;
  FBumpStage := ABumpStage;
end;

procedure TTestD3BackendMaterial.SetTexGenRegisters(const AFirst, ASecond, AThird: Integer);
begin
  FTexGenRegisters[0] := AFirst;
  FTexGenRegisters[1] := ASecond;
  FTexGenRegisters[2] := AThird;
end;

procedure TTestD3BackendMaterial.SetLightMembers(const AFogLight, ABlendLight: Boolean;
  const AFalloffImage: ID3BackendImage);
begin
  FFogLight := AFogLight;
  FBlendLight := ABlendLight;
  FFalloffImage := AFalloffImage;
end;

function TTestD3BackendMaterial.Name: AnsiString;
begin
  Result := FName;
end;

function TTestD3BackendMaterial.IsDrawn: Boolean;
begin
  Result := FDrawn;
end;

function TTestD3BackendMaterial.Coverage: TMaterialCoverage;
begin
  Result := FCoverage;
end;

function TTestD3BackendMaterial.Sort: Single;
begin
  Result := FSort;
end;

function TTestD3BackendMaterial.TestMaterialFlag(const AFlag: Integer): Boolean;
begin
  Result := FFlags and AFlag <> 0;
end;

function TTestD3BackendMaterial.PolygonOffset: Single;
begin
  Result := FPolygonOffset;
end;

function TTestD3BackendMaterial.NumStages: Integer;
begin
  Result := Length(FStages);
end;

function TTestD3BackendMaterial.Stage(const AIndex: Integer): TMaterialStage;
begin
  Result := FStages[AIndex];
end;

function TTestD3BackendMaterial.StageImage(const AIndex: Integer): ID3BackendImage;
begin
  Result := FImages[AIndex];
end;

function TTestD3BackendMaterial.HasAmbient: Boolean;
begin
  Result := FHasAmbient;
end;

function TTestD3BackendMaterial.IsPortalSky: Boolean;
begin
  Result := FPortalSky;
end;

function TTestD3BackendMaterial.SuppressInSubview: Boolean;
begin
  Result := FSuppressInSubview;
end;

function TTestD3BackendMaterial.CullType: TMaterialCullType;
begin
  Result := FCullType;
end;

function TTestD3BackendMaterial.BumpStageIndex: Integer;
begin
  Result := FBumpStage;
end;

function TTestD3BackendMaterial.TexGenRegister(const AIndex: Integer): Integer;
begin
  Result := FTexGenRegisters[AIndex];
end;

function TTestD3BackendMaterial.FragmentProgramImage(const AStage, AImage: Integer): ID3BackendImage;
begin
  if AImage < Length(FFragmentImages[AStage]) then
    Result := FFragmentImages[AStage][AImage]
  else
    Result := nil;
end;

function TTestD3BackendMaterial.IsAmbientLight: Boolean;
begin
  Result := FAmbientLight;
end;

procedure TTestD3BackendMaterial.SetAmbientLight(const AValue: Boolean);
begin
  FAmbientLight := AValue;
end;

function TTestD3BackendMaterial.IsFogLight: Boolean;
begin
  Result := FFogLight;
end;

function TTestD3BackendMaterial.IsBlendLight: Boolean;
begin
  Result := FBlendLight;
end;

function TTestD3BackendMaterial.LightFalloffImage: ID3BackendImage;
begin
  Result := FFalloffImage;
end;

end.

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
  DelphiDoom.D3Backend.Material.Intf;

type
  /// <summary>ID3BackendMaterial for the tests: the members are fields set by the test, the stages are added</summary>
  TTestD3BackendMaterial = class(TInterfacedObject, ID3BackendMaterial)
  strict private
    FName: AnsiString;
    FDrawn: Boolean;
    FCoverage: TMaterialCoverage;
    FSort: Single;
    FFlags: Integer;
    FPolygonOffset: Single;
    FStages: TArray<TMaterialStage>;
    FImages: TArray<ID3BackendImage>;
  public
    /// <summary>A material without stages</summary>
    constructor Create(const AName: AnsiString; const ADrawn: Boolean; const ACoverage: TMaterialCoverage;
      const ASort: Single; const AFlags: Integer; const APolygonOffset: Single);
    /// <summary>Adds a stage and its image (nil for none)</summary>
    procedure AddStage(const AStage: TMaterialStage; const AImage: ID3BackendImage);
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
end;

procedure TTestD3BackendMaterial.AddStage(const AStage: TMaterialStage; const AImage: ID3BackendImage);
begin
  FStages := FStages + [AStage];
  FImages := FImages + [AImage];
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

end.

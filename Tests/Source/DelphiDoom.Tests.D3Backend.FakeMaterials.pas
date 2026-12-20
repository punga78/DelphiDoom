{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the materials by name             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeMaterials;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.Materials.Intf;

type
  /// <summary>
  ///   ID3BackendMaterials for the tests: every name is an opaque drawn material with one stage whose colours are the
  ///   registers 0, 1, 2 and 3, made once; the names asked are kept in order
  /// </summary>
  TTestD3BackendMaterials = class(TInterfacedObject, ID3BackendMaterials)
  strict private
    FMaterials: TDictionary<AnsiString, ID3BackendMaterial>;
    FNames: TList<AnsiString>;
  public
    /// <summary>No material</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The material of the name, made the first time</summary>
    function FindMaterial(const AName: AnsiString): ID3BackendMaterial;
    /// <summary>The names asked, every time</summary>
    property Names: TList<AnsiString> read FNames;
  end;

implementation

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.Tests.D3Backend.FakeMaterial;

{ TTestD3BackendMaterials }

constructor TTestD3BackendMaterials.Create;
begin
  inherited Create;
  FMaterials := TDictionary<AnsiString, ID3BackendMaterial>.Create;
  FNames := TList<AnsiString>.Create;
end;

destructor TTestD3BackendMaterials.Destroy;
begin
  FNames.Free;
  FMaterials.Free;
  inherited Destroy;
end;

function TTestD3BackendMaterials.FindMaterial(const AName: AnsiString): ID3BackendMaterial;
var
  LMaterial: TTestD3BackendMaterial;
  LStage: TMaterialStage;
  LIndex: Integer;
begin
  FNames.Add(AName);
  if FMaterials.TryGetValue(AName, Result) then
    Exit;
  LMaterial := TTestD3BackendMaterial.Create(AName, True, TMaterialCoverage.Opaque, 0, 0, 0);
  Result := LMaterial;
  LStage := Default(TMaterialStage);
  for LIndex := 0 to 3 do
    LStage.ColorRegisters[LIndex] := LIndex;
  // a name of the skies has a skybox stage (the dynamic texture coordinates of the adapter)
  if Copy(string(AName), 1, 4) = 'sky/' then
    LStage.Texture.Texgen := TMaterialTexgen.SkyboxCube;
  LMaterial.AddStage(LStage, nil);
  FMaterials.Add(AName, Result);
end;

end.

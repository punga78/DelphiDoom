{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the materials of a world without          }
{  declarations                                                                }
{                                                                              }
{  Every name is a plain opaque material: the frontend still works when the    }
{  world was made without a declaration manager. Written for the repository.   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DefaultMaterials;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.D3Render.Material.Intf, DelphiDoom.D3Render.Materials.Intf;

type
  /// <summary>
  ///   Gives for every name an opaque material that is drawn, lit and casts shadows, with sort SS_OPAQUE and light
  ///   stages that always add light (TD3FixedMaterial.OpaqueInfo); the same object for the same name
  /// </summary>
  TD3DefaultMaterials = class(TInterfacedObject, ID3RenderMaterials)
  strict private
    FMaterials: TDictionary<AnsiString, ID3RenderMaterial>;
  public
    /// <summary>No material made yet</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The opaque material with that name</summary>
    function FindMaterial(const AName: AnsiString): ID3RenderMaterial;
  end;

implementation

uses
  DelphiDoom.D3Render.FixedMaterial;

{ TD3DefaultMaterials }

constructor TD3DefaultMaterials.Create;
begin
  inherited Create;
  FMaterials := TDictionary<AnsiString, ID3RenderMaterial>.Create;
end;

destructor TD3DefaultMaterials.Destroy;
begin
  FMaterials.Free;
  inherited Destroy;
end;

function TD3DefaultMaterials.FindMaterial(const AName: AnsiString): ID3RenderMaterial;
begin
  if not FMaterials.TryGetValue(AName, Result) then
  begin
    Result := TD3FixedMaterial.Create(TD3FixedMaterial.OpaqueInfo(AName));
    FMaterials.Add(AName, Result);
  end;
end;

end.

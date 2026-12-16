{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - where the frontend finds its materials    }
{  (contract)                                                                  }
{                                                                              }
{  declManager->FindMaterial for the frontend. Written for the repository.     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Materials.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Material.Intf;

type
  /// <summary>Finds the materials by name (declManager->FindMaterial)</summary>
  ID3RenderMaterials = interface
    ['{4D61B0C2-7E35-4A18-9F2C-3B5E8D10A702}']
    /// <summary>The material with that name; a name not declared gives the default material (never nil)</summary>
    function FindMaterial(const AName: AnsiString): ID3RenderMaterial;
  end;

implementation

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the materials by name (contract)               }
{                                                                              }
{  declManager->FindMaterial as the backend reads it. Written for the          }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Materials.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Material.Intf;

type
  /// <summary>The materials of the backend by name</summary>
  ID3BackendMaterials = interface
    ['{2A64F1C8-93D0-4B57-8E2F-6C15A7B9D403}']
    /// <summary>
    ///   The material with that name, one object for each name; a name that is not declared gives the default material
    ///   (never nil), as declManager->FindMaterial
    /// </summary>
    function FindMaterial(const AName: AnsiString): ID3BackendMaterial;
  end;

implementation

end.

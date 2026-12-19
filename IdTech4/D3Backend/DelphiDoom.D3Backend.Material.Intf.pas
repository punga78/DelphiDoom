{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the material of a surface (contract)           }
{                                                                              }
{  The members of idMaterial that the passes read, with the image of every     }
{  stage already resolved. Written for the repository.                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Material.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf;

type
  /// <summary>
  ///   The material of a surface or of a light as the backend reads it (idMaterial). The stages are those of
  ///   IdTech4\Decl (shaderStage_t); the image of a stage is the one the image manager gives for it
  /// </summary>
  ID3BackendMaterial = interface
    ['{D84A1F63-0C2E-4B75-A9D8-6E3B57C1F092}']
    /// <summary>The name of the material</summary>
    function Name: AnsiString;
    /// <summary>idMaterial::IsDrawn: it has stages, or it is a gui or a subview</summary>
    function IsDrawn: Boolean;
    /// <summary>idMaterial::Coverage</summary>
    function Coverage: TMaterialCoverage;
    /// <summary>idMaterial::GetSort</summary>
    function Sort: Single;
    /// <summary>idMaterial::TestMaterialFlag (MF_POLYGONOFFSET...)</summary>
    function TestMaterialFlag(const AFlag: Integer): Boolean;
    /// <summary>idMaterial::GetPolygonOffset</summary>
    function PolygonOffset: Single;
    /// <summary>idMaterial::GetNumStages</summary>
    function NumStages: Integer;
    /// <summary>idMaterial::GetStage</summary>
    function Stage(const AIndex: Integer): TMaterialStage;
    /// <summary>pStage->texture.image of the stage; nil if the stage has no image</summary>
    function StageImage(const AIndex: Integer): ID3BackendImage;
  end;

implementation

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the mega textures of a material (contract)     }
{                                                                              }
{  newStage->megaTexture of the stages of idMaterial, asked by                 }
{  RB_STD_T_RenderShaderPasses. Written for the repository.                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTextureMaterial.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.MegaTexture.Intf;

type
  /// <summary>
  ///   A material whose megaTexture stages have their idMegaTexture (get it with
  ///   <c>Supports(Material, ID3BackendMegaTextureMaterial, ...)</c>; a material without it has none)
  /// </summary>
  ID3BackendMegaTextureMaterial = interface
    ['{19F4B6E2-7C3A-4D58-8E01-A6D3C95B7F24}']
    /// <summary>
    ///   newStage->megaTexture of the stage AStage: nil if the stage names none or its file could not be loaded
    /// </summary>
    function StageMegaTexture(const AStage: Integer): ID3MegaTexture;
  end;

implementation

end.

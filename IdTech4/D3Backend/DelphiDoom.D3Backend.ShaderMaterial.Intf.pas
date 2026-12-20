{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the material of the shader passes (contract)   }
{                                                                              }
{  The members of idMaterial that RB_STD_DrawShaderPasses,                     }
{  RB_STD_T_RenderShaderPasses and the texgens of a stage read beyond          }
{  ID3BackendMaterial (slice 6 of docs\DOOM3_BACKEND_ARB2.md). Written for the }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ShaderMaterial.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf;

type
  /// <summary>
  ///   A material read by the shader passes (get it with <c>Supports(Material, ID3BackendShaderMaterial, ...)</c>; a
  ///   material without it is an ED3BackendException for the passes, never a default)
  /// </summary>
  ID3BackendShaderMaterial = interface
    ['{2E6D8B41-A05C-4F97-8C23-71B9E4D06A5F}']
    /// <summary>idMaterial::HasAmbient: a stage that is not a light stage</summary>
    function HasAmbient: Boolean;
    /// <summary>idMaterial::IsPortalSky</summary>
    function IsPortalSky: Boolean;
    /// <summary>idMaterial::SuppressInSubview</summary>
    function SuppressInSubview: Boolean;
    /// <summary>idMaterial::GetCullType</summary>
    function CullType: TMaterialCullType;
    /// <summary>idMaterial::GetBumpStage: the index of the bump stage, -1 if none</summary>
    function BumpStageIndex: Integer;
    /// <summary>idMaterial::GetTexGenRegisters()[AIndex]: the registers of a wobble sky (0..3)</summary>
    function TexGenRegister(const AIndex: Integer): Integer;
    /// <summary>
    ///   newStage->fragmentProgramImages[AImage] of the stage AStage: nil if the image manager has none (the slot is
    ///   then skipped, as the NULL of the original)
    /// </summary>
    function FragmentProgramImage(const AStage, AImage: Integer): ID3BackendImage;
  end;

implementation

end.

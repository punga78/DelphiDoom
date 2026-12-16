{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a material seen by the frontend           }
{  (contract)                                                                  }
{                                                                              }
{  What the frontend of the renderer asks of a material (idMaterial): its      }
{  flags and whether a light material adds any light. Written for the          }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Material.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types;

type
  /// <summary>A material seen by the frontend</summary>
  ID3RenderMaterial = interface
    ['{4D61B0C2-7E35-4A18-9F2C-3B5E8D10A701}']
    /// <summary>The flags and the sort</summary>
    function Info: TD3MaterialInfo;
    /// <summary>
    ///   For a light material: true when a stage whose condition holds has a red, green or blue above zero once the
    ///   registers are evaluated with the shader parameters at the time in seconds (values below 0.001 count as 0,
    ///   as R_AddLightSurfaces snaps them). A light that adds nothing is taken off the view
    /// </summary>
    function AddsLight(const AShaderParms: TD3ShaderParms; const ATime: Single): Boolean;
  end;

implementation

end.

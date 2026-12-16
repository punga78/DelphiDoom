{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the density of a fog light (contract)     }
{                                                                              }
{  What PortalIsFoggedOut asks of the material of a fog light: the alpha of    }
{  the color of its first stage once the registers are evaluated. Written for  }
{  the repository.                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.FogMaterial.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types;

type
  /// <summary>
  ///   A material that can say the density of its fog. A material without it is taken with the default fog
  ///   distance (the alpha left at 1)
  /// </summary>
  ID3RenderFogMaterial = interface
    ['{8B2F64D1-35C9-4E70-A1B6-0D9C27E4F583}']
    /// <summary>
    ///   The alpha register of the color of stage 0 with the registers evaluated with the shader parameters at the
    ///   time in seconds; 1 when there is no stage. Above 1 it is the distance at which the fog is opaque
    /// </summary>
    function FogAlpha(const AShaderParms: TD3ShaderParms; const ATime: Single): Single;
  end;

implementation

end.

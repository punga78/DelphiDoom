{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the material of a light (contract)             }
{                                                                              }
{  The members of idMaterial that the light passes read of a light shader.    }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.LightMaterial.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Image.Intf;

type
  /// <summary>
  ///   A material read as the shader of a light (get it with <c>Supports(Material, ID3BackendLightMaterial, ...)</c>):
  ///   the kind of light and the falloff image that the interactions, the fog and the blend lights use
  /// </summary>
  ID3BackendLightMaterial = interface
    ['{7F2C9D04-81B6-4A3E-95C7-D0E14A6B38F2}']
    /// <summary>idMaterial::IsAmbientLight</summary>
    function IsAmbientLight: Boolean;
    /// <summary>idMaterial::IsFogLight</summary>
    function IsFogLight: Boolean;
    /// <summary>idMaterial::IsBlendLight</summary>
    function IsBlendLight: Boolean;
    /// <summary>idMaterial::LightFalloffImage; nil if the image manager has none</summary>
    function LightFalloffImage: ID3BackendImage;
  end;

implementation

end.

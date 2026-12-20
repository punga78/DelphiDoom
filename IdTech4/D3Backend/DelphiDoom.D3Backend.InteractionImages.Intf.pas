{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the images of the interactions (contract)      }
{                                                                              }
{  The images of globalImages that RB_ARB2_CreateDrawInteractions and          }
{  RB_SubmittInteraction use (slice 5 of docs\DOOM3_BACKEND_ARB2.md). Written  }
{  for the repository.                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.InteractionImages.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Image.Intf;

type
  /// <summary>
  ///   The images of globalImages of the interactions. Every function gives the same instance at every call: the
  ///   original compares BlackImage by address (an interaction whose diffuse and specular are _black is not drawn), so
  ///   a stage whose map is _black must have this very image
  /// </summary>
  ID3BackendInteractionImages = interface
    ['{C2D85F14-7A39-4E06-B1F8-53A06E9D2C71}']
    /// <summary>globalImages->normalCubeMapImage (_normalCubeMap): the vector towards the light, unit 0</summary>
    function NormalCubeMap: ID3BackendImage;
    /// <summary>globalImages->ambientNormalMap (_ambient): unit 0 for an ambient light</summary>
    function AmbientNormalMap: ID3BackendImage;
    /// <summary>globalImages->specularTableImage (_specularTable): the specular lookup table, unit 6</summary>
    function SpecularTable: ID3BackendImage;
    /// <summary>globalImages->specular2DTableImage (_specular2DTable): unit 6 with r_testARBProgram</summary>
    function Specular2DTable: ID3BackendImage;
    /// <summary>globalImages->blackImage (_black): a missing or skipped diffuse or specular map</summary>
    function BlackImage: ID3BackendImage;
    /// <summary>globalImages->flatNormalMap (_flat): the bump map with r_skipBump</summary>
    function FlatNormalMap: ID3BackendImage;
  end;

implementation

end.

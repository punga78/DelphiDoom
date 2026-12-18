{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the fading of a decal material (contract) }
{                                                                              }
{  What a decal asks of its material (idMaterial::GetDecalInfo). Written for   }
{  the repository.                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DecalMaterial.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Decal.Types;

type
  /// <summary>A material that says how its decals fade. A material without it fades as TD3DecalInfo.Standard</summary>
  ID3RenderDecalMaterial = interface
    ['{3C8E1F52-6A07-4B9D-8E21-5F4A0C9D7B36}']
    /// <summary>GetDecalInfo</summary>
    function DecalInfo: TD3DecalInfo;
  end;

implementation

end.

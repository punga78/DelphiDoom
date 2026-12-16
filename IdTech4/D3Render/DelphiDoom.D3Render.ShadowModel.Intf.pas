{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a prelight shadow model (contract)        }
{                                                                              }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ShadowModel.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Geometry.Types;

type
  /// <summary>
  ///   A shadow model made off line (the _prelight_ models of a .proc file): its volume as the file has it, the
  ///   vertexes with W 1, in world space
  /// </summary>
  ID3RenderShadowModel = interface
    ['{C4A87E19-5D2B-4E60-8F13-27B9D04E6A58}']
    /// <summary>The volume (ParseShadowModel)</summary>
    function ShadowVolume: TD3ShadowVolume;
  end;

implementation

end.

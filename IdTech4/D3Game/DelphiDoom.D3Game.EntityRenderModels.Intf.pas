{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the render model of an entity (contract)  }
{                                                                              }
{  What idEntity::ProjectOverlay reads of its own renderEntity and             }
{  modelDefHandle, which here the presentation keeps. Written for the          }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.EntityRenderModels.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3;

type
  /// <summary>
  ///   The entity definition the presentation made for an entity: its handle in the render world, the origin and
  ///   axis it was presented with, and whether its model is made once per change (DM_CACHED: an animated MD5 model)
  /// </summary>
  TD3EntityRenderModel = record
    Handle: Integer;
    Origin: TIdVec3;
    Axis: TIdMat3;
    Cached: Boolean;
  end;

  /// <summary>The entity definitions of the entities of a game in its render world</summary>
  // stile-ok: S05 il record e' il risultato dell'interfaccia
  ID3EntityRenderModels = interface
    ['{6B1E9D42-7F3C-4A85-B0E2-1C9A5D7F3E61}']
    /// <summary>False if the entity of that number has no entity definition (modelDefHandle &lt; 0)</summary>
    function FindEntityModel(const AEntityNumber: Integer; out AModel: TD3EntityRenderModel): Boolean;
  end;

implementation

end.

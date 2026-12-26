{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the splash damage (contract)              }
{                                                                              }
{  What a projectile (or another inflictor) asks of the game when it explodes: }
{  idGameLocal::RadiusDamage, and the strategy of the render world that the    }
{  push of the physics objects asks (idRenderWorld::FastWorldTrace). The       }
{  entities are TObject here: the unit of the entities uses this one. Written  }
{  for the repository.                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.RadiusDamage.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3;

type
  /// <summary>idGameLocal::RadiusDamage as the entities see it</summary>
  ID3RadiusDamage = interface
    ['{5C2A8E19-74D3-4B60-9E1F-A3D07B4C2E85}']
    /// <summary>
    ///   idGameLocal::RadiusDamage: the entities (TD3Entity) that take damage within the <c>radius</c> of the def
    ///   around the origin, and that a point trace from it reaches, are damaged with a scale that falls with the
    ///   distance from the edge of their box; then the physics objects are pushed (<c>push</c>). Each entity may be
    ///   nil. A missing def is a warning.
    /// </summary>
    procedure RadiusDamage(const AOrigin: TIdVec3; const AInflictor, AAttacker, AIgnoreDamage, AIgnorePush: TObject;
      const ADamageDefName: AnsiString; const ADamagePower: Single);
    /// <summary>
    ///   idEntity::CanDamage of an entity (TD3Entity): true if a point trace against the solid world from the origin
    ///   reaches the middle of its box (or one of six points around it), or the first thing it hits is the entity;
    ///   the point is where the trace ended
    /// </summary>
    function CanDamage(const AEntity: TObject; const AOrigin: TIdVec3; out ADamagePoint: TIdVec3): Boolean;
  end;

  /// <summary>idRenderWorld::FastWorldTrace as the push of the splash damage asks it</summary>
  // stile-ok: S05 la strategia piccola della sola spinta del danno ad area
  ID3FastWorldTrace = interface
    ['{9E31D6A4-0B57-4C82-8F2D-61C4E7A905B3}']
    /// <summary>True if the static geometry of the world is between the two points</summary>
    function Blocked(const AStart, AEnd: TIdVec3): Boolean;
  end;

implementation

end.

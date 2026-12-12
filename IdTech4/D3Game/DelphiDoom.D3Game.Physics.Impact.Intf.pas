{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the impacts a physics object takes        }
{                                                                              }
{  The part of game\physics\Physics.h and of impactInfo_t (game\Entity.h)      }
{  that a body with mass has and a static one does not (idPhysics_Static       }
{  answers with zeros and does nothing).                                       }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Physics.Impact.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3;

type
  /// <summary>impactInfo_t: what a body answers to who hits it at a point. All zeros: an immovable body</summary>
  TD3ImpactInfo = record
    /// <summary>The inverse of the mass</summary>
    InvMass: Single;
    /// <summary>The inverse of the inertia tensor in the world</summary>
    InvInertiaTensor: TIdMat3;
    /// <summary>The point relative to the center of mass</summary>
    Position: TIdVec3;
    /// <summary>The velocity at the point</summary>
    Velocity: TIdVec3;
  end;

  /// <summary>idPhysics::GetImpactInfo, ApplyImpulse and the contact entities</summary>
  // stile-ok: S05 il record e' il risultato dell'interfaccia
  ID3ImpactPhysics = interface
    ['{E2B47C19-85A3-4F6D-B0C2-19D7A4E3F852}']
    /// <summary>The mass, inertia, arm and velocity of the body at the point</summary>
    function GetImpactInfo(const AId: Integer; const APoint: TIdVec3): TD3ImpactInfo;
    /// <summary>idPhysics::ApplyImpulse: wakes the body</summary>
    procedure ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
    /// <summary>idPhysics::AddContactEntity: <c>AEntity</c> is an entity that rests on the body</summary>
    procedure AddContactEntity(const AEntity: TObject);
    /// <summary>idPhysics::RemoveContactEntity</summary>
    procedure RemoveContactEntity(const AEntity: TObject);
  end;

implementation

end.

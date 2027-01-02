{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the physics of the player asks of    }
{  its entity                                                                  }
{                                                                              }
{  The calls of idPhysics_Player on self and on the other entities:            }
{  self->Collide, the impulse on the ground entity of CheckGround, the contact  }
{  entities of idPhysics_Base and gameLocal.Warning.                           }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerPhysicsOwner.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>The entity of the player and the game, as idPhysics_Player sees them</summary>
  ID3PlayerPhysicsOwner = interface
    ['{B83E1F47-2C69-4D0A-9E5B-6A14F7C2D830}']
    /// <summary>self->Collide: the body hit what the trace says</summary>
    procedure Collide(const ATrace: TCollisionTrace; const AVelocity: TIdVec3);
    /// <summary>
    ///   The end of CheckGround: the ground entity (the entity of <c>ATrace.C.EntityNum</c>) takes the impulse
    ///   <c>velocity / ( invMass * 10 )</c> if it can move
    /// </summary>
    procedure ImpactGround(const ATrace: TCollisionTrace; const AVelocity: TIdVec3);
    /// <summary>idPhysics_Base::AddContactEntitiesForContacts: the entities touched know the player is on them</summary>
    procedure ContactsAdded(const AContacts: TList<TContactInfo>);
    /// <summary>idPhysics_Base::ClearContacts: the entities touched forget the player</summary>
    procedure ContactsCleared(const AContacts: TList<TContactInfo>);
    /// <summary>idPhysics_Base::AddContactEntity: an entity rests on the player</summary>
    procedure AddContactEntity(const AEntity: TObject);
    /// <summary>idPhysics_Base::RemoveContactEntity</summary>
    procedure RemoveContactEntity(const AEntity: TObject);
    /// <summary>idPhysics_Base::ActivateContactEntities: wakes the entities that rest on the player</summary>
    procedure ActivateContactEntities;
    /// <summary>The contact entities of idPhysics_Base::Save</summary>
    procedure SaveContactEntities(const ASave: ID3SaveGame);
    /// <summary>The contact entities of idPhysics_Base::Restore</summary>
    procedure RestoreContactEntities(const ARestore: ID3RestoreGame);
    /// <summary>gameLocal.Warning</summary>
    procedure Warning(const AText: AnsiString);
    /// <summary>self->name</summary>
    function GetName: AnsiString;
  end;

implementation

end.

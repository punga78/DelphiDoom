{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the forces a physics object takes         }
{                                                                              }
{  idPhysics::AddForce for the bodies with a mass: a static one does nothing   }
{  (idPhysics_Static, idPhysics_Base). Apart from ID3ImpactPhysics because an  }
{  actor that walks takes impulses and no forces.                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Physics.Force.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3;

type
  /// <summary>idPhysics::AddForce</summary>
  ID3ForcePhysics = interface
    ['{5C0E7A31-94D2-4B8F-A6E5-3F71C2D80B46}']
    /// <summary>A force on a body at a point of the world, for the next step; wakes the body</summary>
    procedure AddForce(const AId: Integer; const APoint, AForce: TIdVec3);
  end;

implementation

end.

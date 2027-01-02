{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the entity of the physics of }
{  the player in the harness                                                   }
{                                                                              }
{  The idEntity of Tools\Verifica\255\harness_physplayer.cpp: it writes the    }
{  collisions and the warnings and does nothing else (no ground entity, no     }
{  contact entities).                                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakePlayerPhysicsOwner;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.PlayerPhysicsOwner.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>The entity of the harness: it writes what the physics tells it</summary>
  TFakePlayerPhysicsOwner = class(TInterfacedObject, ID3PlayerPhysicsOwner)
  strict private
    FOut: TStringList;
  public
    /// <summary>The lines go to <c>AOut</c> (not owned)</summary>
    constructor Create(const AOut: TStringList);
    /// <summary>COLLIDE fraction normal endpos entity</summary>
    procedure Collide(const ATrace: TCollisionTrace; const AVelocity: TIdVec3);
    /// <summary>Nothing: no ground entity can move</summary>
    procedure ImpactGround(const ATrace: TCollisionTrace; const AVelocity: TIdVec3);
    /// <summary>Nothing</summary>
    procedure ContactsAdded(const AContacts: TList<TContactInfo>);
    /// <summary>Nothing</summary>
    procedure ContactsCleared(const AContacts: TList<TContactInfo>);
    /// <summary>Nothing</summary>
    procedure AddContactEntity(const AEntity: TObject);
    /// <summary>Nothing</summary>
    procedure RemoveContactEntity(const AEntity: TObject);
    /// <summary>Nothing</summary>
    procedure ActivateContactEntities;
    /// <summary>Nothing</summary>
    procedure SaveContactEntities(const ASave: ID3SaveGame);
    /// <summary>Nothing</summary>
    procedure RestoreContactEntities(const ARestore: ID3RestoreGame);
    /// <summary>WARNING text</summary>
    procedure Warning(const AText: AnsiString);
    /// <summary>player1</summary>
    function GetName: AnsiString;
  end;

/// <summary>The bits of a float, as %08X</summary>
function PhysBits(const AValue: Single): string;

/// <summary>The bits of the three coordinates, each one after a space</summary>
function PhysVectorBits(const AVector: TIdVec3): string;

implementation

uses
  System.SysUtils;

function PhysBits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := IntToHex(PCardinal(@LValue)^, 8);
end;

function PhysVectorBits(const AVector: TIdVec3): string;
begin
  Result := ' ' + PhysBits(AVector.X) + ' ' + PhysBits(AVector.Y) + ' ' + PhysBits(AVector.Z);
end;

constructor TFakePlayerPhysicsOwner.Create(const AOut: TStringList);
begin
  inherited Create;
  FOut := AOut;
end;

procedure TFakePlayerPhysicsOwner.Collide(const ATrace: TCollisionTrace; const AVelocity: TIdVec3);
begin
  FOut.Add('COLLIDE ' + PhysBits(ATrace.Fraction) + PhysVectorBits(ATrace.C.Normal) +
    PhysVectorBits(ATrace.EndPos) + ' ' + IntToStr(ATrace.C.EntityNum));
end;

procedure TFakePlayerPhysicsOwner.ImpactGround(const ATrace: TCollisionTrace; const AVelocity: TIdVec3);
begin
end;

procedure TFakePlayerPhysicsOwner.ContactsAdded(const AContacts: TList<TContactInfo>);
begin
end;

procedure TFakePlayerPhysicsOwner.ContactsCleared(const AContacts: TList<TContactInfo>);
begin
end;

procedure TFakePlayerPhysicsOwner.AddContactEntity(const AEntity: TObject);
begin
end;

procedure TFakePlayerPhysicsOwner.RemoveContactEntity(const AEntity: TObject);
begin
end;

procedure TFakePlayerPhysicsOwner.ActivateContactEntities;
begin
end;

procedure TFakePlayerPhysicsOwner.SaveContactEntities(const ASave: ID3SaveGame);
begin
end;

procedure TFakePlayerPhysicsOwner.RestoreContactEntities(const ARestore: ID3RestoreGame);
begin
end;

procedure TFakePlayerPhysicsOwner.Warning(const AText: AnsiString);
begin
  FOut.Add('WARNING ' + string(AText));
end;

function TFakePlayerPhysicsOwner.GetName: AnsiString;
begin
  Result := 'player1';
end;

end.

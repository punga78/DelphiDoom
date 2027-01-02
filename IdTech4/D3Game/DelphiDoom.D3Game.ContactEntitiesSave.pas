{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what a body touches, saved                }
{                                                                              }
{  Port of Doom 3 (id Software): the contacts and the contactEntities of       }
{  idPhysics_Base::Save and idPhysics_Base::Restore                            }
{  (game\physics\Physics_Base.cpp).                                            }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ContactEntitiesSave;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   What a body touches. The contacts are made again by its next step, but a mover that moves before that step asks
  ///   them who stands on it (<c>IsGroundEntity</c>): without them a body on a lift misses a push after the load. Who
  ///   wakes up with a body (<c>contactEntities</c>) is never made again: the other body writes it, and only while it
  ///   moves
  /// </summary>
  TD3ContactEntitiesSave = class sealed
  public
    /// <summary>The number of the entities and their pointers</summary>
    class procedure SaveTo(const AEntities: TList<TD3EntityPtr>; const ASave: ID3SaveGame); overload; static;
    /// <summary>The list of the save in the place of the one of the spawn</summary>
    class procedure RestoreFrom(const AEntities: TList<TD3EntityPtr>; const ARestore: ID3RestoreGame); overload;
      static;
    /// <summary>The contacts, then the entities, in the order of the original</summary>
    class procedure SaveTo(const AContacts: TList<TContactInfo>; const AEntities: TList<TD3EntityPtr>;
      const ASave: ID3SaveGame); overload; static;
    /// <summary>The two lists of the save in the place of the ones of the spawn</summary>
    class procedure RestoreFrom(const AContacts: TList<TContactInfo>; const AEntities: TList<TD3EntityPtr>;
      const ARestore: ID3RestoreGame); overload; static;
  end;

implementation

uses
  DelphiDoom.D3Game.Types;

const
  SInvalidCount = 'idPhysics_Base::Restore: invalid number of contact entities';
  SInvalidContacts = 'idPhysics_Base::Restore: invalid number of contacts';

class procedure TD3ContactEntitiesSave.SaveTo(const AEntities: TList<TD3EntityPtr>; const ASave: ID3SaveGame);
var
  LPointer: TD3EntityPtr;
begin
  ASave.WriteInt(AEntities.Count);
  for LPointer in AEntities do
    ASave.WriteInt(LPointer.Value);
end;

class procedure TD3ContactEntitiesSave.RestoreFrom(const AEntities: TList<TD3EntityPtr>;
  const ARestore: ID3RestoreGame);
var
  LCount, LIndex: Integer;
begin
  LCount := ARestore.ReadInt;
  if (LCount < 0) or (LCount > D3_MAX_GENTITIES) then
    ARestore.Error(SInvalidCount);
  AEntities.Clear;
  for LIndex := 1 to LCount do
    AEntities.Add(TD3EntityPtr.FromValue(ARestore.ReadInt));
end;

class procedure TD3ContactEntitiesSave.SaveTo(const AContacts: TList<TContactInfo>;
  const AEntities: TList<TD3EntityPtr>; const ASave: ID3SaveGame);
var
  LContact: TContactInfo;
begin
  ASave.WriteInt(AContacts.Count);
  for LContact in AContacts do
    ASave.WriteContactInfo(LContact);
  SaveTo(AEntities, ASave);
end;

class procedure TD3ContactEntitiesSave.RestoreFrom(const AContacts: TList<TContactInfo>;
  const AEntities: TList<TD3EntityPtr>; const ARestore: ID3RestoreGame);
var
  LCount, LIndex: Integer;
begin
  LCount := ARestore.ReadInt;
  // a figure has at most 10 contacts a body
  if (LCount < 0) or (LCount > D3_MAX_GENTITIES) then
    ARestore.Error(SInvalidContacts);
  AContacts.Clear;
  for LIndex := 1 to LCount do
    AContacts.Add(ARestore.ReadContactInfo);
  RestoreFrom(AEntities, ARestore);
end;

end.

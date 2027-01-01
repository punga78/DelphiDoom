{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAFAttachment (the head of an actor)     }
{                                                                              }
{  Port of Doom 3 (id Software): game\AFEntity.h, AFEntity.cpp (idAFAttachment:}
{  SetBody, ClearBody, GetBody, Damage, AddDamageEffect, AddForce; not         }
{  GetImpactInfo and ApplyImpulse, answered by idEntity). The combat model is  }
{  linked by TD3CombatLinkRunner; the idle animation of the pain is not        }
{  ported. Save and Restore since T33.                                         }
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
unit DelphiDoom.D3Game.AFAttachment;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AnimatedEntity, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAFAttachment: an animated part of another entity (the head of an actor), with a model of its own. The damage
  ///   it takes goes to the body.
  /// </summary>
  TD3AFAttachment = class(TD3AnimatedEntity)
  strict private
    FBody: TD3EntityPtr;
    FAttachJoint: Integer;
    FModelName: AnsiString;
  public
    /// <summary>idAFAttachment::SetBody: the body, the model of the part and the joint it is on</summary>
    procedure SetBody(const ABody: TD3Entity; const AModelName: AnsiString; const AAttachJoint: Integer);
    /// <summary>idAFAttachment::ClearBody: the part has no body any more and hides</summary>
    procedure ClearBody;
    /// <summary>idAFAttachment::GetBody: nil if the body is gone</summary>
    function GetBody: TD3Entity;
    /// <summary>The head of a character of UpdateFocus stands for its body (an idAI that can talk)</summary>
    function TalkingCharacter: TD3Entity; override;
    /// <summary>
    ///   The part updated at once after the body changed its animation (idAI::PlayCinematic): the animator makes a
    ///   new frame, the bounds and the transform follow, the part is presented
    /// </summary>
    procedure UpdateAtOnce;
    /// <summary>idAFAttachment::Damage: the body takes it, at the joint the part is on</summary>
    procedure Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3; const ADamageDefName: AnsiString;
      const AScale: Single; const ALocation: Integer); override;
    /// <summary>
    ///   idAFAttachment::AddDamageEffect: the effect goes to the body, on the clip model id of the joint the part is
    ///   on
    /// </summary>
    procedure AddDamageEffect(const ACollision: TCollisionTrace; const AVelocity: TIdVec3;
      const ADamageDefName: AnsiString); override;
    /// <summary>idAFAttachment::AddForce: the body takes it, at the joint the part is on</summary>
    procedure AddForce(const AId: Integer; const APoint, AForce: TIdVec3); override;
    /// <summary>The joint of the body the part is on</summary>
    property AttachJoint: Integer read FAttachJoint;
    /// <summary>
    ///   The model SetBody gave the part (renderEntity.hModel of the original): the spawn args of a head have no
    ///   <c>model</c> key (SetupHead copies only the sounds), so whoever presents the part reads it here
    /// </summary>
    property ModelName: AnsiString read FModelName;
    /// <summary>
    ///   idAFAttachment::Save (T33): the body, the joint it is on (attachJoint of the port, damageJoint of the original)
    ///   and the model of the part. idleAnim and the combat model are not members of the port (the presenter links
    ///   the combat model again).
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idAFAttachment::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   True: the head of an actor born after the map is made again by the spawn of the actor, which the restore
    ///   runs again, with the spawn id that follows the one of the actor (as in the game that was saved)
    /// </summary>
    function RespawnsForRestore: Boolean; override;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.HeadStats.Intf, DelphiDoom.D3Game.JointClipIds;

procedure TD3AFAttachment.SetBody(const ABody: TD3Entity; const AModelName: AnsiString; const AAttachJoint: Integer);
begin
  FBody := TD3EntityPtr.Make(Game, ABody);
  FAttachJoint := AAttachJoint;
  FModelName := AModelName;
  SetModel(AModelName);
  TakeDamage := True;
  SpawnArgs.SetBool('bleed', ABody.SpawnArgs.GetBool('bleed'));
end;

procedure TD3AFAttachment.UpdateAtOnce;
begin
  Animator.ForceUpdate;
  UpdateAnimation;
  UpdateVisuals;
  Present;
end;

procedure TD3AFAttachment.ClearBody;
begin
  FBody := Default(TD3EntityPtr);
  FAttachJoint := D3_INVALID_JOINT;
  Hide;
end;

function TD3AFAttachment.GetBody: TD3Entity;
begin
  if Assigned(Game) then
    Result := FBody.GetEntity(Game)
  else
    Result := nil;
end;

function TD3AFAttachment.TalkingCharacter: TD3Entity;
var
  LBody: TD3Entity;
begin
  // body->IsType( idAI::Type ): the body of a head is never another head
  LBody := GetBody;
  Result := nil;
  if Assigned(LBody) and not (LBody is TD3AFAttachment) then
    Result := LBody.TalkingCharacter;
end;

procedure TD3AFAttachment.Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3;
  const ADamageDefName: AnsiString; const AScale: Single; const ALocation: Integer);
var
  LBody: TD3Entity;
  LStats: ID3HeadStats;
begin
  LBody := GetBody;
  if not Assigned(LBody) then
    Exit;
  if Supports(Game.GetDamageStats, ID3HeadStats, LStats) then
    LStats.NoteAttachmentDamage;
  LBody.Damage(AInflictor, AAttacker, ADir, ADamageDefName, AScale, FAttachJoint);
end;

procedure TD3AFAttachment.AddDamageEffect(const ACollision: TCollisionTrace; const AVelocity: TIdVec3;
  const ADamageDefName: AnsiString);
var
  LBody: TD3Entity;
  LCollision: TCollisionTrace;
begin
  LBody := GetBody;
  if not Assigned(LBody) then
    Exit;
  LCollision := ACollision;
  // JOINT_HANDLE_TO_CLIPMODEL_ID
  LCollision.C.Id := -1 - FAttachJoint;
  LBody.AddDamageEffect(LCollision, AVelocity, ADamageDefName);
end;

procedure TD3AFAttachment.AddForce(const AId: Integer; const APoint, AForce: TIdVec3);
var
  LBody: TD3Entity;
begin
  LBody := GetBody;
  if Assigned(LBody) then
    LBody.AddForce(TD3JointClipIds.ToClipModelId(FAttachJoint), APoint, AForce)
  else
    inherited AddForce(AId, APoint, AForce);
end;

class procedure TD3AFAttachment.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LPart: TD3AFAttachment;
begin
  LPart := TD3AFAttachment(AInstance);
  ASave.WriteInt(LPart.FBody.Value);
  ASave.WriteJoint(LPart.FAttachJoint);
  ASave.WriteString(LPart.FModelName);
end;

class procedure TD3AFAttachment.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LPart: TD3AFAttachment;
begin
  LPart := TD3AFAttachment(AInstance);
  LPart.FBody := TD3EntityPtr.FromValue(ARestore.ReadInt);
  LPart.FAttachJoint := ARestore.ReadJoint;
  LPart.FModelName := ARestore.ReadString;
end;

function TD3AFAttachment.RespawnsForRestore: Boolean;
begin
  Result := True;
end;

end.

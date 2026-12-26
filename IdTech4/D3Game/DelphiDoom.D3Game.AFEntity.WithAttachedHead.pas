{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAFEntity_WithAttachedHead               }
{                                                                              }
{  Port of Doom 3 (id Software): game\AFEntity.h, AFEntity.cpp                 }
{  (idAFEntity_WithAttachedHead: Spawn, SetupHead, Save, Restore, Hide, Show,  }
{  ProjectOverlay, Gib, Event_Gib, Event_Activate and the destructor).         }
{  LinkCombat and UnlinkCombat are the work of the presenter of the port       }
{  (TD3CombatLinkRunner links the combat models of what is presented).         }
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
unit DelphiDoom.D3Game.AFEntity.WithAttachedHead;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.Animation.Intf, DelphiDoom.D3Game.Figures.Intf, DelphiDoom.D3Game.GravityCVar.Intf,
  DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.AFAttachment, DelphiDoom.D3Game.AFEntity.Gibbable;

type
  /// <summary>
  ///   idAFEntity_WithAttachedHead (<c>env_ragdoll_*</c>): an articulated figure with a head of its own, an
  ///   <c>idAFAttachment</c> with the model of <c>def_head</c> bound to the joint <c>head_joint</c> and shown, hidden
  ///   and removed with the body. Without the declarations of the figures (a world without them) it stays still.
  /// </summary>
  TD3AFEntityWithAttachedHead = class(TD3AFEntityGibbable)
  strict private
    FHead: TD3EntityPtr;
    procedure SpawnWithHead;
    procedure SetupHead;
    procedure EventActivate;
  public
    /// <summary>~idAFEntity_WithAttachedHead: the head forgets its body and is removed</summary>
    destructor Destroy; override;
    /// <summary>idAFEntity_WithAttachedHead::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idAFEntity_WithAttachedHead::Save: the head</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idAFEntity_WithAttachedHead::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   False: born after the map, its spawn makes a head that the restore does not admit (idAFAttachment)
    /// </summary>
    function RespawnsForRestore: Boolean; override;
    /// <summary>
    ///   Declares <c>idAFEntity_WithAttachedHead</c> (superclass <c>idAFEntity_Gibbable</c>) with <c>activate</c> and
    ///   <c>gib</c>; call it after <c>TD3AnimatedClasses.Declare</c> and before <c>TD3ClassSystem.Init</c>.
    ///   <c>AFigures</c> may be nil (no figure), <c>AGravity</c> too (the default gravity).
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal; const AAnimation: ID3Animation; const AFigures: ID3ArticulatedFigures;
      const AGravity: ID3GravityCVar); static;
    /// <summary>The head; nil without <c>def_head</c> or once it is gone</summary>
    function GetHead: TD3AFAttachment;
    /// <summary>idAFEntity_WithAttachedHead::Hide: the head too</summary>
    procedure Hide; override;
    /// <summary>idAFEntity_WithAttachedHead::Show: the head too</summary>
    procedure Show; override;
    /// <summary>idAFEntity_WithAttachedHead::ProjectOverlay: on the head too</summary>
    procedure ProjectOverlay(const AOrigin, ADir: TIdVec3; const ASize: Single; const AMaterial: AnsiString); override;
    /// <summary>idAFEntity_WithAttachedHead::Gib: only once, then the head hides</summary>
    procedure Gib(const ADir: TIdVec3; const ADamageDefName: AnsiString); override;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Models.Anim.Types, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types;

const
  SWithAttachedHeadClass = 'idAFEntity_WithAttachedHead';
  SGibbableClass = 'idAFEntity_Gibbable';
  SHeadClassName = 'idAFAttachment';
  SHeadSuffix = '_head';
  SDeadAnim = 'dead';
  SHeadJointNotFound = 'Joint ''%s'' not found for ''head_joint'' on ''%s''';
  SFigureNotPorted =
    'idAFEntity_WithAttachedHead ''%s'': no declarations of articulated figures, the entity stays still';

class procedure TD3AFEntityWithAttachedHead.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal; const AAnimation: ID3Animation; const AFigures: ID3ArticulatedFigures;
  const AGravity: ID3GravityCVar);
var
  LGame: TD3GameLocal;
  LAnimation: ID3Animation;
  LFigures: ID3ArticulatedFigures;
  LGravity: ID3GravityCVar;
  LType: TD3TypeInfo;
begin
  LGame := AGame;
  LAnimation := AAnimation;
  LFigures := AFigures;
  LGravity := AGravity;
  LType := AClasses.Declare(SWithAttachedHeadClass, SGibbableClass,
    function: TD3Class
    var
      LEntity: TD3AFEntityWithAttachedHead;
    begin
      LEntity := TD3AFEntityWithAttachedHead.Create(LGame, LGame, LAnimation);
      LEntity.SetFigureServices(LFigures, LGravity);
      Result := LEntity;
    end, TD3AFEntityWithAttachedHead.SpawnClass);
  // EV_Gib is the one of idAFEntity_Gibbable, which calls the virtual Gib
  LType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AFEntityWithAttachedHead(ATarget).EventActivate;
    end);
end;

destructor TD3AFEntityWithAttachedHead.Destroy;
var
  LHead: TD3AFAttachment;
begin
  // while the map goes the table frees the head itself: no event is posted to the game that is going
  if Assigned(Game) and Assigned(Game.GetEvents) and not Game.IsShuttingDown then
  begin
    LHead := GetHead;
    if Assigned(LHead) then
    begin
      LHead.ClearBody;
      LHead.PostEventMS(Game.GetEvents.Remove, 0);
    end;
  end;
  inherited Destroy;
end;

class procedure TD3AFEntityWithAttachedHead.SpawnClass(const AInstance: TD3Class);
begin
  TD3AFEntityWithAttachedHead(AInstance).SpawnWithHead;
end;

procedure TD3AFEntityWithAttachedHead.SpawnWithHead;
var
  LHead: TD3AFAttachment;
  LAnim: Integer;
begin
  SetupHead;

  if not HasFigureServices then
  begin
    if Assigned(Game) then
      Game.Warning(AnsiString(Format(SFigureNotPorted, [string(GetName)])));
  end
  // the original does not look at the result: an entity without articulatedFigure keeps an empty figure
  else if LoadAF then
  begin
    AF.Physics.PutToRest;
    if not SpawnArgs.GetBool('nodrop', '0') then
      AF.Physics.Activate;
  end;

  TakeDamage := True;

  LHead := GetHead;
  if Assigned(LHead) and Assigned(Game) then
  begin
    LAnim := LHead.FindAnim(SDeadAnim);
    if LAnim <> 0 then
      LHead.Animator.SetFrame(ANIMCHANNEL_ALL, LAnim, 0, Game.GetTime, 0);
  end;
end;

procedure TD3AFEntityWithAttachedHead.SetupHead;
var
  LModel, LJointName: AnsiString;
  LJoint: Integer;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  LModel := SpawnArgs.GetString('def_head', '');
  if (Length(LModel) = 0) or not Assigned(Game) then
    Exit;
  LJointName := SpawnArgs.GetString('head_joint');
  LJoint := GetJointHandle(LJointName);
  if LJoint = D3_INVALID_JOINT then
    World.Error(AnsiString(Format(SHeadJointNotFound, [string(LJointName), string(GetName)])));

  LEntity := Game.SpawnEntityClass(SHeadClassName, nil);
  if not (LEntity is TD3AFAttachment) then
    Exit;
  LEntity.SetName(GetName + SHeadSuffix);
  TD3AFAttachment(LEntity).SetBody(Self, LModel, LJoint);
  // headEnt->SetCombatModel(): the combat model of the head is made at its first request and linked by the presenter
  FHead := TD3EntityPtr.Make(Game, LEntity);

  LOrigin.Zero;
  LAxis := TIdMat3.Identity;
  GetJointTransform(LJoint, Game.GetTime, LOrigin, LAxis);
  LEntity.SetOrigin(RenderOrigin + LOrigin * RenderAxis);
  LEntity.SetAxis(RenderAxis);
  LEntity.BindToJoint(Self, LJoint, True);
end;

function TD3AFEntityWithAttachedHead.GetHead: TD3AFAttachment;
var
  LEntity: TD3Entity;
begin
  Result := nil;
  if not Assigned(Game) then
    Exit;
  LEntity := FHead.GetEntity(Game);
  if LEntity is TD3AFAttachment then
    Result := TD3AFAttachment(LEntity);
end;

procedure TD3AFEntityWithAttachedHead.Hide;
var
  LHead: TD3AFAttachment;
begin
  inherited Hide;
  LHead := GetHead;
  if Assigned(LHead) then
    LHead.Hide;
end;

procedure TD3AFEntityWithAttachedHead.Show;
var
  LHead: TD3AFAttachment;
begin
  inherited Show;
  LHead := GetHead;
  if Assigned(LHead) then
    LHead.Show;
end;

procedure TD3AFEntityWithAttachedHead.ProjectOverlay(const AOrigin, ADir: TIdVec3; const ASize: Single;
  const AMaterial: AnsiString);
var
  LHead: TD3AFAttachment;
begin
  inherited ProjectOverlay(AOrigin, ADir, ASize, AMaterial);
  LHead := GetHead;
  if Assigned(LHead) then
    LHead.ProjectOverlay(AOrigin, ADir, ASize, AMaterial);
end;

procedure TD3AFEntityWithAttachedHead.Gib(const ADir: TIdVec3; const ADamageDefName: AnsiString);
var
  LHead: TD3AFAttachment;
begin
  // only gib once
  if Gibbed then
    Exit;
  inherited Gib(ADir, ADamageDefName);
  LHead := GetHead;
  if Assigned(LHead) then
    LHead.Hide;
end;

procedure TD3AFEntityWithAttachedHead.EventActivate;
var
  LVelocity: TIdVec3;
begin
  Show;
  if not Assigned(AF) then
    Exit;
  AF.Physics.EnableImpact;
  AF.Physics.Activate;
  // init_velocityDelay and init_avelocityDelay (EV_SetLinearVelocity posted later) are not ported, as in
  // idAFEntity_Generic: the velocities are given at once
  SpawnArgs.GetVector('init_velocity', '0 0 0', LVelocity);
  AF.Physics.SetLinearVelocity(LVelocity);
  SpawnArgs.GetVector('init_avelocity', '0 0 0', LVelocity);
  AF.Physics.SetAngularVelocity(LVelocity);
end;

class procedure TD3AFEntityWithAttachedHead.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteInt(TD3AFEntityWithAttachedHead(AInstance).FHead.Value);
end;

class procedure TD3AFEntityWithAttachedHead.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
begin
  TD3AFEntityWithAttachedHead(AInstance).FHead := TD3EntityPtr.FromValue(ARestore.ReadInt);
end;

function TD3AFEntityWithAttachedHead.RespawnsForRestore: Boolean;
begin
  Result := False;
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idCombatNode                              }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.h, AI.cpp (idCombatNode). The      }
{  debug drawing (DrawDebugInfo) is not ported; the events of idAI that use    }
{  the nodes are in DelphiDoom.D3Game.AI.CombatNodeEvents.                     }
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
unit DelphiDoom.D3Game.CombatNode;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idCombatNode (<c>ai_attackcone</c>): a place from which an AI can attack, the cone of <c>fov</c> degrees in
  ///   front of it between <c>min</c> and <c>max</c> units and <c>height</c> units high around its origin plus
  ///   <c>offset</c>. <c>activate</c> switches it on and off, <c>markUsed</c> switches it off with <c>use_once</c>.
  /// </summary>
  TD3CombatNode = class(TD3Entity)
  strict private
    FMinDist: Single;
    FMaxDist: Single;
    FConeDist: Single;
    FMinHeight: Single;
    FMaxHeight: Single;
    FConeLeft: TIdVec3;
    FConeRight: TIdVec3;
    FOffset: TIdVec3;
    FDisabled: Boolean;
    procedure SpawnNode;
    procedure EventMarkUsed;
    procedure EventActivate;
  public
    /// <summary>idCombatNode::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idCombatNode::Save</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idCombatNode::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idCombatNode</c> (superclass <c>idEntity</c>) with <c>activate</c> and <c>markUsed</c>; call it
    ///   before <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal); static;
    /// <summary>
    ///   idCombatNode::EntityInView: whether an actor alive (health above 0) with these bounds at
    ///   <c>APosition</c> is in the height, the distance along the axis and the cone of the node
    /// </summary>
    function EntityInView(const AHealth: Integer; const ABoundsMin, ABoundsMax, APosition: TIdVec3): Boolean;
    /// <summary>idCombatNode::IsDisabled</summary>
    function IsDisabled: Boolean;
    /// <summary>The lowest height of the cone</summary>
    property MinHeight: Single read FMinHeight;
    /// <summary>The highest height of the cone</summary>
    property MaxHeight: Single read FMaxHeight;
    /// <summary>The left side of the cone (a direction in the plane)</summary>
    property ConeLeft: TIdVec3 read FConeLeft;
    /// <summary>The right side of the cone (a direction in the plane)</summary>
    property ConeRight: TIdVec3 read FConeRight;
  end;

implementation

uses
  DelphiDoom.MathCore.Float.Angles, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.D3Game.Types;

const
  SCombatNodeClass = 'idCombatNode';
  SMarkUsedEvent = 'markUsed';

class procedure TD3CombatNode.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LType: TD3TypeInfo;
begin
  LGame := AGame;
  LType := AClasses.Declare(SCombatNodeClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3CombatNode.Create(LGame, LGame);
    end, TD3CombatNode.SpawnClass);
  LType.AddEvent(ARegistry.Define(SMarkUsedEvent),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3CombatNode(ATarget).EventMarkUsed;
    end);
  LType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3CombatNode(ATarget).EventActivate;
    end);
end;

class procedure TD3CombatNode.SpawnClass(const AInstance: TD3Class);
begin
  TD3CombatNode(AInstance).SpawnNode;
end;

procedure TD3CombatNode.SpawnNode;
var
  LFov: Single;
  LYaw: Single;
  LHeight: Single;
  LOrigin: TIdVec3;
begin
  FMinDist := SpawnArgs.GetFloat('min');
  FMaxDist := SpawnArgs.GetFloat('max');
  LHeight := SpawnArgs.GetFloat('height');
  LFov := SpawnArgs.GetFloat('fov', '60');
  FOffset := SpawnArgs.GetVector('offset');

  LOrigin := GetPhysics.GetOrigin + FOffset;
  FMinHeight := LOrigin.Z - LHeight * Single(0.5);
  FMaxHeight := FMinHeight + LHeight;

  LYaw := GetPhysics.GetAxis.Rows[0].ToYaw;
  FConeLeft := TIdAngles.Create(0, LYaw + LFov * Single(0.5) - 90, 0).ToForward;
  FConeRight := TIdAngles.Create(0, LYaw - LFov * Single(0.5) + 90, 0).ToForward;
  FDisabled := SpawnArgs.GetBool('start_off');
end;

function TD3CombatNode.IsDisabled: Boolean;
begin
  Result := FDisabled;
end;

function TD3CombatNode.EntityInView(const AHealth: Integer; const ABoundsMin, ABoundsMax,
  APosition: TIdVec3): Boolean;
var
  LOrigin: TIdVec3;
  LDir: TIdVec3;
  LDist: Single;
begin
  Result := False;
  if AHealth <= 0 then
    Exit;
  if (APosition.Z + ABoundsMax.Z < FMinHeight) or (APosition.Z + ABoundsMin.Z >= FMaxHeight) then
    Exit;
  LOrigin := GetPhysics.GetOrigin + FOffset;
  LDir := APosition - LOrigin;
  LDist := LDir * GetPhysics.GetAxis.Rows[0];
  if (LDist < FMinDist) or (LDist > FMaxDist) then
    Exit;
  if LDir * FConeLeft < 0 then
    Exit;
  if LDir * FConeRight < 0 then
    Exit;
  Result := True;
end;

procedure TD3CombatNode.EventActivate;
begin
  FDisabled := not FDisabled;
end;

procedure TD3CombatNode.EventMarkUsed;
begin
  if SpawnArgs.GetBool('use_once') then
    FDisabled := True;
end;

class procedure TD3CombatNode.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LNode: TD3CombatNode;
begin
  LNode := TD3CombatNode(AInstance);
  ASave.WriteFloat(LNode.FMinDist);
  ASave.WriteFloat(LNode.FMaxDist);
  ASave.WriteFloat(LNode.FConeDist);
  ASave.WriteFloat(LNode.FMinHeight);
  ASave.WriteFloat(LNode.FMaxHeight);
  ASave.WriteVec3(LNode.FConeLeft);
  ASave.WriteVec3(LNode.FConeRight);
  ASave.WriteVec3(LNode.FOffset);
  ASave.WriteBool(LNode.FDisabled);
end;

class procedure TD3CombatNode.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LNode: TD3CombatNode;
begin
  LNode := TD3CombatNode(AInstance);
  LNode.FMinDist := ARestore.ReadFloat;
  LNode.FMaxDist := ARestore.ReadFloat;
  LNode.FConeDist := ARestore.ReadFloat;
  LNode.FMinHeight := ARestore.ReadFloat;
  LNode.FMaxHeight := ARestore.ReadFloat;
  LNode.FConeLeft := ARestore.ReadVec3;
  LNode.FConeRight := ARestore.ReadVec3;
  LNode.FOffset := ARestore.ReadVec3;
  LNode.FDisabled := ARestore.ReadBool;
end;

end.

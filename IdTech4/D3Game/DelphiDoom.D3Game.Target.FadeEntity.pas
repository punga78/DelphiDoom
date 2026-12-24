{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_FadeEntity                       }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp (idTarget_FadeEntity).  }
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
unit DelphiDoom.D3Game.Target.FadeEntity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec4, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Target,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idTarget_FadeEntity: <c>activate</c> fades the colour of the targets, from the one of the first of them to
  ///   the one of this entity, in <c>fadetime</c> seconds
  /// </summary>
  TD3TargetFadeEntity = class(TD3Target)
  strict private
    FFadeFrom: TIdVec4;
    FFadeStart: Integer;
    FFadeEnd: Integer;
    procedure ColorTargets(const AColor: TIdVec4);
    procedure EventActivate;
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>idTarget_FadeEntity::Save: fadeFrom, fadeStart, fadeEnd</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idTarget_FadeEntity::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>The fade: the colour of the targets goes to the one of this entity; no physics is run</summary>
    procedure Think; override;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity;

class procedure TD3TargetFadeEntity.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetFadeEntity(ATarget).EventActivate;
    end);
end;

class procedure TD3TargetFadeEntity.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LSelf: TD3TargetFadeEntity;
begin
  LSelf := TD3TargetFadeEntity(AInstance);
  ASave.WriteVec4(LSelf.FFadeFrom);
  ASave.WriteInt(LSelf.FFadeStart);
  ASave.WriteInt(LSelf.FFadeEnd);
end;

class procedure TD3TargetFadeEntity.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LSelf: TD3TargetFadeEntity;
begin
  LSelf := TD3TargetFadeEntity(AInstance);
  LSelf.FFadeFrom := ARestore.ReadVec4;
  LSelf.FFadeStart := ARestore.ReadInt;
  LSelf.FFadeEnd := ARestore.ReadInt;
end;

procedure TD3TargetFadeEntity.EventActivate;
var
  LIndex: Integer;
  LEntity: TD3Entity;
  LMilliseconds: Single;
begin
  if NumTargets = 0 then
    Exit;

  // always allow during cinematics
  MakeCinematic;
  BecomeActive(D3_TH_THINK);

  for LIndex := 0 to NumTargets - 1 do
  begin
    LEntity := GetTarget(LIndex);
    if Assigned(LEntity) then
    begin
      FFadeFrom := LEntity.GetColor;
      Break;
    end;
  end;

  FFadeStart := Game.GetTime;
  // SEC2MS: idMath::FtoiFast rounds to the nearest
  LMilliseconds := SpawnArgs.GetFloat('fadetime') * D3_SEC2MS;
  FFadeEnd := Game.GetTime + Round(LMilliseconds);
end;

procedure TD3TargetFadeEntity.ColorTargets(const AColor: TIdVec4);
var
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  for LIndex := 0 to NumTargets - 1 do
  begin
    LEntity := GetTarget(LIndex);
    if Assigned(LEntity) then
      LEntity.SetColor(AColor);
  end;
end;

procedure TD3TargetFadeEntity.Think;
var
  LColor: TIdVec4;
  LFraction: Single;
  LTime: Integer;
begin
  if (ThinkFlags and D3_TH_THINK) = 0 then
  begin
    BecomeInactive(D3_TH_ALL);
    Exit;
  end;

  LTime := Game.GetTime;
  if LTime >= FFadeEnd then
  begin
    LColor := GetColor;
    BecomeInactive(D3_TH_THINK);
  end
  else
  begin
    LFraction := (LTime - FFadeStart) / (FFadeEnd - FFadeStart);
    LColor.Lerp(FFadeFrom, GetColor, LFraction);
  end;

  // set the color on the targets
  ColorTargets(LColor);
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAnimState                                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.h, Actor.cpp (idAnimState).         }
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
unit DelphiDoom.D3Game.AnimState;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Anim.Animator, DelphiDoom.Models.Anim.Types,
  DelphiDoom.D3Game.ActorScripts.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAnimState: the animation of one channel of an actor, driven by a script function that runs on a thread of its
  ///   own. The animator is asked at every use (the head of an actor is another entity and may be gone first).
  /// </summary>
  TD3AnimState = class
  strict private
    FEntityNumber: Integer;
    FChannel: Integer;
    FAnimator: TFunc<TAnimator>;
    FTime: TFunc<Integer>;
    FThread: ID3ScriptThread;
    FState: AnsiString;
    FIdleAnim: Boolean;
    FDisabled: Boolean;
    FBlendFrames: Integer;
    FLastBlendFrames: Integer;
    function HasAnimator(out AAnimator: TAnimator): Boolean;
  public
    /// <summary>idAnimState(): idle and disabled, no thread</summary>
    constructor Create;
    /// <summary>idAnimState::Init: the thread, ended and under manual control; nil = no script objects</summary>
    procedure Init(const AEntityNumber, AChannel: Integer; const AAnimator: TFunc<TAnimator>;
      const ATime: TFunc<Integer>; const AThread: ID3ScriptThread);
    /// <summary>idAnimState::Shutdown: the thread goes</summary>
    procedure Shutdown;
    /// <summary>idAnimState::SetState; false if the object has no such function (nothing changes)</summary>
    function SetState(const AName: AnsiString; const ABlendFrames: Integer): Boolean;
    /// <summary>idAnimState::StopAnim</summary>
    procedure StopAnim(const AFrames: Integer);
    /// <summary>idAnimState::PlayAnim; animation 0 is none</summary>
    procedure PlayAnim(const AAnim: Integer);
    /// <summary>idAnimState::CycleAnim; animation 0 is none</summary>
    procedure CycleAnim(const AAnim: Integer);
    /// <summary>idAnimState::BecomeIdle</summary>
    procedure BecomeIdle;
    /// <summary>idAnimState::UpdateState: runs the thread; false if disabled</summary>
    function UpdateState: Boolean;
    /// <summary>idAnimState::Enable: a disabled state starts its function again</summary>
    procedure Enable(const ABlendFrames: Integer);
    /// <summary>idAnimState::Disable</summary>
    procedure Disable;
    /// <summary>idAnimState::AnimDone; a cycle is never done</summary>
    function AnimDone(const ABlendFrames: Integer): Boolean;
    /// <summary>idAnimState::IsIdle</summary>
    function IsIdle: Boolean;
    /// <summary>idAnimState::GetAnimFlags: all false when disabled or done</summary>
    function GetAnimFlags: TAnimFlags;
    /// <summary>The function of the state</summary>
    property State: AnsiString read FState;
    /// <summary>idAnimState::idleAnim</summary>
    property IdleAnim: Boolean read FIdleAnim write FIdleAnim;
    /// <summary>idAnimState::Disabled</summary>
    property Disabled: Boolean read FDisabled;
    /// <summary>idAnimState::animBlendFrames</summary>
    property BlendFrames: Integer read FBlendFrames write FBlendFrames;
    /// <summary>idAnimState::lastAnimBlendFrames</summary>
    property LastBlendFrames: Integer read FLastBlendFrames write FLastBlendFrames;
    /// <summary>
    ///   idAnimState::Save (T33): the thread (its place in the list of the machine), the state, idleAnim, disabled
    ///   and the two blend frames. The channel and the animator are those of the spawn.
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>idAnimState::Restore</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  DelphiDoom.Models.Anim.Blend.Types, DelphiDoom.D3Game.SaveScriptThread;

constructor TD3AnimState.Create;
begin
  inherited Create;
  FIdleAnim := True;
  FDisabled := True;
  FChannel := ANIMCHANNEL_ALL;
end;

procedure TD3AnimState.Init(const AEntityNumber, AChannel: Integer; const AAnimator: TFunc<TAnimator>;
  const ATime: TFunc<Integer>; const AThread: ID3ScriptThread);
begin
  FEntityNumber := AEntityNumber;
  FChannel := AChannel;
  FAnimator := AAnimator;
  FTime := ATime;
  FThread := AThread;
  if Assigned(FThread) then
    FThread.EndThread;
end;

procedure TD3AnimState.Shutdown;
begin
  FThread := nil;
end;

function TD3AnimState.HasAnimator(out AAnimator: TAnimator): Boolean;
begin
  AAnimator := nil;
  if Assigned(FAnimator) then
    AAnimator := FAnimator();
  Result := Assigned(AAnimator);
end;

function TD3AnimState.SetState(const AName: AnsiString; const ABlendFrames: Integer): Boolean;
begin
  Result := Assigned(FThread) and FThread.CallFunction(FEntityNumber, AName);
  if not Result then
    Exit;
  FState := AName;
  FBlendFrames := ABlendFrames;
  FLastBlendFrames := ABlendFrames;
  FDisabled := False;
  FIdleAnim := False;
end;

procedure TD3AnimState.StopAnim(const AFrames: Integer);
var
  LAnimator: TAnimator;
begin
  FBlendFrames := 0;
  if HasAnimator(LAnimator) then
    LAnimator.Clear(FChannel, FTime(), AnimFrameToMilliseconds(AFrames));
end;

procedure TD3AnimState.PlayAnim(const AAnim: Integer);
var
  LAnimator: TAnimator;
begin
  if (AAnim <> 0) and HasAnimator(LAnimator) then
    LAnimator.PlayAnim(FChannel, AAnim, FTime(), AnimFrameToMilliseconds(FBlendFrames));
  FBlendFrames := 0;
end;

procedure TD3AnimState.CycleAnim(const AAnim: Integer);
var
  LAnimator: TAnimator;
begin
  if (AAnim <> 0) and HasAnimator(LAnimator) then
    LAnimator.CycleAnim(FChannel, AAnim, FTime(), AnimFrameToMilliseconds(FBlendFrames));
  FBlendFrames := 0;
end;

procedure TD3AnimState.BecomeIdle;
begin
  FIdleAnim := True;
end;

function TD3AnimState.UpdateState: Boolean;
begin
  Result := (not FDisabled) and Assigned(FThread);
  if Result then
    FThread.Execute;
end;

procedure TD3AnimState.Enable(const ABlendFrames: Integer);
begin
  if not FDisabled then
    Exit;
  FDisabled := False;
  FBlendFrames := ABlendFrames;
  FLastBlendFrames := ABlendFrames;
  if Length(FState) > 0 then
    SetState(FState, ABlendFrames);
end;

procedure TD3AnimState.Disable;
begin
  FDisabled := True;
  FIdleAnim := False;
end;

function TD3AnimState.AnimDone(const ABlendFrames: Integer): Boolean;
var
  LAnimator: TAnimator;
  LEndTime: Integer;
begin
  if not HasAnimator(LAnimator) then
    Exit(True);
  LEndTime := LAnimator.CurrentAnim(FChannel).GetEndTime;
  // a negative end time is a cycle
  Result := (LEndTime >= 0) and (LEndTime - AnimFrameToMilliseconds(ABlendFrames) <= FTime());
end;

function TD3AnimState.IsIdle: Boolean;
begin
  Result := FDisabled or FIdleAnim;
end;

function TD3AnimState.GetAnimFlags: TAnimFlags;
var
  LAnimator: TAnimator;
begin
  Result := Default(TAnimFlags);
  if (not FDisabled) and (not AnimDone(0)) and HasAnimator(LAnimator) then
    Result := LAnimator.GetAnimFlags(LAnimator.CurrentAnim(FChannel).GetAnimNum);
end;

procedure TD3AnimState.SaveTo(const ASave: ID3SaveGame);
begin
  TD3SaveScriptThread.WriteThread(ASave, FThread);
  ASave.WriteString(FState);
  ASave.WriteBool(FIdleAnim);
  ASave.WriteBool(FDisabled);
  ASave.WriteInt(FBlendFrames);
  ASave.WriteInt(FLastBlendFrames);
end;

procedure TD3AnimState.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  TD3SaveScriptThread.ReadThread(ARestore, FThread);
  FState := ARestore.ReadString;
  FIdleAnim := ARestore.ReadBool;
  FDisabled := ARestore.ReadBool;
  FBlendFrames := ARestore.ReadInt;
  FLastBlendFrames := ARestore.ReadInt;
end;

end.

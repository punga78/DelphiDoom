{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the animations of idActor                   }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.cpp (idActor: the anim states).     }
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
unit DelphiDoom.D3Game.Actor.Anims;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Anim.Animator, DelphiDoom.D3Game.AnimState, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>What the animations of an actor ask to the actor</summary>
  TD3ActorAnimSource = record
    /// <summary>The animator of the body</summary>
    Body: TFunc<TAnimator>;
    /// <summary>The animator of the head entity; nil if the actor has no head (now)</summary>
    Head: TFunc<TAnimator>;
    /// <summary>idAnimator::GetAnim on the body: draws a number of the game for the variants</summary>
    FindBodyAnim: TFunc<AnsiString, Integer>;
    /// <summary>idAnimator::GetAnim on the head entity</summary>
    FindHeadAnim: TFunc<AnsiString, Integer>;
    /// <summary>gameLocal.time</summary>
    Time: TFunc<Integer>;
  end;

  /// <summary>
  ///   The animations of idActor: the three states (head, torso, legs), how an animation of one channel is given to the
  ///   idle ones, the wait state and the prefix of the names. A channel that is not one of the three is refused by
  ///   returning false, and the caller raises the error of the original.
  /// </summary>
  // stile-ok: S05 i parametri del costruttore stanno nel record dichiarato sopra
  TD3ActorAnims = class
  strict private
    FSource: TD3ActorAnimSource;
    FHead: TD3AnimState;
    FTorso: TD3AnimState;
    FLegs: TD3AnimState;
    FWaitState: AnsiString;
    FPrefix: AnsiString;
    FAllowPain: Boolean;
    FAllowEyeFocus: Boolean;
    procedure Sync(const AChannel, ASyncToChannel, ABlendFrames: Integer);
    procedure SyncToHead(const AChannel: Integer; const AHead: TAnimator; const ABlendTime: Integer);
    procedure SyncHead(const ASyncToChannel: Integer; const AHead: TAnimator; const ABlendTime: Integer);
    procedure PlayOn(const AChannel, AAnim: Integer; const ACycle: Boolean);
    procedure IdleHead(const AAnim: Integer);
    procedure IdleTorso(const AAnim: Integer);
    procedure IdleLegs(const AAnim: Integer);
  public
    /// <summary>The states, idle and disabled, without threads</summary>
    constructor Create(const ASource: TD3ActorAnimSource);
    /// <summary>Frees the states and their threads</summary>
    destructor Destroy; override;
    /// <summary>idAnimator::Get of the state of a channel: head, torso, legs; nil for another one</summary>
    function StateOf(const AChannel: Integer): TD3AnimState;
    /// <summary>idActor::GetAnim: with the prefix first; 0 if none or a head channel with no head</summary>
    function GetAnim(const AChannel: Integer; const AName: AnsiString): Integer;
    /// <summary>idActor::SetAnimState; false if the channel is unknown or the function is missing</summary>
    function SetAnimState(const AChannel: Integer; const AName: AnsiString; const ABlendFrames: Integer): Boolean;
    /// <summary>idActor::UpdateAnimState: the three threads</summary>
    procedure UpdateStates;
    /// <summary>The body of <c>playAnim</c> and <c>playCycle</c>, with an animation that exists</summary>
    procedure Play(const AChannel, AAnim: Integer; const ACycle: Boolean);
    /// <summary>The body of <c>idleAnim</c>, with an animation that exists</summary>
    procedure Idle(const AChannel, AAnim: Integer);
    /// <summary>idActor::Event_OverrideAnim</summary>
    procedure OverrideChannel(const AChannel: Integer);
    /// <summary>idActor::Event_SetSyncedAnimWeight</summary>
    procedure SetSyncedWeight(const AChannel, AAnim: Integer; const AWeight: Single);
    /// <summary>idActor::waitState: cleared by <c>finishAction</c> of the same name</summary>
    property WaitState: AnsiString read FWaitState write FWaitState;
    /// <summary>idActor::animPrefix</summary>
    property Prefix: AnsiString read FPrefix write FPrefix;
    /// <summary>idActor::allowPain</summary>
    property AllowPain: Boolean read FAllowPain write FAllowPain;
    /// <summary>idActor::allowEyeFocus</summary>
    property AllowEyeFocus: Boolean read FAllowEyeFocus write FAllowEyeFocus;
    /// <summary>idActor::headAnim</summary>
    property Head: TD3AnimState read FHead;
    /// <summary>idActor::torsoAnim</summary>
    property Torso: TD3AnimState read FTorso;
    /// <summary>idActor::legsAnim</summary>
    property Legs: TD3AnimState read FLegs;
    /// <summary>
    ///   The part of idActor::Save of the animations (T33): the three states, waitState, the prefix of the animations,
    ///   allowPain and allowEyeFocus
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The same part of idActor::Restore</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  DelphiDoom.Models.Anim.Blend, DelphiDoom.Models.Anim.Blend.Types, DelphiDoom.Models.Anim.Types;

constructor TD3ActorAnims.Create(const ASource: TD3ActorAnimSource);
begin
  inherited Create;
  FSource := ASource;
  FHead := TD3AnimState.Create;
  FTorso := TD3AnimState.Create;
  FLegs := TD3AnimState.Create;
end;

destructor TD3ActorAnims.Destroy;
begin
  // idActor::ShutdownThreads: head, torso, legs
  FreeAndNil(FHead);
  FreeAndNil(FTorso);
  FreeAndNil(FLegs);
  inherited Destroy;
end;

function TD3ActorAnims.StateOf(const AChannel: Integer): TD3AnimState;
begin
  case AChannel of
    ANIMCHANNEL_HEAD:
      Result := FHead;
    ANIMCHANNEL_TORSO:
      Result := FTorso;
    ANIMCHANNEL_LEGS:
      Result := FLegs;
  else
    Result := nil;
  end;
end;

function TD3ActorAnims.GetAnim(const AChannel: Integer; const AName: AnsiString): Integer;
var
  LFind: TFunc<AnsiString, Integer>;
begin
  if AChannel = ANIMCHANNEL_HEAD then
  begin
    if not Assigned(FSource.Head()) then
      Exit(0);
    LFind := FSource.FindHeadAnim;
  end
  else
    LFind := FSource.FindBodyAnim;
  if Length(FPrefix) > 0 then
  begin
    Result := LFind(FPrefix + '_' + AName);
    if Result <> 0 then
      Exit;
  end;
  Result := LFind(AName);
end;

function TD3ActorAnims.SetAnimState(const AChannel: Integer; const AName: AnsiString;
  const ABlendFrames: Integer): Boolean;
begin
  case AChannel of
    ANIMCHANNEL_HEAD:
      begin
        Result := FHead.SetState(AName, ABlendFrames);
        FAllowEyeFocus := True;
      end;
    ANIMCHANNEL_TORSO:
      begin
        Result := FTorso.SetState(AName, ABlendFrames);
        FLegs.Enable(ABlendFrames);
        FAllowPain := True;
        FAllowEyeFocus := True;
      end;
    ANIMCHANNEL_LEGS:
      begin
        Result := FLegs.SetState(AName, ABlendFrames);
        FTorso.Enable(ABlendFrames);
        FAllowPain := True;
        FAllowEyeFocus := True;
      end;
  else
    Result := False;
  end;
end;

procedure TD3ActorAnims.UpdateStates;
begin
  FHead.UpdateState;
  FTorso.UpdateState;
  FLegs.UpdateState;
end;

procedure TD3ActorAnims.PlayOn(const AChannel, AAnim: Integer; const ACycle: Boolean);
var
  LState: TD3AnimState;
begin
  LState := StateOf(AChannel);
  LState.IdleAnim := False;
  if ACycle then
    LState.CycleAnim(AAnim)
  else
    LState.PlayAnim(AAnim);
end;

procedure TD3ActorAnims.Play(const AChannel, AAnim: Integer; const ACycle: Boolean);
var
  LBlend: Integer;
begin
  case AChannel of
    ANIMCHANNEL_HEAD:
      begin
        // playAnim on the head does nothing without a head entity; playCycle does not ask
        if (not ACycle) and not Assigned(FSource.Head()) then
          Exit;
        PlayOn(AChannel, AAnim, ACycle);
        if FHead.GetAnimFlags.PreventIdleOverride then
          Exit;
        LBlend := FHead.LastBlendFrames;
        if ACycle then
        begin
          if FTorso.IsIdle and FLegs.IsIdle then
          begin
            FTorso.BlendFrames := LBlend;
            Sync(ANIMCHANNEL_TORSO, ANIMCHANNEL_HEAD, LBlend);
            FLegs.BlendFrames := LBlend;
            Sync(ANIMCHANNEL_LEGS, ANIMCHANNEL_HEAD, LBlend);
          end;
        end
        else if FTorso.IsIdle then
        begin
          FTorso.BlendFrames := LBlend;
          Sync(ANIMCHANNEL_TORSO, ANIMCHANNEL_HEAD, LBlend);
          if FLegs.IsIdle then
          begin
            FLegs.BlendFrames := LBlend;
            Sync(ANIMCHANNEL_LEGS, ANIMCHANNEL_HEAD, LBlend);
          end;
        end;
      end;
    ANIMCHANNEL_TORSO:
      begin
        PlayOn(AChannel, AAnim, ACycle);
        if FTorso.GetAnimFlags.PreventIdleOverride then
          Exit;
        LBlend := FTorso.LastBlendFrames;
        if FHead.IsIdle then
        begin
          FHead.BlendFrames := LBlend;
          Sync(ANIMCHANNEL_HEAD, ANIMCHANNEL_TORSO, LBlend);
        end;
        if FLegs.IsIdle then
        begin
          FLegs.BlendFrames := LBlend;
          Sync(ANIMCHANNEL_LEGS, ANIMCHANNEL_TORSO, LBlend);
        end;
      end;
    ANIMCHANNEL_LEGS:
      begin
        PlayOn(AChannel, AAnim, ACycle);
        if FLegs.GetAnimFlags.PreventIdleOverride or not FTorso.IsIdle then
          Exit;
        LBlend := FLegs.LastBlendFrames;
        FTorso.BlendFrames := LBlend;
        Sync(ANIMCHANNEL_TORSO, ANIMCHANNEL_LEGS, LBlend);
        if FHead.IsIdle then
        begin
          FHead.BlendFrames := LBlend;
          Sync(ANIMCHANNEL_HEAD, ANIMCHANNEL_LEGS, LBlend);
        end;
      end;
  end;
end;

procedure TD3ActorAnims.Idle(const AChannel, AAnim: Integer);
begin
  case AChannel of
    ANIMCHANNEL_HEAD:
      IdleHead(AAnim);
    ANIMCHANNEL_TORSO:
      IdleTorso(AAnim);
    ANIMCHANNEL_LEGS:
      IdleLegs(AAnim);
  end;
end;

procedure TD3ActorAnims.IdleHead(const AAnim: Integer);
begin
  FHead.BecomeIdle;
  if FTorso.GetAnimFlags.PreventIdleOverride then
    // don't sync to the torso if its animation doesn't override idle anims
    FHead.CycleAnim(AAnim)
  else if FTorso.IsIdle and FLegs.IsIdle then
  begin
    // everything is idle: play on the head and copy it to the torso and the legs
    FHead.CycleAnim(AAnim);
    FTorso.BlendFrames := FHead.LastBlendFrames;
    Sync(ANIMCHANNEL_TORSO, ANIMCHANNEL_HEAD, FHead.LastBlendFrames);
    FLegs.BlendFrames := FHead.LastBlendFrames;
    Sync(ANIMCHANNEL_LEGS, ANIMCHANNEL_HEAD, FHead.LastBlendFrames);
  end
  else if FTorso.IsIdle then
  begin
    Sync(ANIMCHANNEL_HEAD, ANIMCHANNEL_LEGS, FHead.BlendFrames);
    FTorso.BlendFrames := FHead.LastBlendFrames;
    Sync(ANIMCHANNEL_TORSO, ANIMCHANNEL_LEGS, FTorso.BlendFrames);
  end
  else
    Sync(ANIMCHANNEL_HEAD, ANIMCHANNEL_TORSO, FHead.BlendFrames);
end;

procedure TD3ActorAnims.IdleTorso(const AAnim: Integer);
begin
  FTorso.BecomeIdle;
  if FLegs.GetAnimFlags.PreventIdleOverride then
    FTorso.CycleAnim(AAnim)
  else if FLegs.IsIdle then
  begin
    FTorso.CycleAnim(AAnim);
    FLegs.BlendFrames := FTorso.LastBlendFrames;
    Sync(ANIMCHANNEL_LEGS, ANIMCHANNEL_TORSO, FTorso.LastBlendFrames);
  end
  else
    Sync(ANIMCHANNEL_TORSO, ANIMCHANNEL_LEGS, FTorso.BlendFrames);
  if FHead.IsIdle then
    Sync(ANIMCHANNEL_HEAD, ANIMCHANNEL_TORSO, FTorso.LastBlendFrames);
end;

procedure TD3ActorAnims.IdleLegs(const AAnim: Integer);
begin
  FLegs.BecomeIdle;
  if FTorso.GetAnimFlags.PreventIdleOverride then
    FLegs.CycleAnim(AAnim)
  else if FTorso.IsIdle then
  begin
    FLegs.CycleAnim(AAnim);
    FTorso.BlendFrames := FLegs.LastBlendFrames;
    Sync(ANIMCHANNEL_TORSO, ANIMCHANNEL_LEGS, FLegs.LastBlendFrames);
    if FHead.IsIdle then
      Sync(ANIMCHANNEL_HEAD, ANIMCHANNEL_LEGS, FLegs.LastBlendFrames);
  end
  else
    Sync(ANIMCHANNEL_LEGS, ANIMCHANNEL_TORSO, FLegs.BlendFrames);
end;

procedure TD3ActorAnims.OverrideChannel(const AChannel: Integer);
begin
  case AChannel of
    ANIMCHANNEL_HEAD:
      begin
        FHead.Disable;
        if not FTorso.IsIdle then
          Sync(ANIMCHANNEL_HEAD, ANIMCHANNEL_TORSO, FTorso.LastBlendFrames)
        else
          Sync(ANIMCHANNEL_HEAD, ANIMCHANNEL_LEGS, FLegs.LastBlendFrames);
      end;
    ANIMCHANNEL_TORSO:
      begin
        FTorso.Disable;
        Sync(ANIMCHANNEL_TORSO, ANIMCHANNEL_LEGS, FLegs.LastBlendFrames);
        if FHead.IsIdle then
          Sync(ANIMCHANNEL_HEAD, ANIMCHANNEL_TORSO, FTorso.LastBlendFrames);
      end;
    ANIMCHANNEL_LEGS:
      begin
        FLegs.Disable;
        Sync(ANIMCHANNEL_LEGS, ANIMCHANNEL_TORSO, FTorso.LastBlendFrames);
      end;
  end;
end;

procedure TD3ActorAnims.SyncHead(const ASyncToChannel: Integer; const AHead: TAnimator; const ABlendTime: Integer);
var
  LBody: TAnimator;
  LSource, LTarget: PAnimBlend;
  LAnim: Integer;
begin
  LBody := FSource.Body();
  LSource := LBody.CurrentAnim(ASyncToChannel);
  LAnim := FSource.FindHeadAnim(LSource.AnimFullName);
  if LAnim = 0 then
    LAnim := FSource.FindHeadAnim(LSource.AnimName);
  // without the animation the original plays the idle one of the head, which it never has
  if LAnim = 0 then
    Exit;
  AHead.PlayAnim(ANIMCHANNEL_ALL, LAnim, FSource.Time(), ABlendTime);
  LTarget := AHead.CurrentAnim(ANIMCHANNEL_ALL);
  LTarget.SetCycleCount(LSource.GetCycleCount);
  LTarget.SetStartTime(LSource.GetStartTime);
end;

procedure TD3ActorAnims.SyncToHead(const AChannel: Integer; const AHead: TAnimator; const ABlendTime: Integer);
var
  LBody: TAnimator;
  LSource, LTarget: PAnimBlend;
  LAnim: Integer;
begin
  LBody := FSource.Body();
  LSource := AHead.CurrentAnim(ANIMCHANNEL_ALL);
  LAnim := GetAnim(AChannel, LSource.AnimFullName);
  if LAnim = 0 then
    LAnim := GetAnim(AChannel, LSource.AnimName);
  if LAnim = 0 then
    Exit;
  LBody.PlayAnim(AChannel, LAnim, FSource.Time(), ABlendTime);
  LTarget := LBody.CurrentAnim(AChannel);
  LTarget.SetCycleCount(LSource.GetCycleCount);
  LTarget.SetStartTime(LSource.GetStartTime);
end;

procedure TD3ActorAnims.Sync(const AChannel, ASyncToChannel, ABlendFrames: Integer);
var
  LHead: TAnimator;
  LBlendTime: Integer;
begin
  LBlendTime := AnimFrameToMilliseconds(ABlendFrames);
  if (AChannel = ANIMCHANNEL_HEAD) or (ASyncToChannel = ANIMCHANNEL_HEAD) then
  begin
    LHead := FSource.Head();
    if not Assigned(LHead) then
      Exit;
    if AChannel = ANIMCHANNEL_HEAD then
      SyncHead(ASyncToChannel, LHead, LBlendTime)
    else
      SyncToHead(AChannel, LHead, LBlendTime);
  end
  else
    FSource.Body().SyncAnimChannels(AChannel, ASyncToChannel, FSource.Time(), LBlendTime);
end;

procedure TD3ActorAnims.SetSyncedWeight(const AChannel, AAnim: Integer; const AWeight: Single);
var
  LBody: TAnimator;
  LHasHead: Boolean;

  procedure Weigh(const ATarget: Integer);
  begin
    LBody.CurrentAnim(ATarget).SetSyncedAnimWeight(AAnim, AWeight);
  end;

begin
  LBody := FSource.Body();
  LHasHead := Assigned(FSource.Head());
  case AChannel of
    ANIMCHANNEL_HEAD:
      begin
        // the original weighs the body, not the head entity
        if LHasHead then
          Weigh(ANIMCHANNEL_ALL)
        else
          Weigh(ANIMCHANNEL_HEAD);
        if FTorso.IsIdle then
        begin
          Weigh(ANIMCHANNEL_TORSO);
          if FLegs.IsIdle then
            Weigh(ANIMCHANNEL_LEGS);
        end;
      end;
    ANIMCHANNEL_TORSO:
      begin
        Weigh(ANIMCHANNEL_TORSO);
        if FLegs.IsIdle then
          Weigh(ANIMCHANNEL_LEGS);
        if LHasHead and FHead.IsIdle then
          Weigh(ANIMCHANNEL_ALL);
      end;
    ANIMCHANNEL_LEGS:
      begin
        Weigh(ANIMCHANNEL_LEGS);
        if FTorso.IsIdle then
        begin
          Weigh(ANIMCHANNEL_TORSO);
          if LHasHead and FHead.IsIdle then
            Weigh(ANIMCHANNEL_ALL);
        end;
      end;
  end;
end;

procedure TD3ActorAnims.SaveTo(const ASave: ID3SaveGame);
begin
  FHead.SaveTo(ASave);
  FTorso.SaveTo(ASave);
  FLegs.SaveTo(ASave);
  ASave.WriteString(FWaitState);
  ASave.WriteString(FPrefix);
  ASave.WriteBool(FAllowPain);
  ASave.WriteBool(FAllowEyeFocus);
end;

procedure TD3ActorAnims.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FHead.RestoreFrom(ARestore);
  FTorso.RestoreFrom(ARestore);
  FLegs.RestoreFrom(ARestore);
  FWaitState := ARestore.ReadString;
  FPrefix := ARestore.ReadString;
  FAllowPain := ARestore.ReadBool;
  FAllowEyeFocus := ARestore.ReadBool;
end;

end.
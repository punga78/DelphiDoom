{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the pain of idActor                       }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.cpp (idActor::Pain after the rest  }
{  of the figure, ClearPain, painAnim, pain_debounce_time).                    }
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
unit DelphiDoom.D3Game.Actor.Pain;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>What idActor::Pain reads of the actor when it is hurt</summary>
  TD3PainInput = record
    /// <summary>gameLocal.time</summary>
    Time: Integer;
    /// <summary>The health after the damage</summary>
    Health: Integer;
    Damage: Integer;
    /// <summary>pain_delay, in milliseconds</summary>
    PainDelay: Integer;
    /// <summary>pain_threshold (0: none)</summary>
    PainThreshold: Integer;
    /// <summary>painTime: no pain animation before it</summary>
    PainTime: Integer;
    AllowPain: Boolean;
    /// <summary>GetDamageGroup( location ): '' when the location has none</summary>
    DamageGroup: AnsiString;
    /// <summary>animPrefix</summary>
    AnimPrefix: AnsiString;
    /// <summary>animator.HasAnim</summary>
    HasAnim: TFunc<AnsiString, Boolean>;
  end;

  /// <summary>
  ///   idActor::Pain without the rest of the figure (the actor does it first): the pain sound at most once every
  ///   <c>pain_delay</c>, then the pain animation if pain is allowed, its time has come and the damage reaches the
  ///   threshold. The name of the animation is <c>PainAnim</c>.
  /// </summary>
  // stile-ok: S05 il record dell'ingresso della sola classe
  TD3ActorPain = class
  strict private
    FDebounceTime: Integer;
    FPainAnim: AnsiString;
    function ChoosePainAnim(const AInput: TD3PainInput): AnsiString;
  public
    /// <summary>
    ///   True if the actor plays a pain animation. <c>ASound</c> is the pain sound to start on the voice channel
    ///   (by the health left), '' if the last one is too recent; it is given even when the result is false.
    /// </summary>
    function Pain(const AInput: TD3PainInput; out ASound: AnsiString): Boolean;
    /// <summary>idActor::ClearPain</summary>
    procedure ClearPain;
    /// <summary>idActor::painAnim: '' until a pain plays an animation</summary>
    property PainAnim: AnsiString read FPainAnim;
    /// <summary>idActor::pain_debounce_time</summary>
    property DebounceTime: Integer read FDebounceTime;
    /// <summary>The part of idActor::Save: pain_debounce_time and painAnim</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

procedure TD3ActorPain.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteInt(FDebounceTime);
  ASave.WriteString(FPainAnim);
end;

procedure TD3ActorPain.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FDebounceTime := ARestore.ReadInt;
  FPainAnim := ARestore.ReadString;
end;

const
  SPainSmall = 'snd_pain_small';
  SPainMedium = 'snd_pain_medium';
  SPainLarge = 'snd_pain_large';
  SPainHuge = 'snd_pain_huge';
  SPain = 'pain';
  SPainPrefix = 'pain_';
  SPainSuffix = '_pain';
  SLegs = 'legs';

function TD3ActorPain.Pain(const AInput: TD3PainInput; out ASound: AnsiString): Boolean;
begin
  ASound := '';
  if AInput.Time < FDebounceTime then
    Exit(False);

  // don't play pain sounds more than necessary
  FDebounceTime := AInput.Time + AInput.PainDelay;

  if AInput.Health > 75 then
    ASound := SPainSmall
  else if AInput.Health > 50 then
    ASound := SPainMedium
  else if AInput.Health > 25 then
    ASound := SPainLarge
  else
    ASound := SPainHuge;

  if (not AInput.AllowPain) or (AInput.Time < AInput.PainTime) then
    // don't play a pain anim
    Exit(False);

  if (AInput.PainThreshold <> 0) and (AInput.Damage < AInput.PainThreshold) then
    Exit(False);

  // set the pain anim
  FPainAnim := ChoosePainAnim(AInput);
  Result := True;
end;

function TD3ActorPain.ChoosePainAnim(const AInput: TD3PainInput): AnsiString;

  function Existing(const AName: AnsiString): AnsiString;
  begin
    if Assigned(AInput.HasAnim) and AInput.HasAnim(AName) then
      Result := AName
    else
      Result := '';
  end;

var
  LHasGroup: Boolean;
begin
  Result := '';
  LHasGroup := (Length(AInput.DamageGroup) > 0) and (AInput.DamageGroup <> SLegs);
  if Length(AInput.AnimPrefix) > 0 then
  begin
    if LHasGroup then
    begin
      Result := Existing(AInput.AnimPrefix + SPainSuffix + '_' + AInput.DamageGroup);
      if Result = '' then
        Result := Existing(SPainPrefix + AInput.DamageGroup);
    end;
    if Result = '' then
      Result := Existing(AInput.AnimPrefix + SPainSuffix);
  end
  else if LHasGroup then
    // the original asks twice for the same name
    Result := Existing(SPainPrefix + AInput.DamageGroup);

  if Result = '' then
    Result := SPain;
end;

procedure TD3ActorPain.ClearPain;
begin
  FDebounceTime := 0;
end;

end.

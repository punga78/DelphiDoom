{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the character the player looks at        }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (focusCharacter, talkCursor,  }
{  focusTime, ClearFocus and the characters of UpdateFocus). The guis, the     }
{  vehicles and the names of the players of the multiplayer are not ported.   }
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
unit DelphiDoom.D3Game.PlayerFocus;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   The character of idPlayer::UpdateFocus: the living idAI (or the head of one) in front of the eye, within 80
  ///   units, that can talk (<c>GetTalkState() &gt;= TALK_OK</c>); it stays the focus for <c>FOCUS_TIME</c> after the
  ///   eye leaves it. The player talks to it with the attack button (<c>Weapon_NPC</c>).
  /// </summary>
  TD3PlayerFocus = class
  strict private
    FGame: ID3EntityGame;
    FCharacter: TD3EntityPtr;
    FTalkCursor: Integer;
    FFocusTime: Integer;
    function FindCharacter(const APlayer: TD3Entity; const AStart, AEnd: TIdVec3): TD3Entity;
  public
    /// <summary>The focus of the player of that game (nil: there is never a focus)</summary>
    constructor Create(const AGame: ID3EntityGame);
    /// <summary>idPlayer::ClearFocus: no character, the talk cursor at 0</summary>
    procedure Clear;
    /// <summary>
    ///   The characters of idPlayer::UpdateFocus, from the eye along <c>AForward</c> (the forward of the view angles):
    ///   nothing in a cinematic; the focus is cleared when its time is over; a spectator keeps none; while the attack
    ///   button is held with no focus the character is not looked for (the player can hit a character). False when
    ///   it stopped before the end (cinematic, spectator): then the original does not tell the hud and the cursor
    /// </summary>
    function Update(const APlayer: TD3Entity; const AEye, AForward: TIdVec3; const AAttackHeld,
      ASpectating: Boolean): Boolean;
    /// <summary>focusCharacter (an idAI); nil if there is none or it left the game</summary>
    function Character: TD3Entity;
    /// <summary>idPlayer::Save: focusCharacter (as an entity), talkCursor and focusTime</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>talkCursor: 1 while a character is the focus</summary>
    property TalkCursor: Integer read FTalkCursor;
    /// <summary>focusTime: the focus is cleared at the first update from this time on</summary>
    property FocusTime: Integer read FFocusTime;
  end;

implementation

uses
  System.Generics.Collections, DelphiDoom.Geometry.Bounds, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.ClipConvert;

const
  // the reach of the eye and FOCUS_TIME of Player.cpp
  FOCUS_DISTANCE: Single = 80.0;
  FOCUS_TIME = 300;
  MASK_SHOT_RENDERMODEL = CONTENTS_SOLID or CONTENTS_RENDERMODEL;

constructor TD3PlayerFocus.Create(const AGame: ID3EntityGame);
begin
  inherited Create;
  FGame := AGame;
end;

procedure TD3PlayerFocus.Clear;
begin
  FCharacter := TD3EntityPtr.FromValue(0);
  FTalkCursor := 0;
end;

function TD3PlayerFocus.Character: TD3Entity;
begin
  Result := nil;
  if Assigned(FGame) then
    Result := FCharacter.GetEntity(FGame);
end;

function TD3PlayerFocus.FindCharacter(const APlayer: TD3Entity; const AStart, AEnd: TIdVec3): TD3Entity;
var
  LClip: TD3Clip;
  LModels: TList<TD3ClipModel>;
  LIndex: Integer;
  LEntity: TD3Entity;
  LCandidate: TD3Entity;
  LBounds: TGeoBounds;
  LTrace: TCollisionTrace;
begin
  Result := nil;
  LClip := FGame.GetClip;
  if not Assigned(LClip) then
    Exit;
  LBounds := TGeoBounds.Make(TD3ClipConvert.ToGeo(AStart), TD3ClipConvert.ToGeo(AStart));
  LBounds.AddPoint(TD3ClipConvert.ToGeo(AEnd));
  LModels := TList<TD3ClipModel>.Create;
  try
    LClip.ClipModelsTouchingBounds(LBounds, -1, LModels, D3_MAX_GENTITIES);
    // no pretense at sorting here, just assume that there will only be one active gui within range along the trace
    for LIndex := 0 to LModels.Count - 1 do
    begin
      if not (LModels[LIndex].Entity is TD3Entity) then
        Continue;
      LEntity := TD3Entity(LModels[LIndex].Entity);
      if LEntity.IsHidden then
        Continue;
      // an idAI that can talk, or the head of one (the vehicles and the guis are not ported)
      LCandidate := LEntity.TalkingCharacter;
      if not Assigned(LCandidate) then
        Continue;
      LTrace := Default(TCollisionTrace);
      LClip.TracePoint(LTrace, TD3ClipConvert.ToGeo(AStart), TD3ClipConvert.ToGeo(AEnd), MASK_SHOT_RENDERMODEL,
        APlayer);
      // the trace must hit this entity: the head for the head, the body for the body
      if (LTrace.Fraction < 1.0) and (LTrace.C.EntityNum = LEntity.EntityNumber) then
        Exit(LCandidate);
    end;
  finally
    LModels.Free;
  end;
end;

function TD3PlayerFocus.Update(const APlayer: TD3Entity; const AEye, AForward: TIdVec3; const AAttackHeld,
  ASpectating: Boolean): Boolean;
var
  LAllowFocus: Boolean;
  LFound: TD3Entity;
begin
  Result := False;
  if not Assigned(FGame) or FGame.IsInCinematic then
    Exit;

  // only update the focus character when attack button isn't pressed so players can still chainsaw NPC's
  LFound := Character;
  LAllowFocus := Assigned(LFound) or not AAttackHeld;

  if FFocusTime <= FGame.GetTime then
    Clear;

  // don't let spectators interact with GUIs
  if ASpectating then
    Exit;

  if LAllowFocus then
  begin
    LFound := FindCharacter(APlayer, AEye, AEye + AForward * FOCUS_DISTANCE);
    if Assigned(LFound) then
    begin
      Clear;
      FCharacter := TD3EntityPtr.Make(FGame, LFound);
      FTalkCursor := 1;
      FFocusTime := FGame.GetTime + FOCUS_TIME;
    end;
  end;
  Result := True;
end;

procedure TD3PlayerFocus.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteInt(FCharacter.Value);
  ASave.WriteInt(FTalkCursor);
  ASave.WriteInt(FFocusTime);
end;

procedure TD3PlayerFocus.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FCharacter := TD3EntityPtr.FromValue(ARestore.ReadInt);
  FTalkCursor := ARestore.ReadInt;
  FFocusTime := ARestore.ReadInt;
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the character or the gui the player      }
{  looks at                                                                    }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (focusGUIent, focusUI,        }
{  focusCharacter, talkCursor, focusTime, ClearFocus and UpdateFocus). The     }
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
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.D3Game.HudGui.Intf;

type
  /// <summary>What the focus asks of the rest of the player (not a class it knows); nil links do nothing</summary>
  TD3PlayerFocusLinks = record
    /// <summary>
    ///   The states of the inventory, the health, the stamina and the armor that a gui gets when the player starts
    ///   looking at it (the new activation of idPlayer::UpdateFocus, before the <c>gui_parm</c> keys)
    /// </summary>
    WriteInventory: TProc<ID3HudGui>;
    /// <summary>idEntity::HandleGuiCommands( entityGui, command ) of the player</summary>
    HandleGuiCommands: TProc<TD3Entity, AnsiString>;
    /// <summary>idEntity::StartSound( name, SND_CHANNEL_ANY, 0, false, NULL ) of the player</summary>
    StartSound: TProc<AnsiString>;
  end;

  /// <summary>
  ///   The focus of idPlayer::UpdateFocus, from the eye within 80 units: the living idAI (or the head of one) that
  ///   can talk (<c>GetTalkState() &gt;= TALK_OK</c>), kept for <c>FOCUS_TIME</c> after the eye leaves it, or the
  ///   interactive gui of an entity the eye points at (idRenderWorld::GuiTrace of the game: <c>ID3EntityGuiTrace</c>),
  ///   kept for <c>FOCUS_GUI_TIME</c>, which gets the cursor at the point looked at, its activation and the commands of
  ///   its windows. The player talks to the character, or clicks on the gui, with the attack button.
  /// </summary>
  // stile-ok: S05 il record dei collegamenti della sola classe
  TD3PlayerFocus = class
  strict private
    FGame: ID3EntityGame;
    FLinks: TD3PlayerFocusLinks;
    FGuiEntity: TD3EntityPtr;
    FGui: ID3HudGui;
    FCharacter: TD3EntityPtr;
    FTalkCursor: Integer;
    FFocusTime: Integer;
    class function IsCharacterType(const AEntity: TD3Entity): Boolean; static;
    procedure HandleGuiCommands(const AEntityGui: TD3Entity; const ACommands: AnsiString);
    procedure StartSound(const AName: AnsiString);
    function FocusCharacter(const APlayer, AEntity: TD3Entity; const AStart, AEnd: TIdVec3): Boolean;
    function FocusGui(const AEntity, AOldGuiEntity: TD3Entity; const AStart, AEnd: TIdVec3): Boolean;
    procedure Scan(const APlayer, AOldGuiEntity: TD3Entity; const AStart, AEnd: TIdVec3; const AAllowFocus: Boolean);
  public
    /// <summary>The focus of the player of that game (nil: there is never a focus), with no links</summary>
    constructor Create(const AGame: ID3EntityGame); overload;
    /// <summary>The focus of the player of that game with the links to the rest of the player</summary>
    constructor Create(const AGame: ID3EntityGame; const ALinks: TD3PlayerFocusLinks); overload;
    /// <summary>idPlayer::ClearFocus: no gui, no character, the talk cursor at 0</summary>
    procedure Clear;
    /// <summary>
    ///   idPlayer::UpdateFocus from the eye along <c>AForward</c> (the forward of the view angles): nothing in a
    ///   cinematic; the focus is cleared when its time is over; a spectator keeps none; while the attack button is held
    ///   with no character the characters are not looked for (the player can hit a character) and the guis are. A gui
    ///   that becomes the focus is activated (its commands handled, <c>snd_guienter</c>), the one that stops being it
    ///   is deactivated (<c>snd_guiexit</c>). False when it stopped before the end (cinematic, spectator): then the
    ///   original does not tell the hud and the cursor
    /// </summary>
    function Update(const APlayer: TD3Entity; const AEye, AForward: TIdVec3; const AAttackHeld,
      ASpectating: Boolean): Boolean;
    /// <summary>focusCharacter (an idAI); nil if there is none or it left the game</summary>
    function Character: TD3Entity;
    /// <summary>focusGUIent; nil if there is none or it left the game</summary>
    function GuiEntity: TD3Entity;
    /// <summary>idPlayer::GuiActive: there is a focusGUIent</summary>
    function GuiActive: Boolean;
    /// <summary>
    ///   idPlayer::Save: focusGUIent and focusCharacter (as entities), talkCursor and focusTime; focusUI is not saved
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c>: focusUI is nil, as in the original</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>focusUI: the gui of focusGUIent the player looks at (gui, gui2 or gui3); nil for none</summary>
    property Gui: ID3HudGui read FGui;
    /// <summary>talkCursor: 1 while a character is the focus</summary>
    property TalkCursor: Integer read FTalkCursor;
    /// <summary>focusTime: the focus is cleared at the first update from this time on</summary>
    property FocusTime: Integer read FFocusTime;
  end;

implementation

uses
  System.Generics.Collections, DelphiDoom.Scanner.IdDict, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Collision.Types,
  DelphiDoom.D3Render.GuiTrace.Intf, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.EntityGuiSet, DelphiDoom.D3Game.EntityGuiTrace.Intf,
  DelphiDoom.D3Game.ClassBase;

const
  // the reach of the eye, FOCUS_TIME and FOCUS_GUI_TIME of Player.cpp
  FOCUS_DISTANCE: Single = 80.0;
  FOCUS_TIME = 300;
  FOCUS_GUI_TIME = 500;
  MASK_SHOT_RENDERMODEL = CONTENTS_SOLID or CONTENTS_RENDERMODEL;
  // SE_MOUSE of sysEvent_t, SCREEN_WIDTH and SCREEN_HEIGHT
  MOUSE_EVENT = 3;
  SCREEN_WIDTH = 640;
  SCREEN_HEIGHT = 480;
  // the corner the cursor of the gui is clamped to before it moves to the point looked at
  MOUSE_CORNER = -2000;
  SAIClass: AnsiString = 'idAI';
  SAFAttachmentClass: AnsiString = 'idAFAttachment';
  SGuiParmPrefix = 'gui_parm';
  SInventoryItemKey = 'inv_item';
  SGuiEnterSound = 'snd_guienter';
  SGuiExitSound = 'snd_guiexit';

constructor TD3PlayerFocus.Create(const AGame: ID3EntityGame);
begin
  Create(AGame, Default(TD3PlayerFocusLinks));
end;

constructor TD3PlayerFocus.Create(const AGame: ID3EntityGame; const ALinks: TD3PlayerFocusLinks);
begin
  inherited Create;
  FGame := AGame;
  FLinks := ALinks;
end;

procedure TD3PlayerFocus.Clear;
begin
  FCharacter := TD3EntityPtr.FromValue(0);
  FGuiEntity := TD3EntityPtr.FromValue(0);
  FGui := nil;
  FTalkCursor := 0;
end;

function TD3PlayerFocus.Character: TD3Entity;
begin
  Result := nil;
  if Assigned(FGame) then
    Result := FCharacter.GetEntity(FGame);
end;

function TD3PlayerFocus.GuiEntity: TD3Entity;
begin
  Result := nil;
  if Assigned(FGame) then
    Result := FGuiEntity.GetEntity(FGame);
end;

function TD3PlayerFocus.GuiActive: Boolean;
var
  LEntity: TD3Entity;
begin
  LEntity := GuiEntity;
  Result := Assigned(LEntity);
end;

class function TD3PlayerFocus.IsCharacterType(const AEntity: TD3Entity): Boolean;
var
  LType: TD3TypeInfo;
begin
  // IsType( idAFAttachment::Type ) and IsType( idAI::Type ) by the names of the type hierarchy (the vehicles are not
  // ported)
  LType := AEntity.GetType;
  while Assigned(LType) do
  begin
    if (LType.Name = SAIClass) or (LType.Name = SAFAttachmentClass) then
      Exit(True);
    LType := LType.Super;
  end;
  Result := False;
end;

procedure TD3PlayerFocus.HandleGuiCommands(const AEntityGui: TD3Entity; const ACommands: AnsiString);
begin
  if Assigned(FLinks.HandleGuiCommands) then
    FLinks.HandleGuiCommands(AEntityGui, ACommands);
end;

procedure TD3PlayerFocus.StartSound(const AName: AnsiString);
begin
  if Assigned(FLinks.StartSound) then
    FLinks.StartSound(AName);
end;

function TD3PlayerFocus.FocusCharacter(const APlayer, AEntity: TD3Entity; const AStart, AEnd: TIdVec3): Boolean;
var
  LCandidate: TD3Entity;
  LTrace: TCollisionTrace;
begin
  // an idAI that can talk, or the head of one
  Result := False;
  LCandidate := AEntity.TalkingCharacter;
  if not Assigned(LCandidate) then
    Exit;
  LTrace := Default(TCollisionTrace);
  FGame.GetClip.TracePoint(LTrace, TD3ClipConvert.ToGeo(AStart), TD3ClipConvert.ToGeo(AEnd), MASK_SHOT_RENDERMODEL,
    APlayer);
  // the trace must hit this entity: the head for the head, the body for the body
  if (LTrace.Fraction >= 1.0) or (LTrace.C.EntityNum <> AEntity.EntityNumber) then
    Exit;
  Clear;
  FCharacter := TD3EntityPtr.Make(FGame, LCandidate);
  FTalkCursor := 1;
  FFocusTime := FGame.GetTime + FOCUS_TIME;
  Result := True;
end;

function TD3PlayerFocus.FocusGui(const AEntity, AOldGuiEntity: TD3Entity; const AStart, AEnd: TIdVec3): Boolean;
var
  LTrace: ID3EntityGuiTrace;
  LPoint: TD3GuiPoint;
  LGui: ID3HudGui;
  LSlot, LIndex: Integer;
  LKeyValue: TIdKeyValue;
  LUpdateVisuals: Boolean;
  LCommands: AnsiString;
begin
  Result := False;
  if not Assigned(AEntity.Guis) or not Assigned(AEntity.Guis.Guis[0]) or not AEntity.Guis.Guis[0].IsInteractive then
    Exit;
  // don't allow guis on pickup items focus
  if AEntity.SpawnArgs.GetBool(SInventoryItemKey) then
    Exit;
  if not Supports(FGame, ID3EntityGuiTrace, LTrace) then
    Exit;
  LPoint := LTrace.GuiTrace(AEntity.EntityNumber, AStart, AEnd);
  if not LPoint.IsHit then
    Exit;

  // we have a hit: gui 1 and 2 of the material are gui and gui2, any other one (a global gui) is gui3
  case LPoint.GuiId of
    1:
      LSlot := 0;
    2:
      LSlot := 1;
  else
    LSlot := 2;
  end;
  LGui := AEntity.Guis.Guis[LSlot];
  if not Assigned(LGui) then
    Exit;

  Clear;
  FGuiEntity := TD3EntityPtr.Make(FGame, AEntity);
  FGui := LGui;

  if AOldGuiEntity <> AEntity then
  begin
    // new activation: what the player carries, then the gui_parm keys of the entity
    if Assigned(FLinks.WriteInventory) then
      FLinks.WriteInventory(LGui);
    LIndex := AEntity.SpawnArgs.MatchPrefix(SGuiParmPrefix);
    while LIndex >= 0 do
    begin
      if AEntity.SpawnArgs.TryGetKeyVal(LIndex, LKeyValue) then
        LGui.SetStateString(LKeyValue.Key, LKeyValue.Value);
      LIndex := AEntity.SpawnArgs.MatchPrefix(SGuiParmPrefix, LIndex);
    end;
  end;

  // clamp the mouse to the corner
  LCommands := LGui.HandleEvent(MOUSE_EVENT, MOUSE_CORNER, MOUSE_CORNER, FGame.GetTime, LUpdateVisuals);
  HandleGuiCommands(AEntity, LCommands);

  // move to an absolute position (sys->GenerateMouseMoveEvent takes ints: the fractions are truncated)
  LCommands := LGui.HandleEvent(MOUSE_EVENT, Trunc(LPoint.X * SCREEN_WIDTH), Trunc(LPoint.Y * SCREEN_HEIGHT),
    FGame.GetTime, LUpdateVisuals);
  HandleGuiCommands(AEntity, LCommands);
  FFocusTime := FGame.GetTime + FOCUS_GUI_TIME;
  Result := True;
end;

procedure TD3PlayerFocus.Scan(const APlayer, AOldGuiEntity: TD3Entity; const AStart, AEnd: TIdVec3;
  const AAllowFocus: Boolean);
var
  LClip: TD3Clip;
  LModels: TList<TD3ClipModel>;
  LIndex: Integer;
  LEntity: TD3Entity;
  LBounds: TGeoBounds;
begin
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
      // the characters are never guis: an idAI or a head that cannot talk is skipped
      if AAllowFocus and IsCharacterType(LEntity) then
      begin
        if FocusCharacter(APlayer, LEntity, AStart, AEnd) then
          Break;
        Continue;
      end;
      if FocusGui(LEntity, AOldGuiEntity, AStart, AEnd) then
        Break;
    end;
  finally
    LModels.Free;
  end;
end;

function TD3PlayerFocus.Update(const APlayer: TD3Entity; const AEye, AForward: TIdVec3; const AAttackHeld,
  ASpectating: Boolean): Boolean;
var
  LAllowFocus: Boolean;
  LCharacter: TD3Entity;
  LOldGuiEntity: TD3Entity;
  LOldGui: ID3HudGui;
  LGuiEntity: TD3Entity;
begin
  Result := False;
  if not Assigned(FGame) or FGame.IsInCinematic then
    Exit;

  // only update the focus character when attack button isn't pressed so players can still chainsaw NPC's
  LCharacter := Character;
  LAllowFocus := Assigned(LCharacter) or not AAttackHeld;

  LOldGuiEntity := GuiEntity;
  LOldGui := FGui;

  if FFocusTime <= FGame.GetTime then
    Clear;

  // don't let spectators interact with GUIs
  if ASpectating then
    Exit;

  Scan(APlayer, LOldGuiEntity, AEye, AEye + AForward * FOCUS_DISTANCE, LAllowFocus);

  LGuiEntity := GuiEntity;
  if Assigned(LGuiEntity) and Assigned(FGui) then
  begin
    if LOldGuiEntity <> LGuiEntity then
    begin
      HandleGuiCommands(LGuiEntity, FGui.Activate(True, FGame.GetTime));
      StartSound(SGuiEnterSound);
    end;
  end
  else if Assigned(LOldGuiEntity) and Assigned(LOldGui) then
  begin
    HandleGuiCommands(LOldGuiEntity, LOldGui.Activate(False, FGame.GetTime));
    StartSound(SGuiExitSound);
  end;
  Result := True;
end;

procedure TD3PlayerFocus.SaveTo(const ASave: ID3SaveGame);
begin
  // can't save focusUI
  ASave.WriteInt(FGuiEntity.Value);
  ASave.WriteInt(FCharacter.Value);
  ASave.WriteInt(FTalkCursor);
  ASave.WriteInt(FFocusTime);
end;

procedure TD3PlayerFocus.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FGuiEntity := TD3EntityPtr.FromValue(ARestore.ReadInt);
  FGui := nil;
  FCharacter := TD3EntityPtr.FromValue(ARestore.ReadInt);
  FTalkCursor := ARestore.ReadInt;
  FFocusTime := ARestore.ReadInt;
end;

end.

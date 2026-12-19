{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the sounds of the map in the model                }
{                                                                              }
{  Port of war1 (acoto87/war1), war_audio.c (wa_createAudio,                    }
{  wa_createAudioRandom, wa_playDudeSelectionSound,                             }
{  wa_playBuildingSelectionSound, wa_playAcknowledgementSound), (c) 2019        }
{  Alejandro Coto Gutierrez, zlib License (see Games\War\LICENSE-war1.txt).     }
{  This is an altered version, not the original.                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.MapUi.Audio;

{$I DelphiDoom.War.inc}

{$R-}
{$Q-}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.War.Sound.Intf, DelphiDoom.War.Model.Context, DelphiDoom.War.Ui.Intf,
  DelphiDoom.War.MapUi.Intf,
  DelphiDoom.War.MapAudioAt.Intf;

type
  /// <summary>
  ///   The audio of the original as the model sees it: each sound is an entity of the pool (it takes an id) and a sound
  ///   picked among several draws from the generator of the game, in the order of the original. Without an output the
  ///   entity keeps its slot for ever, as in the original with no audio device (the golden files). With an output (the
  ///   scenes' IWarSceneAudio, given by a program that has a sound device) the sound that was chosen is also played and
  ///   the entity of a sound that does not go round gives its slot back at once, as the original removes it when it ends;
  ///   a song keeps it. If the output knows places (IWarPositionalAudio) a sound that has one plays at the volume that the
  ///   camera gives it. The draws and the ids are the same with or without an output; a sound with a place that the fog
  ///   of war hides (IWarMapAudioAt, AAudible False) makes no entity and plays nothing, as wa_createAudioWithPosition
  ///   does, but a random one still draws its number
  /// </summary>
  TWarMapAudio = class(TInterfacedObject, IWarMapAudio, IWarMapAudioAt, IWarSavedState)
  strict private
    FContext: TWarModelContext;
    FPicker: IWarSoundPicker;
    FRandom: IWarRandom;
    FOutput: IWarSceneAudio;
    /// <summary>The same output when it knows places (IWarPositionalAudio), else nil: a sound with a place then plays without one</summary>
    FPositional: IWarPositionalAudio;
    FLastAcknowledgement: Double;
    procedure CreateEntity(ALoop: Boolean);
    class function IsSong(AAudioId: Integer): Boolean; static;
    procedure Emit(AAudioId: Integer);
    procedure EmitAt(AAudioId: Integer; AX, AY: Single);
  public
    /// <summary>
    ///   The context is not owned: the audio does not outlive the model it makes entities in. The output may be nil
    ///   (nothing is played)
    /// </summary>
    constructor Create(const AContext: TWarModelContext; const APicker: IWarSoundPicker; const ARandom: IWarRandom;
      const AOutput: IWarSceneAudio = nil);
    /// <summary>wa_createAudio: one entity and the sound, with no place</summary>
    procedure PlaySound(AAudioId: Integer);
    /// <summary>wa_createAudioRandom: draws one of AFromId..AToId, then as PlaySound</summary>
    procedure PlayRandomSound(AFromId, AToId: Integer);
    /// <summary>wa_createAudioWithPosition: nothing if the place is not AAudible, else one entity and the sound there</summary>
    procedure PlaySoundAt(AAudioId: Integer; AX, AY: Single; AAudible: Boolean);
    /// <summary>The number is drawn in any case, then as PlaySoundAt</summary>
    procedure PlayRandomSoundAt(AFromId, AToId: Integer; AX, AY: Single; AAudible: Boolean);
    /// <summary>wa_playAcknowledgementSound: the answer of the race of the player, not again within 150 ms</summary>
    procedure Acknowledge(APlayer: Integer);
    /// <summary>wa_playDudeSelectionSound: the sound of the race of the unit (another one if it is the only selected)</summary>
    procedure DudeSelected(ASlot: Integer);
    /// <summary>wa_playBuildingSelectionSound: one entity, nothing drawn and nothing played</summary>
    procedure BuildingSelected(ASlot: Integer);
    /// <summary>IWarSavedState: the real time of the last answer (issue #253)</summary>
    procedure SaveTo(const AStream: TStream);
    /// <summary>IWarSavedState</summary>
    procedure LoadFrom(const AStream: TStream);
  end;

implementation

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Model.Types, DelphiDoom.War.Model.UnitClassifier,
  DelphiDoom.War.Sound.Types, DelphiDoom.War.StreamFields;

const
  // MIN_ACK_SOUND_INTERVAL of war.h
  MIN_ACK_SOUND_INTERVAL: Single = 0.15;
  // the records 0..44 of DATA.WAR are the songs (the cheat Music takes 1..45)
  LAST_MUSIC_ID = 44;

{ TWarMapAudio }

constructor TWarMapAudio.Create(const AContext: TWarModelContext; const APicker: IWarSoundPicker;
  const ARandom: IWarRandom; const AOutput: IWarSceneAudio);
begin
  inherited Create;
  FContext := AContext;
  FPicker := APicker;
  FRandom := ARandom;
  FOutput := AOutput;
  if not Supports(AOutput, IWarPositionalAudio, FPositional) then
    FPositional := nil;
end;

procedure TWarMapAudio.CreateEntity(ALoop: Boolean);
var
  LSlot: Integer;
begin
  // we_createEntity(WAR_ENTITY_TYPE_AUDIO, true): the id and the slot (0 if the pool is full: the original stops)
  LSlot := FContext.Pool.CreateEntity(WAR_ENTITY_AUDIO, True);
  // with a device the original removes the entity of a sound when its samples end (wa_playWave and wa_playMidi tell
  // the audio thread, wg_updateGame removes it); without one nobody does, and after about a thousand sounds the pool is
  // full and no unit or building can be made any more (issue 253). The model does not wait for the samples: a sound that
  // does not go round gives its slot back at once and keeps the id it took
  if Assigned(FOutput) and (not ALoop) and (LSlot <> 0) then
    FContext.Pool.FreeSlot(LSlot, WAR_UNIT_FOOTMAN, False);
end;

class function TWarMapAudio.IsSong(AAudioId: Integer): Boolean;
begin
  // the songs (the records 0..44) go round, the effects play once
  Result := (AAudioId >= 0) and (AAudioId <= LAST_MUSIC_ID);
end;

procedure TWarMapAudio.Emit(AAudioId: Integer);
begin
  if Assigned(FOutput) and (AAudioId >= 0) then
    FOutput.Play(AAudioId, IsSong(AAudioId));
end;

procedure TWarMapAudio.EmitAt(AAudioId: Integer; AX, AY: Single);
begin
  if AAudioId < 0 then
    Exit;
  if Assigned(FPositional) then
    FPositional.PlayAt(AAudioId, AX, AY)
  else
    Emit(AAudioId);
end;

procedure TWarMapAudio.PlaySound(AAudioId: Integer);
begin
  CreateEntity(IsSong(AAudioId));
  Emit(AAudioId);
end;

procedure TWarMapAudio.PlaySoundAt(AAudioId: Integer; AX, AY: Single; AAudible: Boolean);
begin
  // wa_createAudioWithPosition: with the fog on, a place that is not visible makes no entity and plays nothing
  if not AAudible then
    Exit;
  CreateEntity(IsSong(AAudioId));
  EmitAt(AAudioId, AX, AY);
end;

procedure TWarMapAudio.PlayRandomSoundAt(AFromId, AToId: Integer; AX, AY: Single; AAudible: Boolean);
var
  LChosen: Integer;
begin
  // randomi(from, to + 1) is evaluated before the call that looks at the place: the number is drawn in any case
  LChosen := AFromId + FRandom.Below(AToId + 1 - AFromId);
  PlaySoundAt(LChosen, AX, AY, AAudible);
end;

procedure TWarMapAudio.PlayRandomSound(AFromId, AToId: Integer);
var
  LChosen: Integer;
begin
  // randomi(from, to + 1)
  LChosen := AFromId + FRandom.Below(AToId + 1 - AFromId);
  CreateEntity(IsSong(LChosen));
  Emit(LChosen);
end;

procedure TWarMapAudio.Acknowledge(APlayer: Integer);
var
  LInterval: Double;
  LSound: Integer;
begin
  LInterval := FContext.RealTime - FLastAcknowledgement;
  if LInterval >= MIN_ACK_SOUND_INTERVAL then
  begin
    FLastAcknowledgement := FContext.RealTime;
    if FContext.Players[APlayer]^.Race = wraHumans then
      LSound := FPicker.Pick(wseAcknowledgement, wraHumans)
    else
      LSound := FPicker.Pick(wseAcknowledgement, wraOrcs);
    CreateEntity(False);
    Emit(LSound);
  end;
end;

procedure TWarMapAudio.DudeSelected(ASlot: Integer);
var
  LEntity: PWarEntity;
  LOnly: Boolean;
  LSound: Integer;
begin
  LEntity := FContext.Pool.Slots[ASlot];
  LOnly := (FContext.Selection.Count = 1) and (FContext.Selection[0] = LEntity^.Id);
  // wu_isHumanUnit ? the humans' sounds : the orcs' (a unit of no race gets the orcs')
  if TWarUnitClassifier.RaceOf(LEntity^.UnitData.UnitType) = wraHumans then
    LSound := FPicker.DudeSelectionSound(wraHumans, LOnly)
  else
    LSound := FPicker.DudeSelectionSound(wraOrcs, LOnly);
  CreateEntity(False);
  Emit(LSound);
end;

procedure TWarMapAudio.BuildingSelected(ASlot: Integer);
begin
  // the sound of a building does not draw (a click, a fire, a church...): one entity
  CreateEntity(False);
end;

procedure TWarMapAudio.SaveTo(const AStream: TStream);
begin
  TWarStreamFields.WriteDouble(AStream, FLastAcknowledgement);
end;

procedure TWarMapAudio.LoadFrom(const AStream: TStream);
begin
  FLastAcknowledgement := TWarStreamFields.ReadDouble(AStream);
end;

end.

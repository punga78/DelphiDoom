{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - what the model asks of the game around it         }
{                                                                              }
{  Port of war1 (acoto87/war1), war_entities.c (the messages of the status      }
{  bar), (c) 2019 Alejandro Coto Gutierrez, zlib License (see                   }
{  Games\War\LICENSE-war1.txt). This is an altered version, not the original.  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.MapUi.Host;

{$I DelphiDoom.War.inc}

{$R-}
{$Q-}

interface

uses
  System.SysUtils, DelphiDoom.War.Model.Types, DelphiDoom.War.Model.Intf, DelphiDoom.War.Model.Selection,
  DelphiDoom.War.Model.Gather.Intf, DelphiDoom.War.Model.Construction.Intf, DelphiDoom.War.Map.Intf,
  DelphiDoom.War.Map.Fog, DelphiDoom.War.Ui.Intf, DelphiDoom.War.MapUi.Intf, DelphiDoom.War.MapAudioAt.Intf,
  DelphiDoom.War.MapUi.Sprites,
  DelphiDoom.War.Model.Combat.Intf,
  DelphiDoom.War.CombatEvents.Intf;

type
  /// <summary>The message that the status bar flashes for a while: the text and the real time it ends</summary>
  TWarFlashStatus = record
    Enabled: Boolean;
    EndRealTime: Double;
    Text: AnsiString;
  end;

  /// <summary>What the scene of the map asks of its host besides what the model asks (the scene holds only this interface)</summary>
  // stile-ok: S05 unit storica della #197: il contratto e il record del messaggio si separano quando la classe viene riscritta
  IWarMapHost = interface
    ['{6A94E1D3-2B07-4C58-9F3A-D1E80B7C5A24}']
    /// <summary>The parts that exist only once the map is built (not owned: they belong to the scene)</summary>
    procedure Attach(const ASelection: TWarSelection; const AFog: TWarFogOfWar; const ASprites: TWarMapSprites);
    /// <summary>Forgets the parts given by Attach and the audio (the scene that owns them is leaving)</summary>
    procedure Detach;
    /// <summary>The real time of this tic, which the flash of the status counts from</summary>
    procedure SetRealTime(AValue: Double);
    /// <summary>The real time SetRealTime gave last (the snapshot of a saved game keeps it, issue #253)</summary>
    function GetRealTime: Double;
    /// <summary>The message that the status bar flashes now</summary>
    function GetFlash: TWarFlashStatus;
    /// <summary>Replaces the message of the status bar (the scene shows its own texts too)</summary>
    procedure SetFlash(const AValue: TWarFlashStatus);
    /// <summary>Where the sounds that the model asks for go (not owned by the host: nil is silence)</summary>
    procedure AttachAudio(const AAudio: IWarMapAudio);
  end;

  /// <summary>
  ///   The ears of the model in the game of the map: it tells the game when to flash a message (wmui_setFlashStatus), when
  ///   an entity leaves the selection, and it answers what the states of building and training ask (how many frames an image
  ///   has, whether a tile is known). The sounds are not played here: they go to the IWarMapAudio that the scene attaches
  ///   (which makes their entities and, with an output, plays them); the ones with a place on the map go to IWarMapAudioAt
  ///   with whether the fog of war lets the place be heard. Without an audio a sound asked for is nothing. Not counted by
  ///   reference users: the scene owns it
  /// </summary>
  TWarMapHost = class(TInterfacedObject, IWarMapHost, IWarModelEvents, IWarGatherEvents, IWarConstructionHost,
    IWarCombatEvents, IWarSpellEvents)
  strict private
    FSelection: TWarSelection;
    FFog: TWarFogOfWar;
    FSprites: TWarMapSprites;
    FUnits: IWarUnitCatalog;
    FFlash: TWarFlashStatus;
    FRealTime: Double;
    FAudio: IWarMapAudio;
    /// <summary>The same audio when it knows places, else nil: the sounds with a place then have none</summary>
    FAudioAt: IWarMapAudioAt;
    procedure Flash(const AText: AnsiString);
    function IsAudible(const APosition: TWarVec2): Boolean;
    procedure PlaySoundAt(AAudioId: Integer; const APosition: TWarVec2);
    procedure PlayRandomSoundAt(AFromId, AToId: Integer; const APosition: TWarVec2);
  public
    /// <summary>Nothing is owned; the selection, the fog and the sprites belong to the scene, which must outlive this object</summary>
    constructor Create(const AUnits: IWarUnitCatalog);
    /// <summary>The parts that exist only once the map is built</summary>
    procedure Attach(const ASelection: TWarSelection; const AFog: TWarFogOfWar; const ASprites: TWarMapSprites);
    /// <summary>Forgets the parts given by Attach and the audio</summary>
    procedure Detach;
    /// <summary>wmui_setFlashStatus with the text of the message, for 1.5 seconds of real time</summary>
    procedure FlashStatus(AMessage: TWarStatusMessage);
    /// <summary>wmap_removeEntityFromSelection</summary>
    procedure EntityLeftSelection(AEntityId: Word);
    /// <summary>The sound of the death of a unit, at its place</summary>
    procedure UnitDied(AEntityId: Word; AUnitType: Integer; const APosition: TWarVec2);
    /// <summary>The sound of a building that falls down, at its place</summary>
    procedure BuildingCollapsing(AEntityId: Word; AUnitType: Integer; const APosition: TWarVec2);
    /// <summary>A building lost hit points: nothing to do for the host</summary>
    procedure BuildingDamaged(AEntityId: Word; AHpPercent: Integer);
    /// <summary>The blow of an axe on a tree, at its place</summary>
    procedure TreeChopped(const APosition: TWarVec2);
    /// <summary>wa_playAttackSound: the sound of the step of the attack, at its place</summary>
    procedure AttackSound(const APosition: TWarVec2; ASoundStep: Integer);
    /// <summary>An arrow that hits, at its place</summary>
    procedure ArrowHit(const APosition: TWarVec2);
    /// <summary>An explosion (of a catapult or of the rain of fire), at its place</summary>
    procedure Explosion(const APosition: TWarVec2; ARainOfFire: Boolean);
    /// <summary>The sound of a spell, at its place</summary>
    procedure SpellCast(const APosition: TWarVec2);
    /// <summary>The sound of a summoned unit that goes away, at its place</summary>
    procedure SummonExpired(const APosition: TWarVec2; AUnitType: Integer);
    /// <summary>How many frames the sprite of the unit type has</summary>
    function UnitFrames(AUnitType: Integer): Integer;
    /// <summary>How many frames the image of the construction of the building type has</summary>
    function ConstructionFrames(AUnitType: Integer): Integer;
    /// <summary>A sound with no place (to the attached audio)</summary>
    procedure PlaySound(AAudioId: Integer);
    /// <summary>A sound drawn among AFromId..AToId, with no place</summary>
    procedure PlayRandomSound(AFromId, AToId: Integer);
    /// <summary>The answer of a unit of the player to an order</summary>
    procedure Acknowledge(APlayer: Integer);
    /// <summary>The tile is not black in the fog of war (True without fog)</summary>
    function IsTileKnown(ATileX, ATileY: Integer): Boolean;
    /// <summary>The real time of this tic, which the flash of the status counts from</summary>
    procedure SetRealTime(AValue: Double);
    /// <summary>The real time SetRealTime gave last</summary>
    function GetRealTime: Double;
    /// <summary>The message that the status bar flashes now</summary>
    function GetFlash: TWarFlashStatus;
    /// <summary>Replaces the message of the status bar</summary>
    procedure SetFlash(const AValue: TWarFlashStatus);
    /// <summary>Where the sounds go (nil is silence); the same audio as IWarMapAudioAt if it knows places</summary>
    procedure AttachAudio(const AAudio: IWarMapAudio);
  end;

implementation

uses
  DelphiDoom.War.Map.Types, DelphiDoom.War.Level.Types, DelphiDoom.War.Model.BuildingResources.Data,
  DelphiDoom.War.Model.UnitClassifier, DelphiDoom.War.Sound.Ids;

{ TWarMapHost }

constructor TWarMapHost.Create(const AUnits: IWarUnitCatalog);
begin
  inherited Create;
  FUnits := AUnits;
end;

procedure TWarMapHost.Attach(const ASelection: TWarSelection; const AFog: TWarFogOfWar; const ASprites: TWarMapSprites);
begin
  FSelection := ASelection;
  FFog := AFog;
  FSprites := ASprites;
end;

procedure TWarMapHost.Detach;
begin
  FAudio := nil;
  FAudioAt := nil;
  FSelection := nil;
  FFog := nil;
  FSprites := nil;
end;

procedure TWarMapHost.SetRealTime(AValue: Double);
begin
  FRealTime := AValue;
end;

function TWarMapHost.GetRealTime: Double;
begin
  Result := FRealTime;
end;

function TWarMapHost.GetFlash: TWarFlashStatus;
begin
  Result := FFlash;
end;

procedure TWarMapHost.SetFlash(const AValue: TWarFlashStatus);
begin
  FFlash := AValue;
end;

procedure TWarMapHost.Flash(const AText: AnsiString);
begin
  // wmui_setFlashStatus(context, 1.5f, text)
  FFlash.Enabled := True;
  FFlash.EndRealTime := FRealTime + Single(1.5);
  FFlash.Text := AText;
end;

procedure TWarMapHost.FlashStatus(AMessage: TWarStatusMessage);
begin
  case AMessage of
    wsmNotEnoughGold:
      Flash('NOT ENOUGH GOLD... MINE MORE GOLD');
    wsmNotEnoughLumber:
      Flash('NOT ENOUGH LUMBER... CHOP MORE TREES');
    wsmNotEnoughMana:
      Flash('NOT ENOUGH MANA');
    wsmNotEnoughFood:
      Flash('NOT ENOUGH FOOD... BUILD MORE FARMS');
    wsmCantBuildThere:
      Flash('CAN''T BUILD THERE');
    wsmNoRoomForUnits:
      Flash('NO ROOM FOR MORE UNITS');
  end;
end;

procedure TWarMapHost.EntityLeftSelection(AEntityId: Word);
begin
  if Assigned(FSelection) then
    FSelection.Remove(AEntityId);
end;

procedure TWarMapHost.UnitDied(AEntityId: Word; AUnitType: Integer; const APosition: TWarVec2);
begin
  // we_takeDamage: the sound of a death: a spider or a scorpion, a catapult (one of the sounds of a collapse, drawn), or a
  // dying man of the humans or of the orcs (a unit of no race is an orc)
  if (AUnitType = WAR_UNIT_SCORPION) or (AUnitType = WAR_UNIT_SPIDER) then
    PlaySoundAt(WAR_SND_DEAD_SPIDER_SCORPION, APosition)
  else if (AUnitType = WAR_UNIT_CATAPULT_HUMANS) or (AUnitType = WAR_UNIT_CATAPULT_ORCS) then
    PlayRandomSoundAt(WAR_SND_BUILDING_COLLAPSE_FIRST, WAR_SND_BUILDING_COLLAPSE_LAST, APosition)
  else if TWarUnitClassifier.RaceOf(AUnitType) = wraHumans then
    PlaySoundAt(WAR_SND_HUMAN_DEAD, APosition)
  else
    PlaySoundAt(WAR_SND_ORC_DEAD, APosition);
end;

procedure TWarMapHost.BuildingCollapsing(AEntityId: Word; AUnitType: Integer; const APosition: TWarVec2);
begin
  PlayRandomSoundAt(WAR_SND_BUILDING_COLLAPSE_FIRST, WAR_SND_BUILDING_COLLAPSE_LAST, APosition);
end;

procedure TWarMapHost.BuildingDamaged(AEntityId: Word; AHpPercent: Integer);
begin
end;

procedure TWarMapHost.TreeChopped(const APosition: TWarVec2);
begin
  PlayRandomSoundAt(WAR_SND_TREE_CHOPPING_FIRST, WAR_SND_TREE_CHOPPING_LAST, APosition);
end;

procedure TWarMapHost.AttackSound(const APosition: TWarVec2; ASoundStep: Integer);
begin
  // wa_playAttackSound: the sword is one of three (drawn); the fist, the fireball, the catapult and the arrow are one; any other
  // step (the lightning) has no sound and makes no entity
  case ASoundStep of
    WAR_ACTION_STEP_SOUND_SWORD:
      PlayRandomSoundAt(WAR_SND_SWORD_ATTACK_FIRST, WAR_SND_SWORD_ATTACK_LAST, APosition);
    WAR_ACTION_STEP_SOUND_FIST:
      PlaySoundAt(WAR_SND_FIST_ATTACK, APosition);
    WAR_ACTION_STEP_SOUND_FIREBALL:
      PlaySoundAt(WAR_SND_FIREBALL, APosition);
    WAR_ACTION_STEP_SOUND_CATAPULT:
      PlaySoundAt(WAR_SND_CATAPULT_ROCK_FIRED, APosition);
    WAR_ACTION_STEP_SOUND_ARROW:
      PlaySoundAt(WAR_SND_ARROW_SPEAR, APosition);
  end;
end;

procedure TWarMapHost.ArrowHit(const APosition: TWarVec2);
begin
  PlaySoundAt(WAR_SND_ARROW_SPEAR_HIT, APosition);
end;

procedure TWarMapHost.Explosion(const APosition: TWarVec2; ARainOfFire: Boolean);
begin
  PlaySoundAt(WAR_SND_CATAPULT_FIRE_EXPLOSION, APosition);
end;

procedure TWarMapHost.SpellCast(const APosition: TWarVec2);
begin
  PlaySoundAt(WAR_SND_NORMAL_SPELL, APosition);
end;

procedure TWarMapHost.SummonExpired(const APosition: TWarVec2; AUnitType: Integer);
begin
  PlaySoundAt(WAR_SND_DEAD_SPIDER_SCORPION, APosition);
end;

function TWarMapHost.UnitFrames(AUnitType: Integer): Integer;
var
  LData: TWarUnitData;
begin
  // the frames of the sprite that the unit has when it is made (the record of its image)
  if (not Assigned(FSprites)) or (not FUnits.TryGetData(AUnitType, LData)) then
    Exit(0);
  Result := FSprites.Get(LData.ResourceIndex).FrameCount;
end;

function TWarMapHost.ConstructionFrames(AUnitType: Integer): Integer;
var
  LIndex: Integer;
begin
  LIndex := AUnitType - WAR_BUILDING_FIRST_TYPE;
  if (not Assigned(FSprites)) or (LIndex < 0) or (LIndex > High(WAR_BUILDING_CONSTRUCTION_RESOURCES)) then
    Exit(0);
  Result := FSprites.Get(WAR_BUILDING_CONSTRUCTION_RESOURCES[LIndex]).FrameCount;
end;

procedure TWarMapHost.AttachAudio(const AAudio: IWarMapAudio);
begin
  FAudio := AAudio;
  if not Supports(AAudio, IWarMapAudioAt, FAudioAt) then
    FAudioAt := nil;
end;

function TWarMapHost.IsAudible(const APosition: TWarVec2): Boolean;
begin
  // wa_createAudioWithPosition: with the fog of war on, a place that is not visible makes no sound
  Result := (not Assigned(FFog)) or (not FFog.Enabled) or FFog.IsPositionVisible(APosition.X, APosition.Y);
end;

procedure TWarMapHost.PlaySoundAt(AAudioId: Integer; const APosition: TWarVec2);
begin
  if Assigned(FAudioAt) then
    FAudioAt.PlaySoundAt(AAudioId, APosition.X, APosition.Y, IsAudible(APosition))
  else
    PlaySound(AAudioId);
end;

procedure TWarMapHost.PlayRandomSoundAt(AFromId, AToId: Integer; const APosition: TWarVec2);
begin
  if Assigned(FAudioAt) then
    FAudioAt.PlayRandomSoundAt(AFromId, AToId, APosition.X, APosition.Y, IsAudible(APosition))
  else
    PlayRandomSound(AFromId, AToId);
end;

procedure TWarMapHost.PlaySound(AAudioId: Integer);
begin
  if Assigned(FAudio) then
    FAudio.PlaySound(AAudioId);
end;

procedure TWarMapHost.PlayRandomSound(AFromId, AToId: Integer);
begin
  if Assigned(FAudio) then
    FAudio.PlayRandomSound(AFromId, AToId);
end;

procedure TWarMapHost.Acknowledge(APlayer: Integer);
begin
  if Assigned(FAudio) then
    FAudio.Acknowledge(APlayer);
end;

function TWarMapHost.IsTileKnown(ATileX, ATileY: Integer): Boolean;
begin
  Result := (not Assigned(FFog)) or (not FFog.IsTileUnknown(ATileX, ATileY));
end;

end.

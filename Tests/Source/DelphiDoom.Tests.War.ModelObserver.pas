{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - what the tests of the model watch    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.ModelObserver;

interface

uses
  DelphiDoom.War.Sound.Intf, DelphiDoom.War.Model.Types, DelphiDoom.War.Model.Intf,
  DelphiDoom.War.Model.Combat.Intf, DelphiDoom.War.CombatEvents.Intf,
  DelphiDoom.War.Model.Gather.Intf;

type
  /// <summary>
  ///   The random generator of the model (the LCG of TWarSeededRandom, with the same numbers) and the events of the
  ///   model in a single object that counts the calls: the draws and their sum, the messages of the status bar, the
  ///   sounds that the original would ask for, and the other events in order. war_model_ref.c counts the same things
  /// </summary>
  TModelObserver = class(TInterfacedObject, IWarRandom, IWarModelEvents, IWarCombatEvents, IWarGatherEvents,
    IWarSpellEvents)
  strict private
    FSpellsCast: Integer;
    FSummonsExpired: Integer;
    FAttackSounds: Integer;
    FArrowHits: Integer;
    FExplosions: Integer;
    FLastSoundStep: Integer;
    FChops: Integer;
    FState: Cardinal;
    FDraws: Cardinal;
    FSum: Cardinal;
    FFlashCount: Cardinal;
    FAudioCount: Cardinal;
    FAudioMix: Cardinal;
    FLeftSelection: Integer;
    FDied: Integer;
    FCollapsing: Integer;
    FDamagePercent: Integer;
    FLastMessage: TWarStatusMessage;
  public
    /// <summary>Observer whose random generator starts from ASeed.</summary>
    constructor Create(ASeed: Cardinal);
    /// <summary>The next number of the LCG below ALimit; counts the draw and adds it to Sum.</summary>
    function Below(ALimit: Integer): Integer;
    /// <summary>Counts the message of the status bar and keeps it.</summary>
    procedure FlashStatus(AMessage: TWarStatusMessage);
    /// <summary>Counts the entity that left the selection.</summary>
    procedure EntityLeftSelection(AEntityId: Word);
    /// <summary>Counts the death and its sound.</summary>
    procedure UnitDied(AEntityId: Word; AUnitType: Integer; const APosition: TWarVec2);
    /// <summary>Counts the collapse and its sound.</summary>
    procedure BuildingCollapsing(AEntityId: Word; AUnitType: Integer; const APosition: TWarVec2);
    /// <summary>Keeps the hit points percentage.</summary>
    procedure BuildingDamaged(AEntityId: Word; AHpPercent: Integer);
    /// <summary>Counts the attack sound and keeps its step.</summary>
    procedure AttackSound(const APosition: TWarVec2; ASoundStep: Integer);
    /// <summary>Counts the arrow and its sound.</summary>
    procedure ArrowHit(const APosition: TWarVec2);
    /// <summary>Counts the explosion and its sound.</summary>
    procedure Explosion(const APosition: TWarVec2; ARainOfFire: Boolean);
    /// <summary>Number of attack sounds.</summary>
    property AttackSounds: Integer read FAttackSounds;
    /// <summary>Number of arrows that hit.</summary>
    property ArrowHits: Integer read FArrowHits;
    /// <summary>Number of explosions.</summary>
    property Explosions: Integer read FExplosions;
    /// <summary>The step of the last attack sound.</summary>
    property LastSoundStep: Integer read FLastSoundStep;
    /// <summary>Counts the blow of the axe and its sound.</summary>
    procedure TreeChopped(const APosition: TWarVec2);
    /// <summary>How many blows of an axe were heard</summary>
    property Chops: Integer read FChops;
    /// <summary>A sound that the host of building and training was asked for: it counts as one and its id is mixed in AudioMix</summary>
    procedure AddAudio(AMix: Cardinal);
    /// <summary>The sounds of the spells: one sound each, as wa_createAudioWithPosition of war_model_ref.c</summary>
    procedure SpellCast(const APosition: TWarVec2);
    /// <summary>Counts the expired summon and its sound.</summary>
    procedure SummonExpired(const APosition: TWarVec2; AUnitType: Integer);
    /// <summary>Number of spells cast.</summary>
    property SpellsCast: Integer read FSpellsCast;
    /// <summary>Number of summons expired.</summary>
    property SummonsExpired: Integer read FSummonsExpired;
    /// <summary>Fingerprint of the ids of the sounds asked for.</summary>
    property AudioMix: Cardinal read FAudioMix;
    /// <summary>Number of random draws.</summary>
    property Draws: Cardinal read FDraws;
    /// <summary>Fingerprint of the numbers drawn.</summary>
    property Sum: Cardinal read FSum;
    /// <summary>Number of messages of the status bar.</summary>
    property FlashCount: Cardinal read FFlashCount;
    /// <summary>Number of sounds asked for.</summary>
    property AudioCount: Cardinal read FAudioCount;
    /// <summary>Number of entities that left the selection.</summary>
    property LeftSelection: Integer read FLeftSelection;
    /// <summary>Number of units that died.</summary>
    property Died: Integer read FDied;
    /// <summary>Number of buildings that collapsed.</summary>
    property Collapsing: Integer read FCollapsing;
    /// <summary>The percentage of the last damaged building, -1 before the first.</summary>
    property DamagePercent: Integer read FDamagePercent;
    /// <summary>The last message of the status bar.</summary>
    property LastMessage: TWarStatusMessage read FLastMessage;
  end;

implementation

{$Q-}
{$R-}

{ TModelObserver }

constructor TModelObserver.Create(ASeed: Cardinal);
begin
  inherited Create;
  FState := ASeed;
  FDamagePercent := -1;
end;

function TModelObserver.Below(ALimit: Integer): Integer;
begin
  Result := 0;
  if ALimit > 0 then
  begin
    FState := FState * 1664525 + 1013904223;
    Result := Integer((FState shr 8) mod Cardinal(ALimit));
  end;
  Inc(FDraws);
  FSum := FSum * 31 + Cardinal(Result) + 1;
end;

procedure TModelObserver.FlashStatus(AMessage: TWarStatusMessage);
begin
  Inc(FFlashCount);
  FLastMessage := AMessage;
end;

procedure TModelObserver.EntityLeftSelection(AEntityId: Word);
begin
  Inc(FLeftSelection);
end;

procedure TModelObserver.UnitDied(AEntityId: Word; AUnitType: Integer; const APosition: TWarVec2);
begin
  Inc(FDied);
  Inc(FAudioCount);
end;

procedure TModelObserver.BuildingCollapsing(AEntityId: Word; AUnitType: Integer; const APosition: TWarVec2);
begin
  Inc(FCollapsing);
  Inc(FAudioCount);
end;

procedure TModelObserver.BuildingDamaged(AEntityId: Word; AHpPercent: Integer);
begin
  FDamagePercent := AHpPercent;
end;

procedure TModelObserver.AttackSound(const APosition: TWarVec2; ASoundStep: Integer);
begin
  Inc(FAttackSounds);
  FLastSoundStep := ASoundStep;
  Inc(FAudioCount);
end;

procedure TModelObserver.ArrowHit(const APosition: TWarVec2);
begin
  Inc(FArrowHits);
  Inc(FAudioCount);
end;

procedure TModelObserver.Explosion(const APosition: TWarVec2; ARainOfFire: Boolean);
begin
  Inc(FExplosions);
  Inc(FAudioCount);
end;

procedure TModelObserver.TreeChopped(const APosition: TWarVec2);
begin
  Inc(FChops);
  Inc(FAudioCount);
end;

procedure TModelObserver.SpellCast(const APosition: TWarVec2);
begin
  Inc(FSpellsCast);
  Inc(FAudioCount);
end;

procedure TModelObserver.SummonExpired(const APosition: TWarVec2; AUnitType: Integer);
begin
  Inc(FSummonsExpired);
  Inc(FAudioCount);
end;

procedure TModelObserver.AddAudio(AMix: Cardinal);
begin
  Inc(FAudioCount);
  FAudioMix := FAudioMix * 31 + AMix;
end;

end.

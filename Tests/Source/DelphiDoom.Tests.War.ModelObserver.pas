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
    constructor Create(ASeed: Cardinal);
    function Below(ALimit: Integer): Integer;
    procedure FlashStatus(AMessage: TWarStatusMessage);
    procedure EntityLeftSelection(AEntityId: Word);
    procedure UnitDied(AEntityId: Word; AUnitType: Integer; const APosition: TWarVec2);
    procedure BuildingCollapsing(AEntityId: Word; AUnitType: Integer; const APosition: TWarVec2);
    procedure BuildingDamaged(AEntityId: Word; AHpPercent: Integer);
    procedure AttackSound(const APosition: TWarVec2; ASoundStep: Integer);
    procedure ArrowHit(const APosition: TWarVec2);
    procedure Explosion(const APosition: TWarVec2; ARainOfFire: Boolean);
    property AttackSounds: Integer read FAttackSounds;
    property ArrowHits: Integer read FArrowHits;
    property Explosions: Integer read FExplosions;
    property LastSoundStep: Integer read FLastSoundStep;
    procedure TreeChopped(const APosition: TWarVec2);
    /// <summary>How many blows of an axe were heard</summary>
    property Chops: Integer read FChops;
    /// <summary>A sound that the host of building and training was asked for: it counts as one and its id is mixed in AudioMix</summary>
    procedure AddAudio(AMix: Cardinal);
    /// <summary>The sounds of the spells: one sound each, as wa_createAudioWithPosition of war_model_ref.c</summary>
    procedure SpellCast(const APosition: TWarVec2);
    procedure SummonExpired(const APosition: TWarVec2; AUnitType: Integer);
    property SpellsCast: Integer read FSpellsCast;
    property SummonsExpired: Integer read FSummonsExpired;
    property AudioMix: Cardinal read FAudioMix;
    property Draws: Cardinal read FDraws;
    property Sum: Cardinal read FSum;
    property FlashCount: Cardinal read FFlashCount;
    property AudioCount: Cardinal read FAudioCount;
    property LeftSelection: Integer read FLeftSelection;
    property Died: Integer read FDied;
    property Collapsing: Integer read FCollapsing;
    property DamagePercent: Integer read FDamagePercent;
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

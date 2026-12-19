{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom ruleset library - a unit of the battlescape (Unit:         }
{  aliens, civilians, tanks) Derived from OpenXcom (the OpenXcom Developers),  }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version; see Games\Xcom\Formats\README.md for the license }
{  of this unit                                                                }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMod.RuleUnit;

{$I DelphiDoom.XcomMod.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.NodeReader, DelphiDoom.XcomMod.ModOffsets,
  DelphiDoom.XcomMod.UnitStats;

type
  /// <summary>
  ///   The static data of a unit that the battlescape makes (HWP, alien, civilian): stats, armor, heights,
  ///   sounds, intelligence, special ability, built in weapons (Unit). The special ability is the number of
  ///   SpecialAbility (the C++ casts it without checking)
  /// </summary>
  TXcomRuleUnit = class
  strict private
    FType: string;
    FRace: string;
    FRank: string;
    FStats: TXcomUnitStats;
    FArmor: string;
    FStandHeight: Integer;
    FKneelHeight: Integer;
    FFloatHeight: Integer;
    FDeathSound: TArray<Integer>;
    FValue: Integer;
    FAggroSound: Integer;
    FMoveSound: Integer;
    FIntelligence: Integer;
    FAggression: Integer;
    FEnergyRecovery: Integer;
    FSpecialAbility: Integer;
    FSpawnUnit: string;
    FLivingWeapon: Boolean;
    FMeleeWeapon: string;
    FPsiWeapon: string;
    FBuiltInWeapons: TArray<TArray<string>>;
    FCapturable: Boolean;
    class function ReadStringRows(const ANode: IYamlNode; const AKey: string;
      const ADefault: TArray<TArray<string>>): TArray<TArray<string>>; static;
  public
    /// <summary>Creates a new rule unit instance.</summary>
    constructor Create(const AType: string);
    /// <summary>Loads the unit from a YAML node; stand plus float height over 25 is EXcomModException</summary>
    procedure Load(const ANode: IYamlNode; const AOffsets: TXcomModOffsets);
    /// <summary>Gets the unit type.</summary>
    property UnitType: string read FType;
    /// <summary>Gets the race.</summary>
    property Race: string read FRace;
    /// <summary>Gets the rank.</summary>
    property Rank: string read FRank;
    /// <summary>Gets the stats.</summary>
    property Stats: TXcomUnitStats read FStats;
    /// <summary>Gets the armor.</summary>
    property Armor: string read FArmor;
    /// <summary>Gets the stand height.</summary>
    property StandHeight: Integer read FStandHeight;
    /// <summary>Gets the kneel height.</summary>
    property KneelHeight: Integer read FKneelHeight;
    /// <summary>Gets the float height.</summary>
    property FloatHeight: Integer read FFloatHeight;
    /// <summary>Gets the death sounds.</summary>
    property DeathSounds: TArray<Integer> read FDeathSound;
    /// <summary>Gets the value.</summary>
    property Value: Integer read FValue;
    /// <summary>Gets the aggro sound.</summary>
    property AggroSound: Integer read FAggroSound;
    /// <summary>Gets the move sound.</summary>
    property MoveSound: Integer read FMoveSound;
    /// <summary>Gets the intelligence.</summary>
    property Intelligence: Integer read FIntelligence;
    /// <summary>Gets the aggression.</summary>
    property Aggression: Integer read FAggression;
    /// <summary>Gets the energy recovery.</summary>
    property EnergyRecovery: Integer read FEnergyRecovery;
    /// <summary>Gets the special ability.</summary>
    property SpecialAbility: Integer read FSpecialAbility;
    /// <summary>Gets the spawn unit.</summary>
    property SpawnUnit: string read FSpawnUnit;
    /// <summary>Gets the living weapon flag.</summary>
    property LivingWeapon: Boolean read FLivingWeapon;
    /// <summary>Gets the melee weapon.</summary>
    property MeleeWeapon: string read FMeleeWeapon;
    /// <summary>Gets the psi weapon.</summary>
    property PsiWeapon: string read FPsiWeapon;
    /// <summary>Gets the built in weapons.</summary>
    property BuiltInWeapons: TArray<TArray<string>> read FBuiltInWeapons;
    /// <summary>Gets the capturable flag.</summary>
    property Capturable: Boolean read FCapturable;
  end;

implementation

uses
  DelphiDoom.XcomMod.Types, DelphiDoom.Yaml.Types;

resourcestring
  SUnitTooTall = 'Error with unit %s: Unit height may not exceed 25';

{ TXcomRuleUnit }

constructor TXcomRuleUnit.Create(const AType: string);
begin
  inherited Create;
  FType := AType;
  FAggroSound := -1;
  FMoveSound := -1;
  FEnergyRecovery := 30;
  FPsiWeapon := 'ALIEN_PSI_WEAPON';
  FCapturable := True;
end;

class function TXcomRuleUnit.ReadStringRows(const ANode: IYamlNode; const AKey: string;
  const ADefault: TArray<TArray<string>>): TArray<TArray<string>>;
var
  LField: IYamlNode;
  LItems: TArray<IYamlNode>;
  LIndex: Integer;
begin
  LField := TXcomNodeReader.Field(ANode, AKey);
  if not LField.IsDefined or not LField.IsSequence then
    Exit(ADefault);
  LItems := LField.Items;
  SetLength(Result, Length(LItems));
  for LIndex := 0 to High(LItems) do
    Result[LIndex] := TXcomNodeReader.StringsOf(LItems[LIndex]);
end;

procedure TXcomRuleUnit.Load(const ANode: IYamlNode; const AOffsets: TXcomModOffsets);
begin
  FType := TXcomNodeReader.ReadString(ANode, 'type', FType);
  FRace := TXcomNodeReader.ReadString(ANode, 'race', FRace);
  FRank := TXcomNodeReader.ReadString(ANode, 'rank', FRank);
  FStats.Merge(TXcomUnitStatsReader.Read(ANode, 'stats', FStats));
  FArmor := TXcomNodeReader.ReadString(ANode, 'armor', FArmor);
  FStandHeight := TXcomNodeReader.ReadInteger(ANode, 'standHeight', FStandHeight);
  FKneelHeight := TXcomNodeReader.ReadInteger(ANode, 'kneelHeight', FKneelHeight);
  FFloatHeight := TXcomNodeReader.ReadInteger(ANode, 'floatHeight', FFloatHeight);
  if FFloatHeight + FStandHeight > 25 then
    raise EXcomModException.CreateFmt(SUnitTooTall, [FType]);
  FValue := TXcomNodeReader.ReadInteger(ANode, 'value', FValue);
  FIntelligence := TXcomNodeReader.ReadInteger(ANode, 'intelligence', FIntelligence);
  FAggression := TXcomNodeReader.ReadInteger(ANode, 'aggression', FAggression);
  FEnergyRecovery := TXcomNodeReader.ReadInteger(ANode, 'energyRecovery', FEnergyRecovery);
  FSpecialAbility := TXcomNodeReader.ReadInteger(ANode, 'specab', FSpecialAbility);
  FSpawnUnit := TXcomNodeReader.ReadString(ANode, 'spawnUnit', FSpawnUnit);
  FLivingWeapon := TXcomNodeReader.ReadBoolean(ANode, 'livingWeapon', FLivingWeapon);
  FMeleeWeapon := TXcomNodeReader.ReadString(ANode, 'meleeWeapon', FMeleeWeapon);
  FPsiWeapon := TXcomNodeReader.ReadString(ANode, 'psiWeapon', FPsiWeapon);
  FCapturable := TXcomNodeReader.ReadBoolean(ANode, 'capturable', FCapturable);
  FBuiltInWeapons := ReadStringRows(ANode, 'builtInWeaponSets', FBuiltInWeapons);
  if TXcomNodeReader.Field(ANode, 'builtInWeapons').IsDefined then
  begin
    SetLength(FBuiltInWeapons, Length(FBuiltInWeapons) + 1);
    FBuiltInWeapons[High(FBuiltInWeapons)] :=
      TXcomNodeReader.StringsOf(TXcomNodeReader.Field(ANode, 'builtInWeapons'));
  end;
  AOffsets.LoadSoundOffset(FType, FDeathSound, TXcomNodeReader.Field(ANode, 'deathSound'), 'BATTLE.CAT');
  AOffsets.LoadSoundOffset(FType, FAggroSound, TXcomNodeReader.Field(ANode, 'aggroSound'), 'BATTLE.CAT');
  AOffsets.LoadSoundOffset(FType, FMoveSound, TXcomNodeReader.Field(ANode, 'moveSound'), 'BATTLE.CAT');
end;

end.

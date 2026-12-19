{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom saved game library - the diary rules of a ruleset Derived  }
{  from OpenXcom (the OpenXcom Developers), available under the GNU General    }
{  Public License, version 3 or (at your option) any later version; see        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSave.RulesetDiaryRules;

{$I DelphiDoom.XcomSave.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomMod.Types, DelphiDoom.XcomMod.RuleCommendations, DelphiDoom.XcomMod.Ruleset,
  DelphiDoom.XcomMod.RuleItem, DelphiDoom.XcomSave.DiaryRules.Intf;

type
  /// <summary>IXcomDiaryRules over a ruleset. The ruleset owns the rules and must outlive the adapter</summary>
  TXcomRulesetDiaryRules = class(TInterfacedObject, IXcomDiaryRules)
  strict private
    FRuleset: TXcomRuleset;
  public
    /// <summary>Creates a new ruleset diary rules instance.</summary>
    constructor Create(const ARuleset: TXcomRuleset);
    /// <summary>Returns the commendation rules by name.</summary>
    function Commendations: TXcomStringMap<TXcomRuleCommendations>;
    /// <summary>Looks up an item and returns whether it exists, giving its battle type and damage type.</summary>
    function FindItem(const AName: string; out ABattleType, ADamageType: Integer): Boolean;
    /// <summary>Returns the number of UFO rules.</summary>
    function UfoCount: Integer;
    /// <summary>Returns the number of deployment rules.</summary>
    function DeploymentCount: Integer;
    /// <summary>Returns the number of country rules.</summary>
    function CountryCount: Integer;
  end;

implementation

{ TXcomRulesetDiaryRules }

constructor TXcomRulesetDiaryRules.Create(const ARuleset: TXcomRuleset);
begin
  inherited Create;
  if not Assigned(ARuleset) then
    raise EArgumentNilException.Create('ARuleset');
  FRuleset := ARuleset;
end;

function TXcomRulesetDiaryRules.Commendations: TXcomStringMap<TXcomRuleCommendations>;
begin
  Result := FRuleset.Commendations;
end;

function TXcomRulesetDiaryRules.FindItem(const AName: string; out ABattleType, ADamageType: Integer): Boolean;
var
  LItem: TXcomRuleItem;
begin
  LItem := FRuleset.Items.Find(AName);
  Result := Assigned(LItem);
  if Result then
  begin
    ABattleType := LItem.BattleType;
    ADamageType := LItem.DamageType;
  end
  else
  begin
    ABattleType := 0;
    ADamageType := 0;
  end;
end;

function TXcomRulesetDiaryRules.UfoCount: Integer;
begin
  Result := Length(FRuleset.Ufos.Index);
end;

function TXcomRulesetDiaryRules.DeploymentCount: Integer;
begin
  Result := Length(FRuleset.AlienDeployments.Index);
end;

function TXcomRulesetDiaryRules.CountryCount: Integer;
begin
  Result := Length(FRuleset.Countries.Index);
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom ruleset library - a research topic (RuleResearch) Derived  }
{  from OpenXcom (the OpenXcom Developers), available under the GNU General    }
{  Public License, version 3 or (at your option) any later version; see        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMod.RuleResearch;

{$I DelphiDoom.XcomMod.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.Types, DelphiDoom.XcomMod.NodeReader;

type
  /// <summary>Represents one research topic the player can research: its cost and what it needs and unlocks</summary>
  TXcomRuleResearch = class
  strict private
    FName: string;
    FLookup: string;
    FCutscene: string;
    FCost: Integer;
    FPoints: Integer;
    FDependencies: TArray<string>;
    FUnlocks: TArray<string>;
    FGetOneFree: TArray<string>;
    FRequires: TArray<string>;
    FNeedItem: Boolean;
    FDestroyItem: Boolean;
    FListOrder: Integer;
  public
    /// <summary>Creates a new rule research instance.</summary>
    constructor Create(const AName: string);
    /// <summary>
    ///   Loads the topic. A topic with requirements must cost nothing: otherwise EXcomModException
    ///   (the Exception of the C++ with the same text)
    /// </summary>
    procedure Load(const ANode: IYamlNode; AListOrder: Integer);
    /// <summary>Gets the name.</summary>
    property Name: string read FName;
    /// <summary>Gets the lookup.</summary>
    property Lookup: string read FLookup;
    /// <summary>Gets the cutscene.</summary>
    property Cutscene: string read FCutscene;
    /// <summary>Gets the cost.</summary>
    property Cost: Integer read FCost;
    /// <summary>Gets the points.</summary>
    property Points: Integer read FPoints;
    /// <summary>Gets the dependencies.</summary>
    property Dependencies: TArray<string> read FDependencies;
    /// <summary>Gets the unlocks.</summary>
    property Unlocks: TArray<string> read FUnlocks;
    /// <summary>Gets the get one free.</summary>
    property GetOneFree: TArray<string> read FGetOneFree;
    /// <summary>Gets the requirements.</summary>
    property Requirements: TArray<string> read FRequires;
    /// <summary>Gets the need item flag.</summary>
    property NeedItem: Boolean read FNeedItem;
    /// <summary>Gets the destroy item flag.</summary>
    property DestroyItem: Boolean read FDestroyItem;
    /// <summary>Gets the list order.</summary>
    property ListOrder: Integer read FListOrder;
  end;

implementation

const
  SResearchCostNotZero = 'Research topic %s has requirements, but the cost is not zero. Sorry, this is not allowed!';

{ TXcomRuleResearch }

constructor TXcomRuleResearch.Create(const AName: string);
begin
  inherited Create;
  FName := AName;
end;

procedure TXcomRuleResearch.Load(const ANode: IYamlNode; AListOrder: Integer);
begin
  FName := TXcomNodeReader.ReadString(ANode, 'name', FName);
  FLookup := TXcomNodeReader.ReadString(ANode, 'lookup', FLookup);
  FCutscene := TXcomNodeReader.ReadString(ANode, 'cutscene', FCutscene);
  FCost := TXcomNodeReader.ReadInteger(ANode, 'cost', FCost);
  FPoints := TXcomNodeReader.ReadInteger(ANode, 'points', FPoints);
  FDependencies := TXcomNodeReader.ReadStrings(ANode, 'dependencies', FDependencies);
  FUnlocks := TXcomNodeReader.ReadStrings(ANode, 'unlocks', FUnlocks);
  FGetOneFree := TXcomNodeReader.ReadStrings(ANode, 'getOneFree', FGetOneFree);
  FRequires := TXcomNodeReader.ReadStrings(ANode, 'requires', FRequires);
  FNeedItem := TXcomNodeReader.ReadBoolean(ANode, 'needItem', FNeedItem);
  FDestroyItem := TXcomNodeReader.ReadBoolean(ANode, 'destroyItem', FDestroyItem);
  FListOrder := TXcomNodeReader.ReadInteger(ANode, 'listOrder', FListOrder);
  if FListOrder = 0 then
    FListOrder := AListOrder;
  // this is necessary, research code assumes it
  if (Length(FRequires) > 0) and (FCost <> 0) then
    raise EXcomModException.CreateFmt(SResearchCostNotZero, [FName]);
end;

end.

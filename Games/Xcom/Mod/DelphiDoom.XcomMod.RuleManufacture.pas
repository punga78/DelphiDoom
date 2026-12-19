{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom ruleset library - a manufacturing project                  }
{  (RuleManufacture) Derived from OpenXcom (the OpenXcom Developers),          }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version; see Games\Xcom\Formats\README.md for the license }
{  of this unit                                                                }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMod.RuleManufacture;

{$I DelphiDoom.XcomMod.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.Types, DelphiDoom.XcomMod.NodeReader;

type
  /// <summary>Represents a specific manufacture project: its cost, time, space and the items it needs and gives</summary>
  TXcomRuleManufacture = class
  strict private
    FName: string;
    FCategory: string;
    FRequires: TArray<string>;
    FSpace: Integer;
    FTime: Integer;
    FCost: Integer;
    FRequiredItems: TXcomStringMap<Integer>;
    FProducedItems: TXcomStringMap<Integer>;
    FListOrder: Integer;
  public
    /// <summary>By default the project makes one item with its own name</summary>
    constructor Create(const AName: string);
    destructor Destroy; override;
    /// <summary>Loads the manufacture rule from the given YAML node and sets its position in the list.</summary>
    procedure Load(const ANode: IYamlNode; AListOrder: Integer);
    /// <summary>Gets the name.</summary>
    property Name: string read FName;
    /// <summary>Gets the category.</summary>
    property Category: string read FCategory;
    /// <summary>Gets the requirements.</summary>
    property Requirements: TArray<string> read FRequires;
    /// <summary>Gets the required space.</summary>
    property RequiredSpace: Integer read FSpace;
    /// <summary>Gets the manufacture time.</summary>
    property ManufactureTime: Integer read FTime;
    /// <summary>Gets the manufacture cost.</summary>
    property ManufactureCost: Integer read FCost;
    /// <summary>Gets the required items.</summary>
    property RequiredItems: TXcomStringMap<Integer> read FRequiredItems;
    /// <summary>Gets the produced items.</summary>
    property ProducedItems: TXcomStringMap<Integer> read FProducedItems;
    /// <summary>Gets the list order.</summary>
    property ListOrder: Integer read FListOrder;
  end;

implementation

{ TXcomRuleManufacture }

constructor TXcomRuleManufacture.Create(const AName: string);
begin
  inherited Create;
  FName := AName;
  FRequiredItems := TXcomStringMap<Integer>.Create;
  FProducedItems := TXcomStringMap<Integer>.Create;
  FProducedItems.SetValue(AName, 1);
end;

destructor TXcomRuleManufacture.Destroy;
begin
  FRequiredItems.Free;
  FProducedItems.Free;
  inherited Destroy;
end;

procedure TXcomRuleManufacture.Load(const ANode: IYamlNode; AListOrder: Integer);
var
  LSame: Boolean;
  LValue: Integer;
begin
  // while the project only makes one item named as itself, a new name renames the item too
  LSame := (FProducedItems.Count = 1) and (FName = FProducedItems.Key(0));
  FName := TXcomNodeReader.ReadString(ANode, 'name', FName);
  if LSame then
  begin
    LValue := FProducedItems.Value(0);
    FProducedItems.Clear;
    FProducedItems.SetValue(FName, LValue);
  end;
  FCategory := TXcomNodeReader.ReadString(ANode, 'category', FCategory);
  FRequires := TXcomNodeReader.ReadStrings(ANode, 'requires', FRequires);
  FSpace := TXcomNodeReader.ReadInteger(ANode, 'space', FSpace);
  FTime := TXcomNodeReader.ReadInteger(ANode, 'time', FTime);
  FCost := TXcomNodeReader.ReadInteger(ANode, 'cost', FCost);
  TXcomNodeReader.ReadStringIntMap(ANode, 'requiredItems', FRequiredItems);
  TXcomNodeReader.ReadStringIntMap(ANode, 'producedItems', FProducedItems);
  FListOrder := TXcomNodeReader.ReadInteger(ANode, 'listOrder', FListOrder);
  if FListOrder = 0 then
    FListOrder := AListOrder;
end;

end.

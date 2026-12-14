{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom saved game library - a production that waits in the queue  }
{  of a base (a comfort that OpenXcom does not have, issue 213)                }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomSave.ProductionOrder;

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.RuleManufacture, DelphiDoom.XcomMod.NodeReader,
  DelphiDoom.XcomSave.Types, DelphiDoom.XcomSave.NodeWriter;

type
  /// <summary>
  ///   What to produce when the workshop of a base has room for it: the item, the units and the sale. It takes
  ///   no engineers, money or materials until it starts. OpenXcom has no queue: the base writes the orders
  ///   under a key of its own, that OpenXcom ignores (and drops when it saves)
  /// </summary>
  TXcomProductionOrder = class
  strict private
    FRules: TXcomRuleManufacture;
    FAmount: Integer;
    FInfinite: Boolean;
    FSell: Boolean;
  public
    /// <summary>An order of the queue</summary>
    /// <param name="ARules">Not owned; required (nil is EXcomSaveException)</param>
    /// <param name="AAmount">The units to produce</param>
    constructor Create(const ARules: TXcomRuleManufacture; AAmount: Integer);
    /// <summary>The units and the flags of a saved order (the item is read by the base, that needs its rules)</summary>
    procedure Load(const ANode: IYamlNode);
    /// <summary>The node of the order: item, amount and, when set, infinite and sell</summary>
    function Save: IYamlNode;
    /// <summary>The rules of what is produced</summary>
    property Rules: TXcomRuleManufacture read FRules;
    /// <summary>The units to produce</summary>
    property Amount: Integer read FAmount write FAmount;
    /// <summary>True to produce without end</summary>
    property InfiniteAmount: Boolean read FInfinite write FInfinite;
    /// <summary>True to sell what is produced</summary>
    property SellItems: Boolean read FSell write FSell;
  end;

implementation

const
  SNoRules = 'Xcom: a production order needs its manufacture rules';

{ TXcomProductionOrder }

constructor TXcomProductionOrder.Create(const ARules: TXcomRuleManufacture; AAmount: Integer);
begin
  inherited Create;
  if not Assigned(ARules) then
    raise EXcomSaveException.Create(SNoRules);
  FRules := ARules;
  FAmount := AAmount;
end;

procedure TXcomProductionOrder.Load(const ANode: IYamlNode);
begin
  FAmount := TXcomNodeReader.ReadInteger(ANode, 'amount', FAmount);
  FInfinite := TXcomNodeReader.ReadBoolean(ANode, 'infinite', FInfinite);
  FSell := TXcomNodeReader.ReadBoolean(ANode, 'sell', FSell);
end;

function TXcomProductionOrder.Save: IYamlNode;
begin
  Result := TXcomNodeWriter.NewMap;
  TXcomNodeWriter.SetString(Result, 'item', FRules.Name);
  TXcomNodeWriter.SetInteger(Result, 'amount', FAmount);
  if FInfinite then
    TXcomNodeWriter.SetBoolean(Result, 'infinite', True);
  if FSell then
    TXcomNodeWriter.SetBoolean(Result, 'sell', True);
end;

end.

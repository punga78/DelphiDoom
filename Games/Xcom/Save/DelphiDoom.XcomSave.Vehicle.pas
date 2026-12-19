{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom saved game library - a vehicle (Vehicle) Derived from      }
{  OpenXcom (the OpenXcom Developers), available under the GNU General Public  }
{  License, version 3 or (at your option) any later version; see               }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSave.Vehicle;

{$I DelphiDoom.XcomSave.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.NodeReader, DelphiDoom.XcomSave.Types,
  DelphiDoom.XcomSave.Rules.Intf, DelphiDoom.XcomSave.ItemRule.Intf, DelphiDoom.XcomSave.NodeWriter;

type
  /// <summary>Represents a vehicle (a large unit that is carried on a craft): its item, its ammo and size</summary>
  TXcomVehicle = class
  strict private
    FRules: IXcomItemRule;
    FAmmo: Integer;
    FSize: Integer;
  public
    /// <param name="ARules">Required: nil is EXcomSaveException (a null pointer in the C++)</param>
    /// <summary>Creates a new vehicle instance.</summary>
    constructor Create(const ARules: IXcomItemRule; AAmmo, ASize: Integer);
    /// <summary>Loads the vehicle values from the given YAML node.</summary>
    procedure Load(const ANode: IYamlNode);
    /// <summary>Saves the vehicle state to a YAML node.</summary>
    function Save: IYamlNode;
    /// <summary>Gets the rules.</summary>
    property Rules: IXcomItemRule read FRules;
    /// <summary>getAmmo: 255 when the ammo is -1 (unlimited)</summary>
    function Ammo: Integer;
    /// <summary>setAmmo: ignored while the ammo is unlimited (-1)</summary>
    procedure SetAmmo(AAmmo: Integer);
    /// <summary>Gets the size.</summary>
    property Size: Integer read FSize;
  end;

implementation

const
  SNoRules = 'Xcom: a vehicle needs its item rules';

{ TXcomVehicle }

constructor TXcomVehicle.Create(const ARules: IXcomItemRule; AAmmo, ASize: Integer);
begin
  inherited Create;
  if not Assigned(ARules) then
    raise EXcomSaveException.Create(SNoRules);
  FRules := ARules;
  FAmmo := AAmmo;
  FSize := ASize;
end;

procedure TXcomVehicle.Load(const ANode: IYamlNode);
begin
  FAmmo := TXcomNodeReader.ReadInteger(ANode, 'ammo', FAmmo);
  FSize := TXcomNodeReader.ReadInteger(ANode, 'size', FSize);
end;

function TXcomVehicle.Save: IYamlNode;
begin
  Result := TXcomNodeWriter.NewMap;
  TXcomNodeWriter.SetString(Result, 'type', FRules.ItemType);
  TXcomNodeWriter.SetInteger(Result, 'ammo', FAmmo);
  TXcomNodeWriter.SetInteger(Result, 'size', FSize);
end;

function TXcomVehicle.Ammo: Integer;
begin
  if FAmmo = -1 then
    Exit(255);
  Result := FAmmo;
end;

procedure TXcomVehicle.SetAmmo(AAmmo: Integer);
begin
  if FAmmo <> -1 then
    FAmmo := AAmmo;
end;

end.

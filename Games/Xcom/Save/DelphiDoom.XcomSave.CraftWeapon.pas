{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom saved game library - a weapon of a craft (CraftWeapon)     }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSave.CraftWeapon;

{$I DelphiDoom.XcomSave.inc}

interface

uses
  System.SysUtils, System.Math, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.NodeReader, DelphiDoom.XcomSave.Types,
  DelphiDoom.XcomSave.Rules.Intf, DelphiDoom.XcomSave.CraftWeaponRule.Intf, DelphiDoom.XcomSave.NodeWriter;

type
  /// <summary>Represents a craft weapon equipped on a craft: its ammo and whether it is rearming</summary>
  TXcomCraftWeapon = class
  strict private
    FRules: IXcomCraftWeaponRule;
    FAmmo: Integer;
    FRearming: Boolean;
  public
    /// <param name="ARules">Required: nil is EXcomSaveException (a null pointer in the C++)</param>
    /// <summary>Creates a new craft weapon instance.</summary>
    constructor Create(const ARules: IXcomCraftWeaponRule; AAmmo: Integer);
    /// <summary>Loads the craft weapon values from the given YAML node.</summary>
    procedure Load(const ANode: IYamlNode);
    /// <summary>Saves the craft weapon state to a YAML node.</summary>
    function Save: IYamlNode;
    /// <summary>Gets the rules.</summary>
    property Rules: IXcomCraftWeaponRule read FRules;
    /// <summary>Gets the ammo.</summary>
    property Ammo: Integer read FAmmo;
    /// <summary>setAmmo: clamps to 0..the ammo capacity; False when the ammo went below zero</summary>
    function SetAmmo(AAmmo: Integer): Boolean;
    /// <summary>Gets or sets the rearming flag.</summary>
    property Rearming: Boolean read FRearming write FRearming;
    /// <summary>
    ///   rearm: loads what the rate allows from the available clips and returns the clips used (0 without a clip
    ///   size)
    /// </summary>
    function Rearm(AAvailable, AClipSize: Integer): Integer;
  end;

implementation

const
  SNoRules = 'Xcom: a craft weapon needs its rules';

{ TXcomCraftWeapon }

constructor TXcomCraftWeapon.Create(const ARules: IXcomCraftWeaponRule; AAmmo: Integer);
begin
  inherited Create;
  if not Assigned(ARules) then
    raise EXcomSaveException.Create(SNoRules);
  FRules := ARules;
  FAmmo := AAmmo;
end;

procedure TXcomCraftWeapon.Load(const ANode: IYamlNode);
begin
  FAmmo := TXcomNodeReader.ReadInteger(ANode, 'ammo', FAmmo);
  FRearming := TXcomNodeReader.ReadBoolean(ANode, 'rearming', FRearming);
end;

function TXcomCraftWeapon.Save: IYamlNode;
begin
  Result := TXcomNodeWriter.NewMap;
  TXcomNodeWriter.SetString(Result, 'type', FRules.WeaponType);
  TXcomNodeWriter.SetInteger(Result, 'ammo', FAmmo);
  if FRearming then
    TXcomNodeWriter.SetBoolean(Result, 'rearming', FRearming);
end;

function TXcomCraftWeapon.SetAmmo(AAmmo: Integer): Boolean;
begin
  FAmmo := AAmmo;
  if FAmmo < 0 then
  begin
    FAmmo := 0;
    Exit(False);
  end;
  if FAmmo > FRules.AmmoMax then
    FAmmo := FRules.AmmoMax;
  Result := True;
end;

function TXcomCraftWeapon.Rearm(AAvailable, AClipSize: Integer): Integer;
var
  LAmmoUsed, LNeeded: Integer;
begin
  LAmmoUsed := FRules.RearmRate;
  if AClipSize > 0 then
  begin
    // +(clipSize - 1) corrects the rounding up
    LNeeded := Min(FRules.RearmRate, FRules.AmmoMax - FAmmo + AClipSize - 1) div AClipSize;
    if LNeeded > AAvailable then
      LNeeded := AAvailable;
    LAmmoUsed := LNeeded * AClipSize;
  end;
  SetAmmo(FAmmo + LAmmoUsed);
  FRearming := FAmmo < FRules.AmmoMax;
  if AClipSize <= 0 then
    Exit(0);
  Result := LAmmoUsed div AClipSize;
end;

end.

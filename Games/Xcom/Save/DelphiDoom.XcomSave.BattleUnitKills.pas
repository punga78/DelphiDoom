{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom saved game library - a kill of a soldier                   }
{  (BattleUnitKills) Derived from OpenXcom (the OpenXcom Developers),          }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version; see Games\Xcom\Formats\README.md for the license }
{  of this unit                                                                }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSave.BattleUnitKills;

{$I DelphiDoom.XcomSave.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.NodeReader, DelphiDoom.XcomSave.UnitEnums,
  DelphiDoom.XcomSave.NodeWriter;

type
  /// <summary>
  ///   The record of a unit that a soldier killed, stunned, panicked or mind controlled. Status, faction, side
  ///   and body part are kept as the integers of the saved game (any integer can be in a file: the string
  ///   functions answer an error text for a value outside the enumeration, as the C++ does). Not ported:
  ///   getUnitName (needs Language) and setUnitStats (needs BattleUnit)
  /// </summary>
  TXcomBattleUnitKills = class
  strict private
    FName: string;
    FUnitType: string;
    FRank: string;
    FRace: string;
    FWeapon: string;
    FWeaponAmmo: string;
    FFaction: Integer;
    FStatus: Integer;
    FMission: Integer;
    FTurn: Integer;
    FId: Integer;
    FSide: Integer;
    FBodyPart: Integer;
  public
    /// <summary>Creates a new battle unit kills instance.</summary>
    constructor Create; overload;
    /// <summary>Makes the record from a YAML node; the status, faction, side and body part are required</summary>
    constructor Create(const ANode: IYamlNode); overload;
    /// <summary>Loads the battle unit kills values from the given YAML node.</summary>
    procedure Load(const ANode: IYamlNode);
    /// <summary>Saves the battle unit kills state to a YAML node.</summary>
    function Save: IYamlNode;
    /// <summary>Gets or sets the name.</summary>
    property Name: string read FName write FName;
    /// <summary>Gets or sets the unit type.</summary>
    property UnitType: string read FUnitType write FUnitType;
    /// <summary>Gets or sets the rank.</summary>
    property Rank: string read FRank write FRank;
    /// <summary>Gets or sets the race.</summary>
    property Race: string read FRace write FRace;
    /// <summary>Gets or sets the weapon.</summary>
    property Weapon: string read FWeapon write FWeapon;
    /// <summary>Gets or sets the weapon ammo.</summary>
    property WeaponAmmo: string read FWeaponAmmo write FWeaponAmmo;
    /// <summary>Gets or sets the faction.</summary>
    property Faction: Integer read FFaction write FFaction;
    /// <summary>Gets or sets the status.</summary>
    property Status: Integer read FStatus write FStatus;
    /// <summary>Gets or sets the mission.</summary>
    property Mission: Integer read FMission write FMission;
    /// <summary>Gets or sets the turn.</summary>
    property Turn: Integer read FTurn write FTurn;
    /// <summary>Gets or sets the id.</summary>
    property Id: Integer read FId write FId;
    /// <summary>Gets or sets the side.</summary>
    property Side: Integer read FSide write FSide;
    /// <summary>Gets or sets the body part.</summary>
    property BodyPart: Integer read FBodyPart write FBodyPart;
    /// <summary>makeTurnUnique: the turn counts the missions too (it stays divisible by 3)</summary>
    function MakeTurnUnique: Integer;
    /// <summary>Returns whether the kill happened in a hostile turn.</summary>
    function HostileTurn: Boolean;
    /// <summary>Packs the unit turn and the unit faction into the turn number of the kill.</summary>
    procedure SetTurn(AUnitTurn, AUnitFaction: Integer);
    /// <summary>Returns the translation key describing the kill status (dead, stunned, panicked or controlled).</summary>
    function KillStatusString: string;
    /// <summary>Returns the translation key describing the status of the killed unit.</summary>
    function UnitStatusString: string;
    /// <summary>Returns the translation key describing the faction of the killed unit.</summary>
    function UnitFactionString: string;
    /// <summary>Returns the translation key describing the side of the killed unit that was hit.</summary>
    function UnitSideString: string;
    /// <summary>Returns the translation key describing the body part of the killed unit that was hit.</summary>
    function UnitBodyPartString: string;
  end;

implementation

{ TXcomBattleUnitKills }

constructor TXcomBattleUnitKills.Create;
begin
  inherited Create;
  FFaction := XcomFactionHostile;
  FStatus := XcomStatusIgnoreMe;
  FSide := XcomSideFront;
  FBodyPart := XcomBodyPartHead;
end;

constructor TXcomBattleUnitKills.Create(const ANode: IYamlNode);
begin
  Create;
  Load(ANode);
end;

procedure TXcomBattleUnitKills.Load(const ANode: IYamlNode);
var
  LField: IYamlNode;
begin
  LField := TXcomNodeReader.Field(ANode, 'name');
  if LField.IsDefined then
    FName := TXcomNodeReader.TextOf(LField);
  FUnitType := TXcomNodeReader.ReadString(ANode, 'type', FUnitType);
  FRank := TXcomNodeReader.ReadString(ANode, 'rank', FRank);
  FRace := TXcomNodeReader.ReadString(ANode, 'race', FRace);
  FWeapon := TXcomNodeReader.ReadString(ANode, 'weapon', FWeapon);
  FWeaponAmmo := TXcomNodeReader.ReadString(ANode, 'weaponAmmo', FWeaponAmmo);
  FStatus := TXcomNodeReader.Field(ANode, 'status').AsInteger;
  FFaction := TXcomNodeReader.Field(ANode, 'faction').AsInteger;
  FMission := TXcomNodeReader.ReadInteger(ANode, 'mission', FMission);
  FTurn := TXcomNodeReader.ReadInteger(ANode, 'turn', FTurn);
  FSide := TXcomNodeReader.Field(ANode, 'side').AsInteger;
  FBodyPart := TXcomNodeReader.Field(ANode, 'bodypart').AsInteger;
  FId := TXcomNodeReader.ReadInteger(ANode, 'id', FId);
end;

function TXcomBattleUnitKills.Save: IYamlNode;
begin
  Result := TXcomNodeWriter.NewMap;
  if FName <> '' then
    TXcomNodeWriter.SetString(Result, 'name', FName);
  if FUnitType <> '' then
    TXcomNodeWriter.SetString(Result, 'type', FUnitType);
  TXcomNodeWriter.SetString(Result, 'rank', FRank);
  TXcomNodeWriter.SetString(Result, 'race', FRace);
  TXcomNodeWriter.SetString(Result, 'weapon', FWeapon);
  TXcomNodeWriter.SetString(Result, 'weaponAmmo', FWeaponAmmo);
  TXcomNodeWriter.SetInteger(Result, 'status', FStatus);
  TXcomNodeWriter.SetInteger(Result, 'faction', FFaction);
  TXcomNodeWriter.SetInteger(Result, 'mission', FMission);
  TXcomNodeWriter.SetInteger(Result, 'turn', FTurn);
  TXcomNodeWriter.SetInteger(Result, 'side', FSide);
  TXcomNodeWriter.SetInteger(Result, 'bodypart', FBodyPart);
  TXcomNodeWriter.SetInteger(Result, 'id', FId);
end;

function TXcomBattleUnitKills.MakeTurnUnique: Integer;
begin
  // maintains divisibility by 3 as well
  Inc(FTurn, FMission * 300);
  Result := FTurn;
end;

function TXcomBattleUnitKills.HostileTurn: Boolean;
begin
  // the C++ remainder keeps the sign of the dividend, like mod
  Result := (FTurn - 1) mod 3 = 0;
end;

procedure TXcomBattleUnitKills.SetTurn(AUnitTurn, AUnitFaction: Integer);
begin
  FTurn := AUnitTurn * 3 + AUnitFaction;
end;

function TXcomBattleUnitKills.KillStatusString: string;
begin
  case FStatus of
    XcomStatusDead:
      Result := 'STR_KILLED';
    XcomStatusUnconscious:
      Result := 'STR_STUNNED';
    XcomStatusPanicking:
      Result := 'STR_PANICKED';
    XcomStatusTurning:
      Result := 'STR_MINDCONTROLLED';
  else
    Result := 'status error';
  end;
end;

function TXcomBattleUnitKills.UnitStatusString: string;
begin
  case FStatus of
    XcomStatusDead:
      Result := 'STATUS_DEAD';
    XcomStatusUnconscious:
      Result := 'STATUS_UNCONSCIOUS';
    XcomStatusPanicking:
      Result := 'STATUS_PANICKING';
    XcomStatusTurning:
      Result := 'STATUS_TURNING';
  else
    Result := 'status error';
  end;
end;

function TXcomBattleUnitKills.UnitFactionString: string;
begin
  case FFaction of
    XcomFactionPlayer:
      Result := 'FACTION_PLAYER';
    XcomFactionHostile:
      Result := 'FACTION_HOSTILE';
    XcomFactionNeutral:
      Result := 'FACTION_NEUTRAL';
  else
    Result := 'faction error';
  end;
end;

function TXcomBattleUnitKills.UnitSideString: string;
begin
  case FSide of
    XcomSideFront:
      Result := 'SIDE_FRONT';
    XcomSideLeft:
      Result := 'SIDE_LEFT';
    XcomSideRight:
      Result := 'SIDE_RIGHT';
    XcomSideRear:
      Result := 'SIDE_REAR';
    XcomSideUnder:
      Result := 'SIDE_UNDER';
  else
    Result := 'side error';
  end;
end;

function TXcomBattleUnitKills.UnitBodyPartString: string;
begin
  case FBodyPart of
    XcomBodyPartHead:
      Result := 'BODYPART_HEAD';
    XcomBodyPartTorso:
      Result := 'BODYPART_TORSO';
    XcomBodyPartRightArm:
      Result := 'BODYPART_RIGHTARM';
    XcomBodyPartLeftArm:
      Result := 'BODYPART_LEFTARM';
    XcomBodyPartRightLeg:
      Result := 'BODYPART_RIGHTLEG';
    XcomBodyPartLeftLeg:
      Result := 'BODYPART_LEFTLEG';
  else
    Result := 'body part error';
  end;
end;

end.

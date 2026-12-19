{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom ruleset library - a type of UFO (RuleUfo) Derived from     }
{  OpenXcom (the OpenXcom Developers), available under the GNU General Public  }
{  License, version 3 or (at your option) any later version; see               }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMod.RuleUfo;

{$I DelphiDoom.XcomMod.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.NodeReader, DelphiDoom.XcomMod.ModOffsets,
  DelphiDoom.XcomMod.RuleRegistry, DelphiDoom.XcomMod.MapDataSet, DelphiDoom.XcomMod.RuleTerrain;

type
  /// <summary>
  ///   Constant data of a type of UFO: size, sprites, markers, damage, speed, weapon, score and the terrain of
  ///   its battle map (RuleUfo). It owns that terrain
  /// </summary>
  TXcomRuleUfo = class
  strict private
    FType: string;
    FSize: string;
    FSprite: Integer;
    FMarker: Integer;
    FMarkerLand: Integer;
    FMarkerCrash: Integer;
    FDamageMax: Integer;
    FSpeedMax: Integer;
    FPower: Integer;
    FRange: Integer;
    FScore: Integer;
    FReload: Integer;
    FBreakOffTime: Integer;
    FSightRange: Integer;
    FMissionScore: Integer;
    FBattlescapeTerrainData: TXcomRuleTerrain;
    FModSprite: string;
  public
    /// <summary>Creates a new rule ufo instance.</summary>
    constructor Create(const AType: string);
    destructor Destroy; override;
    /// <summary>Loads the UFO from a YAML node; the markers move by the offset of the mod when they are over 8</summary>
    procedure Load(const ANode: IYamlNode; const AOffsets: TXcomModOffsets;
      const AMapDataSets: TXcomRuleRegistry<TXcomMapDataSet>);
    /// <summary>getRadius: the radius in the dogfight window that goes with the size (0 for an unknown size)</summary>
    function Radius: Integer;
    /// <summary>Gets the ufo type.</summary>
    property UfoType: string read FType;
    /// <summary>Gets the size.</summary>
    property Size: string read FSize;
    /// <summary>Gets the sprite.</summary>
    property Sprite: Integer read FSprite;
    /// <summary>Gets the marker.</summary>
    property Marker: Integer read FMarker;
    /// <summary>Gets the land marker.</summary>
    property LandMarker: Integer read FMarkerLand;
    /// <summary>Gets the crash marker.</summary>
    property CrashMarker: Integer read FMarkerCrash;
    /// <summary>Gets the max damage.</summary>
    property MaxDamage: Integer read FDamageMax;
    /// <summary>Gets the max speed.</summary>
    property MaxSpeed: Integer read FSpeedMax;
    /// <summary>Gets the weapon power.</summary>
    property WeaponPower: Integer read FPower;
    /// <summary>Gets the weapon range.</summary>
    property WeaponRange: Integer read FRange;
    /// <summary>Gets the score.</summary>
    property Score: Integer read FScore;
    /// <summary>Gets the weapon reload.</summary>
    property WeaponReload: Integer read FReload;
    /// <summary>Gets the break off time.</summary>
    property BreakOffTime: Integer read FBreakOffTime;
    /// <summary>Gets the sight range.</summary>
    property SightRange: Integer read FSightRange;
    /// <summary>Gets the mission score.</summary>
    property MissionScore: Integer read FMissionScore;
    /// <summary>The terrain of the battle map of the UFO; nil if it does not have one</summary>
    property BattlescapeTerrainData: TXcomRuleTerrain read FBattlescapeTerrainData;
    /// <summary>Gets the mod sprite.</summary>
    property ModSprite: string read FModSprite;
  end;

implementation

{ TXcomRuleUfo }

constructor TXcomRuleUfo.Create(const AType: string);
begin
  inherited Create;
  FType := AType;
  FSize := 'STR_VERY_SMALL';
  FSprite := -1;
  FMarker := -1;
  FMarkerLand := -1;
  FMarkerCrash := -1;
  FSightRange := 268;
  FMissionScore := 1;
end;

destructor TXcomRuleUfo.Destroy;
begin
  FBattlescapeTerrainData.Free;
  inherited Destroy;
end;

procedure TXcomRuleUfo.Load(const ANode: IYamlNode; const AOffsets: TXcomModOffsets;
  const AMapDataSets: TXcomRuleRegistry<TXcomMapDataSet>);
var
  LTerrain: IYamlNode;
  LRule: TXcomRuleTerrain;
begin
  FType := TXcomNodeReader.ReadString(ANode, 'type', FType);
  FSize := TXcomNodeReader.ReadString(ANode, 'size', FSize);
  FSprite := TXcomNodeReader.ReadInteger(ANode, 'sprite', FSprite);
  if TXcomNodeReader.Field(ANode, 'marker').IsDefined then
    FMarker := AOffsets.GetOffset(TXcomNodeReader.ReadInteger(ANode, 'marker', FMarker), 8);
  if TXcomNodeReader.Field(ANode, 'markerLand').IsDefined then
    FMarkerLand := AOffsets.GetOffset(TXcomNodeReader.ReadInteger(ANode, 'markerLand', FMarkerLand), 8);
  if TXcomNodeReader.Field(ANode, 'markerCrash').IsDefined then
    FMarkerCrash := AOffsets.GetOffset(TXcomNodeReader.ReadInteger(ANode, 'markerCrash', FMarkerCrash), 8);
  FDamageMax := TXcomNodeReader.ReadInteger(ANode, 'damageMax', FDamageMax);
  FSpeedMax := TXcomNodeReader.ReadInteger(ANode, 'speedMax', FSpeedMax);
  FPower := TXcomNodeReader.ReadInteger(ANode, 'power', FPower);
  FRange := TXcomNodeReader.ReadInteger(ANode, 'range', FRange);
  FScore := TXcomNodeReader.ReadInteger(ANode, 'score', FScore);
  FReload := TXcomNodeReader.ReadInteger(ANode, 'reload', FReload);
  FBreakOffTime := TXcomNodeReader.ReadInteger(ANode, 'breakOffTime', FBreakOffTime);
  FSightRange := TXcomNodeReader.ReadInteger(ANode, 'sightRange', FSightRange);
  FMissionScore := TXcomNodeReader.ReadInteger(ANode, 'missionScore', FMissionScore);
  LTerrain := TXcomNodeReader.Field(ANode, 'battlescapeTerrainData');
  if LTerrain.IsDefined then
  begin
    FreeAndNil(FBattlescapeTerrainData);
    LRule := TXcomRuleTerrain.Create(TXcomNodeReader.TextOf(TXcomNodeReader.Field(LTerrain, 'name')));
    try
      LRule.Load(LTerrain, AOffsets, AMapDataSets);
    except
      LRule.Free;
      raise;
    end;
    FBattlescapeTerrainData := LRule;
  end;
  FModSprite := TXcomNodeReader.ReadString(ANode, 'modSprite', FModSprite);
end;

function TXcomRuleUfo.Radius: Integer;
begin
  if FSize = 'STR_VERY_SMALL' then
    Result := 2
  else if FSize = 'STR_SMALL' then
    Result := 3
  else if FSize = 'STR_MEDIUM_UC' then
    Result := 4
  else if FSize = 'STR_LARGE' then
    Result := 5
  else if FSize = 'STR_VERY_LARGE' then
    Result := 6
  else
    Result := 0;
end;

end.

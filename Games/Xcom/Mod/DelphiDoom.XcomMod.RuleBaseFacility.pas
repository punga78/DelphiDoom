{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom ruleset library - a base facility (RuleBaseFacility)       }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMod.RuleBaseFacility;

{$I DelphiDoom.XcomMod.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.NodeReader, DelphiDoom.XcomMod.ModOffsets;

type
  /// <summary>
  ///   Constant data of a type of base facility: sprites, size, costs, what it stores or houses, radar and defense
  ///   (RuleBaseFacility)
  /// </summary>
  TXcomRuleBaseFacility = class
  strict private
    FType: string;
    FRequires: TArray<string>;
    FSpriteShape: Integer;
    FSpriteFacility: Integer;
    FLift: Boolean;
    FHyper: Boolean;
    FMind: Boolean;
    FGrav: Boolean;
    FSize: Integer;
    FBuildCost: Integer;
    FBuildTime: Integer;
    FMonthlyCost: Integer;
    FStorage: Integer;
    FPersonnel: Integer;
    FAliens: Integer;
    FCrafts: Integer;
    FLabs: Integer;
    FWorkshops: Integer;
    FPsiLabs: Integer;
    FRadarRange: Integer;
    FRadarChance: Integer;
    FDefense: Integer;
    FHitRatio: Integer;
    FFireSound: Integer;
    FHitSound: Integer;
    FMapName: string;
    FListOrder: Integer;
  public
    /// <summary>Creates a new rule base facility instance.</summary>
    constructor Create(const AType: string);
    /// <summary>Loads the facility from a YAML node; AListOrder is the default of listOrder</summary>
    procedure Load(const ANode: IYamlNode; const AOffsets: TXcomModOffsets; AListOrder: Integer);
    /// <summary>Gets the facility type.</summary>
    property FacilityType: string read FType;
    /// <summary>Gets the requirements.</summary>
    property Requirements: TArray<string> read FRequires;
    /// <summary>Gets the sprite shape.</summary>
    property SpriteShape: Integer read FSpriteShape;
    /// <summary>Gets the sprite facility.</summary>
    property SpriteFacility: Integer read FSpriteFacility;
    /// <summary>Gets the is lift flag.</summary>
    property IsLift: Boolean read FLift;
    /// <summary>Gets the is hyperwave flag.</summary>
    property IsHyperwave: Boolean read FHyper;
    /// <summary>Gets the is mind shield flag.</summary>
    property IsMindShield: Boolean read FMind;
    /// <summary>Gets the is grav shield flag.</summary>
    property IsGravShield: Boolean read FGrav;
    /// <summary>Gets the size.</summary>
    property Size: Integer read FSize;
    /// <summary>Gets the build cost.</summary>
    property BuildCost: Integer read FBuildCost;
    /// <summary>Gets the build time.</summary>
    property BuildTime: Integer read FBuildTime;
    /// <summary>Gets the monthly cost.</summary>
    property MonthlyCost: Integer read FMonthlyCost;
    /// <summary>Gets the storage.</summary>
    property Storage: Integer read FStorage;
    /// <summary>Gets the personnel.</summary>
    property Personnel: Integer read FPersonnel;
    /// <summary>Gets the aliens.</summary>
    property Aliens: Integer read FAliens;
    /// <summary>Gets the crafts.</summary>
    property Crafts: Integer read FCrafts;
    /// <summary>Gets the laboratories.</summary>
    property Laboratories: Integer read FLabs;
    /// <summary>Gets the workshops.</summary>
    property Workshops: Integer read FWorkshops;
    /// <summary>Gets the psi laboratories.</summary>
    property PsiLaboratories: Integer read FPsiLabs;
    /// <summary>Gets the radar range.</summary>
    property RadarRange: Integer read FRadarRange;
    /// <summary>Gets the radar chance.</summary>
    property RadarChance: Integer read FRadarChance;
    /// <summary>Gets the defense value.</summary>
    property DefenseValue: Integer read FDefense;
    /// <summary>Gets the hit ratio.</summary>
    property HitRatio: Integer read FHitRatio;
    /// <summary>Gets the fire sound.</summary>
    property FireSound: Integer read FFireSound;
    /// <summary>Gets the hit sound.</summary>
    property HitSound: Integer read FHitSound;
    /// <summary>Gets the map name.</summary>
    property MapName: string read FMapName;
    /// <summary>Gets the list order.</summary>
    property ListOrder: Integer read FListOrder;
  end;

implementation

{ TXcomRuleBaseFacility }

constructor TXcomRuleBaseFacility.Create(const AType: string);
begin
  inherited Create;
  FType := AType;
  FSpriteShape := -1;
  FSpriteFacility := -1;
  FSize := 1;
end;

procedure TXcomRuleBaseFacility.Load(const ANode: IYamlNode; const AOffsets: TXcomModOffsets; AListOrder: Integer);
begin
  FType := TXcomNodeReader.ReadString(ANode, 'type', FType);
  FRequires := TXcomNodeReader.ReadStrings(ANode, 'requires', FRequires);
  AOffsets.LoadSpriteOffset(FType, FSpriteShape, TXcomNodeReader.Field(ANode, 'spriteShape'), 'BASEBITS.PCK');
  AOffsets.LoadSpriteOffset(FType, FSpriteFacility, TXcomNodeReader.Field(ANode, 'spriteFacility'), 'BASEBITS.PCK');
  FLift := TXcomNodeReader.ReadBoolean(ANode, 'lift', FLift);
  FHyper := TXcomNodeReader.ReadBoolean(ANode, 'hyper', FHyper);
  FMind := TXcomNodeReader.ReadBoolean(ANode, 'mind', FMind);
  FGrav := TXcomNodeReader.ReadBoolean(ANode, 'grav', FGrav);
  FSize := TXcomNodeReader.ReadInteger(ANode, 'size', FSize);
  FBuildCost := TXcomNodeReader.ReadInteger(ANode, 'buildCost', FBuildCost);
  FBuildTime := TXcomNodeReader.ReadInteger(ANode, 'buildTime', FBuildTime);
  FMonthlyCost := TXcomNodeReader.ReadInteger(ANode, 'monthlyCost', FMonthlyCost);
  FStorage := TXcomNodeReader.ReadInteger(ANode, 'storage', FStorage);
  FPersonnel := TXcomNodeReader.ReadInteger(ANode, 'personnel', FPersonnel);
  FAliens := TXcomNodeReader.ReadInteger(ANode, 'aliens', FAliens);
  FCrafts := TXcomNodeReader.ReadInteger(ANode, 'crafts', FCrafts);
  FLabs := TXcomNodeReader.ReadInteger(ANode, 'labs', FLabs);
  FWorkshops := TXcomNodeReader.ReadInteger(ANode, 'workshops', FWorkshops);
  FPsiLabs := TXcomNodeReader.ReadInteger(ANode, 'psiLabs', FPsiLabs);
  FRadarRange := TXcomNodeReader.ReadInteger(ANode, 'radarRange', FRadarRange);
  FRadarChance := TXcomNodeReader.ReadInteger(ANode, 'radarChance', FRadarChance);
  FDefense := TXcomNodeReader.ReadInteger(ANode, 'defense', FDefense);
  FHitRatio := TXcomNodeReader.ReadInteger(ANode, 'hitRatio', FHitRatio);
  AOffsets.LoadSoundOffset(FType, FFireSound, TXcomNodeReader.Field(ANode, 'fireSound'), 'GEO.CAT');
  AOffsets.LoadSoundOffset(FType, FHitSound, TXcomNodeReader.Field(ANode, 'hitSound'), 'GEO.CAT');
  FMapName := TXcomNodeReader.ReadString(ANode, 'mapName', FMapName);
  FListOrder := TXcomNodeReader.ReadInteger(ANode, 'listOrder', FListOrder);
  if FListOrder = 0 then
    FListOrder := AListOrder;
end;

end.

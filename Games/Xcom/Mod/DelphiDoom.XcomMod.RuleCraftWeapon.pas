{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom ruleset library - a craft weapon (RuleCraftWeapon)         }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMod.RuleCraftWeapon;

{$I DelphiDoom.XcomMod.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.NodeReader, DelphiDoom.XcomMod.ModOffsets;

type
  /// <summary>
  ///   Constant data of a type of craft weapon: damage, range, accuracy, reload times, ammunition, the items it
  ///   uses and the sprite and sound (RuleCraftWeapon)
  /// </summary>
  TXcomRuleCraftWeapon = class
  strict private
    FType: string;
    FSprite: Integer;
    FSound: Integer;
    FDamage: Integer;
    FRange: Integer;
    FAccuracy: Integer;
    FReloadCautious: Integer;
    FReloadStandard: Integer;
    FReloadAggressive: Integer;
    FAmmoMax: Integer;
    FRearmRate: Integer;
    FProjectileType: Integer;
    FProjectileSpeed: Integer;
    FLauncher: string;
    FClip: string;
    FUnderwaterOnly: Boolean;
  public
    const
      /// <summary>CWPT_CANNON_ROUND (the third of the enum): the projectile that a weapon has when the ruleset does not say</summary>
      PROJECTILE_CANNON_ROUND = 2;
    /// <summary>A blank ruleset for a type of craft weapon</summary>
    constructor Create(const AType: string);
    /// <summary>
    ///   Loads the weapon from a YAML node. The sprite is moved by the offset of the mod when it is over 5 (BASEBITS
    ///   and INTICON); the sound is looked up in GEO.CAT
    /// </summary>
    procedure Load(const ANode: IYamlNode; const AOffsets: TXcomModOffsets);
    /// <summary>Gets the weapon type.</summary>
    property WeaponType: string read FType;
    /// <summary>Gets the sprite.</summary>
    property Sprite: Integer read FSprite;
    /// <summary>Gets the sound.</summary>
    property Sound: Integer read FSound;
    /// <summary>Gets the damage.</summary>
    property Damage: Integer read FDamage;
    /// <summary>Gets the range.</summary>
    property Range: Integer read FRange;
    /// <summary>Gets the accuracy.</summary>
    property Accuracy: Integer read FAccuracy;
    /// <summary>Gets the cautious reload.</summary>
    property CautiousReload: Integer read FReloadCautious;
    /// <summary>Gets the standard reload.</summary>
    property StandardReload: Integer read FReloadStandard;
    /// <summary>Gets the aggressive reload.</summary>
    property AggressiveReload: Integer read FReloadAggressive;
    /// <summary>Gets the ammo max.</summary>
    property AmmoMax: Integer read FAmmoMax;
    /// <summary>Gets the rearm rate.</summary>
    property RearmRate: Integer read FRearmRate;
    /// <summary>The number of CraftWeaponProjectileType (the C++ does not check it)</summary>
    property ProjectileType: Integer read FProjectileType;
    /// <summary>Gets the projectile speed.</summary>
    property ProjectileSpeed: Integer read FProjectileSpeed;
    /// <summary>Gets the launcher item.</summary>
    property LauncherItem: string read FLauncher;
    /// <summary>Gets the clip item.</summary>
    property ClipItem: string read FClip;
    /// <summary>Gets the underwater only flag.</summary>
    property UnderwaterOnly: Boolean read FUnderwaterOnly;
  end;

implementation

{ TXcomRuleCraftWeapon }

constructor TXcomRuleCraftWeapon.Create(const AType: string);
begin
  inherited Create;
  FType := AType;
  FSprite := -1;
  FSound := -1;
  FRearmRate := 1;
  FProjectileType := PROJECTILE_CANNON_ROUND;
end;

procedure TXcomRuleCraftWeapon.Load(const ANode: IYamlNode; const AOffsets: TXcomModOffsets);
begin
  FType := TXcomNodeReader.ReadString(ANode, 'type', FType);
  if TXcomNodeReader.Field(ANode, 'sprite').IsDefined then
    FSprite := AOffsets.GetOffset(TXcomNodeReader.ReadInteger(ANode, 'sprite', FSprite), 5);
  AOffsets.LoadSoundOffset(FType, FSound, TXcomNodeReader.Field(ANode, 'sound'), 'GEO.CAT');
  FDamage := TXcomNodeReader.ReadInteger(ANode, 'damage', FDamage);
  FRange := TXcomNodeReader.ReadInteger(ANode, 'range', FRange);
  FAccuracy := TXcomNodeReader.ReadInteger(ANode, 'accuracy', FAccuracy);
  FReloadCautious := TXcomNodeReader.ReadInteger(ANode, 'reloadCautious', FReloadCautious);
  FReloadStandard := TXcomNodeReader.ReadInteger(ANode, 'reloadStandard', FReloadStandard);
  FReloadAggressive := TXcomNodeReader.ReadInteger(ANode, 'reloadAggressive', FReloadAggressive);
  FAmmoMax := TXcomNodeReader.ReadInteger(ANode, 'ammoMax', FAmmoMax);
  FRearmRate := TXcomNodeReader.ReadInteger(ANode, 'rearmRate', FRearmRate);
  FProjectileType := TXcomNodeReader.ReadInteger(ANode, 'projectileType', FProjectileType);
  FProjectileSpeed := TXcomNodeReader.ReadInteger(ANode, 'projectileSpeed', FProjectileSpeed);
  FLauncher := TXcomNodeReader.ReadString(ANode, 'launcher', FLauncher);
  FClip := TXcomNodeReader.ReadString(ANode, 'clip', FClip);
  FUnderwaterOnly := TXcomNodeReader.ReadBoolean(ANode, 'underwaterOnly', FUnderwaterOnly);
end;

end.

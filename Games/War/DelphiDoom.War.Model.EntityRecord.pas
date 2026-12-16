{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - an entity as it is written in a snapshot          }
{                                                                              }
{  Port of the model of acoto87/war1 (zlib License, (C) 2019 Alejandro Coto    }
{  Gutierrez; see Games\War\LICENSE-war1.txt). This is an altered version.     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.EntityRecord;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.War.Model.Types;

type
  /// <summary>
  ///   The flat fields of an entity as they are written: no pointers, no padding, the same bytes at 32 and 64 bit (the
  ///   record of the model holds the array of its animations, a pointer of 4 or 8 bytes that moves what follows it)
  /// </summary>
  TWarEntityHeaderRecord = packed record
    Id: Word;
    EntityType: Word;
    /// <summary>One bit for each Boolean of the entity (the WAR_ENTITY_FLAG_* of this unit)</summary>
    Flags: Word;
    SpellTileX: Single;
    SpellTileY: Single;
    SpellTime: Single;
    SpellDamageTime: Single;
    AnimationCount: Integer;
    SpriteResource: Integer;
    SpriteFrames: Integer;
    SpriteFrame: Integer;
    ScaleX: Single;
    PositionX: Single;
    PositionY: Single;
  end;

  /// <summary>
  ///   Writes and reads an entity: the header, then the three components of the slot (unit, state machine,
  ///   projectile) and the animations, each as its record of the model
  /// </summary>
  /// <remarks>
  ///   The three components and the animations hold no pointers and no managed fields, and a record is laid out by
  ///   its own fields only, so their bytes are the same at 32 and 64 bit; a test holds their sizes (and a digest of
  ///   a whole snapshot) to the same numbers at both
  /// </remarks>
  // stile-ok: S05 il record della testata e' usato solo da questo codec
  TWarEntityRecordCodec = class
  public
    /// <summary>The bytes of the entity; the animations are written after the components</summary>
    class procedure Write(const AStream: TStream; const AEntity: TWarEntity); static;
    /// <summary>
    ///   Reads what Write wrote into AEntity, which must be clear. EWarException if a value is outside what an
    ///   entity can hold (the entity is then not usable); EReadError if the data end too soon
    /// </summary>
    class procedure Read(const AStream: TStream; var AEntity: TWarEntity); static;
  end;

const
  WAR_ENTITY_FLAG_TRANSFORM = 1;
  WAR_ENTITY_FLAG_UNIT = 2;
  WAR_ENTITY_FLAG_STATE_MACHINE = 4;
  WAR_ENTITY_FLAG_PROJECTILE = 8;
  WAR_ENTITY_FLAG_ANIMATIONS = 16;
  WAR_ENTITY_FLAG_SIGHT = 32;
  WAR_ENTITY_FLAG_POISON_CLOUD = 64;
  WAR_ENTITY_FLAG_SPRITE = 128;
  WAR_ENTITY_FLAG_SPRITE_ENABLED = 256;
  WAR_ENTITY_FLAG_ALL = 511;

implementation

uses
  DelphiDoom.War.Types;

resourcestring
  SWarEntityRecordBad = 'The data are not an entity of the model';

{ TWarEntityRecordCodec }

class procedure TWarEntityRecordCodec.Write(const AStream: TStream; const AEntity: TWarEntity);
var
  LHeader: TWarEntityHeaderRecord;
  LFlags: Word;

  procedure AddFlag(ASet: Boolean; AFlag: Word);
  begin
    if ASet then
      LFlags := LFlags or AFlag;
  end;

begin
  LFlags := 0;
  AddFlag(AEntity.HasTransform, WAR_ENTITY_FLAG_TRANSFORM);
  AddFlag(AEntity.HasUnit, WAR_ENTITY_FLAG_UNIT);
  AddFlag(AEntity.HasStateMachine, WAR_ENTITY_FLAG_STATE_MACHINE);
  AddFlag(AEntity.HasProjectile, WAR_ENTITY_FLAG_PROJECTILE);
  AddFlag(AEntity.HasAnimations, WAR_ENTITY_FLAG_ANIMATIONS);
  AddFlag(AEntity.HasSight, WAR_ENTITY_FLAG_SIGHT);
  AddFlag(AEntity.HasPoisonCloud, WAR_ENTITY_FLAG_POISON_CLOUD);
  AddFlag(AEntity.HasSprite, WAR_ENTITY_FLAG_SPRITE);
  AddFlag(AEntity.SpriteEnabled, WAR_ENTITY_FLAG_SPRITE_ENABLED);
  LHeader.Id := AEntity.Id;
  LHeader.EntityType := AEntity.EntityType;
  LHeader.Flags := LFlags;
  LHeader.SpellTileX := AEntity.SpellTile.X;
  LHeader.SpellTileY := AEntity.SpellTile.Y;
  LHeader.SpellTime := AEntity.SpellTime;
  LHeader.SpellDamageTime := AEntity.SpellDamageTime;
  LHeader.AnimationCount := AEntity.AnimationCount;
  LHeader.SpriteResource := AEntity.SpriteResource;
  LHeader.SpriteFrames := AEntity.SpriteFrames;
  LHeader.SpriteFrame := AEntity.SpriteFrame;
  LHeader.ScaleX := AEntity.ScaleX;
  LHeader.PositionX := AEntity.Position.X;
  LHeader.PositionY := AEntity.Position.Y;
  AStream.WriteBuffer(LHeader, SizeOf(LHeader));
  AStream.WriteBuffer(AEntity.UnitData, SizeOf(AEntity.UnitData));
  AStream.WriteBuffer(AEntity.StateMachine, SizeOf(AEntity.StateMachine));
  AStream.WriteBuffer(AEntity.Projectile, SizeOf(AEntity.Projectile));
  if AEntity.AnimationCount > 0 then
    AStream.WriteBuffer(AEntity.Animations[0], AEntity.AnimationCount * SizeOf(TWarAnimation));
end;

class procedure TWarEntityRecordCodec.Read(const AStream: TStream; var AEntity: TWarEntity);
var
  LHeader: TWarEntityHeaderRecord;
begin
  AStream.ReadBuffer(LHeader, SizeOf(LHeader));
  if (LHeader.Id = 0) or (LHeader.EntityType >= WAR_ENTITY_TYPE_COUNT) or (LHeader.Flags > WAR_ENTITY_FLAG_ALL) or
    (LHeader.AnimationCount < 0) or (Int64(LHeader.AnimationCount) * SizeOf(TWarAnimation) >
    AStream.Size - AStream.Position) then
    raise EWarException.Create(SWarEntityRecordBad);
  AEntity.Id := LHeader.Id;
  AEntity.EntityType := LHeader.EntityType;
  AEntity.HasTransform := LHeader.Flags and WAR_ENTITY_FLAG_TRANSFORM <> 0;
  AEntity.HasUnit := LHeader.Flags and WAR_ENTITY_FLAG_UNIT <> 0;
  AEntity.HasStateMachine := LHeader.Flags and WAR_ENTITY_FLAG_STATE_MACHINE <> 0;
  AEntity.HasProjectile := LHeader.Flags and WAR_ENTITY_FLAG_PROJECTILE <> 0;
  AEntity.HasAnimations := LHeader.Flags and WAR_ENTITY_FLAG_ANIMATIONS <> 0;
  AEntity.HasSight := LHeader.Flags and WAR_ENTITY_FLAG_SIGHT <> 0;
  AEntity.HasPoisonCloud := LHeader.Flags and WAR_ENTITY_FLAG_POISON_CLOUD <> 0;
  AEntity.HasSprite := LHeader.Flags and WAR_ENTITY_FLAG_SPRITE <> 0;
  AEntity.SpriteEnabled := LHeader.Flags and WAR_ENTITY_FLAG_SPRITE_ENABLED <> 0;
  AEntity.SpellTile.X := LHeader.SpellTileX;
  AEntity.SpellTile.Y := LHeader.SpellTileY;
  AEntity.SpellTime := LHeader.SpellTime;
  AEntity.SpellDamageTime := LHeader.SpellDamageTime;
  AEntity.AnimationCount := LHeader.AnimationCount;
  AEntity.SpriteResource := LHeader.SpriteResource;
  AEntity.SpriteFrames := LHeader.SpriteFrames;
  AEntity.SpriteFrame := LHeader.SpriteFrame;
  AEntity.ScaleX := LHeader.ScaleX;
  AEntity.Position.X := LHeader.PositionX;
  AEntity.Position.Y := LHeader.PositionY;
  AStream.ReadBuffer(AEntity.UnitData, SizeOf(AEntity.UnitData));
  AStream.ReadBuffer(AEntity.StateMachine, SizeOf(AEntity.StateMachine));
  AStream.ReadBuffer(AEntity.Projectile, SizeOf(AEntity.Projectile));
  if AEntity.AnimationCount > 0 then
  begin
    SetLength(AEntity.Animations, AEntity.AnimationCount);
    AStream.ReadBuffer(AEntity.Animations[0], AEntity.AnimationCount * SizeOf(TWarAnimation));
  end;
end;

end.

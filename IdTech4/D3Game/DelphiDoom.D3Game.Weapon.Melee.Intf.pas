{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the melee of a weapon asks of the    }
{  game                                                                        }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Weapon.Melee.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdDict, DelphiDoom.Collision.Types;

type
  /// <summary>
  ///   <c>gameLocal.clip.TracePoint</c> of a melee and <c>gameLocal.GetTraceEntity( tr )</c>: the whole trace (the
  ///   point, the normal, the material and the id of the contact) and the entity hit, nil for nothing
  /// </summary>
  TD3MeleeHit = record
    Trace: TCollisionTrace;
    Entity: TObject;
  end;

  /// <summary>
  ///   What idWeapon::Event_Melee asks of the game, of the owner and of the entity it hits. The entities are opaque
  ///   (the ones of <c>TD3MeleeHit.Entity</c>).
  /// </summary>
  // stile-ok: S05 il record della traccia e' l'uscita della sola interfaccia
  ID3WeaponMeleeHost = interface
    ['{4E1B7C2A-93D5-4F08-A6E1-2C7D9B30F548}']
    /// <summary>gameLocal.time</summary>
    function GetTime: Integer;
    /// <summary>
    ///   gameLocal.clip.TracePoint( tr, start, end, MASK_SHOT_RENDERMODEL, owner ), then GetTraceEntity
    /// </summary>
    function TracePoint(const AStart, AEnd: TIdVec3): TD3MeleeHit;
    /// <summary><c>no_Weapons</c> of the spawn arguments of the world</summary>
    function NoWeapons: Boolean;
    /// <summary>The entity is an idActor or an idAFAttachment</summary>
    function IsActorOrAttachment(const AEntity: TObject): Boolean;
    /// <summary>ent-&gt;ApplyImpulse( weapon, id, point, impulse )</summary>
    procedure ApplyImpulse(const AEntity: TObject; const AId: Integer; const APoint, AImpulse: TIdVec3);
    /// <summary>ent-&gt;fl.takedamage</summary>
    function TakesDamage(const AEntity: TObject): Boolean;
    /// <summary>
    ///   ent-&gt;Damage( owner, owner, dir, damageDefName, 1, location ) (the powerups are not ported: the scale is 1)
    /// </summary>
    procedure Damage(const AEntity: TObject; const ADir: TIdVec3; const ADamageDefName: AnsiString;
      const ALocation: Integer);
    /// <summary><c>bleed</c> of the spawn arguments of the entity</summary>
    function Bleeds(const AEntity: TObject): Boolean;
    /// <summary>ent-&gt;AddDamageEffect( tr, impulse, damageDefName )</summary>
    procedure AddDamageEffect(const AEntity: TObject; const ATrace: TCollisionTrace; const AImpulse: TIdVec3;
      const ADamageDefName: AnsiString);
    /// <summary>gameLocal.ProjectDecal( origin, dir, depth, parallel, size, material ) (with the angle 0)</summary>
    procedure ProjectDecal(const AOrigin, ADir: TIdVec3; const ADepth: Single; const AParallel: Boolean;
      const ASize: Single; const AMaterial: AnsiString);
    /// <summary>StartSoundShader( FindSound( name ), SND_CHANNEL_BODY2, 0, true, NULL ) on the weapon</summary>
    procedure StartBodySound(const AShaderName: AnsiString);
    /// <summary>owner-&gt;WeaponFireFeedback( &amp;weaponDef-&gt;dict )</summary>
    procedure WeaponFireFeedback(const AWeaponDef: TIdDict);
    /// <summary>idThread::ReturnInt</summary>
    procedure ReturnInt(const AValue: Integer);
    /// <summary>gameLocal.Error: raises</summary>
    procedure Error(const AText: AnsiString);
  end;

implementation

end.

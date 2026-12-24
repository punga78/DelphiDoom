{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the melee of an idAI asks of the     }
{  monster and of the entity it hits                                           }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AI.Melee.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.Missile.Intf;

type
  /// <summary>
  ///   An entity as the melee sees it: <c>GetPhysics()->GetOrigin()</c>, <c>GetPhysics()->GetBounds()</c>,
  ///   <c>GetEyePosition()</c> (for an actor), <c>IsType( idActor::Type )</c>, <c>IsType( idPlayer::Type )</c>,
  ///   <c>fl.takedamage</c> and <c>health</c>
  /// </summary>
  TD3MeleeVictim = record
    Entity: TObject;
    Origin: TIdVec3;
    Bounds: TGeoBounds;
    EyePosition: TIdVec3;
    IsActor: Boolean;
    IsPlayer: Boolean;
    TakeDamage: Boolean;
    Health: Integer;
  end;

  /// <summary>The monster that attacks in melee (the members of idAI that TestMelee and AttackMelee use)</summary>
  // stile-ok: S05 il record della vittima e il mostro del corpo a corpo sono un solo contratto
  ID3MeleeOwner = interface
    ['{8A2E5D17-3B64-4C9F-A0E1-7D4C92B6F358}']
    /// <summary>The entity (the attacker, the inflictor and the entity the traces pass)</summary>
    function GetEntity: TObject;
    /// <summary>name</summary>
    function GetName: AnsiString;
    /// <summary>physicsObj.GetOrigin</summary>
    function GetOrigin: TIdVec3;
    /// <summary>physicsObj.GetBounds</summary>
    function GetBounds: TGeoBounds;
    /// <summary>GetEyePosition</summary>
    function GetEyePosition: TIdVec3;
    /// <summary>viewAxis</summary>
    function GetViewAxis: TIdMat3;
    /// <summary>physicsObj.GetGravityAxis</summary>
    function GetGravityAxis: TIdMat3;
    /// <summary>g_skill</summary>
    function GetSkill: Integer;
    /// <summary>
    ///   StartSoundShader( declManager->FindSound( name ), SND_CHANNEL_DAMAGE, 0, false, NULL ): every name is a
    ///   shader (an unknown one is the default shader), so the diversity is drawn; the name is never empty (the
    ///   melee gives <c>_emptyName</c> as idDeclManagerLocal::FindType)
    /// </summary>
    procedure StartDamageSound(const AShaderName: AnsiString);
    /// <summary>idAI::EndAttack</summary>
    procedure EndAttack;
    /// <summary>lastAttackTime = gameLocal.time</summary>
    procedure SetLastAttackTime(const ATime: Integer);
    /// <summary>The entity as the melee sees it</summary>
    function DescribeVictim(const AEntity: TObject): TD3MeleeVictim;
    /// <summary>
    ///   idPlayer::CalcDamagePoints( this, this, meleeDef, 1.0f, INVALID_JOINT, &amp;damage, &amp;armor ): it calls the
    ///   DamageFeedback of the monster, as the original
    /// </summary>
    procedure CalcPlayerDamagePoints(const APlayer: TObject; const ADef: TIdDict; out ADamage, AArmor: Integer);
    /// <summary>idPlayer::lastSavingThrowTime</summary>
    function GetSavingThrowTime(const APlayer: TObject): Integer;
    /// <summary>idPlayer::lastSavingThrowTime = value</summary>
    procedure SetSavingThrowTime(const APlayer: TObject; const ATime: Integer);
    /// <summary>ent->Damage( this, this, dir, damageDefName, 1.0f, INVALID_JOINT )</summary>
    procedure Damage(const AVictim: TObject; const ADir: TIdVec3; const ADamageDefName: AnsiString);
    /// <summary>gameLocal.Printf</summary>
    procedure Printf(const AText: AnsiString);
    /// <summary>
    ///   gameLocal.clip.TranslationEntities of a point with the identity axis, then gameLocal.GetTraceEntity (nil for
    ///   nothing)
    /// </summary>
    function TranslationEntities(const AStart, AEnd: TIdVec3; const AContentMask: Integer): TD3ShotTrace;
  end;

implementation

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the damage and the death of the player    }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (idPlayer::CalcDamagePoints,  }
{  idPlayer::Damage, idPlayer::Killed, idPlayer::LookAtKiller, the dynamic     }
{  protection of idPlayer::Think, the respawn of idPlayer::EvaluateControls,   }
{  the skill rules of idPlayer::Spawn) and game\Actor.cpp (idActor::Pain, the  }
{  pain of a player, through TD3ActorPain). The rest of the player is reached  }
{  through the links: the class only decides, in the order of the original.    }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerDamage;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Actor.Pain, DelphiDoom.D3Game.PlayerDamageCVars.Intf,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>The attacker of idPlayer::DamageFeedback: it may change the damage</summary>
  TD3PlayerDamageFeedback = reference to procedure(var ADamage: Integer);

  /// <summary>What idPlayer::Damage and Killed ask of the player and of the game</summary>
  TD3PlayerDamageLinks = record
    /// <summary>gameLocal.time</summary>
    Time: TFunc<Integer>;
    /// <summary>g_skill</summary>
    Skill: TFunc<Integer>;
    /// <summary>gameLocal.FindEntityDef( name, false )->dict: nil if there is none</summary>
    FindDamageDef: TFunc<AnsiString, TIdDict>;
    /// <summary>gameLocal.Warning</summary>
    Warning: TProc<AnsiString>;
    /// <summary>health</summary>
    GetHealth: TFunc<Integer>;
    SetHealth: TProc<Integer>;
    /// <summary>inventory.armor</summary>
    GetArmor: TFunc<Integer>;
    SetArmor: TProc<Integer>;
    /// <summary>attacker->DamageFeedback( this, inflictor, damage ); nil: the damage does not change</summary>
    DamageFeedback: TD3PlayerDamageFeedback;
    /// <summary>physicsObj.GetLinearVelocity and SetLinearVelocity; nil: no physics, no knockback</summary>
    GetLinearVelocity: TFunc<TIdVec3>;
    SetLinearVelocity: TProc<TIdVec3>;
    /// <summary>physicsObj.SetKnockBack</summary>
    SetKnockBack: TProc<Integer>;
    /// <summary>physicsObj.SetMovementType( PM_DEAD ) of Killed; nil: no physics</summary>
    SetDeadMovement: TProc;
    /// <summary>physicsObj.SetContents of Killed</summary>
    SetContents: TProc<Integer>;
    /// <summary>StartSound( key, channel, 0, false, NULL )</summary>
    StartSound: TProc<AnsiString, Integer>;
    /// <summary>StopSound( channel, false )</summary>
    StopSound: TProc<Integer>;
    /// <summary>viewAxis</summary>
    ViewAxis: TFunc<TIdMat3>;
    /// <summary>playerView.DamageImpulse( localKickDir, damageDef )</summary>
    DamageImpulse: TProc<TIdVec3, TIdDict>;
    /// <summary>SetViewAngles of LookAtKiller</summary>
    SetViewAngles: TProc<TIdAngles>;
    /// <summary>AI_PAIN = value; nil without the script of the player</summary>
    SetPainFlag: TProc<Boolean>;
    /// <summary>AI_DEAD = value; nil without the script of the player</summary>
    SetDeadFlag: TProc<Boolean>;
    /// <summary>SetAnimState( channel, name, blend frames ); nil without the animations of the player</summary>
    SetAnimState: TProc<Integer, AnsiString, Integer>;
    /// <summary>animator.HasAnim (the pain animations); nil: none</summary>
    HasAnim: TFunc<AnsiString, Boolean>;
    /// <summary>animPrefix</summary>
    AnimPrefix: TFunc<AnsiString>;
    /// <summary>allowPain (SetAnimState of the torso or of the legs sets it); nil: false</summary>
    AllowPain: TFunc<Boolean>;
    /// <summary>SetWaitState( "" ) of Killed; nil without the animations of the player</summary>
    ClearWaitState: TProc;
    /// <summary>animator.ClearAllJoints of Killed; nil without the animations of the player</summary>
    ClearAllJoints: TProc;
    /// <summary>The counts of the game: a damage, killed (the health went from above zero to zero or below)</summary>
    NoteDamage: TProc<Integer, Boolean>;
    /// <summary>playerView.Fade( color, time ) of Killed; nil: no view</summary>
    FadeView: TProc<TIdVec4, Integer>;
  end;

  /// <summary>An entity of a damage as the player sees it (nil in the C++: the world)</summary>
  // stile-ok: S05 i record sono l'ingresso e i collegamenti della sola classe
  TD3PlayerDamageParty = record
    /// <summary>The entity is gameLocal.world (also when it was not given)</summary>
    IsWorld: Boolean;
    /// <summary>The entity is the player itself</summary>
    IsSelf: Boolean;
    /// <summary>The entity is an idAI</summary>
    IsAI: Boolean;
    /// <summary>GetPhysics()->GetOrigin() (LookAtKiller)</summary>
    Origin: TIdVec3;
  end;

  /// <summary>A damage to the player: the arguments of idPlayer::Damage and the state it checks</summary>
  TD3PlayerDamageInput = record
    Inflictor: TD3PlayerDamageParty;
    Attacker: TD3PlayerDamageParty;
    /// <summary>The direction of the attack, in the world</summary>
    Dir: TIdVec3;
    DamageDefName: AnsiString;
    DamageScale: Single;
    /// <summary>The joint hit (INVALID_JOINT: none)</summary>
    Location: Integer;
    /// <summary>fl.takedamage</summary>
    TakeDamage: Boolean;
    Spectating: Boolean;
    /// <summary>gameLocal.inCinematic</summary>
    InCinematic: Boolean;
    /// <summary>influenceActive != 0: the monsters do not hurt the player</summary>
    Influenced: Boolean;
    /// <summary>GetPhysics()->GetOrigin() of the player (LookAtKiller)</summary>
    Origin: TIdVec3;
    /// <summary>GetDamageGroup( location ): '' when the location has none</summary>
    DamageGroup: AnsiString;
  end;

  /// <summary>The keys of the player that the damage reads at the spawn</summary>
  TD3PlayerDamageKeys = record
    /// <summary>pain_delay, in milliseconds (SEC2MS)</summary>
    PainDelay: Integer;
    PainThreshold: Integer;
    /// <summary>respawn_delay, in seconds</summary>
    RespawnDelay: Single;
  end;

  /// <summary>
  ///   idPlayer::Damage, CalcDamagePoints and Killed of a single player game, with the state they keep (the time of
  ///   the last damage and of the last armor pulse, AI_DEAD, the knockback switch, the respawn times). The class
  ///   decides and calls the links in the order of the original; the sounds draw the random numbers of the game in
  ///   the player (the order of the calls is the order of the draws).
  ///   <para>Not ported (no effect, no call): the powerups (berserk), the influences, god mode, noclip, the team
  ///   damage of multiplayer, g_debugDamage, the heart rate, g_testDeath, the ragdoll of the player
  ///   (StartRagdoll is always false), OwnerDied and DropWeapon of the weapon, ClearPowerUps, the gibs and the
  ///   multiplayer death.</para>
  /// </summary>
  // stile-ok: S05 i record sono l'ingresso e i collegamenti della sola classe
  TD3PlayerDamage = class
  strict private
    FLinks: TD3PlayerDamageLinks;
    FCVars: ID3PlayerDamageCVars;
    FPain: TD3ActorPain;
    FKeys: TD3PlayerDamageKeys;
    FArmorProtection: Single;
    FDamageScale: Single;
    FLastDamageTime: Integer;
    FLastArmorPulse: Integer;
    FNoKnockback: Boolean;
    FDead: Boolean;
    FMinRespawnTime: Integer;
    FMaxRespawnTime: Integer;
    FForceRespawn: Boolean;
    FLastDamageDef: AnsiString;
    FLastDamageDir: TIdVec3;
    FLastDamageLocation: Integer;
    function ArmorProtection: Single;
    function Knockback: Single;
    function DamageScale: Single;
    procedure SetDamageScale(const AValue: Single);
    procedure SetArmorProtection(const AValue: Single);
    function UseDynamicProtection: Boolean;
    procedure StartSound(const AKey: AnsiString; const AChannel: Integer);
    procedure SetPainFlag(const AValue: Boolean);
    procedure SetDeadFlag(const AValue: Boolean);
    procedure SetAnimState(const AChannel: Integer; const AName: AnsiString; const ABlendFrames: Integer);
    procedure LookAtKiller(const AInput: TD3PlayerDamageInput);
    function Pain(const AInput: TD3PlayerDamageInput; const ADamage: Integer): Boolean;
  public
    /// <summary>
    ///   The damage of a player over its links; <c>ACVars</c> may be nil (the defaults of SysCvar.cpp, kept here)
    /// </summary>
    constructor Create(const ALinks: TD3PlayerDamageLinks; const ACVars: ID3PlayerDamageCVars);
    destructor Destroy; override;
    /// <summary>The keys of the spawn (pain_delay, pain_threshold, respawn_delay)</summary>
    procedure SetKeys(const AKeys: TD3PlayerDamageKeys);
    /// <summary>
    ///   The skill block at the end of idPlayer::Spawn: under skill 2 at least 25 of health and, with the dynamic
    ///   protection, a damage scale of 1; else the damage scale 1 and the armor protection of the skill
    /// </summary>
    procedure ApplySpawnSkill;
    /// <summary>
    ///   idPlayer::CalcDamagePoints: the health and the armor a damage would take. <c>ADef</c> is the damage def.
    /// </summary>
    procedure CalcDamagePoints(const AInput: TD3PlayerDamageInput; const ADef: TIdDict; out AHealth,
      AArmor: Integer);
    /// <summary>idPlayer::Damage (single player)</summary>
    procedure Damage(const AInput: TD3PlayerDamageInput);
    /// <summary>idPlayer::Killed (single player): the input is the one of the damage that killed</summary>
    procedure Killed(const AInput: TD3PlayerDamageInput; const ADamage: Integer);
    /// <summary>The dynamic protection of idPlayer::Think: the damage scale grows back after half a second</summary>
    procedure ThinkProtection;
    /// <summary>
    ///   The respawn of idPlayer::EvaluateControls: true when the session must be told <c>died</c> (a dead player that
    ///   presses attack after the minimum time, or after the maximum time)
    /// </summary>
    function EvaluateRespawn(const AAttackHeld: Boolean): Boolean;
    /// <summary>AI_DEAD: written by Killed and by idPlayer::UpdateConditions</summary>
    property Dead: Boolean read FDead write FDead;
    /// <summary>lastDmgTime</summary>
    property LastDamageTime: Integer read FLastDamageTime;
    /// <summary>lastArmorPulse</summary>
    property LastArmorPulse: Integer read FLastArmorPulse;
    /// <summary>fl.noknockback</summary>
    property NoKnockback: Boolean read FNoKnockback;
    /// <summary>minRespawnTime</summary>
    property MinRespawnTime: Integer read FMinRespawnTime;
    /// <summary>maxRespawnTime</summary>
    property MaxRespawnTime: Integer read FMaxRespawnTime;
    /// <summary>forceRespawn</summary>
    property ForceRespawn: Boolean read FForceRespawn;
    /// <summary>The damage scale (g_damageScale, or the copy kept without the cvars)</summary>
    property CurrentDamageScale: Single read DamageScale;
    /// <summary>The armor protection (g_armorProtection, or the copy kept without the cvars)</summary>
    property CurrentArmorProtection: Single read ArmorProtection;
    /// <summary>lastDamageDef, by name</summary>
    property LastDamageDef: AnsiString read FLastDamageDef;
    /// <summary>lastDamageDir: the direction of the last damage, normalized</summary>
    property LastDamageDir: TIdVec3 read FLastDamageDir;
    /// <summary>lastDamageLocation: the joint of the last damage</summary>
    property LastDamageLocation: Integer read FLastDamageLocation;
    /// <summary>pain_debounce_time</summary>
    function PainDebounceTime: Integer;
    /// <summary>
    ///   The damage part of idPlayer::Save: the pain of idActor, the keys of the spawn, the damage scale and the armor
    ///   protection (the cvars, or the copies kept without them), the times, the flags and the last damage
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c>; the damage scale and the armor protection go back to their cvars</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  System.Math, DelphiDoom.Collision.Types;

const
  // Player.cpp
  D3_MAX_RESPAWN_TIME = 10000;
  // gameSoundChannel_t
  D3_SND_CHANNEL_VOICE = 1;
  D3_SND_CHANNEL_BODY2 = 4;
  D3_SND_CHANNEL_BODY3 = 5;
  D3_SND_CHANNEL_ITEM = 7;
  // animChannel_t
  D3_ANIMCHANNEL_TORSO = 1;
  D3_ANIMCHANNEL_LEGS = 2;
  D3_DEATH_BLEND_FRAMES = 4;
  // playerView.Fade( colorBlack, 12000 ) of Killed
  D3_DEATH_FADE_TIME = 12000;
  // the float constants of the original (a Delphi literal is Extended)
  SKILL_EASY_SCALE: Single = 0.80;
  SKILL_HARD_SCALE: Single = 1.70;
  SKILL_NIGHTMARE_SCALE: Single = 3.5;
  DYNAMIC_STEP: Single = 0.05;
  DYNAMIC_FLOOR: Single = 0.25;
  ARMOR_PROTECTION_EASY: Single = 0.4;
  ARMOR_PROTECTION_HARD: Single = 0.2;
  SEC2MS_FACTOR: Single = 1000.0;
  KNOCKBACK_DIVISOR: Single = 200.0;

  SUnknownDamageDef = 'Unknown damageDef ''%s''';
  SDamage = 'damage';
  SDefaultDamage = '20';
  SSelfDamageScale = 'selfDamageScale';
  SNoArmor = 'noArmor';
  SKnockbackKey = 'knockback';
  SAttackerPushScale = 'attackerPushScale';
  SIgnorePlayer = 'ignore_player';
  SBurn = 'burn';
  SNoAir = 'no_air';
  SHitArmor = 'snd_hitArmor';
  SBurnSound = 'snd_burn';
  SAirGasp = 'snd_airGasp';
  SDeathSound = 'snd_death';
  SLegsDeath = 'Legs_Death';
  STorsoDeath = 'Torso_Death';

constructor TD3PlayerDamage.Create(const ALinks: TD3PlayerDamageLinks; const ACVars: ID3PlayerDamageCVars);
begin
  inherited Create;
  FLinks := ALinks;
  FCVars := ACVars;
  FPain := TD3ActorPain.Create;
  // the defaults of SysCvar.cpp, used without the cvars
  FArmorProtection := 0.3;
  FDamageScale := 1;
  FLastDamageLocation := -1;
  // idPlayer::idPlayer
  FLastArmorPulse := -10000;
end;

destructor TD3PlayerDamage.Destroy;
begin
  FPain.Free;
  inherited Destroy;
end;

procedure TD3PlayerDamage.SetKeys(const AKeys: TD3PlayerDamageKeys);
begin
  FKeys := AKeys;
end;

function TD3PlayerDamage.PainDebounceTime: Integer;
begin
  Result := FPain.DebounceTime;
end;

procedure TD3PlayerDamage.SaveTo(const ASave: ID3SaveGame);
begin
  FPain.SaveTo(ASave);
  ASave.WriteInt(FKeys.PainDelay);
  ASave.WriteInt(FKeys.PainThreshold);
  ASave.WriteFloat(FKeys.RespawnDelay);
  ASave.WriteFloat(ArmorProtection);
  ASave.WriteFloat(DamageScale);
  ASave.WriteInt(FLastDamageTime);
  ASave.WriteInt(FLastArmorPulse);
  ASave.WriteBool(FNoKnockback);
  ASave.WriteBool(FDead);
  ASave.WriteInt(FMinRespawnTime);
  ASave.WriteInt(FMaxRespawnTime);
  ASave.WriteBool(FForceRespawn);
  ASave.WriteString(FLastDamageDef);
  ASave.WriteVec3(FLastDamageDir);
  ASave.WriteInt(FLastDamageLocation);
end;

procedure TD3PlayerDamage.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FPain.RestoreFrom(ARestore);
  FKeys.PainDelay := ARestore.ReadInt;
  FKeys.PainThreshold := ARestore.ReadInt;
  FKeys.RespawnDelay := ARestore.ReadFloat;
  SetArmorProtection(ARestore.ReadFloat);
  SetDamageScale(ARestore.ReadFloat);
  FLastDamageTime := ARestore.ReadInt;
  FLastArmorPulse := ARestore.ReadInt;
  FNoKnockback := ARestore.ReadBool;
  FDead := ARestore.ReadBool;
  FMinRespawnTime := ARestore.ReadInt;
  FMaxRespawnTime := ARestore.ReadInt;
  FForceRespawn := ARestore.ReadBool;
  FLastDamageDef := ARestore.ReadString;
  FLastDamageDir := ARestore.ReadVec3;
  FLastDamageLocation := ARestore.ReadInt;
end;

function TD3PlayerDamage.ArmorProtection: Single;
begin
  if Assigned(FCVars) then
    Result := FCVars.GetArmorProtection
  else
    Result := FArmorProtection;
end;

procedure TD3PlayerDamage.SetArmorProtection(const AValue: Single);
begin
  if Assigned(FCVars) then
    FCVars.SetArmorProtection(AValue)
  else
    FArmorProtection := AValue;
end;

function TD3PlayerDamage.Knockback: Single;
begin
  if Assigned(FCVars) then
    Result := FCVars.GetKnockback
  else
    Result := 1000;
end;

function TD3PlayerDamage.DamageScale: Single;
begin
  if Assigned(FCVars) then
    Result := FCVars.GetDamageScale
  else
    Result := FDamageScale;
end;

procedure TD3PlayerDamage.SetDamageScale(const AValue: Single);
begin
  if Assigned(FCVars) then
    FCVars.SetDamageScale(AValue)
  else
    FDamageScale := AValue;
end;

function TD3PlayerDamage.UseDynamicProtection: Boolean;
begin
  Result := (not Assigned(FCVars)) or FCVars.GetUseDynamicProtection;
end;

procedure TD3PlayerDamage.StartSound(const AKey: AnsiString; const AChannel: Integer);
begin
  if Assigned(FLinks.StartSound) then
    FLinks.StartSound(AKey, AChannel);
end;

procedure TD3PlayerDamage.SetPainFlag(const AValue: Boolean);
begin
  if Assigned(FLinks.SetPainFlag) then
    FLinks.SetPainFlag(AValue);
end;

procedure TD3PlayerDamage.SetDeadFlag(const AValue: Boolean);
begin
  FDead := AValue;
  if Assigned(FLinks.SetDeadFlag) then
    FLinks.SetDeadFlag(AValue);
end;

procedure TD3PlayerDamage.SetAnimState(const AChannel: Integer; const AName: AnsiString;
  const ABlendFrames: Integer);
begin
  if Assigned(FLinks.SetAnimState) then
    FLinks.SetAnimState(AChannel, AName, ABlendFrames);
end;

procedure TD3PlayerDamage.ApplySpawnSkill;
begin
  if FLinks.Skill() < 2 then
  begin
    if FLinks.GetHealth() < 25 then
      FLinks.SetHealth(25);
    if UseDynamicProtection then
      SetDamageScale(1.0);
  end
  else
  begin
    SetDamageScale(1.0);
    // the original tests the skill again: always the second value here
    if FLinks.Skill() < 2 then
      SetArmorProtection(ARMOR_PROTECTION_EASY)
    else
      SetArmorProtection(ARMOR_PROTECTION_HARD);
    // healthTake of the nightmare skill is not ported
  end;
end;

procedure TD3PlayerDamage.CalcDamagePoints(const AInput: TD3PlayerDamageInput; const ADef: TIdDict; out AHealth,
  AArmor: Integer);
var
  LDamage, LArmorSave: Integer;
  LProduct: Single;
begin
  LDamage := ADef.GetInt(SDamage, SDefaultDamage);
  // GetDamageForLocation: the damage groups of the player are not ported (every scale is one: ceil( damage * 1 ))

  if not AInput.Inflictor.IsWorld then
  begin
    // int *= float: one product, then the truncation (exact in a Double)
    case FLinks.Skill() of
      0:
        begin
          LDamage := Trunc(LDamage * Double(SKILL_EASY_SCALE));
          if LDamage < 1 then
            LDamage := 1;
        end;
      2:
        LDamage := Trunc(LDamage * Double(SKILL_HARD_SCALE));
      3:
        LDamage := Trunc(LDamage * Double(SKILL_NIGHTMARE_SCALE));
    end;
  end;

  LDamage := Trunc(LDamage * Double(AInput.DamageScale));

  // always give half damage if hurting self (single player: selfDamageScale, 1 by default)
  if AInput.Attacker.IsSelf then
    LDamage := Trunc(LDamage * Double(ADef.GetFloat(SSelfDamageScale, '1')));

  // check for completely getting out of the damage (noGod): god mode is not ported, never on

  // inform the attacker that they hit someone
  if Assigned(FLinks.DamageFeedback) then
    FLinks.DamageFeedback(LDamage);

  // save some from armor
  if not ADef.GetBool(SNoArmor) then
  begin
    // ceil( float ): the product is rounded to a float first
    LProduct := LDamage * ArmorProtection;
    LArmorSave := Ceil(LProduct);
    if LArmorSave >= FLinks.GetArmor() then
      LArmorSave := FLinks.GetArmor();

    if LDamage = 0 then
      LArmorSave := 0
    else if LArmorSave >= LDamage then
    begin
      LArmorSave := LDamage - 1;
      LDamage := 1;
    end
    else
      Dec(LDamage, LArmorSave);
  end
  else
    LArmorSave := 0;

  // the team damage is of multiplayer only
  AHealth := LDamage;
  AArmor := LArmorSave;
end;

procedure TD3PlayerDamage.Damage(const AInput: TD3PlayerDamageInput);
var
  LDef: TIdDict;
  LDamage, LArmorSave, LKnockback, LHealth: Integer;
  LAttackerPushScale, LScale: Single;
  LKick, LDamageFrom, LLocalDamageVector: TIdVec3;
  LFactor: Double;
begin
  if (not AInput.TakeDamage) or AInput.Spectating or AInput.InCinematic then
    Exit;

  // don't take damage from monsters during influences (the berserk powerup is not ported)
  if AInput.Attacker.IsAI and AInput.Influenced then
    Exit;

  LDef := FLinks.FindDamageDef(AInput.DamageDefName);
  if not Assigned(LDef) then
  begin
    FLinks.Warning(AnsiString(Format(SUnknownDamageDef, [string(AInput.DamageDefName)])));
    Exit;
  end;

  if LDef.GetBool(SIgnorePlayer) then
    Exit;

  CalcDamagePoints(AInput, LDef, LDamage, LArmorSave);

  // determine knockback
  LKnockback := LDef.GetInt(SKnockbackKey, '20');

  if (LKnockback <> 0) and (not FNoKnockback) and Assigned(FLinks.GetLinearVelocity) then
  begin
    if AInput.Attacker.IsSelf then
      LAttackerPushScale := LDef.GetFloat(SAttackerPushScale, '0')
    else
      LAttackerPushScale := 1.0;

    LKick := AInput.Dir;
    LKick.Normalize;
    // one expression of the FPU, rounded to a float when it is given to the vector
    LFactor := Knockback * LKnockback * Double(LAttackerPushScale) / KNOCKBACK_DIVISOR;
    LKick := LKick * Single(LFactor);
    FLinks.SetLinearVelocity(FLinks.GetLinearVelocity() + LKick);

    // set the timer so that the player can't cancel out the movement immediately
    FLinks.SetKnockBack(EnsureRange(LKnockback * 2, 50, 200));
  end;

  // give feedback on the player view and audibly when armor is helping
  if LArmorSave <> 0 then
  begin
    FLinks.SetArmor(FLinks.GetArmor() - LArmorSave);

    if FLinks.Time() > FLastArmorPulse + 200 then
      StartSound(SHitArmor, D3_SND_CHANNEL_ITEM);
    FLastArmorPulse := FLinks.Time();
  end;

  if LDef.GetBool(SBurn) then
    StartSound(SBurnSound, D3_SND_CHANNEL_BODY3)
  else if LDef.GetBool(SNoAir) then
  begin
    if (LArmorSave = 0) and (FLinks.GetHealth() > 0) then
      StartSound(SAirGasp, D3_SND_CHANNEL_ITEM);
  end;

  // move the world direction vector to local coordinates
  LDamageFrom := AInput.Dir;
  LDamageFrom.Normalize;

  FLinks.ViewAxis().ProjectVector(LDamageFrom, LLocalDamageVector);

  // add to the damage inflicted on a player this frame: the total will be turned into screen blends and view angle
  // kicks at the end of the frame
  if (FLinks.GetHealth() > 0) and Assigned(FLinks.DamageImpulse) then
    FLinks.DamageImpulse(LLocalDamageVector, LDef);

  // do the damage
  if LDamage > 0 then
  begin
    LScale := DamageScale;
    if UseDynamicProtection and (FLinks.Skill() < 2) then
    begin
      if (FLinks.Time() > FLastDamageTime + 500) and (LScale > DYNAMIC_FLOOR) then
      begin
        LScale := LScale - DYNAMIC_STEP;
        SetDamageScale(LScale);
      end;
    end;

    if LScale > 0.0 then
      LDamage := Trunc(LDamage * Double(LScale));

    if LDamage < 1 then
      LDamage := 1;

    LHealth := FLinks.GetHealth() - LDamage;
    FLinks.SetHealth(LHealth);

    if LHealth <= 0 then
    begin
      if LHealth < -999 then
        FLinks.SetHealth(-999);

      // isTelefragged: only the multiplayer gibs read it
      FLastDamageTime := FLinks.Time();
      if Assigned(FLinks.NoteDamage) then
        FLinks.NoteDamage(LDamage, LHealth + LDamage > 0);
      Killed(AInput, LDamage);
    end
    else
    begin
      // force a blink: the player has no blink

      if Assigned(FLinks.NoteDamage) then
        FLinks.NoteDamage(LDamage, False);
      // let the anim script know we took damage
      SetPainFlag(Pain(AInput, LDamage));
      FLastDamageTime := FLinks.Time();
    end;
  end;
  // else: the ragdoll of the player (af.Rest) is not ported

  FLastDamageDef := AInput.DamageDefName;
  FLastDamageDir := LDamageFrom;
  FLastDamageLocation := AInput.Location;
end;

function TD3PlayerDamage.Pain(const AInput: TD3PlayerDamageInput; const ADamage: Integer): Boolean;
var
  LInput: TD3PainInput;
  LSound: AnsiString;
begin
  // idActor::Pain; the figure of the player (af.Rest) is not ported
  LInput := Default(TD3PainInput);
  LInput.Time := FLinks.Time();
  LInput.Health := FLinks.GetHealth();
  LInput.Damage := ADamage;
  LInput.PainDelay := FKeys.PainDelay;
  LInput.PainThreshold := FKeys.PainThreshold;
  // painTime is set by the event setPainTime, that the script of the player does not call
  if Assigned(FLinks.AllowPain) then
    LInput.AllowPain := FLinks.AllowPain();
  LInput.PainTime := 0;
  LInput.DamageGroup := AInput.DamageGroup;
  if Assigned(FLinks.AnimPrefix) then
    LInput.AnimPrefix := FLinks.AnimPrefix();
  LInput.HasAnim := FLinks.HasAnim;
  Result := FPain.Pain(LInput, LSound);
  if LSound <> '' then
    StartSound(LSound, D3_SND_CHANNEL_VOICE);
end;

procedure TD3PlayerDamage.Killed(const AInput: TD3PlayerDamageInput; const ADamage: Integer);
begin
  // stop taking knockback once dead
  FNoKnockback := True;
  if FLinks.GetHealth() < -999 then
    FLinks.SetHealth(-999);

  if FDead then
  begin
    SetPainFlag(True);
    Exit;
  end;

  // the heart rate is not ported; g_testDeath is off
  if Assigned(FLinks.FadeView) then
    FLinks.FadeView(TIdVec4.Create(0.0, 0.0, 0.0, 1.0), D3_DEATH_FADE_TIME);

  SetDeadFlag(True);
  SetAnimState(D3_ANIMCHANNEL_LEGS, SLegsDeath, D3_DEATH_BLEND_FRAMES);
  SetAnimState(D3_ANIMCHANNEL_TORSO, STorsoDeath, D3_DEATH_BLEND_FRAMES);
  if Assigned(FLinks.ClearWaitState) then
    FLinks.ClearWaitState();
  if Assigned(FLinks.ClearAllJoints) then
    FLinks.ClearAllJoints();

  // the ragdoll of the player is not loaded (StartRagdoll is false): don't allow respawn until the death anim is done
  FMinRespawnTime := FLinks.Time() + Round(Single(FKeys.RespawnDelay * SEC2MS_FACTOR));
  FMaxRespawnTime := FMinRespawnTime + D3_MAX_RESPAWN_TIME;

  if Assigned(FLinks.SetDeadMovement) then
    FLinks.SetDeadMovement();
  StartSound(SDeathSound, D3_SND_CHANNEL_VOICE);
  if Assigned(FLinks.StopSound) then
    FLinks.StopSound(D3_SND_CHANNEL_BODY2);

  // fl.takedamage stays true: can still be gibbed

  // the weapon: OwnerDied and DropWeapon are not ported

  LookAtKiller(AInput);

  if Assigned(FLinks.SetContents) then
    FLinks.SetContents(CONTENTS_CORPSE or CONTENTS_MONSTERCLIP);
end;

procedure TD3PlayerDamage.LookAtKiller(const AInput: TD3PlayerDamageInput);
var
  LDir: TIdVec3;
begin
  if not Assigned(FLinks.SetViewAngles) then
    Exit;
  // idPlayer::Damage has made a missing inflictor or attacker the world: the world is a killer too
  if not AInput.Attacker.IsSelf then
    LDir := AInput.Attacker.Origin - AInput.Origin
  else if not AInput.Inflictor.IsSelf then
    LDir := AInput.Inflictor.Origin - AInput.Origin
  else
    LDir := FLinks.ViewAxis().Rows[0];
  FLinks.SetViewAngles(TIdAngles.Create(0, LDir.ToYaw, 0));
end;

procedure TD3PlayerDamage.ThinkProtection;
var
  LScale: Single;
begin
  LScale := DamageScale;
  if UseDynamicProtection and (LScale < 1.0) and (FLinks.Time() - FLastDamageTime > 500) then
  begin
    if LScale < 1.0 then
      LScale := LScale + DYNAMIC_STEP;
    if LScale > 1.0 then
      LScale := 1.0;
    SetDamageScale(LScale);
  end;
end;

function TD3PlayerDamage.EvaluateRespawn(const AAttackHeld: Boolean): Boolean;
begin
  // check for respawning
  if FLinks.GetHealth() <= 0 then
  begin
    if (FLinks.Time() > FMinRespawnTime) and AAttackHeld then
      FForceRespawn := True
    else if FLinks.Time() > FMaxRespawnTime then
      FForceRespawn := True;
  end;
  // in single player, we let the session handle restarting the level or loading a game
  Result := FForceRespawn;
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the ACTORDEF library asks of the game             }
{  Copyright (C) 2004-2023 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.ActorDef.Catalog;

{$I Doom32.inc}

interface

uses
  DelphiDoom.ActorDef.Types,
  DelphiDoom.ActorDef.Intf;

type
  /// <summary>
  ///   The flag words, the numbers of the weapons and ammos, the actors and the state names of
  ///   the engine, as the parser of ACTORDEF asks for them. One class for four small
  ///   interfaces: each user of the library sees only its own
  /// </summary>
  TEngineActorDefCatalog = class(TInterfacedObject, IActorDefFlagCatalog, IActorDefNameCatalog,
    IActorDefActorCatalog, IActorDefStateCatalog)
  private
    FFlagWords: array[TActorDefFlagCategory] of TArray<string>;
    FFlagWordsLoaded: array[TActorDefFlagCategory] of Boolean;
    class function WordsOf(ACategory: TActorDefFlagCategory): TArray<string>; static;
    function BitsToWords(ABits: Integer; ACategory: TActorDefFlagCategory): string;
  public
    /// <summary>
    ///   Returns the names of the bits of the flag word of ACategory (mobj flags, flags2 in Heretic and Hexen, the
    ///   extended flag words, or the MBF21 weapon flags), taken from the lists of deh_main. The array is read the
    ///   first time a category is asked, because the DEH lists exist only after the DEH subsystem started, then
    ///   cached.
    /// </summary>
    function Flags(ACategory: TActorDefFlagCategory): TArray<string>;
    /// <summary>
    ///   Translates a weapon name written in an ACTORDEF into its engine weapon number by calling DEH_WeaponType;
    ///   AName is the token as written by the script.
    /// </summary>
    function WeaponType(const AName: string): Integer;
    /// <summary>
    ///   Translates an ammo name written in an ACTORDEF into the engine ammo number by calling DEH_AmmoType; AName is
    ///   the token as written by the script.
    /// </summary>
    function AmmoType(const AName: string): Integer;
    /// <summary>
    ///   Translates a player class name into its number with DEH_PlayerClass in Hexen; in the other games there are
    ///   no classes and it always answers -1.
    /// </summary>
    function PlayerClass(const AName: string): Integer;
    /// <summary>
    ///   Resolves AName to a render style with R_GetRenderstyleForName and returns the canonical token of that style
    ///   from the renderstyle_tokens table of deh_main.
    /// </summary>
    function RenderStyleToken(const AName: string): string;
    /// <summary>
    ///   Looks AName up among the genders of the obituary library and returns the canonical name of the gender found.
    /// </summary>
    function GenderName(const AName: string): string;
    /// <summary>
    ///   Looks AName up in the table of the actors (mobjinfo) and, when found, returns its index in AIndex and fills
    ///   AActor with a copy of its properties: sounds as numbers, flag bits turned into word lists, radius and height
    ///   in map units, original state numbers shifted by the ACTORDEF original state marker and the matching
    ///   StatesDefined bits. The friction is reset to the default 0.90625 and ReplacesId to -1. Returns False when
    ///   the name is unknown.
    /// </summary>
    function Find(const AName: string; out AIndex: Integer; out AActor: TActorDefActor): Boolean;
    /// <summary>
    ///   Returns the name of the actor at AIndex in the mobjinfo table, via Info_GetMobjName.
    /// </summary>
    function NameOf(AIndex: Integer): string;
    /// <summary>
    ///   Registers AOtherName as another name for the actor known as AName through Info_AddMobjNameAlias; returns
    ///   False when neither name is known.
    /// </summary>
    function AddAlias(const AName, AOtherName: string): Boolean;
    /// <summary>
    ///   Returns the index of the state name AToken in the global statenames list of sc_states, as the script parser
    ///   needs it to resolve state labels.
    /// </summary>
    function IndexOfToken(const AToken: string): Integer;
    /// <summary>
    ///   Appends the state name AEntry to the global statenames list of sc_states, so that states defined by a script
    ///   can be referred to by name.
    /// </summary>
    procedure Add(const AEntry: string);
  end;

implementation

uses
  d_delphi,
  deh_base,
  deh_main,
  info,
  info_h,
  info_common,
  DelphiDoom.Obituary.Genders,
  r_renderstyle,
  sc_states;

{ TEngineActorDefCatalog }

class function TEngineActorDefCatalog.WordsOf(ACategory: TActorDefFlagCategory): TArray<string>;
var
  LList: TDTextList;
  LIndex: Integer;
begin
  LList := nil;
  case ACategory of
    TActorDefFlagCategory.Flags:
      LList := TDehMainRoutines.mobj_flags;
{$IFDEF HERETIC_OR_HEXEN}
    TActorDefFlagCategory.Flags2:
      LList := TDehMainRoutines.mobj_flags2;
{$ENDIF}
    TActorDefFlagCategory.FlagsEx:
      LList := TDehMainRoutines.mobj_flags_ex;
    TActorDefFlagCategory.Flags2Ex:
      LList := TDehMainRoutines.mobj_flags2_ex;
    TActorDefFlagCategory.Flags3Ex:
      LList := TDehMainRoutines.mobj_flags3_ex;
    TActorDefFlagCategory.Flags4Ex:
      LList := TDehMainRoutines.mobj_flags4_ex;
    TActorDefFlagCategory.Flags5Ex:
      LList := TDehMainRoutines.mobj_flags5_ex;
    TActorDefFlagCategory.Flags6Ex:
      LList := TDehMainRoutines.mobj_flags6_ex;
    TActorDefFlagCategory.Weapon:
      LList := TDehMainRoutines.weapon_flags_mbf21;
  end;
  if not Assigned(LList) then
    Exit(nil);
  SetLength(Result, LList.Count);
  for LIndex := 0 to LList.Count - 1 do
    Result[LIndex] := LList[LIndex];
end;

function TEngineActorDefCatalog.Flags(ACategory: TActorDefFlagCategory): TArray<string>;
begin
  // the lists exist after the DEH subsystem started: they are read the first time they are asked
  if not FFlagWordsLoaded[ACategory] then
  begin
    FFlagWords[ACategory] := WordsOf(ACategory);
    FFlagWordsLoaded[ACategory] := True;
  end;
  Result := FFlagWords[ACategory];
end;

function TEngineActorDefCatalog.BitsToWords(ABits: Integer; ACategory: TActorDefFlagCategory): string;
var
  LWords: TArray<string>;
  LPosition: Integer;
begin
  Result := '';
  LWords := Flags(ACategory);
  for LPosition := 0 to 31 do
    if (ABits and (1 shl LPosition) <> 0) and (LPosition < Length(LWords)) then
      Result := Result + LWords[LPosition] + ' ';
end;

function TEngineActorDefCatalog.WeaponType(const AName: string): Integer;
begin
  Result := TDehBaseRoutines.DEH_WeaponType(AName);
end;

function TEngineActorDefCatalog.AmmoType(const AName: string): Integer;
begin
  Result := TDehBaseRoutines.DEH_AmmoType(AName);
end;

function TEngineActorDefCatalog.PlayerClass(const AName: string): Integer;
begin
{$IFDEF HEXEN}
  Result := TDehBaseRoutines.DEH_PlayerClass(AName);
{$ELSE}
  Result := -1;
{$ENDIF}
end;

function TEngineActorDefCatalog.RenderStyleToken(const AName: string): string;
begin
  Result := TDehMainRoutines.renderstyle_tokens[Ord(TRendererRenderStyles.R_GetRenderstyleForName(AName))];
end;

function TEngineActorDefCatalog.GenderName(const AName: string): string;
begin
  Result := TObituaryGenders.NameOf(TObituaryGenders.FindByName(AName));
end;

function TEngineActorDefCatalog.Find(const AName: string; out AIndex: Integer;
  out AActor: TActorDefActor): Boolean;
var
  LInfo: Pmobjinfo_t;

  function Marked(AState: Integer): Integer;
  begin
    Result := ACTORDEF_ORIGINAL_STATE_MARKER + AState;
  end;

  procedure MarkDefined(AState: Integer; ABit: Cardinal);
  begin
    if Marked(AState) > ACTORDEF_ORIGINAL_STATE_MARKER then
      AActor.StatesDefined := AActor.StatesDefined or ABit;
  end;

begin
  AIndex := TInfoCommonRoutines.Info_GetMobjNumForName(AName);
  Result := (AIndex >= 0) and (AIndex < TInfoRoutines.nummobjtypes);
  if not Result then
    Exit;
  LInfo := @TInfoRoutines.mobjinfo[AIndex];
  AActor := Default(TActorDefActor);
  AActor.Name := TInfoCommonRoutines.Info_GetMobjName(AIndex);
  AActor.DoomedNum := LInfo.doomednum;
  AActor.SpawnHealth := LInfo.spawnhealth;
  AActor.SeeSound := TDelphiRoutines.itoa(LInfo.seesound);
  AActor.ReactionTime := LInfo.reactiontime;
  AActor.AttackSound := TDelphiRoutines.itoa(LInfo.attacksound);
  AActor.PainChance := LInfo.painchance;
  AActor.PainSound := TDelphiRoutines.itoa(LInfo.painsound);
  AActor.DeathSound := TDelphiRoutines.itoa(LInfo.deathsound);
  AActor.Speed := LInfo.speed;
  AActor.Radius := LInfo.radius div ACTORDEF_FRACUNIT;
  AActor.Height := LInfo.height div ACTORDEF_FRACUNIT;
  AActor.Mass := LInfo.mass;
  AActor.Damage := LInfo.damage;
  AActor.ActiveSound := TDelphiRoutines.itoa(LInfo.activesound);
  AActor.Flags := BitsToWords(LInfo.flags, TActorDefFlagCategory.Flags);
{$IFDEF HERETIC_OR_HEXEN}
  AActor.Flags2 := BitsToWords(LInfo.flags2, TActorDefFlagCategory.Flags2);
{$ENDIF}
  AActor.FlagsEx := BitsToWords(LInfo.flags_ex, TActorDefFlagCategory.FlagsEx);
  AActor.Flags2Ex := BitsToWords(LInfo.flags2_ex, TActorDefFlagCategory.Flags2Ex);
  AActor.Flags3Ex := BitsToWords(LInfo.flags3_ex, TActorDefFlagCategory.Flags3Ex);
  AActor.Flags4Ex := BitsToWords(LInfo.flags4_ex, TActorDefFlagCategory.Flags4Ex);
  AActor.Flags5Ex := BitsToWords(LInfo.flags5_ex, TActorDefFlagCategory.Flags5Ex);
  AActor.Flags6Ex := BitsToWords(LInfo.flags6_ex, TActorDefFlagCategory.Flags6Ex);
  AActor.CustomSound1 := TDelphiRoutines.itoa(LInfo.customsound1);
  AActor.CustomSound2 := TDelphiRoutines.itoa(LInfo.customsound2);
  AActor.CustomSound3 := TDelphiRoutines.itoa(LInfo.customsound3);
  AActor.DropItem := TDelphiRoutines.itoa(LInfo.dropitem);
  AActor.MissileType := TDelphiRoutines.itoa(LInfo.missiletype);
  AActor.ExplosionDamage := LInfo.explosiondamage;
  AActor.ExplosionRadius := LInfo.explosionradius;
  AActor.MeleeDamage := LInfo.meleedamage;
  AActor.MeleeSound := TDelphiRoutines.itoa(LInfo.meleesound);
  AActor.RenderStyle := TDelphiRoutines.itoa(Ord(LInfo.renderstyle));
  AActor.Alpha := LInfo.alpha;
  AActor.MissileHeight := LInfo.missileheight;
  AActor.MeleeThreshold := LInfo.meleethreshold;
  AActor.VSpeed := LInfo.vspeed / ACTORDEF_FRACUNIT;
  AActor.PushFactor := LInfo.pushfactor / ACTORDEF_FRACUNIT;
  // the friction is not inherited: the parser starts every actor with the original one
  AActor.Friction := 0.90625;
  AActor.Scale := LInfo.scale / ACTORDEF_FRACUNIT;
  AActor.Gravity := LInfo.gravity / ACTORDEF_FRACUNIT;
  AActor.MinMissileChance := LInfo.minmissilechance;
  AActor.FloatSpeed := LInfo.floatspeed;
  AActor.NormalSpeed := LInfo.normalspeed;
  AActor.FastSpeed := LInfo.fastspeed;
  AActor.Obituary := string(LInfo.obituary);
  AActor.HitObituary := string(LInfo.hitobituary);
  AActor.Gender := TDelphiRoutines.itoa(Ord(LInfo.gender));
  AActor.MeleeRange := LInfo.meleerange;
  AActor.MaxStepHeight := LInfo.maxstepheight;
  AActor.MaxDropoffHeight := LInfo.maxdropoffheight;
  AActor.GibHealth := LInfo.gibhealth;
  AActor.MaxTargetRange := LInfo.maxtargetrange;
  AActor.WeaveIndexXY := LInfo.WeaveIndexXY;
  AActor.WeaveIndexZ := LInfo.WeaveIndexZ;
  AActor.SpriteDX := LInfo.spriteDX;
  AActor.SpriteDY := LInfo.spriteDY;
  AActor.RipSound := TDelphiRoutines.itoa(LInfo.ripsound);
  AActor.BloodColor := TDelphiRoutines.itoa(LInfo.bloodcolor);
  AActor.Translation := string(LInfo.translationname);

  AActor.SpawnState := Marked(LInfo.spawnstate);
  AActor.SeeState := Marked(LInfo.seestate);
  AActor.PainState := Marked(LInfo.painstate);
  AActor.MeleeState := Marked(LInfo.meleestate);
  AActor.MissileState := Marked(LInfo.missilestate);
  AActor.DeathState := Marked(LInfo.deathstate);
  AActor.XDeathState := Marked(LInfo.xdeathstate);
  AActor.RaiseState := Marked(LInfo.raisestate);
  AActor.HealState := Marked(LInfo.healstate);
  AActor.CrashState := Marked(LInfo.crashstate);
  AActor.CrushState := Marked(LInfo.crushstate);
  AActor.InteractState := Marked(LInfo.interactstate);
  AActor.ReplacesId := -1;
  MarkDefined(LInfo.spawnstate, ACTORDEF_ST_SPAWN);
  MarkDefined(LInfo.seestate, ACTORDEF_ST_SEE);
  MarkDefined(LInfo.meleestate, ACTORDEF_ST_MELEE);
  MarkDefined(LInfo.missilestate, ACTORDEF_ST_MISSILE);
  MarkDefined(LInfo.painstate, ACTORDEF_ST_PAIN);
  MarkDefined(LInfo.deathstate, ACTORDEF_ST_DEATH);
  MarkDefined(LInfo.xdeathstate, ACTORDEF_ST_XDEATH);
  MarkDefined(LInfo.raisestate, ACTORDEF_ST_RAISE);
  MarkDefined(LInfo.healstate, ACTORDEF_ST_HEAL);
  MarkDefined(LInfo.crashstate, ACTORDEF_ST_CRASH);
  MarkDefined(LInfo.crushstate, ACTORDEF_ST_CRUSH);
  MarkDefined(LInfo.interactstate, ACTORDEF_ST_INTERACT);
end;

function TEngineActorDefCatalog.NameOf(AIndex: Integer): string;
begin
  Result := TInfoCommonRoutines.Info_GetMobjName(AIndex);
end;

function TEngineActorDefCatalog.AddAlias(const AName, AOtherName: string): Boolean;
begin
  Result := TInfoCommonRoutines.Info_AddMobjNameAlias(AName, AOtherName);
end;

function TEngineActorDefCatalog.IndexOfToken(const AToken: string): Integer;
begin
  Result := TStateNamesRoutines.statenames.IndexOfToken(AToken);
end;

procedure TEngineActorDefCatalog.Add(const AEntry: string);
begin
  TStateNamesRoutines.statenames.Add(AEntry);
end;

end.

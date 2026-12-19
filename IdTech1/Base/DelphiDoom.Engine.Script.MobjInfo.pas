{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - mobjinfo for the functions of scripts                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Script.MobjInfo;

interface

uses
  DelphiDoom.ScriptHost.MobjInfo.Intf,
  DelphiDoom.ScriptHost.ScriptMobjInfoSource.Intf;

type
  /// <summary>
  ///   mobjinfo[] for the scripts. The only class that reads it for the mobjinfo functions (they
  ///   were in psi_game.pas); the library checks the number of the type, so here nothing is
  ///   checked
  /// </summary>
  TEngineScriptMobjInfo = class(TInterfacedObject, IScriptMobjInfoSource)
  public
    /// <summary>
    ///   Returns the number of mobj types currently defined in the engine (nummobjtypes).
    /// </summary>
    function Count: Integer;
    /// <summary>
    ///   Returns the numeric field AField of mobjinfo[AType], such as state numbers, speed, radius or health; render
    ///   style and gender are returned as ordinals and unknown fields give 0. The type index is not checked here.
    /// </summary>
    function Number(const AType: Integer; const AField: TScriptMobjInfoField): Integer;
    /// <summary>
    ///   Returns the text field AField of mobjinfo[AType]: the name, obituaries, or the lump name of a sound from its
    ///   number; unknown fields give an empty string. The type index is not checked here.
    /// </summary>
    function Text(const AType: Integer; const AField: TScriptMobjInfoField): string;
    /// <summary>
    ///   Returns whether flag AFlag is set on mobj type AType, through PS_GetMobjInfoFlag of the script game imports.
    /// </summary>
    function Flag(const AType: Integer; const AFlag: Integer): Boolean;
    /// <summary>
    ///   Returns the mobj type that has the editor (DoomEd) number ANumber, via Info_GetMobjNumForDoomNum.
    /// </summary>
    function TypeFromEditorNumber(const ANumber: Integer): Integer;
  end;

implementation

uses
  info_common,
  info,
  psi_game,
  sounds;

{ TEngineScriptMobjInfo }

function TEngineScriptMobjInfo.Count: Integer;
begin
  Result := TInfoRoutines.nummobjtypes;
end;

function TEngineScriptMobjInfo.Number(const AType: Integer; const AField: TScriptMobjInfoField): Integer;
begin
  case AField of
    mifInheritsFrom: Result := TInfoRoutines.mobjinfo[AType].inheritsfrom;
    mifDoomEdNum: Result := TInfoRoutines.mobjinfo[AType].doomednum;
    mifSpawnState: Result := TInfoRoutines.mobjinfo[AType].spawnstate;
    mifSpawnHealth: Result := TInfoRoutines.mobjinfo[AType].spawnhealth;
    mifSeeState: Result := TInfoRoutines.mobjinfo[AType].seestate;
    mifReactionTime: Result := TInfoRoutines.mobjinfo[AType].reactiontime;
    mifPainState: Result := TInfoRoutines.mobjinfo[AType].painstate;
    mifPainChance: Result := TInfoRoutines.mobjinfo[AType].painchance;
    mifMeleeState: Result := TInfoRoutines.mobjinfo[AType].meleestate;
    mifMissileState: Result := TInfoRoutines.mobjinfo[AType].missilestate;
    mifDeathState: Result := TInfoRoutines.mobjinfo[AType].deathstate;
    mifXdeathState: Result := TInfoRoutines.mobjinfo[AType].xdeathstate;
    mifSpeed: Result := TInfoRoutines.mobjinfo[AType].speed;
    mifVSpeed: Result := TInfoRoutines.mobjinfo[AType].vspeed;
    mifMinMissileChance: Result := TInfoRoutines.mobjinfo[AType].minmissilechance;
    mifPushFactor: Result := TInfoRoutines.mobjinfo[AType].pushfactor;
    mifScale: Result := TInfoRoutines.mobjinfo[AType].scale;
    mifGravity: Result := TInfoRoutines.mobjinfo[AType].gravity;
    mifRadius: Result := TInfoRoutines.mobjinfo[AType].radius;
    mifHeight: Result := TInfoRoutines.mobjinfo[AType].height;
    mifMass: Result := TInfoRoutines.mobjinfo[AType].mass;
    mifDamage: Result := TInfoRoutines.mobjinfo[AType].damage;
    mifRaiseState: Result := TInfoRoutines.mobjinfo[AType].raisestate;
    mifDropItem: Result := TInfoRoutines.mobjinfo[AType].dropitem;
    mifMissiletype: Result := TInfoRoutines.mobjinfo[AType].missiletype;
    mifExplosionDamage: Result := TInfoRoutines.mobjinfo[AType].explosiondamage;
    mifExplosionRadius: Result := TInfoRoutines.mobjinfo[AType].explosionradius;
    mifMeleeDamage: Result := TInfoRoutines.mobjinfo[AType].meleedamage;
    mifRenderStyle: Result := Ord(TInfoRoutines.mobjinfo[AType].renderstyle);
    mifAlpha: Result := TInfoRoutines.mobjinfo[AType].alpha;
    mifHealState: Result := TInfoRoutines.mobjinfo[AType].healstate;
    mifCrashState: Result := TInfoRoutines.mobjinfo[AType].crashstate;
    mifCrushState: Result := TInfoRoutines.mobjinfo[AType].crushstate;
    mifFloatSpeed: Result := TInfoRoutines.mobjinfo[AType].floatspeed;
    mifNormalSpeed: Result := TInfoRoutines.mobjinfo[AType].normalspeed;
    mifFastSpeed: Result := TInfoRoutines.mobjinfo[AType].fastspeed;
    mifGender: Result := Ord(TInfoRoutines.mobjinfo[AType].gender);
    mifMeleeRange: Result := TInfoRoutines.mobjinfo[AType].meleerange;
    mifMaxStepHeight: Result := TInfoRoutines.mobjinfo[AType].maxstepheight;
    mifMaxDropOffHeight: Result := TInfoRoutines.mobjinfo[AType].maxdropoffheight;
    mifGibHealth: Result := TInfoRoutines.mobjinfo[AType].gibhealth;
    mifMaxTargetRange: Result := TInfoRoutines.mobjinfo[AType].maxtargetrange;
    mifWeaveIndexXY: Result := TInfoRoutines.mobjinfo[AType].WeaveIndexXY;
    mifWeaveIndexZ: Result := TInfoRoutines.mobjinfo[AType].WeaveIndexZ;
    mifFriction: Result := TInfoRoutines.mobjinfo[AType].friction;
    mifSpriteDX: Result := TInfoRoutines.mobjinfo[AType].spriteDX;
    mifSpriteDY: Result := TInfoRoutines.mobjinfo[AType].spriteDY;
    mifInteractState: Result := TInfoRoutines.mobjinfo[AType].interactstate;
    mifInfightingGroup: Result := TInfoRoutines.mobjinfo[AType].infighting_group;
    mifProjectileGroup: Result := TInfoRoutines.mobjinfo[AType].projectile_group;
    mifSplashGroup: Result := TInfoRoutines.mobjinfo[AType].splash_group;
    mifMissileHeight: Result := TInfoRoutines.mobjinfo[AType].missileheight;
    mifMeleeThreshold: Result := TInfoRoutines.mobjinfo[AType].meleethreshold;
  else
    Result := 0;
  end;
end;

function TEngineScriptMobjInfo.Text(const AType: Integer; const AField: TScriptMobjInfoField): string;
begin
  case AField of
    mifName: Result := string(TInfoRoutines.mobjinfo[AType].name);
    mifSeeSound: Result := TSoundsRoutines.S_GetSoundNameForNum(TInfoRoutines.mobjinfo[AType].seesound);
    mifAttackSound: Result := TSoundsRoutines.S_GetSoundNameForNum(TInfoRoutines.mobjinfo[AType].attacksound);
    mifPainSound: Result := TSoundsRoutines.S_GetSoundNameForNum(TInfoRoutines.mobjinfo[AType].painsound);
    mifDeathSound: Result := TSoundsRoutines.S_GetSoundNameForNum(TInfoRoutines.mobjinfo[AType].deathsound);
    mifActiveSound: Result := TSoundsRoutines.S_GetSoundNameForNum(TInfoRoutines.mobjinfo[AType].activesound);
    mifCustomSound1: Result := TSoundsRoutines.S_GetSoundNameForNum(TInfoRoutines.mobjinfo[AType].customsound1);
    mifCustomSound2: Result := TSoundsRoutines.S_GetSoundNameForNum(TInfoRoutines.mobjinfo[AType].customsound2);
    mifCustomSound3: Result := TSoundsRoutines.S_GetSoundNameForNum(TInfoRoutines.mobjinfo[AType].customsound3);
    mifMeleeSound: Result := TSoundsRoutines.S_GetSoundNameForNum(TInfoRoutines.mobjinfo[AType].meleesound);
    mifObituary: Result := string(TInfoRoutines.mobjinfo[AType].obituary);
    mifHitObituary: Result := string(TInfoRoutines.mobjinfo[AType].hitobituary);
    mifRipSound: Result := TSoundsRoutines.S_GetSoundNameForNum(TInfoRoutines.mobjinfo[AType].ripsound);
  else
    Result := '';
  end;
end;

function TEngineScriptMobjInfo.Flag(const AType: Integer; const AFlag: Integer): Boolean;
begin
  Result := TScriptGameImports.PS_GetMobjInfoFlag(AType, AFlag);
end;

function TEngineScriptMobjInfo.TypeFromEditorNumber(const ANumber: Integer): Integer;
begin
  Result := TInfoCommonRoutines.Info_GetMobjNumForDoomNum(ANumber);
end;

end.
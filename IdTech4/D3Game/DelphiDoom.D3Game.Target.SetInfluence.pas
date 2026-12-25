{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_SetInfluence                     }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp                     }
{  (idTarget_SetInfluence: Spawn, Save, Restore, Event_Flash,                  }
{  Event_ClearFlash, Event_GatherEntities, Event_Activate, Think,              }
{  Event_RestoreInfluence). Not ported: the guis of the entities and the       }
{  global material.                                                            }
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
unit DelphiDoom.D3Game.Target.SetInfluence;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.MathCore.Float.Interpolate, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Target, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>The four events idTarget_SetInfluence posts to itself</summary>
  TD3SetInfluenceEvents = record
    /// <summary>&lt;RestoreInfluece&gt;</summary>
    RestoreInfluence: TDoomScriptEventDef;
    /// <summary>&lt;GatherEntities&gt;</summary>
    GatherEntities: TDoomScriptEventDef;
    /// <summary>&lt;Flash&gt; (fd)</summary>
    Flash: TDoomScriptEventDef;
    /// <summary>&lt;ClearFlash&gt; (f)</summary>
    ClearFlash: TDoomScriptEventDef;
    /// <summary>The four, defined in the registry (an existing definition is the same one)</summary>
    class function Define(const ARegistry: TDoomScriptEventRegistry): TD3SetInfluenceEvents; static;
  end;

  /// <summary>
  ///   idTarget_SetInfluence (<c>target_setinfluence</c>): a phantasm. At the spawn it gathers the lights with
  ///   <c>color_demonic</c>, the sounds with <c>snd_demonic</c> and the static entities with <c>color_demonic</c>
  ///   within <c>radius</c> (or among its targets); <c>activate</c> (after <c>delay</c>) gives them their demonic
  ///   look, puts the player under the influence of <c>influenceLevel</c> (the view, the field of view that goes to
  ///   <c>fov</c> in <c>fovTime</c>, the angle) and restores everything after <c>time</c> seconds (or at the next
  ///   <c>activate</c> with <c>triggerActivate</c>).
  /// </summary>
  // stile-ok: S05 il record degli eventi e' della sola classe
  TD3TargetSetInfluence = class(TD3Target)
  strict private
    FEvents: TD3SetInfluenceEvents;
    FLightList: TList<Integer>;
    FGuiList: TList<Integer>;
    FSoundList: TList<Integer>;
    FGenericList: TList<Integer>;
    FFlashIn: Single;
    FFlashOut: Single;
    FDelay: Single;
    FFlashInSound: AnsiString;
    FFlashOutSound: AnsiString;
    FSwitchToCamera: TD3EntityPtr;
    FFovSetting: TIdInterpolate<Single>;
    FSoundFaded: Boolean;
    FRestoreOnTrigger: Boolean;
    function LocalPlayer: TD3Entity;
    procedure EventFlash(const AFlash: Single; const AOut: Integer);
    procedure EventClearFlash(const AFlash: Single);
    procedure FadeWorldSounds(const ATo, AOverSeconds: Single);
    class function FlashTime(const AFlash: Single): Integer; static;
    procedure EventGatherEntities;
    procedure EventActivate(const AActivator: TD3Entity);
    procedure EventRestoreInfluence;
    procedure GatherFrom(const AEntity: TD3Entity; const ALights, ASounds: Boolean);
    class procedure WriteList(const ASave: ID3SaveGame; const AList: TList<Integer>); static;
    class procedure ReadList(const ARestore: ID3RestoreGame; const AList: TList<Integer>); static;
  public
    /// <summary>The target of a game; <c>AEvents</c> are the events it posts to itself</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const AEvents: TD3SetInfluenceEvents);
    /// <summary>Frees the lists and the interpolation</summary>
    destructor Destroy; override;
    /// <summary>idTarget_SetInfluence::Spawn: the gathering is posted, the keys are read, always cinematic</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   idTarget_SetInfluence::Save: the four lists, the flashes, delay, the sounds of the flashes, the camera, the
    ///   interpolation of the field of view, soundFaded, restoreOnTrigger
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idTarget_SetInfluence::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>The <c>EVENT</c> lines: activate and the four events of the class</summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEntityEvents: TD3EntityEvents;
      const AEvents: TD3SetInfluenceEvents); static;
    /// <summary>
    ///   Declares <c>idTarget_SetInfluence</c> (superclass <c>idTarget</c>, declared before) with its events; call it
    ///   before <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEntityEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal); static;
    /// <summary>idTarget_SetInfluence::Think: the field of view of the player follows the interpolation</summary>
    procedure Think; override;
    /// <summary>lightList (entity numbers)</summary>
    property LightList: TList<Integer> read FLightList;
    /// <summary>soundList (entity numbers)</summary>
    property SoundList: TList<Integer> read FSoundList;
    /// <summary>genericList (entity numbers)</summary>
    property GenericList: TList<Integer> read FGenericList;
    /// <summary>restoreOnTrigger: the next activate restores (triggerActivate)</summary>
    property RestoreOnTrigger: Boolean read FRestoreOnTrigger;
    /// <summary>delay: the seconds before the first activate acts (0 after it)</summary>
    property Delay: Single read FDelay;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.MathCore.Float.Curve.Arithmetic.Scalar, DelphiDoom.Geometry.Bounds, DelphiDoom.DoomScript.Types,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.D3Game.Light, DelphiDoom.D3Game.Sound, DelphiDoom.D3Game.StaticEntity, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.PlayerInfluence, DelphiDoom.D3Sound.Intf;

const
  SSetInfluenceClass = 'idTarget_SetInfluence';
  STargetClass = 'idTarget';
  SDefaultFadeTime = '0.25';
  SDefaultLightTexture = 'lights/squarelight1';
  // SND_CHANNEL_DEMONIC and SND_CHANNEL_VOICE of Game.h
  D3_SND_CHANNEL_DEMONIC = 10;
  SEC_TO_MS: Single = 1000.0;
  // the camera is activated just after the flash
  CAMERA_AFTER_FLASH: Single = 0.05;
  // the world sounds go down by 40 dB under the influence
  D3_WORLD_SOUNDS_FADE_DB: Single = -40.0;

class function TD3SetInfluenceEvents.Define(const ARegistry: TDoomScriptEventRegistry): TD3SetInfluenceEvents;
begin
  Result.RestoreInfluence := ARegistry.Define('<RestoreInfluece>');
  Result.GatherEntities := ARegistry.Define('<GatherEntities>');
  Result.Flash := ARegistry.Define('<Flash>', 'fd');
  Result.ClearFlash := ARegistry.Define('<ClearFlash>', 'f');
end;

constructor TD3TargetSetInfluence.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const AEvents: TD3SetInfluenceEvents);
begin
  inherited Create(AWorld, AEventCanceller);
  FEvents := AEvents;
  FLightList := TList<Integer>.Create;
  FGuiList := TList<Integer>.Create;
  FSoundList := TList<Integer>.Create;
  FGenericList := TList<Integer>.Create;
  FFovSetting := TIdInterpolate<Single>.Create(TIdCurveScalarArithmetic.Create);
end;

destructor TD3TargetSetInfluence.Destroy;
begin
  FFovSetting.Free;
  FGenericList.Free;
  FSoundList.Free;
  FGuiList.Free;
  FLightList.Free;
  inherited Destroy;
end;

class procedure TD3TargetSetInfluence.Declare(const AClasses: TD3ClassSystem; const AEntityEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LEvents: TD3SetInfluenceEvents;
begin
  LGame := AGame;
  LEvents := TD3SetInfluenceEvents.Define(ARegistry);
  DeclareEvents(AClasses.Declare(SSetInfluenceClass, STargetClass,
    function: TD3Class
    begin
      Result := TD3TargetSetInfluence.Create(LGame, LGame, LEvents);
    end, TD3TargetSetInfluence.SpawnClass), AEntityEvents, LEvents);
end;

class procedure TD3TargetSetInfluence.DeclareEvents(const AType: TD3TypeInfo; const AEntityEvents: TD3EntityEvents;
  const AEvents: TD3SetInfluenceEvents);
begin
  AType.AddEvent(AEntityEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetSetInfluence(ATarget).EventActivate(TD3TargetSetInfluence(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(AEvents.RestoreInfluence,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetSetInfluence(ATarget).EventRestoreInfluence;
    end);
  AType.AddEvent(AEvents.GatherEntities,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetSetInfluence(ATarget).EventGatherEntities;
    end);
  AType.AddEvent(AEvents.Flash,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetSetInfluence(ATarget).EventFlash(AArgs[0].FloatValue, AArgs[1].IntValue);
    end);
  AType.AddEvent(AEvents.ClearFlash,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetSetInfluence(ATarget).EventClearFlash(AArgs[0].FloatValue);
    end);
end;

class procedure TD3TargetSetInfluence.SpawnClass(const AInstance: TD3Class);
var
  LSelf: TD3TargetSetInfluence;
begin
  LSelf := TD3TargetSetInfluence(AInstance);
  LSelf.PostEventMS(LSelf.FEvents.GatherEntities, 0);
  LSelf.FFlashIn := LSelf.SpawnArgs.GetFloat('flashIn', '0');
  LSelf.FFlashOut := LSelf.SpawnArgs.GetFloat('flashOut', '0');
  LSelf.FFlashInSound := LSelf.SpawnArgs.GetString('snd_flashin');
  LSelf.FFlashOutSound := LSelf.SpawnArgs.GetString('snd_flashout');
  LSelf.FDelay := LSelf.SpawnArgs.GetFloat('delay');
  LSelf.FSoundFaded := False;
  LSelf.FRestoreOnTrigger := False;
  // always allow during cinematics
  LSelf.MakeCinematic;
end;

class procedure TD3TargetSetInfluence.WriteList(const ASave: ID3SaveGame; const AList: TList<Integer>);
var
  LValue: Integer;
begin
  ASave.WriteInt(AList.Count);
  for LValue in AList do
    ASave.WriteInt(LValue);
end;

class procedure TD3TargetSetInfluence.ReadList(const ARestore: ID3RestoreGame; const AList: TList<Integer>);
var
  LCount: Integer;
  LIndex: Integer;
begin
  AList.Clear;
  LCount := ARestore.ReadInt;
  if (LCount < 0) or (LCount > D3_MAX_GENTITIES) then
    ARestore.Error(AnsiString(Format('idTarget_SetInfluence::Restore: invalid count (%d)', [LCount])));
  for LIndex := 1 to LCount do
    AList.Add(ARestore.ReadInt);
end;

class procedure TD3TargetSetInfluence.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LSelf: TD3TargetSetInfluence;
begin
  LSelf := TD3TargetSetInfluence(AInstance);
  WriteList(ASave, LSelf.FLightList);
  WriteList(ASave, LSelf.FGuiList);
  WriteList(ASave, LSelf.FSoundList);
  WriteList(ASave, LSelf.FGenericList);
  ASave.WriteFloat(LSelf.FFlashIn);
  ASave.WriteFloat(LSelf.FFlashOut);
  ASave.WriteFloat(LSelf.FDelay);
  ASave.WriteString(LSelf.FFlashInSound);
  ASave.WriteString(LSelf.FFlashOutSound);
  ASave.WriteInt(LSelf.FSwitchToCamera.Value);
  ASave.WriteFloat(LSelf.FFovSetting.GetStartTime);
  ASave.WriteFloat(LSelf.FFovSetting.GetDuration);
  ASave.WriteFloat(LSelf.FFovSetting.GetStartValue);
  ASave.WriteFloat(LSelf.FFovSetting.GetEndValue);
  ASave.WriteBool(LSelf.FSoundFaded);
  ASave.WriteBool(LSelf.FRestoreOnTrigger);
end;

class procedure TD3TargetSetInfluence.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LSelf: TD3TargetSetInfluence;
begin
  LSelf := TD3TargetSetInfluence(AInstance);
  ReadList(ARestore, LSelf.FLightList);
  ReadList(ARestore, LSelf.FGuiList);
  ReadList(ARestore, LSelf.FSoundList);
  ReadList(ARestore, LSelf.FGenericList);
  LSelf.FFlashIn := ARestore.ReadFloat;
  LSelf.FFlashOut := ARestore.ReadFloat;
  LSelf.FDelay := ARestore.ReadFloat;
  LSelf.FFlashInSound := ARestore.ReadString;
  LSelf.FFlashOutSound := ARestore.ReadString;
  LSelf.FSwitchToCamera := TD3EntityPtr.FromValue(ARestore.ReadInt);
  LSelf.FFovSetting.SetStartTime(ARestore.ReadFloat);
  LSelf.FFovSetting.SetDuration(ARestore.ReadFloat);
  LSelf.FFovSetting.SetStartValue(ARestore.ReadFloat);
  LSelf.FFovSetting.SetEndValue(ARestore.ReadFloat);
  LSelf.FSoundFaded := ARestore.ReadBool;
  LSelf.FRestoreOnTrigger := ARestore.ReadBool;
end;

function TD3TargetSetInfluence.LocalPlayer: TD3Entity;
begin
  Result := nil;
  if Assigned(Game) and (Game.GetLocalPlayer is TD3Player) then
    Result := Game.GetLocalPlayer;
end;

class function TD3TargetSetInfluence.FlashTime(const AFlash: Single): Integer;
begin
  // Fade( color, int time ) of a float in seconds: the conversion of the original truncates the seconds, so a flash
  // under one second is a fade at once
  Result := Trunc(AFlash);
end;

procedure TD3TargetSetInfluence.FadeWorldSounds(const ATo, AOverSeconds: Single);
var
  LSoundWorld: ID3SoundWorld;
begin
  // gameSoundWorld->FadeSoundClasses( 0, to, over ): nothing in a game without sound
  if not Assigned(Game) then
    Exit;
  LSoundWorld := Game.GetSoundWorld;
  if Assigned(LSoundWorld) then
    LSoundWorld.FadeSoundClasses(0, ATo, AOverSeconds);
end;

procedure TD3TargetSetInfluence.EventClearFlash(const AFlash: Single);
var
  LPlayer: TD3Entity;
begin
  LPlayer := LocalPlayer;
  if Assigned(LPlayer) then
    TD3Player(LPlayer).FadeView(TIdVec4.Create(0.0, 0.0, 0.0, 0.0), FlashTime(AFlash));
end;

procedure TD3TargetSetInfluence.EventFlash(const AFlash: Single; const AOut: Integer);
var
  LPlayer: TD3Entity;
  LLength: Integer;
begin
  LPlayer := LocalPlayer;
  if Assigned(LPlayer) then
  begin
    TD3Player(LPlayer).FadeView(TIdVec4.Create(1.0, 1.0, 1.0, 1.0), FlashTime(AFlash));
    if (AOut = 0) and (FFlashInSound <> '') then
      LPlayer.StartSoundShader(FFlashInSound, D3_SND_CHANNEL_VOICE, 0, LLength)
    else if (AOut <> 0) and (FFlashOutSound <> '') then
      LPlayer.StartSoundShader(FFlashOutSound, D3_SND_CHANNEL_VOICE, 0, LLength)
    else if (AOut <> 0) and (FFlashInSound <> '') then
      LPlayer.StartSoundShader(FFlashInSound, D3_SND_CHANNEL_VOICE, 0, LLength);
  end;
  PostEventSec(FEvents.ClearFlash, AFlash, [TDoomScriptConvert.FloatArg(AFlash)]);
end;

procedure TD3TargetSetInfluence.GatherFrom(const AEntity: TD3Entity; const ALights, ASounds: Boolean);
begin
  if not Assigned(AEntity) then
    Exit;
  if ALights and (AEntity is TD3Light) and (AEntity.SpawnArgs.FindKeyIndex('color_demonic') >= 0) then
  begin
    FLightList.Add(AEntity.EntityNumber);
    Exit;
  end;
  if ASounds and (AEntity is TD3Sound) and (AEntity.SpawnArgs.FindKeyIndex('snd_demonic') >= 0) then
  begin
    FSoundList.Add(AEntity.EntityNumber);
    Exit;
  end;
  // the guis of the render entities are not ported: guiList stays empty
  if (AEntity is TD3StaticEntity) and (AEntity.SpawnArgs.FindKeyIndex('color_demonic') >= 0) then
    FGenericList.Add(AEntity.EntityNumber);
end;

procedure TD3TargetSetInfluence.EventGatherEntities;
var
  LLights, LSounds, LTargetsOnly: Boolean;
  LIndex: Integer;
  LRadius: Single;
  LBounds, LEntityBounds: TGeoBounds;
  LOrigin: TIdVec3;
  LEntity: TD3Entity;
  LView: AnsiString;
begin
  LLights := SpawnArgs.GetBool('effect_lights');
  LSounds := SpawnArgs.GetBool('effect_sounds');
  LTargetsOnly := SpawnArgs.GetBool('targetsOnly');
  FLightList.Clear;
  FGuiList.Clear;
  FSoundList.Clear;
  if SpawnArgs.GetBool('effect_all') then
  begin
    LLights := True;
    LSounds := True;
  end;
  if LTargetsOnly then
  begin
    for LIndex := 0 to NumTargets - 1 do
      GatherFrom(GetTarget(LIndex), LLights, LSounds);
  end
  else if Assigned(Game) then
  begin
    // idGameLocal::EntitiesWithinRadius: the spawned entities whose bounds meet the box of the radius
    LRadius := SpawnArgs.GetFloat('radius');
    LOrigin := GetPhysics.GetOrigin;
    LBounds := TGeoBounds.Make(TD3ClipConvert.ToGeo(LOrigin - TIdVec3.Create(LRadius, LRadius, LRadius)),
      TD3ClipConvert.ToGeo(LOrigin + TIdVec3.Create(LRadius, LRadius, LRadius)));
    LEntity := Game.GetSpawnedEntities.Next;
    while Assigned(LEntity) do
    begin
      LEntityBounds := TGeoBounds.Make(TD3ClipConvert.ToGeo(LEntity.GetPhysics.GetAbsBoundsMin),
        TD3ClipConvert.ToGeo(LEntity.GetPhysics.GetAbsBoundsMax));
      if LEntityBounds.IntersectsBounds(LBounds) then
        GatherFrom(LEntity, LLights, LSounds);
      LEntity := LEntity.SpawnNode.Next;
    end;
  end;
  LView := SpawnArgs.GetString('switchToView');
  FSwitchToCamera := TD3EntityPtr.FromValue(0);
  if (LView <> '') and Assigned(Game) then
    FSwitchToCamera := TD3EntityPtr.Make(Game, Game.FindEntity(LView));
end;

procedure TD3TargetSetInfluence.EventActivate(const AActivator: TD3Entity);
var
  LPlayer: TD3Player;
  LFadeTime: Single;
  LParm: AnsiString;
  LCamera: TD3Entity;
  LFov: Integer;
  LNumber: Integer;
  LEntity: TD3Entity;
  LColor: TIdVec3;
  LLength: Integer;
  LSnapAngle: Integer;
  LAngles: TIdAngles;
begin
  if not (LocalPlayer is TD3Player) then
    Exit;
  LPlayer := TD3Player(LocalPlayer);

  if SpawnArgs.GetBool('triggerActivate') then
  begin
    if FRestoreOnTrigger then
    begin
      EventRestoreInfluence;
      FRestoreOnTrigger := False;
      Exit;
    end;
    FRestoreOnTrigger := True;
  end;

  LFadeTime := SpawnArgs.GetFloat('fadeWorldSounds');
  if FDelay > 0.0 then
  begin
    PostEventSec(Game.GetEvents.Activate, FDelay, [EntityArg(AActivator)]);
    FDelay := 0.0;
    // start any sound fading now
    if LFadeTime <> 0 then
    begin
      FadeWorldSounds(D3_WORLD_SOUNDS_FADE_DB, LFadeTime);
      FSoundFaded := True;
    end;
    Exit;
  end
  else if (LFadeTime <> 0) and not FSoundFaded then
  begin
    FadeWorldSounds(D3_WORLD_SOUNDS_FADE_DB, LFadeTime);
    FSoundFaded := True;
  end;

  if SpawnArgs.GetBool('triggerTargets') then
    ActivateTargets(AActivator);

  if FFlashIn <> 0 then
    PostEventSec(FEvents.Flash, 0.0, [TDoomScriptConvert.FloatArg(FFlashIn), TDoomScriptConvert.IntArg(0)]);

  LParm := SpawnArgs.GetString('snd_influence');
  if LParm <> '' then
    PostEventSec(Game.GetEvents.StartSoundShader, FFlashIn, [TDoomScriptConvert.StringArg(LParm),
      TDoomScriptConvert.IntArg(D3_SND_CHANNEL_ANY)]);

  LCamera := FSwitchToCamera.GetEntity(Game);
  if Assigned(LCamera) then
    LCamera.PostEventSec(Game.GetEvents.Activate, FFlashIn + CAMERA_AFTER_FLASH, [EntityArg(Self)]);

  LFov := SpawnArgs.GetInt('fov');
  if LFov <> 0 then
  begin
    FFovSetting.Init(Game.GetTime, SpawnArgs.GetFloat('fovTime') * SEC_TO_MS, LPlayer.View.DefaultFov, LFov);
    BecomeActive(D3_TH_THINK);
  end;

  for LNumber in FGenericList do
  begin
    LEntity := Game.GetEntityByNumber(LNumber);
    if not (LEntity is TD3StaticEntity) then
      Continue;
    LColor := LEntity.SpawnArgs.GetVector('color_demonic');
    TD3StaticEntity(LEntity).Fade(TIdVec4.Create(LColor.X, LColor.Y, LColor.Z, 1.0),
      SpawnArgs.GetFloat('fade_time', SDefaultFadeTime));
  end;

  for LNumber in FLightList do
  begin
    LEntity := Game.GetEntityByNumber(LNumber);
    if not (LEntity is TD3Light) then
      Continue;
    LParm := LEntity.SpawnArgs.GetString('mat_demonic');
    if LParm <> '' then
      TD3Light(LEntity).SetShader(LParm);
    LColor := LEntity.SpawnArgs.GetVector('_color');
    LColor := LEntity.SpawnArgs.GetVector('color_demonic', LColor.ToString);
    TD3Light(LEntity).Fade(TIdVec4.Create(LColor.X, LColor.Y, LColor.Z, 1.0),
      SpawnArgs.GetFloat('fade_time', SDefaultFadeTime));
  end;

  for LNumber in FSoundList do
  begin
    LEntity := Game.GetEntityByNumber(LNumber);
    if not (LEntity is TD3Sound) then
      Continue;
    if LEntity.SpawnArgs.GetString('snd_demonic') = '' then
      Continue;
    if LEntity.SpawnArgs.GetBool('overlayDemonic') then
      LEntity.StartSound('snd_demonic', D3_SND_CHANNEL_DEMONIC, 0, LLength)
    else
    begin
      LEntity.StopSound(D3_SND_CHANNEL_ANY);
      TD3Sound(LEntity).SetSound(LEntity.SpawnArgs.GetString('snd_demonic'));
    end;
  end;

  // the guis of the render entities are not ported

  LPlayer.SetInfluenceLevel(SpawnArgs.GetInt('influenceLevel'));

  LSnapAngle := SpawnArgs.GetInt('snapAngle');
  if LSnapAngle <> 0 then
  begin
    LAngles := TIdAngles.Create(0, LSnapAngle, 0);
    LPlayer.ViewAngles := LAngles;
    LPlayer.SetAngles(LAngles);
  end;

  if SpawnArgs.GetBool('effect_vision') then
    LPlayer.SetInfluenceView(SpawnArgs.GetString('mtrVision'), SpawnArgs.GetString('skinVision'),
      SpawnArgs.GetInt('visionRadius'), Self);

  // gameLocal.SetGlobalMaterial( mtrWorld ) is not ported

  if not FRestoreOnTrigger then
    PostEventMS(FEvents.RestoreInfluence, Round(SpawnArgs.GetFloat('time') * SEC_TO_MS));
end;

procedure TD3TargetSetInfluence.Think;
var
  LPlayer: TD3Entity;
begin
  if (ThinkFlags and D3_TH_THINK) <> 0 then
  begin
    LPlayer := LocalPlayer;
    if Assigned(LPlayer) then
      TD3Player(LPlayer).SetInfluenceFov(FFovSetting.GetCurrentValue(Game.GetTime));
    if FFovSetting.IsDone(Game.GetTime) then
    begin
      if not SpawnArgs.GetBool('leaveFOV') and Assigned(LPlayer) then
        TD3Player(LPlayer).SetInfluenceFov(0);
      BecomeInactive(D3_TH_THINK);
    end;
  end
  else
    BecomeInactive(D3_TH_ALL);
end;

procedure TD3TargetSetInfluence.EventRestoreInfluence;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LColor: TIdVec3;
  LPlayer: TD3Entity;
  LCamera: TD3Entity;
  LFadeTime: Single;
begin
  if FFlashOut <> 0 then
    PostEventSec(FEvents.Flash, 0.0, [TDoomScriptConvert.FloatArg(FFlashOut), TDoomScriptConvert.IntArg(1)]);

  LCamera := nil;
  if Assigned(Game) then
    LCamera := FSwitchToCamera.GetEntity(Game);
  if Assigned(LCamera) then
    LCamera.PostEventMS(Game.GetEvents.Activate, 0, [EntityArg(Self)]);

  for LNumber in FGenericList do
  begin
    LEntity := Game.GetEntityByNumber(LNumber);
    if LEntity is TD3StaticEntity then
      TD3StaticEntity(LEntity).Fade(TIdVec4.Create(1, 1, 1, 1), SpawnArgs.GetFloat('fade_time', SDefaultFadeTime));
  end;

  for LNumber in FLightList do
  begin
    LEntity := Game.GetEntityByNumber(LNumber);
    if not (LEntity is TD3Light) then
      Continue;
    if not LEntity.SpawnArgs.GetBool('leave_demonic_mat') then
      TD3Light(LEntity).SetShader(LEntity.SpawnArgs.GetString('texture', SDefaultLightTexture));
    LColor := LEntity.SpawnArgs.GetVector('_color');
    TD3Light(LEntity).Fade(TIdVec4.Create(LColor.X, LColor.Y, LColor.Z, 1.0),
      SpawnArgs.GetFloat('fade_time', SDefaultFadeTime));
  end;

  for LNumber in FSoundList do
  begin
    LEntity := Game.GetEntityByNumber(LNumber);
    if LEntity is TD3Sound then
    begin
      LEntity.StopSound(D3_SND_CHANNEL_ANY);
      TD3Sound(LEntity).SetSound(LEntity.SpawnArgs.GetString('s_shader'));
    end;
  end;

  // the guis of the render entities and the global material are not ported
  LPlayer := LocalPlayer;
  if Assigned(LPlayer) then
  begin
    TD3Player(LPlayer).SetInfluenceLevel(D3_INFLUENCE_NONE);
    TD3Player(LPlayer).SetInfluenceView('', '', 0.0, nil);
    TD3Player(LPlayer).SetInfluenceFov(0);
  end;
  // as the original: soundFaded is not cleared, the fade back does not look at it
  LFadeTime := SpawnArgs.GetFloat('fadeWorldSounds');
  if LFadeTime <> 0 then
    FadeWorldSounds(0.0, LFadeTime / 2.0);
end;

end.

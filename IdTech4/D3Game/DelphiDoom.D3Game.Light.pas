{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idLight                                   }
{                                                                              }
{  Port of Doom 3 (id Software): game\Light.h, Light.cpp (idLight: Spawn,      }
{  SetLightLevel, GetColor, SetColor, SetShader, SetLightParm(s), SetRadius,   }
{  On, Off, Fade, Killed, BecomeBroken, Think and the events). The render       }
{  handles, Present, the broken model, the damage def of the multiplayer       }
{  server, Save, Restore and the snapshots are not ported.                     }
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
unit DelphiDoom.D3Game.Light;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.RenderLight,
  DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.Scanner.IdDict;

type
  /// <summary>
  ///   idLight, its logic: the levels of a light that is switched on and off, its colour, shader parameters and
  ///   radius, the fades. The colour of the light is the base colour scaled by the level, and the entity gets the same.
  /// </summary>
  TD3Light = class(TD3Entity)
  strict private
    FRenderLight: TD3RenderLight;
    FLevels: Integer;
    FCurrentLevel: Integer;
    FBaseColor: TIdVec3;
    FBreakOnTrigger: Boolean;
    FCount: Integer;
    FTriggerCount: Integer;
    FFadeFrom: TIdVec4;
    FFadeTo: TIdVec4;
    FFadeStart: Integer;
    FFadeEnd: Integer;
    FSoundWasPlaying: Boolean;
    procedure EventSetSoundHandles;
    procedure StartBrokenSound;
    procedure SpawnLight;
    procedure SpawnBreakable;
    procedure SetLightLevel;
    procedure BecomeBroken(const AActivator: TD3Entity);
    procedure ToggleOnOff(const AActivator: TD3Entity);
    procedure SetLightColorParms(const ARed, AGreen, ABlue: Single);
    procedure CheckParm(const AIndex: Integer);
    procedure EventGetLightParm(const AIndex: Integer);
    function GameTime: Integer;
    function NegativeSeconds: Single;
    class procedure DeclareSwitchEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry); static;
    class procedure DeclareParmEvents(const AType: TD3TypeInfo;
      const ARegistry: TDoomScriptEventRegistry); static;
  public
    /// <summary>An entity of the world, dark until it is spawned</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller = nil);
    /// <summary>idLight::Spawn (the spawn of idEntity runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   idLight::Save: renderLight (place, projection, radius, shader parameters, flags, shader by name), the levels,
    ///   the base colour, the triggers of a breakable light, the fade and soundWasPlaying
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idLight::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idLight</c> (superclass <c>idEntity</c>) with its events, defined in the registry. It is not in
    ///   <c>TD3WorldClasses</c>, so that the numbers of the types of the golden files stay: call it before
    ///   <c>TD3ClassSystem.Init</c> and before the scripts are compiled.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal); static;
    /// <summary>The fade of the colour, then idEntity::Think</summary>
    procedure Think; override;
    /// <summary>idLight::SetColor: the base colour, shown at the current level</summary>
    procedure SetColor(const ARed, AGreen, ABlue: Single); overload; override;
    /// <summary>idLight::SetColor( idVec4 ): the alpha too</summary>
    procedure SetColor(const AColor: TIdVec4); overload; override;
    /// <summary>idLight::GetColor: the colour of the light (at its level)</summary>
    function GetColor: TIdVec4; override;
    /// <summary>
    ///   idLight::UpdateChangeableSpawnArgs: the guis (idEntity), then the sound and the render light read again from
    ///   ASource (nil: the spawn arguments; a source given is printed first). The sound stops and starts again unless
    ///   it waits for a trigger: without <c>s_diversity</c> the start draws a random number
    /// </summary>
    procedure UpdateChangeableSpawnArgs(const ASource: TIdDict); override;
    /// <summary>idLight::Killed: a breakable light breaks</summary>
    procedure Killed(const ADamage: Integer); override;
    /// <summary>idLight::On: full level; the shader starts again from now</summary>
    procedure SwitchOn;
    /// <summary>idLight::Off</summary>
    procedure SwitchOff;
    /// <summary>idLight::Fade: from the current colour to <c>ATo</c> in that many seconds</summary>
    procedure Fade(const ATo: TIdVec4; const AFadeTime: Single);
    /// <summary>idLight::FadeOut: to black</summary>
    procedure FadeOut(const AFadeTime: Single);
    /// <summary>idLight::FadeIn: full level, to the colour of <c>_color</c></summary>
    procedure FadeIn(const AFadeTime: Single);
    /// <summary>idLight::SetShader: the name of the material</summary>
    procedure SetShader(const AName: AnsiString);
    /// <summary>idLight::SetLightParm: an index out of range is an error</summary>
    procedure SetLightParm(const AIndex: Integer; const AValue: Single);
    /// <summary>idLight::SetLightParms: the first four, of the light and of the entity</summary>
    procedure SetLightParms(const AParm0, AParm1, AParm2, AParm3: Single);
    /// <summary>idLight::SetRadiusXYZ</summary>
    procedure SetRadiusXYZ(const AX, AY, AZ: Single);
    /// <summary>idLight::SetRadius</summary>
    procedure SetRadius(const ARadius: Single);
    /// <summary>
    ///   True: a light of <c>sys.spawn</c> (the lantern of a scientist) is spawned again from its arguments; what the
    ///   script changes after (shader, radius, level, bind to a joint) is in idLight::Save and in the entity
    /// </summary>
    function RespawnsForRestore: Boolean; override;
    /// <summary>renderLight, as the renderer would get it</summary>
    property RenderLight: TD3RenderLight read FRenderLight;
    /// <summary>The levels of the <c>levels</c> key</summary>
    property Levels: Integer read FLevels;
    /// <summary>0 is off</summary>
    property CurrentLevel: Integer read FCurrentLevel;
    /// <summary>The colour at full level</summary>
    property BaseColor: TIdVec3 read FBaseColor;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.SoundShaders.Intf;

const
  D3_LIGHT_CLASS_NAME = 'idLight';
  SShaderParmRange = 'shader parm index (%d) out of range';
  SInvalidLevel = 'Invalid light level set on entity #%d(%s)';
  SSaveLevels = 'idLight::Restore: invalid level %d of %d on ''%s''';
  SNoBreakableModel = 'Breakable light without a model set on entity #%d(%s)';
  SBadTargetInfo = 'Light at (%.6f,%.6f,%.6f) has bad target info'#10;
  SPrintKeyValue = '%s = %s'#10;

constructor TD3Light.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller);
begin
  inherited Create(AWorld, AEventCanceller);
  FFadeFrom := TIdVec4.Create(1, 1, 1, 1);
  FFadeTo := TIdVec4.Create(1, 1, 1, 1);
end;

class procedure TD3Light.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LType: TD3TypeInfo;
begin
  LGame := AGame;
  LType := AClasses.Declare(D3_LIGHT_CLASS_NAME, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Light.Create(LGame, LGame);
    end, TD3Light.SpawnClass);
  DeclareSwitchEvents(LType, AEvents, ARegistry);
  DeclareParmEvents(LType, ARegistry);
  LType.AddEvent(AEvents.PostSpawn,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Light(ATarget).EventSetSoundHandles;
    end);
end;

class procedure TD3Light.DeclareSwitchEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(AEvents.Hide,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Light(ATarget).Hide;
      TD3Light(ATarget).SwitchOff;
    end);
  AType.AddEvent(AEvents.Show,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Light(ATarget).Show;
      TD3Light(ATarget).SwitchOn;
    end);
  AType.AddEvent(ARegistry.Define('On'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Light(ATarget).SwitchOn;
    end);
  AType.AddEvent(ARegistry.Define('Off'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Light(ATarget).SwitchOff;
    end);
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Light(ATarget).ToggleOnOff(TD3Light(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(ARegistry.Define('fadeOutLight', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Light(ATarget).FadeOut(AArgs[0].FloatValue);
    end);
  AType.AddEvent(ARegistry.Define('fadeInLight', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Light(ATarget).FadeIn(AArgs[0].FloatValue);
    end);
end;

class procedure TD3Light.DeclareParmEvents(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ARegistry.Define('setShader', 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Light(ATarget).SetShader(AArgs[0].StringValue);
    end);
  AType.AddEvent(ARegistry.Define('getLightParm', 'd', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Light(ATarget).EventGetLightParm(AArgs[0].IntValue);
    end);
  AType.AddEvent(ARegistry.Define('setLightParm', 'df'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Light(ATarget).SetLightParm(AArgs[0].IntValue, AArgs[1].FloatValue);
    end);
  AType.AddEvent(ARegistry.Define('setLightParms', 'ffff'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Light(ATarget).SetLightParms(AArgs[0].FloatValue, AArgs[1].FloatValue, AArgs[2].FloatValue,
        AArgs[3].FloatValue);
    end);
  AType.AddEvent(ARegistry.Define('setRadiusXYZ', 'fff'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Light(ATarget).SetRadiusXYZ(AArgs[0].FloatValue, AArgs[1].FloatValue, AArgs[2].FloatValue);
    end);
  AType.AddEvent(ARegistry.Define('setRadius', 'f'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Light(ATarget).SetRadius(AArgs[0].FloatValue);
    end);
end;

class procedure TD3Light.SpawnClass(const AInstance: TD3Class);
begin
  TD3Light(AInstance).SpawnLight;
end;

class procedure TD3Light.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LLight: TD3Light;
  LIndex: Integer;
begin
  LLight := TD3Light(AInstance);
  ASave.WriteVec3(LLight.FRenderLight.Origin);
  ASave.WriteBool(LLight.FRenderLight.PointLight);
  ASave.WriteVec3(LLight.FRenderLight.Target);
  ASave.WriteVec3(LLight.FRenderLight.Up);
  ASave.WriteVec3(LLight.FRenderLight.Right);
  ASave.WriteVec3(LLight.FRenderLight.StartPoint);
  ASave.WriteVec3(LLight.FRenderLight.EndPoint);
  ASave.WriteVec3(LLight.FRenderLight.Center);
  ASave.WriteVec3(LLight.FRenderLight.Radius);
  for LIndex := 0 to D3_MAX_SHADER_PARMS - 1 do
    ASave.WriteFloat(LLight.FRenderLight.ShaderParms[LIndex]);
  ASave.WriteBool(LLight.FRenderLight.NoShadows);
  ASave.WriteBool(LLight.FRenderLight.NoSpecular);
  ASave.WriteBool(LLight.FRenderLight.Parallel);
  ASave.WriteMaterial(LLight.FRenderLight.Shader);
  ASave.WriteInt(LLight.FLevels);
  ASave.WriteInt(LLight.FCurrentLevel);
  ASave.WriteVec3(LLight.FBaseColor);
  ASave.WriteBool(LLight.FBreakOnTrigger);
  ASave.WriteInt(LLight.FCount);
  ASave.WriteInt(LLight.FTriggerCount);
  ASave.WriteVec4(LLight.FFadeFrom);
  ASave.WriteVec4(LLight.FFadeTo);
  ASave.WriteInt(LLight.FFadeStart);
  ASave.WriteInt(LLight.FFadeEnd);
  ASave.WriteBool(LLight.FSoundWasPlaying);
end;

class procedure TD3Light.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LLight: TD3Light;
  LIndex: Integer;
begin
  LLight := TD3Light(AInstance);
  LLight.FRenderLight.Origin := ARestore.ReadVec3;
  LLight.FRenderLight.PointLight := ARestore.ReadBool;
  LLight.FRenderLight.Target := ARestore.ReadVec3;
  LLight.FRenderLight.Up := ARestore.ReadVec3;
  LLight.FRenderLight.Right := ARestore.ReadVec3;
  LLight.FRenderLight.StartPoint := ARestore.ReadVec3;
  LLight.FRenderLight.EndPoint := ARestore.ReadVec3;
  LLight.FRenderLight.Center := ARestore.ReadVec3;
  LLight.FRenderLight.Radius := ARestore.ReadVec3;
  for LIndex := 0 to D3_MAX_SHADER_PARMS - 1 do
    LLight.FRenderLight.ShaderParms[LIndex] := ARestore.ReadFloat;
  LLight.FRenderLight.NoShadows := ARestore.ReadBool;
  LLight.FRenderLight.NoSpecular := ARestore.ReadBool;
  LLight.FRenderLight.Parallel := ARestore.ReadBool;
  LLight.FRenderLight.Shader := ARestore.ReadMaterial;
  LLight.FLevels := ARestore.ReadInt;
  LLight.FCurrentLevel := ARestore.ReadInt;
  // the spawn refuses levels <= 0 (the intensity is currentLevel / levels) and the level goes from 0 to levels
  if (LLight.FLevels <= 0) or (LLight.FCurrentLevel < 0) or (LLight.FCurrentLevel > LLight.FLevels) then
    ARestore.Error(AnsiString(Format(SSaveLevels, [LLight.FCurrentLevel, LLight.FLevels, string(LLight.GetName)])));
  LLight.FBaseColor := ARestore.ReadVec3;
  LLight.FBreakOnTrigger := ARestore.ReadBool;
  LLight.FCount := ARestore.ReadInt;
  LLight.FTriggerCount := ARestore.ReadInt;
  LLight.FFadeFrom := ARestore.ReadVec4;
  LLight.FFadeTo := ARestore.ReadVec4;
  LLight.FFadeStart := ARestore.ReadInt;
  LLight.FFadeEnd := ARestore.ReadInt;
  LLight.FSoundWasPlaying := ARestore.ReadBool;
end;

function TD3Light.GameTime: Integer;
begin
  if Assigned(Game) then
    Result := Game.GetTime
  else
    Result := 0;
end;

// -MS2SEC( gameLocal.time )
function TD3Light.NegativeSeconds: Single;
var
  LSeconds: Single;
begin
  LSeconds := GameTime * D3_MS2SEC;
  Result := -LSeconds;
end;

procedure TD3Light.UpdateChangeableSpawnArgs(const ASource: TIdDict);
var
  LSource: TIdDict;
  LIndex: Integer;
  LKeyValue: TIdKeyValue;
  LLength: Integer;
  LBadTargetInfo: Boolean;
begin
  inherited UpdateChangeableSpawnArgs(ASource);

  LSource := ASource;
  if Assigned(LSource) then
  begin
    // idDict::Print
    if Assigned(Game) then
      for LIndex := 0 to LSource.GetNumKeyVals - 1 do
        if LSource.TryGetKeyVal(LIndex, LKeyValue) then
          Game.Printf(AnsiString(Format(SPrintKeyValue, [string(LKeyValue.Key), string(LKeyValue.Value)])));
  end
  else
    LSource := SpawnArgs;
  FreeSoundEmitter;
  ParseRefSound(LSource);
  if (Length(RefSound.Shader) > 0) and not RefSound.WaitForTrigger then
    StartSoundShader(RefSound.Shader, D3_SND_CHANNEL_ANY, 0, LLength);

  // the original ignores the result here (no print of a bad target)
  FRenderLight := TD3RenderLight.Parse(LSource, GameTime, LBadTargetInfo);
  // UpdateVisuals: the presenter compares the parameters of the light at every frame
end;

procedure TD3Light.SpawnLight;
var
  LBadTargetInfo: Boolean;
begin
  FRenderLight := TD3RenderLight.Parse(SpawnArgs, GameTime, LBadTargetInfo);
  if LBadTargetInfo and Assigned(Game) then
    Game.Printf(AnsiString(Format(SBadTargetInfo, [FRenderLight.Origin.X, FRenderLight.Origin.Y,
      FRenderLight.Origin.Z], TFormatSettings.Invariant)));

  FBaseColor := TIdVec3.Create(FRenderLight.ShaderParms[D3_SHADERPARM_RED],
    FRenderLight.ShaderParms[D3_SHADERPARM_GREEN], FRenderLight.ShaderParms[D3_SHADERPARM_BLUE]);

  FLevels := SpawnArgs.GetInt('levels', '1');
  FCurrentLevel := FLevels;
  if FLevels <= 0 then
    World.Error(AnsiString(Format(SInvalidLevel, [EntityNumber, string(GetName)])));

  if SpawnArgs.GetBool('start_off', '0') then
    SwitchOff;

  FBreakOnTrigger := SpawnArgs.GetBool('break', '0');
  FCount := SpawnArgs.GetInt('count', '1');
  FTriggerCount := 0;

  FFadeFrom := TIdVec4.Create(1, 1, 1, 1);
  FFadeTo := TIdVec4.Create(1, 1, 1, 1);
  FFadeStart := 0;
  FFadeEnd := 0;

  // if we have a health make light breakable
  if SpawnArgs.GetInt('health', '0') <> 0 then
    SpawnBreakable;

  if Assigned(Game) then
    PostEventMS(Game.GetEvents.PostSpawn, 0);
end;

// idLight::Event_SetSoundHandles: the lights it targets use its sound, so they lose theirs
procedure TD3Light.EventSetSoundHandles;
var
  LIndex: Integer;
  LTarget: TD3Entity;
begin
  if not Assigned(SoundEmitter) then
    Exit;
  for LIndex := 0 to NumTargets - 1 do
  begin
    LTarget := GetTarget(LIndex);
    if LTarget is TD3Light then
      LTarget.FreeSoundEmitter;
  end;
end;

procedure TD3Light.StartBrokenSound;
var
  LName: AnsiString;
  LInfo: TD3SoundShaderInfo;
  LShaders: ID3SoundShaders;
begin
  LName := SpawnArgs.GetString('snd_broken');
  if (Length(RefSound.Shader) = 0) and (Length(LName) = 0) then
    Exit;
  StopSound(D3_SND_CHANNEL_ANY);
  if Length(RefSound.Shader) > 0 then
  begin
    LShaders := nil;
    if Assigned(Game) then
      LShaders := Game.GetSoundShaders;
    LName := '';
    if Assigned(LShaders) then
    begin
      LInfo := LShaders.FindShader(RefSound.Shader);
      LName := LInfo.AltShader;
    end;
  end;
  // straight on the emitter, with no diversity: nothing is drawn (the original dereferences a missing emitter)
  if (Length(LName) > 0) and Assigned(SoundEmitter) then
    StartOnEmitter(LName, D3_SND_CHANNEL_ANY, 0);
end;

procedure TD3Light.SpawnBreakable;
begin
  if SpawnArgs.GetString('model') = '' then
    World.Error(AnsiString(Format(SNoBreakableModel, [EntityNumber, string(GetName)])));
  TakeDamage := True;
  if SpawnArgs.GetBool('nonsolid') then
    GetPhysics.SetContents(0)
  else
    GetPhysics.SetContents(CONTENTS_SOLID);
end;

procedure TD3Light.SetLightColorParms(const ARed, AGreen, ABlue: Single);
begin
  FRenderLight.ShaderParms[D3_SHADERPARM_RED] := ARed;
  FRenderLight.ShaderParms[D3_SHADERPARM_GREEN] := AGreen;
  FRenderLight.ShaderParms[D3_SHADERPARM_BLUE] := ABlue;
  SetShaderParm(D3_SHADERPARM_RED, ARed);
  SetShaderParm(D3_SHADERPARM_GREEN, AGreen);
  SetShaderParm(D3_SHADERPARM_BLUE, ABlue);
end;

procedure TD3Light.SetLightLevel;
var
  LIntensity, LRed, LGreen, LBlue: Single;
begin
  // stored as floats, as in the original
  LIntensity := FCurrentLevel / FLevels;
  LRed := FBaseColor.X * LIntensity;
  LGreen := FBaseColor.Y * LIntensity;
  LBlue := FBaseColor.Z * LIntensity;
  SetLightColorParms(LRed, LGreen, LBlue);
end;

procedure TD3Light.SetColor(const ARed, AGreen, ABlue: Single);
begin
  FBaseColor := TIdVec3.Create(ARed, AGreen, ABlue);
  SetLightLevel;
end;

procedure TD3Light.SetColor(const AColor: TIdVec4);
begin
  FBaseColor := TIdVec3.Create(AColor.X, AColor.Y, AColor.Z);
  FRenderLight.ShaderParms[D3_SHADERPARM_ALPHA] := AColor.W;
  SetShaderParm(D3_SHADERPARM_ALPHA, AColor.W);
  SetLightLevel;
end;

function TD3Light.GetColor: TIdVec4;
begin
  Result := TIdVec4.Create(FRenderLight.ShaderParms[D3_SHADERPARM_RED],
    FRenderLight.ShaderParms[D3_SHADERPARM_GREEN], FRenderLight.ShaderParms[D3_SHADERPARM_BLUE],
    FRenderLight.ShaderParms[D3_SHADERPARM_ALPHA]);
end;

procedure TD3Light.SwitchOn;
var
  LLength: Integer;
begin
  FCurrentLevel := FLevels;
  // offset the start time of the shader to sync it to the game time
  FRenderLight.ShaderParms[D3_SHADERPARM_TIMEOFFSET] := NegativeSeconds;
  if (FSoundWasPlaying or RefSound.WaitForTrigger) and (Length(RefSound.Shader) > 0) then
  begin
    StartSoundShader(RefSound.Shader, D3_SND_CHANNEL_ANY, 0, LLength);
    FSoundWasPlaying := False;
  end;
  SetLightLevel;
end;

procedure TD3Light.SwitchOff;
begin
  FCurrentLevel := 0;
  // kill any sound it was making
  if SoundCurrentlyPlaying then
  begin
    StopSound(D3_SND_CHANNEL_ANY);
    FSoundWasPlaying := True;
  end;
  SetLightLevel;
end;

procedure TD3Light.ToggleOnOff(const AActivator: TD3Entity);
begin
  Inc(FTriggerCount);
  if FTriggerCount < FCount then
    Exit;
  // reset trigger count
  FTriggerCount := 0;

  if FBreakOnTrigger then
  begin
    BecomeBroken(AActivator);
    FBreakOnTrigger := False;
    Exit;
  end;

  if FCurrentLevel = 0 then
    SwitchOn
  else
  begin
    Dec(FCurrentLevel);
    if FCurrentLevel = 0 then
      SwitchOff
    else
      SetLightLevel;
  end;
end;

procedure TD3Light.Killed(const ADamage: Integer);
begin
  // the attacker is not passed to Killed in this library
  BecomeBroken(nil);
end;

procedure TD3Light.BecomeBroken(const AActivator: TD3Entity);
var
  LMaterial: AnsiString;
  LSeconds: Single;
begin
  TakeDamage := False;
  // the broken model and its clip model need the render models: only hideModelOnBreak takes the contents away
  if SpawnArgs.GetBool('hideModelOnBreak') then
    GetPhysics.SetContents(0);

  ActivateTargets(AActivator);

  // offset the start time of the shader to sync it to the game time
  LSeconds := NegativeSeconds;
  SetShaderParm(D3_SHADERPARM_TIMEOFFSET, LSeconds);
  FRenderLight.ShaderParms[D3_SHADERPARM_TIMEOFFSET] := LSeconds;
  // set the state parm
  SetShaderParm(D3_SHADERPARM_MODE, 1);
  FRenderLight.ShaderParms[D3_SHADERPARM_MODE] := 1;

  StartBrokenSound;

  LMaterial := SpawnArgs.GetString('mtr_broken');
  if LMaterial <> '' then
    SetShader(LMaterial);
end;

procedure TD3Light.Think;
var
  LColor: TIdVec4;
  LFraction: Single;
  LTime: Integer;
begin
  if ((ThinkFlags and D3_TH_THINK) <> 0) and (FFadeEnd > 0) then
  begin
    LTime := GameTime;
    if LTime < FFadeEnd then
    begin
      LFraction := (LTime - FFadeStart) / (FFadeEnd - FFadeStart);
      LColor.Lerp(FFadeFrom, FFadeTo, LFraction);
    end
    else
    begin
      LColor := FFadeTo;
      FFadeEnd := 0;
      BecomeInactive(D3_TH_THINK);
    end;
    SetColor(LColor);
  end;
  inherited Think;
end;

procedure TD3Light.Fade(const ATo: TIdVec4; const AFadeTime: Single);
var
  LMilliseconds: Single;
begin
  FFadeFrom := GetColor;
  FFadeTo := ATo;
  FFadeStart := GameTime;
  // SEC2MS: idMath::FtoiFast rounds to the nearest
  LMilliseconds := AFadeTime * D3_SEC2MS;
  FFadeEnd := GameTime + Round(LMilliseconds);
  BecomeActive(D3_TH_THINK);
end;

procedure TD3Light.FadeOut(const AFadeTime: Single);
begin
  // colorBlack
  Fade(TIdVec4.Create(0, 0, 0, 1), AFadeTime);
end;

procedure TD3Light.FadeIn(const AFadeTime: Single);
var
  LColor: TIdVec3;
begin
  FCurrentLevel := FLevels;
  SpawnArgs.GetVector('_color', '1 1 1', LColor);
  Fade(TIdVec4.Create(LColor.X, LColor.Y, LColor.Z, 1), AFadeTime);
end;

procedure TD3Light.SetShader(const AName: AnsiString);
begin
  FRenderLight.Shader := AName;
end;

procedure TD3Light.CheckParm(const AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex >= D3_MAX_SHADER_PARMS) then
    World.Error(AnsiString(Format(SShaderParmRange, [AIndex])));
end;

procedure TD3Light.SetLightParm(const AIndex: Integer; const AValue: Single);
begin
  CheckParm(AIndex);
  FRenderLight.ShaderParms[AIndex] := AValue;
end;

procedure TD3Light.EventGetLightParm(const AIndex: Integer);
var
  LThreads: ID3ScriptThreads;
begin
  CheckParm(AIndex);
  if not Assigned(Game) then
    Exit;
  LThreads := Game.GetScriptThreads;
  if Assigned(LThreads) then
    LThreads.ReturnFloat(FRenderLight.ShaderParms[AIndex]);
end;

procedure TD3Light.SetLightParms(const AParm0, AParm1, AParm2, AParm3: Single);
begin
  SetLightColorParms(AParm0, AParm1, AParm2);
  FRenderLight.ShaderParms[D3_SHADERPARM_ALPHA] := AParm3;
  SetShaderParm(D3_SHADERPARM_ALPHA, AParm3);
end;

procedure TD3Light.SetRadiusXYZ(const AX, AY, AZ: Single);
begin
  FRenderLight.Radius := TIdVec3.Create(AX, AY, AZ);
end;

procedure TD3Light.SetRadius(const ARadius: Single);
begin
  FRenderLight.Radius := TIdVec3.Create(ARadius, ARadius, ARadius);
end;

function TD3Light.RespawnsForRestore: Boolean;
begin
  Result := True;
end;

end.

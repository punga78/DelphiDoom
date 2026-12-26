{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the scenario runner of the   }
{  damage harness (idEntity::Damage, idActor::Damage and Pain,                 }
{  idAFAttachment::Damage, idGameLocal::RadiusDamage, RadiusPush,              }
{  idEntity::CanDamage): the commands and the lines of                         }
{  Tools\Verifica\255\harness_radius.cpp, run on the Delphi classes            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.RadiusScenario;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.DoomScript.EventDef, DelphiDoom.Models.Anim.Intf,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.AFAttachment,
  DelphiDoom.D3Game.Animation.Intf, DelphiDoom.D3Game.RadiusDamage, DelphiDoom.D3Game.RadiusDamage.Intf,
  DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Local, DelphiDoom.Tests.D3Game.WorldRig,
  DelphiDoom.Tests.D3Game.ClipRig;

type
  /// <summary>The lines that the classes of the scenarios write, as harness_radius.cpp writes them</summary>
  // stile-ok: S05 i finti del harness del danno stanno con il loro esecutore, come negli altri rig
  TD3DamageLines = class sealed
  public
    /// <summary>The bits of a float, %08X</summary>
    class function Bits(const AValue: Single): string; static;
    /// <summary>The three floats of a vector</summary>
    class function VectorBits(const AValue: TIdVec3): string; static;
    /// <summary>The number of an entity, '-' for none</summary>
    class function EntityText(const AEntity: TD3Entity): string; static;
    /// <summary>DAMAGE n inflictor attacker dir def scale location</summary>
    class function Damage(const ASelf, AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3;
      const ADamageDefName: AnsiString; const AScale: Single; const ALocation: Integer): string; static;
    /// <summary>PAIN or KILLED n inflictor attacker damage dir location</summary>
    class function Pain(const AWhat: string; const ASelf, AInflictor, AAttacker: TD3Entity; const ADamage: Integer;
      const ADir: TIdVec3; const ALocation: Integer): string; static;
    /// <summary>FEEDBACK attacker victim inflictor damage</summary>
    class function Feedback(const ASelf, AVictim, AInflictor: TD3Entity; const ADamage: Integer): string; static;
    /// <summary>IMPULSE n id point impulse</summary>
    class function Impulse(const ASelf: TD3Entity; const AId: Integer; const APoint, AImpulse: TIdVec3): string; static;
  end;

  /// <summary>An entity of the scenarios: idEntity with the virtual calls written down</summary>
  // stile-ok: S05 i finti del harness del danno stanno con il loro esecutore, come negli altri rig
  TD3DamageRecorderEntity = class(TD3Entity)
  public
    Sink: TProc<string>;
    /// <summary>idEntity::health</summary>
    procedure SetHealth(const AValue: Integer);
    procedure Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3; const ADamageDefName: AnsiString;
      const AScale: Single; const ALocation: Integer); override;
    procedure DamageFeedback(const AVictim, AInflictor: TD3Entity; var ADamage: Integer); override;
    function Pain(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer): Boolean; override;
    procedure Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer); override;
    procedure ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3); override;
  end;

  /// <summary>An actor of the scenarios: idActor with the virtual calls written down</summary>
  TD3DamageRecorderActor = class(TD3Actor)
  public
    Sink: TProc<string>;
    /// <summary>Writes the gib (the harness has no gibs)</summary>
    procedure Gib(const ADir: TIdVec3; const ADamageDefName: AnsiString); override;
    /// <summary>idActor::health</summary>
    procedure SetHealth(const AValue: Integer);
    procedure Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3; const ADamageDefName: AnsiString;
      const AScale: Single; const ALocation: Integer); override;
    procedure DamageFeedback(const AVictim, AInflictor: TD3Entity; var ADamage: Integer); override;
    function Pain(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer): Boolean; override;
    procedure Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer); override;
    procedure ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3); override;
  end;

  /// <summary>An attachment of the scenarios: idAFAttachment with the virtual calls written down</summary>
  TD3DamageRecorderAttachment = class(TD3AFAttachment)
  public
    Sink: TProc<string>;
    procedure Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3; const ADamageDefName: AnsiString;
      const AScale: Single; const ALocation: Integer); override;
    procedure DamageFeedback(const AVictim, AInflictor: TD3Entity; var ADamage: Integer); override;
    function Pain(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer): Boolean; override;
    procedure Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer); override;
    procedure ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3); override;
  end;

  /// <summary>The animations of the actors of the scenarios: none (an actor with no model)</summary>
  TD3NoAnimation = class(TInterfacedObject, ID3Animation)
  strict private
    FLog: IIdLibLog;
  public
    /// <summary>With a log that keeps the warnings</summary>
    constructor Create;
    /// <summary>No model definition</summary>
    function FindModelDef(const AName: AnsiString): IModelDef;
    /// <summary>No event</summary>
    function FindEvent(const AName: AnsiString): TDoomScriptEventDef;
    /// <summary>No function</summary>
    function CallFrameFunction(const AFunctionName: AnsiString; const AEntityNumber: Integer): Boolean;
    /// <summary>No function</summary>
    function CallObjectFrameFunction(const AFunctionName: AnsiString; const AEntityNumber: Integer;
      const AEntityName: AnsiString): Boolean;
    /// <summary>The log</summary>
    function GetLog: IIdLibLog;
  end;

  /// <summary>
  ///   Runs the commands of a scenario of the damage harness (see the header of <c>harness_radius.cpp</c>) on a game with
  ///   the clip of room.cm and writes the same lines to the trace of the fake world of the rig. The keys that an actor
  ///   reads at its spawn (<c>pain</c>, <c>finalboss</c>, <c>key</c>) are read from the whole scenario first.
  /// </summary>
  TD3RadiusScenarioRunner = class
  strict private
    FWorld: TD3ClipWorld;
    FRig: TD3WorldRig;
    FRadius: TD3RadiusDamage;
    FRadiusReference: ID3RadiusDamage;
    FWords: TArray<string>;
    FSpawnKeys: TDictionary<Integer, TStringList>;
    FAnims: TDictionary<Integer, TStringList>;
    FNumJoints: TDictionary<Integer, Integer>;
    FJointLists: TDictionary<Integer, TStringList>;
    class function TwoWordKey(const AWords: TArray<string>): string; static;
    class function JoinWords(const AWords: TArray<string>; const AFirst: Integer): string; static;
    function JointList(const ANumber: Integer; const ANames: AnsiString): TArray<Integer>;
    procedure AddJointList(const ANumber: Integer; const ANames, AJoints: string);
    procedure SetupDamageGroups(const AActor: TD3Actor);
    procedure Line(const AText: string);
    function Num(const AIndex: Integer): Single;
    function Int(const AIndex: Integer): Integer;
    function Vec(const AIndex: Integer): TIdVec3;
    function Ent(const AIndex: Integer): TD3Entity;
    procedure ReadSpawnKeys(const ALines: TStrings);
    procedure AddSpawnKey(const ANumber: Integer; const AKey, AValue: string);
    procedure SpawnEntity(const ANumber: Integer; const AKind: string);
    procedure SetTime(const ATime: Integer);
    procedure RunCommand(const ACommand: string);
  public
    /// <summary>Over the clip world and the rig (not owned)</summary>
    constructor Create(const AWorld: TD3ClipWorld; const ARig: TD3WorldRig);
    destructor Destroy; override;
    /// <summary>Runs the commands of the scenario</summary>
    procedure Run(const ALines: TStrings);
    /// <summary>Declares the classes of the scenarios (the rig calls it before the class system starts)</summary>
    class procedure DeclareClasses(const AClasses: TD3ClassSystem; const AGame: TD3GameLocal;
      const ASink: TProc<string>); static;
  end;

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.TraceModel, DelphiDoom.Collision.Types,
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Actor.DamageGroups, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.ClipConvert, DelphiDoom.Tests.IdLib.Fakes;

const
  SEntityClass = 'idDamageRecorder';
  SActorClass = 'idDamageActor';
  SAttachmentClass = 'idDamageAttachment';
  // the class name idActor::Damage looks for
  SSoulCubeClass = 'idSoulCubeMissile';

{ TD3DamageLines }

class function TD3DamageLines.Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := IntToHex(PCardinal(@LValue)^, 8);
end;

class function TD3DamageLines.VectorBits(const AValue: TIdVec3): string;
begin
  Result := ' ' + Bits(AValue.X) + ' ' + Bits(AValue.Y) + ' ' + Bits(AValue.Z);
end;

class function TD3DamageLines.EntityText(const AEntity: TD3Entity): string;
begin
  if Assigned(AEntity) then
    Result := ' ' + IntToStr(AEntity.EntityNumber)
  else
    Result := ' -';
end;

class function TD3DamageLines.Damage(const ASelf, AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3;
  const ADamageDefName: AnsiString; const AScale: Single; const ALocation: Integer): string;
begin
  Result := 'DAMAGE ' + IntToStr(ASelf.EntityNumber) + EntityText(AInflictor) + EntityText(AAttacker) +
    VectorBits(ADir) + ' ' + string(ADamageDefName) + ' ' + Bits(AScale) + ' ' + IntToStr(ALocation);
end;

class function TD3DamageLines.Pain(const AWhat: string; const ASelf, AInflictor, AAttacker: TD3Entity;
  const ADamage: Integer; const ADir: TIdVec3; const ALocation: Integer): string;
begin
  Result := AWhat + ' ' + IntToStr(ASelf.EntityNumber) + EntityText(AInflictor) + EntityText(AAttacker) + ' ' +
    IntToStr(ADamage) + VectorBits(ADir) + ' ' + IntToStr(ALocation);
end;

class function TD3DamageLines.Feedback(const ASelf, AVictim, AInflictor: TD3Entity; const ADamage: Integer): string;
begin
  Result := 'FEEDBACK ' + IntToStr(ASelf.EntityNumber) + EntityText(AVictim) + EntityText(AInflictor) + ' ' +
    IntToStr(ADamage);
end;

class function TD3DamageLines.Impulse(const ASelf: TD3Entity; const AId: Integer;
  const APoint, AImpulse: TIdVec3): string;
begin
  Result := 'IMPULSE ' + IntToStr(ASelf.EntityNumber) + ' ' + IntToStr(AId) + VectorBits(APoint) +
    VectorBits(AImpulse);
end;

{ TD3DamageRecorderEntity }

procedure TD3DamageRecorderEntity.SetHealth(const AValue: Integer);
begin
  ChangeHealth(AValue);
end;

procedure TD3DamageRecorderEntity.Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3;
  const ADamageDefName: AnsiString; const AScale: Single; const ALocation: Integer);
begin
  Sink(TD3DamageLines.Damage(Self, AInflictor, AAttacker, ADir, ADamageDefName, AScale, ALocation));
  inherited Damage(AInflictor, AAttacker, ADir, ADamageDefName, AScale, ALocation);
end;

procedure TD3DamageRecorderEntity.DamageFeedback(const AVictim, AInflictor: TD3Entity; var ADamage: Integer);
begin
  Sink(TD3DamageLines.Feedback(Self, AVictim, AInflictor, ADamage));
  inherited DamageFeedback(AVictim, AInflictor, ADamage);
end;

function TD3DamageRecorderEntity.Pain(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer;
  const ADir: TIdVec3; const ALocation: Integer): Boolean;
begin
  Result := inherited Pain(AInflictor, AAttacker, ADamage, ADir, ALocation);
  Sink(TD3DamageLines.Pain('PAIN', Self, AInflictor, AAttacker, ADamage, ADir, ALocation) + ' ' +
    IntToStr(Ord(Result)));
end;

procedure TD3DamageRecorderEntity.Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer;
  const ADir: TIdVec3; const ALocation: Integer);
begin
  Sink(TD3DamageLines.Pain('KILLED', Self, AInflictor, AAttacker, ADamage, ADir, ALocation));
end;

procedure TD3DamageRecorderEntity.ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
begin
  Sink(TD3DamageLines.Impulse(Self, AId, APoint, AImpulse));
end;

{ TD3DamageRecorderActor }

procedure TD3DamageRecorderActor.SetHealth(const AValue: Integer);
begin
  ChangeHealth(AValue);
end;

procedure TD3DamageRecorderActor.Gib(const ADir: TIdVec3; const ADamageDefName: AnsiString);
begin
  Sink('GIB ' + IntToStr(EntityNumber) + ' ' + string(ADamageDefName));
end;

procedure TD3DamageRecorderActor.Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3;
  const ADamageDefName: AnsiString; const AScale: Single; const ALocation: Integer);
begin
  Sink(TD3DamageLines.Damage(Self, AInflictor, AAttacker, ADir, ADamageDefName, AScale, ALocation));
  inherited Damage(AInflictor, AAttacker, ADir, ADamageDefName, AScale, ALocation);
end;

procedure TD3DamageRecorderActor.DamageFeedback(const AVictim, AInflictor: TD3Entity; var ADamage: Integer);
begin
  Sink(TD3DamageLines.Feedback(Self, AVictim, AInflictor, ADamage));
  inherited DamageFeedback(AVictim, AInflictor, ADamage);
end;

function TD3DamageRecorderActor.Pain(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer;
  const ADir: TIdVec3; const ALocation: Integer): Boolean;
begin
  Result := inherited Pain(AInflictor, AAttacker, ADamage, ADir, ALocation);
  Sink(TD3DamageLines.Pain('PAIN', Self, AInflictor, AAttacker, ADamage, ADir, ALocation) + ' ' +
    IntToStr(Ord(Result)));
end;

procedure TD3DamageRecorderActor.Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer;
  const ADir: TIdVec3; const ALocation: Integer);
begin
  Sink(TD3DamageLines.Pain('KILLED', Self, AInflictor, AAttacker, ADamage, ADir, ALocation));
end;

procedure TD3DamageRecorderActor.ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
begin
  Sink(TD3DamageLines.Impulse(Self, AId, APoint, AImpulse));
end;

{ TD3DamageRecorderAttachment }

procedure TD3DamageRecorderAttachment.Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3;
  const ADamageDefName: AnsiString; const AScale: Single; const ALocation: Integer);
begin
  Sink(TD3DamageLines.Damage(Self, AInflictor, AAttacker, ADir, ADamageDefName, AScale, ALocation));
  inherited Damage(AInflictor, AAttacker, ADir, ADamageDefName, AScale, ALocation);
end;

procedure TD3DamageRecorderAttachment.DamageFeedback(const AVictim, AInflictor: TD3Entity; var ADamage: Integer);
begin
  Sink(TD3DamageLines.Feedback(Self, AVictim, AInflictor, ADamage));
  inherited DamageFeedback(AVictim, AInflictor, ADamage);
end;

function TD3DamageRecorderAttachment.Pain(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer;
  const ADir: TIdVec3; const ALocation: Integer): Boolean;
begin
  Result := inherited Pain(AInflictor, AAttacker, ADamage, ADir, ALocation);
  Sink(TD3DamageLines.Pain('PAIN', Self, AInflictor, AAttacker, ADamage, ADir, ALocation) + ' ' +
    IntToStr(Ord(Result)));
end;

procedure TD3DamageRecorderAttachment.Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer;
  const ADir: TIdVec3; const ALocation: Integer);
begin
  Sink(TD3DamageLines.Pain('KILLED', Self, AInflictor, AAttacker, ADamage, ADir, ALocation));
end;

procedure TD3DamageRecorderAttachment.ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
begin
  Sink(TD3DamageLines.Impulse(Self, AId, APoint, AImpulse));
end;

{ TD3NoAnimation }

constructor TD3NoAnimation.Create;
begin
  inherited Create;
  FLog := TIdLibLogRecorder.Create;
end;

function TD3NoAnimation.FindModelDef(const AName: AnsiString): IModelDef;
begin
  Result := nil;
end;

function TD3NoAnimation.FindEvent(const AName: AnsiString): TDoomScriptEventDef;
begin
  Result := nil;
end;

function TD3NoAnimation.CallFrameFunction(const AFunctionName: AnsiString; const AEntityNumber: Integer): Boolean;
begin
  Result := False;
end;

function TD3NoAnimation.CallObjectFrameFunction(const AFunctionName: AnsiString; const AEntityNumber: Integer;
  const AEntityName: AnsiString): Boolean;
begin
  Result := False;
end;

function TD3NoAnimation.GetLog: IIdLibLog;
begin
  Result := FLog;
end;

{ TD3RadiusScenarioRunner }

class procedure TD3RadiusScenarioRunner.DeclareClasses(const AClasses: TD3ClassSystem; const AGame: TD3GameLocal;
  const ASink: TProc<string>);
var
  LClasses: TD3ClassSystem;
  LGame: TD3GameLocal;
  LAnimation: ID3Animation;
  LSink: TProc<string>;
begin
  LClasses := AClasses;
  LGame := AGame;
  LAnimation := TD3NoAnimation.Create;
  LSink := ASink;
  LClasses.Declare(SEntityClass, 'idEntity',
    function: TD3Class
    begin
      Result := TD3DamageRecorderEntity.Create(LGame, LGame);
      TD3DamageRecorderEntity(Result).Sink := LSink;
    end, TD3Entity.SpawnClass);
  LClasses.Declare(SSoulCubeClass, 'idEntity',
    function: TD3Class
    begin
      Result := TD3DamageRecorderEntity.Create(LGame, LGame);
      TD3DamageRecorderEntity(Result).Sink := LSink;
    end, TD3Entity.SpawnClass);
  LClasses.Declare(SActorClass, 'idEntity',
    function: TD3Class
    begin
      Result := TD3DamageRecorderActor.Create(LGame, LGame, LAnimation);
      TD3DamageRecorderActor(Result).Sink := LSink;
    end, TD3Actor.SpawnClass);
  LClasses.Declare(SAttachmentClass, 'idEntity',
    function: TD3Class
    begin
      Result := TD3DamageRecorderAttachment.Create(LGame, LGame, LAnimation);
      TD3DamageRecorderAttachment(Result).Sink := LSink;
    end, TD3Entity.SpawnClass);
end;

constructor TD3RadiusScenarioRunner.Create(const AWorld: TD3ClipWorld; const ARig: TD3WorldRig);
begin
  inherited Create;
  FWorld := AWorld;
  FRig := ARig;
  FSpawnKeys := TObjectDictionary<Integer, TStringList>.Create([doOwnsValues]);
  FAnims := TObjectDictionary<Integer, TStringList>.Create([doOwnsValues]);
  FNumJoints := TDictionary<Integer, Integer>.Create;
  FJointLists := TObjectDictionary<Integer, TStringList>.Create([doOwnsValues]);
  FWorld.PrintTo(FRig.World.Trace);
  FRig.World.AddDef('damage_entity', ['spawnclass', SEntityClass]);
  FRig.World.AddDef('damage_actor', ['spawnclass', SActorClass]);
  FRig.World.AddDef('damage_attachment', ['spawnclass', SAttachmentClass]);
  FRig.World.AddDef('damage_soulcube', ['spawnclass', SSoulCubeClass]);
  FRadius := TD3RadiusDamage.Create(FRig.Game, FRig.Game);
  FRadiusReference := FRadius;
  FRig.Game.RadiusDamage := FRadiusReference;
end;

destructor TD3RadiusScenarioRunner.Destroy;
begin
  FRadiusReference := nil;
  FJointLists.Free;
  FNumJoints.Free;
  FAnims.Free;
  FSpawnKeys.Free;
  inherited Destroy;
end;

procedure TD3RadiusScenarioRunner.Line(const AText: string);
begin
  FRig.World.Line(AText);
end;

function TD3RadiusScenarioRunner.Num(const AIndex: Integer): Single;
var
  LDouble: Double;
begin
  // atof gives a double, the harness makes it a float
  LDouble := StrToFloat(FWords[AIndex], TFormatSettings.Invariant);
  Result := LDouble;
end;

function TD3RadiusScenarioRunner.Int(const AIndex: Integer): Integer;
begin
  Result := StrToInt(FWords[AIndex]);
end;

function TD3RadiusScenarioRunner.Vec(const AIndex: Integer): TIdVec3;
begin
  Result := TIdVec3.Create(Num(AIndex), Num(AIndex + 1), Num(AIndex + 2));
end;

function TD3RadiusScenarioRunner.Ent(const AIndex: Integer): TD3Entity;
begin
  if FWords[AIndex] = '-' then
    Result := nil
  else
    Result := FRig.Game.Entities[Int(AIndex)];
end;

procedure TD3RadiusScenarioRunner.AddSpawnKey(const ANumber: Integer; const AKey, AValue: string);
var
  LKeys: TStringList;
begin
  if not FSpawnKeys.TryGetValue(ANumber, LKeys) then
  begin
    LKeys := TStringList.Create;
    FSpawnKeys.Add(ANumber, LKeys);
  end;
  LKeys.Add(AKey);
  LKeys.Add(AValue);
end;

procedure TD3RadiusScenarioRunner.ReadSpawnKeys(const ALines: TStrings);
var
  LIndex: Integer;
  LWords: TArray<string>;
begin
  for LIndex := 0 to ALines.Count - 1 do
  begin
    LWords := Trim(ALines[LIndex]).Split([' '], TStringSplitOptions.ExcludeEmpty);
    if Length(LWords) = 0 then
      Continue;
    if LWords[0] = 'pain' then
    begin
      // the harness gives the milliseconds of the field, the actor reads seconds
      AddSpawnKey(StrToInt(LWords[1]), 'pain_delay',
        FloatToStr(StrToInt(LWords[2]) / 1000, TFormatSettings.Invariant));
      AddSpawnKey(StrToInt(LWords[1]), 'pain_threshold', LWords[3]);
    end
    else if LWords[0] = 'finalboss' then
      AddSpawnKey(StrToInt(LWords[1]), 'finalBoss', LWords[2])
    else if LWords[0] = 'key' then
      AddSpawnKey(StrToInt(LWords[1]), LWords[2], LWords[3])
    else if LWords[0] = 'key2' then
      AddSpawnKey(StrToInt(LWords[1]), TwoWordKey(LWords), JoinWords(LWords, 4));
  end;
end;

class function TD3RadiusScenarioRunner.TwoWordKey(const AWords: TArray<string>): string;
begin
  // a key of two words, '-' for an empty second word
  Result := AWords[2] + ' ';
  if AWords[3] <> '-' then
    Result := Result + AWords[3];
end;

class function TD3RadiusScenarioRunner.JoinWords(const AWords: TArray<string>; const AFirst: Integer): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := AFirst to High(AWords) do
  begin
    if LIndex > AFirst then
      Result := Result + ' ';
    Result := Result + AWords[LIndex];
  end;
end;

procedure TD3RadiusScenarioRunner.AddJointList(const ANumber: Integer; const ANames, AJoints: string);
var
  LLists: TStringList;
begin
  if not FJointLists.TryGetValue(ANumber, LLists) then
  begin
    LLists := TStringList.Create;
    // idStrList::FindIndex compares with the case
    LLists.CaseSensitive := True;
    FJointLists.Add(ANumber, LLists);
  end;
  LLists.Add(ANames + '=' + AJoints);
end;

function TD3RadiusScenarioRunner.JointList(const ANumber: Integer; const ANames: AnsiString): TArray<Integer>;
var
  LLists: TStringList;
  LIndex: Integer;
  LText: string;
  LPart: string;
begin
  // the answer of the scenario, as idHarnessAnimator::GetJointList gives it
  Result := nil;
  if not FJointLists.TryGetValue(ANumber, LLists) then
    Exit;
  LIndex := LLists.IndexOfName(string(ANames));
  if LIndex < 0 then
    Exit;
  LText := LLists.ValueFromIndex[LIndex];
  if LText = '-' then
    Exit;
  for LPart in LText.Split([',']) do
    Result := Result + [StrToInt(LPart)];
end;

procedure TD3RadiusScenarioRunner.SetupDamageGroups(const AActor: TD3Actor);
var
  LSelf: TD3RadiusScenarioRunner;
  LNumber, LJoints, LIndex: Integer;
  LGroups: TD3ActorDamageGroups;
  LGroup: AnsiString;
begin
  LSelf := Self;
  LNumber := AActor.EntityNumber;
  if not FNumJoints.TryGetValue(LNumber, LJoints) then
    LJoints := 0;
  LGroups := AActor.DamageGroups;
  LGroups.Setup(AActor.SpawnArgs, LJoints,
    function(ANames: AnsiString): TArray<Integer>
    begin
      Result := LSelf.JointList(LNumber, ANames);
    end);
  // damageGroups and damageScale have the same number of entries
  Line(Format('GROUPS %d %d %d', [LNumber, LGroups.NumJoints, LGroups.NumJoints]));
  for LIndex := 0 to LGroups.NumJoints - 1 do
  begin
    LGroup := LGroups.GetDamageGroup(LIndex);
    if LGroup = '' then
      LGroup := '-';
    Line(Format('GROUP %d %d %s %s', [LNumber, LIndex, string(LGroup),
      TD3DamageLines.Bits(LGroups.Scale(LIndex))]));
  end;
end;

procedure TD3RadiusScenarioRunner.SpawnEntity(const ANumber: Integer; const AKind: string);
var
  LArgs: TArray<AnsiString>;
  LKeys: TStringList;
  LIndex: Integer;
  LEntity: TD3Entity;
  LClassName: AnsiString;
begin
  if AKind = 'actor' then
    LClassName := 'damage_actor'
  else if AKind = 'attachment' then
    LClassName := 'damage_attachment'
  else if AKind = 'soulcube' then
    LClassName := 'damage_soulcube'
  else
    LClassName := 'damage_entity';
  LArgs := ['classname', LClassName, 'name', AnsiString('ent' + IntToStr(ANumber)),
    'spawn_entnum', AnsiString(IntToStr(ANumber))];
  if FSpawnKeys.TryGetValue(ANumber, LKeys) then
    for LIndex := 0 to LKeys.Count - 1 do
      LArgs := LArgs + [AnsiString(LKeys[LIndex])];
  // the fake world writes the calls of the game to the script (SetEntity): the harness has no such lines
  FRig.World.Quiet := True;
  try
    LEntity := FRig.Spawn(LArgs);
  finally
    FRig.World.Quiet := False;
  end;
  Assert(Assigned(LEntity) and (LEntity.EntityNumber = ANumber));
  // the harness makes its entities with no damage and no health
  LEntity.TakeDamage := False;
  if LEntity is TD3DamageRecorderEntity then
    TD3DamageRecorderEntity(LEntity).SetHealth(0)
  else if LEntity is TD3DamageRecorderActor then
    TD3DamageRecorderActor(LEntity).SetHealth(0);
end;

procedure TD3RadiusScenarioRunner.SetTime(const ATime: Integer);
var
  LMsec: Integer;
begin
  if ATime <= FRig.Game.Time then
    Exit;
  // one frame of the missing time: no entity of the scenarios thinks
  LMsec := FRig.Game.Msec;
  FRig.Game.Msec := ATime - FRig.Game.Time;
  try
    FRig.Game.RunFrameThink;
  finally
    FRig.Game.Msec := LMsec;
  end;
end;

procedure TD3RadiusScenarioRunner.RunCommand(const ACommand: string);
var
  LEntity: TD3Entity;
  LTrm: TTraceModel;
  LModel: TD3ClipModel;
  LPoint: TIdVec3;
  LReturn: Boolean;
  LText: string;
  LKeys: TArray<AnsiString>;
  LIndex: Integer;
  LGroup: AnsiString;
begin
  if ACommand = 'init' then
  begin
    FWorld.Clip.Init;
    Exit;
  end;
  if ACommand = 'world' then
  begin
    SpawnEntity(Int(1), 'entity');
    FRig.Game.SetWorldEntity(FRig.Game.Entities[Int(1)]);
    Exit;
  end;
  if ACommand = 'def' then
  begin
    LKeys := nil;
    for LIndex := 2 to High(FWords) do
      LKeys := LKeys + [AnsiString(FWords[LIndex])];
    FRig.World.AddDef(AnsiString(FWords[1]), LKeys);
    Exit;
  end;
  if ACommand = 'ent' then
  begin
    SpawnEntity(Int(1), FWords[2]);
    Exit;
  end;
  if (ACommand = 'key') or (ACommand = 'key2') or (ACommand = 'finalboss') then
    // read at the spawn
    Exit;
  if ACommand = 'joints' then
  begin
    FNumJoints.AddOrSetValue(Int(1), Int(2));
    Exit;
  end;
  if ACommand = 'jointlist' then
  begin
    AddJointList(Int(1), JoinWords(FWords, 3), FWords[2]);
    Exit;
  end;
  if ACommand = 'setupdamage' then
  begin
    SetupDamageGroups(TD3Actor(Ent(1)));
    Exit;
  end;
  if ACommand = 'location' then
  begin
    LGroup := TD3Actor(Ent(1)).DamageGroups.GetDamageGroup(Int(3));
    if LGroup = '' then
      LGroup := '-';
    Line(Format('LOCATION %d %d %d %d %s', [Int(1), Int(2), Int(3),
      TD3Actor(Ent(1)).DamageGroups.GetDamageForLocation(Int(2), Int(3)), string(LGroup)]));
    Exit;
  end;
  if ACommand = 'headjoint' then
  begin
    Line(Format('HEADJOINT %d %d %d', [Int(1), Int(2), TD3Actor(Ent(1)).DamageGroups.HeadDamageJoint(Int(2))]));
    Exit;
  end;
  if ACommand = 'health' then
  begin
    LEntity := Ent(1);
    if LEntity is TD3DamageRecorderEntity then
      TD3DamageRecorderEntity(LEntity).SetHealth(Int(2))
    else if LEntity is TD3DamageRecorderActor then
      TD3DamageRecorderActor(LEntity).SetHealth(Int(2));
    Exit;
  end;
  if ACommand = 'takedamage' then
  begin
    Ent(1).TakeDamage := Int(2) <> 0;
    Exit;
  end;
  if ACommand = 'body' then
  begin
    TD3AFAttachment(Ent(1)).SetBody(Ent(2), '', Int(3));
    Exit;
  end;
  if ACommand = 'pain' then
  begin
    // pain_delay and pain_threshold were spawn keys; painTime is the time of a preventPain
    TD3Actor(Ent(1)).Anims.AllowPain := Int(4) <> 0;
    if Int(5) > 0 then
      TD3Actor(Ent(1)).PreventPain(Int(5) / 1000);
    if FWords[6] = '-' then
      TD3Actor(Ent(1)).Anims.Prefix := ''
    else
      TD3Actor(Ent(1)).Anims.Prefix := AnsiString(FWords[6]);
    Exit;
  end;
  if ACommand = 'anim' then
  begin
    // the actors of the scenarios have no model: the harness answers HasAnim from its list, here no animation exists
    Exit;
  end;
  if ACommand = 'box' then
  begin
    LTrm := TTraceModel.Create;
    try
      LTrm.SetupBox(TGeoBounds.Make(TD3ClipConvert.ToGeo(Vec(2)), TD3ClipConvert.ToGeo(Vec(5))));
      LModel := TD3ClipModel.Create(FWorld.Manager, LTrm);
    finally
      LTrm.Free;
    end;
    LModel.Contents := CONTENTS_BODY;
    // the physics owns the model from now on
    Ent(1).GetPhysics.SetClipModel(LModel);
    Exit;
  end;
  if ACommand = 'origin' then
  begin
    Ent(1).GetPhysics.SetOrigin(Vec(2));
    Exit;
  end;
  if ACommand = 'time' then
  begin
    SetTime(Int(1));
    Exit;
  end;
  if ACommand = 'damage' then
  begin
    Ent(1).Damage(Ent(2), Ent(3), Vec(4), AnsiString(FWords[7]), Num(8), Int(9));
    Exit;
  end;
  if ACommand = 'radius' then
  begin
    FRadiusReference.RadiusDamage(Vec(1), Ent(4), Ent(5), Ent(6), Ent(7), AnsiString(FWords[8]), Num(9));
    Exit;
  end;
  if ACommand = 'candamage' then
  begin
    LReturn := FRadius.CanDamage(Ent(1), Vec(2), LPoint);
    Line(Format('CANDAMAGE %d %d%s', [Int(1), Ord(LReturn), TD3DamageLines.VectorBits(LPoint)]));
    Exit;
  end;
  if ACommand = 'state' then
  begin
    LEntity := Ent(1);
    LText := Format('STATE %d %d', [LEntity.EntityNumber, LEntity.Health]);
    if LEntity is TD3Actor then
    begin
      if TD3Actor(LEntity).PainAnim = '' then
        LText := LText + ' -'
      else
        LText := LText + ' ' + string(TD3Actor(LEntity).PainAnim);
      LText := LText + ' ' + IntToStr(TD3Actor(LEntity).PainDebounceTime);
    end;
    Line(LText);
    Exit;
  end;
  Line('UNKNOWN ' + ACommand);
end;

procedure TD3RadiusScenarioRunner.Run(const ALines: TStrings);
var
  LIndex: Integer;
  LLine: string;
begin
  ReadSpawnKeys(ALines);
  for LIndex := 0 to ALines.Count - 1 do
  begin
    LLine := Trim(ALines[LIndex]);
    if (LLine = '') or (LLine[1] = '#') then
      Continue;
    Line('CMD ' + LLine);
    FWords := LLine.Split([' '], TStringSplitOptions.ExcludeEmpty);
    RunCommand(FWords[0]);
  end;
end;

end.

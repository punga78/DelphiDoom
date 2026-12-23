{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the scenarios of the sight   }
{  and of the enemy of idAI                                                    }
{                                                                              }
{  The fakes of Tools\Verifica\255\harness_sight.cpp written in Delphi: the    }
{  entities (the AI is entity 0; "ai <id>" makes more), their physics, the     }
{  traces, the clients, the active entities, the PVS, the enemy lists and a    }
{  navigation made of queues. Every call writes the line of the golden         }
{  format; the scenario runs on TD3AISight, TD3AIEnemy and TD3EnemyListRules.  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SightScenario;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Aas.D3.Intf, DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.AI.Sight.Intf,
  DelphiDoom.D3Game.AI.Movement, DelphiDoom.D3Game.AI.Enemy, DelphiDoom.D3Game.EnemyList.Intf;

type
  /// <summary>The kind of an entity of the harness</summary>
  TD3SightFakeKind = (Entity, Actor, Player);

  /// <summary>An entity of the harness: its physics, eyes and flags</summary>
  TD3SightFakeEntity = class
  public
    /// <summary>The number of the scenario (0 is the AI, 1000 the world)</summary>
    Id: Integer;
    /// <summary>entity, actor or player</summary>
    Kind: TD3SightFakeKind;
    /// <summary>GetPhysics()->GetOrigin()</summary>
    Origin: TIdVec3;
    /// <summary>GetPhysics()->GetGravityNormal()</summary>
    GravityNormal: TIdVec3;
    /// <summary>eyeOffset.z</summary>
    EyeHeight: Single;
    /// <summary>HasGroundContacts</summary>
    Ground: Boolean;
    /// <summary>team, rank, health</summary>
    Team, Rank, Health: Integer;
    /// <summary>fl.hidden, fl.isDormant, fl.notarget, noclip, in the PVS of the AI</summary>
    Hidden, Dormant, NoTarget, NoClip, InPvs: Boolean;
    /// <summary>An entity straight up, in the PVS</summary>
    constructor Create(const AId: Integer; const AKind: TD3SightFakeKind);
  end;

  /// <summary>An idAI of the harness: its entity, flags of the script, view, move state and enemy</summary>
  // stile-ok: S05 i finti dell'harness stanno con il pilota che li usa
  TD3SightFakeAi = class
  public
    /// <summary>The entity of the AI (owned by the runner)</summary>
    Entity: TD3SightFakeEntity;
    /// <summary>The flags of the script object</summary>
    Flags: TDictionary<AnsiString, Boolean>;
    /// <summary>viewAxis</summary>
    View: TIdMat3;
    /// <summary>fovDot</summary>
    FovDot: Single;
    /// <summary>The move state and the navigation</summary>
    Movement: TD3AIMovement;
    /// <summary>The enemy (made by the runner when the run starts)</summary>
    Enemy: TD3AIEnemy;
    /// <summary>An AI on its entity, straight view, no navigation</summary>
    constructor Create(const AEntity: TD3SightFakeEntity);
    destructor Destroy; override;
  end;

  /// <summary>The game and the AI of the harness, and the commands of its scenarios</summary>
  // stile-ok: S05 i finti dell'harness stanno con il pilota che li usa
  TD3SightScenarioRunner = class(TInterfacedObject, ID3SightWorld, ID3EnemyLists)
  strict private
    FOut: TStringList;
    FEntities: TObjectDictionary<Integer, TD3SightFakeEntity>;
    FAis: TObjectList<TD3SightFakeAi>;
    FCurrent: TD3SightFakeAi;
    FWorldEntity: TD3SightFakeEntity;
    FClients: TList<TObject>;
    FActive: TList<TObject>;
    FFractions: TList<Single>;
    FHits: TList<Integer>;
    FAreas: TList<Integer>;
    FPaths: TList<Integer>;
    FNavigator: IAasNavigator;
    FLists: ID3EnemyLists;
    FTime: Integer;
    FPlayerPvs: Boolean;
    FAlertReference: Integer;
    FAlertTime: Integer;
    FRunning: Boolean;
    function Fake(const AWord: string): TD3SightFakeEntity;
    function Eye(const AAi: TD3SightFakeAi): TD3SightEye;
    function NextTrace(const AStart, AEnd: TIdVec3): TD3ShotTrace;
    procedure AddAi(const AEntity: TD3SightFakeEntity);
    procedure Command(const AWords: TArray<string>);
    function Action(const AWords: TArray<string>): Boolean;
    function ListAction(const AWords: TArray<string>): Boolean;
    procedure WriteState;
    function CreateOwner(const AAi: TD3SightFakeAi): TD3EnemyOwner;
  public
    /// <summary>A runner with the state of the harness at the start (the AI of team 1)</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Runs every line of the scenario</summary>
    procedure Run(const AScenario: TStrings);
    /// <summary>The lines written</summary>
    property Output: TStringList read FOut;
    { ID3SightWorld }
    /// <inheritdoc/>
    function GetTime: Integer;
    /// <inheritdoc/>
    function TracePoint(const AStart, AEnd: TIdVec3; const AContentMask: Integer;
      const APassEntity: TObject): TD3ShotTrace;
    /// <inheritdoc/>
    function Describe(const AEntity: TObject): TD3SightActor;
    /// <inheritdoc/>
    function GetClients: TArray<TObject>;
    /// <inheritdoc/>
    function GetActiveEntities: TArray<TObject>;
    /// <inheritdoc/>
    function InPlayerPVS(const AEntity: TObject): Boolean;
    /// <inheritdoc/>
    function InPVSOf(const AFrom, ATo: TObject): Boolean;
    /// <inheritdoc/>
    function GetFloorPos(const AEntity: TObject; const AMaxDistance: Single; out AFloorPos: TIdVec3): Boolean;
    /// <inheritdoc/>
    function OnLadder(const AEntity: TObject): Boolean;
    /// <inheritdoc/>
    function TrackEntity(const AEntity: TObject): Integer;
    /// <inheritdoc/>
    function ResolveEntity(const AReference: Integer): TObject;
    /// <summary>idGameLocal::AlertAI of the harness (msec 16)</summary>
    procedure AlertAI(const AEntity: TObject);
    /// <inheritdoc/>
    function GetAlertEntity: TObject;
    /// <summary>The enemy lists of the harness (idActor::enemyList)</summary>
    property Lists: ID3EnemyLists read FLists implements ID3EnemyLists;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdCNumbers, DelphiDoom.D3Game.AI.Move.Types, DelphiDoom.D3Game.AI.Sight,
  DelphiDoom.D3Game.EnemyLists, DelphiDoom.D3Game.EnemyList.Rules, DelphiDoom.Tests.D3Game.SightNavigator;

const
  WORLD_ID = 1000;
  // gameLocal.msec of the harness
  HARNESS_MSEC = 16;
  HIT_NONE = -1;
  SUnknownCommand = 'ERROR unknown command %s';
  SEnemyVisible = 'AI_ENEMY_VISIBLE';
  SEnemyInFov = 'AI_ENEMY_IN_FOV';
  SEnemyDead = 'AI_ENEMY_DEAD';
  SDead = 'AI_DEAD';
  SDestinationUnreachable = 'AI_DEST_UNREACHABLE';

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := IntToHex(PCardinal(@LValue)^, 8);
end;

function VectorBits(const AVector: TIdVec3): string;
begin
  Result := ' ' + Bits(AVector.X) + ' ' + Bits(AVector.Y) + ' ' + Bits(AVector.Z);
end;

// atof of the harness: the value as a float
function Value(const AText: string): Single;
begin
  Result := TIdCNumbers.Atof(AnsiString(AText));
end;

function Vector(const AWords: TArray<string>; const AIndex: Integer): TIdVec3;
begin
  Result := TIdVec3.Create(Value(AWords[AIndex]), Value(AWords[AIndex + 1]), Value(AWords[AIndex + 2]));
end;

function Matrix(const AWords: TArray<string>; const AIndex: Integer): TIdMat3;
begin
  Result := TIdMat3.Create(Vector(AWords, AIndex), Vector(AWords, AIndex + 3), Vector(AWords, AIndex + 6));
end;

function IdOf(const AEntity: TObject): Integer;
begin
  if AEntity is TD3SightFakeEntity then
    Result := TD3SightFakeEntity(AEntity).Id
  else
    Result := -1;
end;

{ TD3SightFakeEntity }

constructor TD3SightFakeEntity.Create(const AId: Integer; const AKind: TD3SightFakeKind);
begin
  inherited Create;
  Id := AId;
  Kind := AKind;
  GravityNormal := TIdVec3.Create(0, 0, -1);
  InPvs := True;
end;

{ TD3SightFakeAi }

constructor TD3SightFakeAi.Create(const AEntity: TD3SightFakeEntity);
begin
  inherited Create;
  Entity := AEntity;
  Flags := TDictionary<AnsiString, Boolean>.Create;
  View := TIdMat3.Identity;
  Movement := TD3AIMovement.Create(nil, Default(TD3MoveBody));
end;

destructor TD3SightFakeAi.Destroy;
begin
  FreeAndNil(Enemy);
  Movement.Free;
  Flags.Free;
  inherited Destroy;
end;

{ TD3SightScenarioRunner }

constructor TD3SightScenarioRunner.Create;
var
  LAi: TD3SightFakeEntity;
begin
  inherited Create;
  FOut := TStringList.Create;
  FEntities := TObjectDictionary<Integer, TD3SightFakeEntity>.Create([doOwnsValues]);
  FAis := TObjectList<TD3SightFakeAi>.Create(True);
  FWorldEntity := TD3SightFakeEntity.Create(WORLD_ID, TD3SightFakeKind.Entity);
  FEntities.Add(WORLD_ID, FWorldEntity);
  FClients := TList<TObject>.Create;
  FActive := TList<TObject>.Create;
  FFractions := TList<Single>.Create;
  FHits := TList<Integer>.Create;
  FAreas := TList<Integer>.Create;
  FPaths := TList<Integer>.Create;
  FNavigator := TD3SightQueueNavigator.Create(FOut, FAreas, FPaths);
  FLists := TD3EnemyLists.Create;
  FPlayerPvs := True;
  LAi := TD3SightFakeEntity.Create(0, TD3SightFakeKind.Actor);
  LAi.Team := 1;
  FEntities.Add(0, LAi);
  AddAi(LAi);
end;

destructor TD3SightScenarioRunner.Destroy;
begin
  FAis.Free;
  FNavigator := nil;
  FLists := nil;
  FPaths.Free;
  FAreas.Free;
  FHits.Free;
  FFractions.Free;
  FActive.Free;
  FClients.Free;
  FEntities.Free;
  FOut.Free;
  inherited Destroy;
end;

procedure TD3SightScenarioRunner.AddAi(const AEntity: TD3SightFakeEntity);
var
  LAi: TD3SightFakeAi;
begin
  LAi := TD3SightFakeAi.Create(AEntity);
  FAis.Add(LAi);
  if not Assigned(FCurrent) then
    FCurrent := LAi;
  // the enemy holds the runner by its interface: it is made while the scenario runs and goes at its end
  if FRunning then
    LAi.Enemy := TD3AIEnemy.Create(Self, LAi.Movement, CreateOwner(LAi));
end;

function TD3SightScenarioRunner.CreateOwner(const AAi: TD3SightFakeAi): TD3EnemyOwner;
var
  LSelf: TD3SightScenarioRunner;
  LAi: TD3SightFakeAi;
begin
  LSelf := Self;
  LAi := AAi;
  Result.GetEye :=
    function: TD3SightEye
    begin
      Result := LSelf.Eye(LAi);
    end;
  Result.SetFlag :=
    procedure(AName: AnsiString; AValue: Boolean)
    begin
      LAi.Flags.AddOrSetValue(AName, AValue);
    end;
  Result.GetFlag :=
    function(AName: AnsiString): Boolean
    begin
      Result := LAi.Flags.TryGetValue(AName, Result) and Result;
    end;
  Result.SetChatSound :=
    procedure
    begin
      LSelf.FOut.Add('CHAT');
    end;
  Result.TurnToward :=
    procedure(APoint: TIdVec3)
    begin
    end;
  Result.ForceBlink :=
    procedure
    begin
    end;
end;

function TD3SightScenarioRunner.Fake(const AWord: string): TD3SightFakeEntity;
begin
  if AWord = 'none' then
    Exit(nil);
  if not FEntities.TryGetValue(StrToInt(AWord), Result) then
    Result := nil;
end;

function TD3SightScenarioRunner.Eye(const AAi: TD3SightFakeAi): TD3SightEye;
var
  LEntity: TD3SightFakeEntity;
begin
  LEntity := AAi.Entity;
  Result.Entity := LEntity;
  Result.Origin := LEntity.Origin;
  Result.EyePosition := LEntity.Origin + LEntity.GravityNormal * -LEntity.EyeHeight;
  Result.Forward := AAi.View.Rows[0];
  Result.GravityNormal := LEntity.GravityNormal;
  Result.FovDot := AAi.FovDot;
  Result.Team := LEntity.Team;
  Result.Rank := LEntity.Rank;
end;

procedure TD3SightScenarioRunner.Run(const AScenario: TStrings);
var
  LLine: string;
  LWords: TArray<string>;
  LAi: TD3SightFakeAi;
begin
  // the enemies hold the runner by its interface: they go at the end of the run, so that the runner can go
  FRunning := True;
  for LAi in FAis do
    LAi.Enemy := TD3AIEnemy.Create(Self, LAi.Movement, CreateOwner(LAi));
  try
    for LLine in AScenario do
    begin
      LWords := Trim(LLine).Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
      if (Length(LWords) = 0) or LWords[0].StartsWith('#') then
        Continue;
      FOut.Add('CMD ' + TrimRight(LLine));
      Command(LWords);
    end;
  finally
    FRunning := False;
    for LAi in FAis do
      FreeAndNil(LAi.Enemy);
  end;
end;

procedure TD3SightScenarioRunner.Command(const AWords: TArray<string>);
var
  LCommand: string;
  LEntity: TD3SightFakeEntity;
  LKind: TD3SightFakeKind;
  LAi: TD3SightFakeAi;
begin
  LCommand := AWords[0];
  if LCommand = 'time' then
    FTime := StrToInt(AWords[1])
  else if LCommand = 'playerpvs' then
    FPlayerPvs := StrToInt(AWords[1]) <> 0
  else if LCommand = 'actor' then
  begin
    if AWords[2] = 'player' then
      LKind := TD3SightFakeKind.Player
    else if AWords[2] = 'actor' then
      LKind := TD3SightFakeKind.Actor
    else
      LKind := TD3SightFakeKind.Entity;
    LEntity := TD3SightFakeEntity.Create(StrToInt(AWords[1]), LKind);
    FEntities.AddOrSetValue(LEntity.Id, LEntity);
  end
  else if LCommand = 'ai' then
  begin
    LEntity := TD3SightFakeEntity.Create(StrToInt(AWords[1]), TD3SightFakeKind.Actor);
    LEntity.Team := 1;
    FEntities.AddOrSetValue(LEntity.Id, LEntity);
    AddAi(LEntity);
  end
  else if LCommand = 'use' then
  begin
    LEntity := Fake(AWords[1]);
    for LAi in FAis do
      if LAi.Entity = LEntity then
        FCurrent := LAi;
  end
  else if LCommand = 'aas' then
  begin
    if StrToInt(AWords[1]) <> 0 then
      FCurrent.Movement.Aas := FNavigator
    else
      FCurrent.Movement.Aas := nil;
  end
  else if LCommand = 'area' then
    FAreas.Add(StrToInt(AWords[1]))
  else if LCommand = 'path' then
    FPaths.Add(StrToInt(AWords[1]))
  else if LCommand = 'origin' then
    Fake(AWords[1]).Origin := Vector(AWords, 2)
  else if LCommand = 'gravity' then
    Fake(AWords[1]).GravityNormal := Vector(AWords, 2)
  else if LCommand = 'eye' then
    Fake(AWords[1]).EyeHeight := Value(AWords[2])
  else if LCommand = 'ground' then
    Fake(AWords[1]).Ground := StrToInt(AWords[2]) <> 0
  else if LCommand = 'view' then
    FCurrent.View := Matrix(AWords, 1)
  else if LCommand = 'fov' then
    FCurrent.FovDot := Value(AWords[1])
  else if LCommand = 'team' then
    Fake(AWords[1]).Team := StrToInt(AWords[2])
  else if LCommand = 'rank' then
    Fake(AWords[1]).Rank := StrToInt(AWords[2])
  else if LCommand = 'health' then
    Fake(AWords[1]).Health := StrToInt(AWords[2])
  else if LCommand = 'hidden' then
    Fake(AWords[1]).Hidden := StrToInt(AWords[2]) <> 0
  else if LCommand = 'dormant' then
    Fake(AWords[1]).Dormant := StrToInt(AWords[2]) <> 0
  else if LCommand = 'notarget' then
    Fake(AWords[1]).NoTarget := StrToInt(AWords[2]) <> 0
  else if LCommand = 'noclip' then
    Fake(AWords[1]).NoClip := StrToInt(AWords[2]) <> 0
  else if LCommand = 'inpvs' then
    Fake(AWords[1]).InPvs := StrToInt(AWords[2]) <> 0
  else if LCommand = 'dead' then
    FCurrent.Flags.AddOrSetValue(SDead, StrToInt(AWords[1]) <> 0)
  else if LCommand = 'movetype' then
    FCurrent.Movement.SetMoveType(TD3MoveType(StrToInt(AWords[1])))
  else if LCommand = 'client' then
    FClients.Add(Fake(AWords[1]))
  else if LCommand = 'active' then
    FActive.Add(Fake(AWords[1]))
  else if LCommand = 'trace' then
  begin
    FFractions.Add(Value(AWords[1]));
    if AWords[2] = 'none' then
      FHits.Add(HIT_NONE)
    else if AWords[2] = 'world' then
      FHits.Add(WORLD_ID)
    else
      FHits.Add(StrToInt(AWords[2]));
  end
  else if ListAction(AWords) or Action(AWords) then
    WriteState;
end;

function TD3SightScenarioRunner.ListAction(const AWords: TArray<string>): Boolean;
var
  LCommand: string;
  LEnemy: TObject;
  LEntity: TD3SightFakeEntity;
  LLine: string;
begin
  Result := True;
  LCommand := AWords[0];
  if LCommand = 'hasenemies' then
    FOut.Add('RETURN i ' + IntToStr(Ord(TD3EnemyListRules.HasEnemies(Self, FLists, Fake(AWords[1])))))
  else if LCommand = 'nextenemy' then
  begin
    // the errors of Event_NextEnemy end the harness: the scenarios do not reach them
    TD3EnemyListRules.NextEnemy(Self, FLists, Fake(AWords[1]), Fake(AWords[2]), LEnemy);
    FOut.Add('RETURN e ' + IntToStr(IdOf(LEnemy)));
  end
  else if LCommand = 'closestenemy' then
    FOut.Add('RETURN e ' + IntToStr(IdOf(TD3EnemyListRules.ClosestEnemyToPoint(Self, FLists, Fake(AWords[1]),
      Vector(AWords, 2)))))
  else if LCommand = 'closestreachable' then
    FOut.Add('RETURN e ' + IntToStr(IdOf(FCurrent.Enemy.ClosestReachableEnemyOf(Fake(AWords[1])))))
  else if LCommand = 'dormantbegin' then
    FCurrent.Enemy.DormantBegin
  else if LCommand = 'dormantend' then
    FCurrent.Enemy.DormantEnd
  else if LCommand = 'enemies' then
  begin
    LEntity := Fake(AWords[1]);
    LLine := 'ENEMIES ' + IntToStr(LEntity.Id) + ':';
    for LEnemy in TD3EnemyListRules.Enemies(Self, FLists, LEntity) do
      LLine := LLine + ' ' + IntToStr(IdOf(LEnemy));
    FOut.Add(LLine);
  end
  else
    Result := False;
end;

function TD3SightScenarioRunner.Action(const AWords: TArray<string>): Boolean;
var
  LCommand: string;
  LEntity: TD3SightFakeEntity;
  LFound: TObject;
begin
  Result := True;
  LCommand := AWords[0];
  if LCommand = 'checkfov' then
    FOut.Add('FOV ' + IntToStr(Ord(TD3AISight.CheckFov(Eye(FCurrent), Vector(AWords, 1)))))
  else if LCommand = 'cansee' then
    FOut.Add('CANSEE ' + IntToStr(Ord(TD3AISight.CanSee(Self, Eye(FCurrent), Describe(Fake(AWords[1])),
      StrToInt(AWords[2]) <> 0))))
  else if LCommand = 'reaction' then
    FOut.Add('REACTION ' + IntToStr(TD3AISight.ReactionTo(Eye(FCurrent), Describe(Fake(AWords[1])))))
  else if LCommand = 'findenemy' then
  begin
    LFound := FCurrent.Enemy.FindEnemy(StrToInt(AWords[1]) <> 0);
    FOut.Add('RETURN e ' + IntToStr(IdOf(LFound)));
  end
  else if LCommand = 'findenemyai' then
  begin
    LFound := FCurrent.Enemy.FindEnemyAI(StrToInt(AWords[1]) <> 0);
    FOut.Add('RETURN e ' + IntToStr(IdOf(LFound)));
  end
  else if LCommand = 'canseeevent' then
  begin
    // idAI::Event_CanSeeEntity: nobody is not seen
    LEntity := Fake(AWords[1]);
    FOut.Add('RETURN i ' + IntToStr(Ord(Assigned(LEntity) and FCurrent.Enemy.CanSee(LEntity, False))));
  end
  else if LCommand = 'setenemy' then
    FCurrent.Enemy.SetEnemy(Fake(AWords[1]))
  else if LCommand = 'clearenemy' then
    FCurrent.Enemy.ClearEnemy
  else if LCommand = 'update' then
    FCurrent.Enemy.UpdateEnemyPosition
  else if LCommand = 'valid' then
    FOut.Add('VALID ' + IntToStr(Ord(FCurrent.Enemy.EnemyPositionValid)))
  else if LCommand = 'range' then
    FOut.Add('RETURN f ' + Bits(FCurrent.Enemy.EnemyRange))
  else if LCommand = 'range2d' then
    FOut.Add('RETURN f ' + Bits(FCurrent.Enemy.EnemyRange2D))
  else if LCommand = 'alert' then
    AlertAI(Fake(AWords[1]))
  else if LCommand = 'heard' then
    FOut.Add('RETURN e ' + IntToStr(IdOf(FCurrent.Enemy.HeardSound(StrToInt(AWords[1]) <> 0))))
  else if LCommand = 'painfrom' then
    FCurrent.Enemy.ReactToDamage(Fake(AWords[1]))
  else
  begin
    FOut.Add(Format(SUnknownCommand, [LCommand]));
    Result := False;
  end;
end;

procedure TD3SightScenarioRunner.WriteState;

  function Flag(const AName: AnsiString): string;
  var
    LValue: Boolean;
  begin
    Result := IntToStr(Ord(FCurrent.Flags.TryGetValue(AName, LValue) and LValue));
  end;

begin
  FOut.Add('STATE enemy ' + IntToStr(IdOf(FCurrent.Enemy.GetEnemy)) + ' ' + Flag(SEnemyVisible) + ' ' + Flag(SEnemyInFov) +
    ' ' + Flag(SEnemyDead) + ' ' + Flag(SDestinationUnreachable) + VectorBits(FCurrent.Enemy.LastVisibleEnemyPos) +
    VectorBits(FCurrent.Enemy.LastVisibleEnemyEyeOffset) + VectorBits(FCurrent.Enemy.LastReachableEnemyPos) +
    VectorBits(FCurrent.Enemy.LastVisibleReachableEnemyPos));
end;

function TD3SightScenarioRunner.NextTrace(const AStart, AEnd: TIdVec3): TD3ShotTrace;
var
  LHit: Integer;
begin
  Result.Fraction := 1;
  LHit := HIT_NONE;
  if FFractions.Count > 0 then
  begin
    Result.Fraction := FFractions[0];
    LHit := FHits[0];
    FFractions.Delete(0);
    FHits.Delete(0);
  end;
  Result.EndPos := AStart + (AEnd - AStart) * Result.Fraction;
  Result.Entity := nil;
  if LHit <> HIT_NONE then
    Result.Entity := Fake(IntToStr(LHit));
end;

function TD3SightScenarioRunner.GetTime: Integer;
begin
  Result := FTime;
end;

function TD3SightScenarioRunner.TracePoint(const AStart, AEnd: TIdVec3; const AContentMask: Integer;
  const APassEntity: TObject): TD3ShotTrace;
begin
  FOut.Add('TRACE' + VectorBits(AStart) + VectorBits(AEnd) + ' ' + IntToStr(AContentMask) + ' ' +
    IntToStr(IdOf(APassEntity)));
  Result := NextTrace(AStart, AEnd);
end;

function TD3SightScenarioRunner.Describe(const AEntity: TObject): TD3SightActor;
var
  LEntity: TD3SightFakeEntity;
begin
  Result := Default(TD3SightActor);
  Result.Entity := AEntity;
  if not (AEntity is TD3SightFakeEntity) then
    Exit;
  LEntity := TD3SightFakeEntity(AEntity);
  Result.IsActor := LEntity.Kind in [TD3SightFakeKind.Actor, TD3SightFakeKind.Player];
  Result.IsPlayer := LEntity.Kind = TD3SightFakeKind.Player;
  Result.Hidden := LEntity.Hidden;
  Result.Dormant := LEntity.Dormant;
  Result.Health := LEntity.Health;
  Result.Team := LEntity.Team;
  Result.Rank := LEntity.Rank;
  Result.NoClip := LEntity.NoClip;
  Result.NoTarget := LEntity.NoTarget;
  Result.Origin := LEntity.Origin;
  Result.EyePosition := LEntity.Origin;
  if Result.IsActor then
  begin
    // idActor::EyeOffset and GetEyePosition
    Result.EyeOffset := LEntity.GravityNormal * -LEntity.EyeHeight;
    Result.EyePosition := LEntity.Origin + LEntity.GravityNormal * -LEntity.EyeHeight;
  end;
end;

function TD3SightScenarioRunner.GetClients: TArray<TObject>;
begin
  Result := FClients.ToArray;
end;

function TD3SightScenarioRunner.GetActiveEntities: TArray<TObject>;
begin
  Result := FActive.ToArray;
end;

function TD3SightScenarioRunner.InPlayerPVS(const AEntity: TObject): Boolean;
begin
  Result := FPlayerPvs;
end;

function TD3SightScenarioRunner.InPVSOf(const AFrom, ATo: TObject): Boolean;
begin
  Result := (ATo is TD3SightFakeEntity) and TD3SightFakeEntity(ATo).InPvs;
end;

function TD3SightScenarioRunner.GetFloorPos(const AEntity: TObject; const AMaxDistance: Single;
  out AFloorPos: TIdVec3): Boolean;
var
  LEntity: TD3SightFakeEntity;
  LTranslation: TIdVec3;
  LTrace: TD3ShotTrace;
begin
  // idEntity::GetFloorPos with the ClipTranslation of the harness
  LEntity := TD3SightFakeEntity(AEntity);
  AFloorPos := LEntity.Origin;
  if LEntity.Ground then
    Exit(True);
  LTranslation := LEntity.GravityNormal * AMaxDistance;
  FOut.Add('FLOOR' + VectorBits(LEntity.Origin) + VectorBits(LTranslation));
  LTrace := NextTrace(LEntity.Origin, LEntity.Origin + LTranslation);
  Result := LTrace.Fraction < 1.0;
  if Result then
    AFloorPos := LTrace.EndPos;
end;

function TD3SightScenarioRunner.OnLadder(const AEntity: TObject): Boolean;
begin
  Result := False;
end;

function TD3SightScenarioRunner.TrackEntity(const AEntity: TObject): Integer;
begin
  Result := IdOf(AEntity) + 1;
end;

function TD3SightScenarioRunner.ResolveEntity(const AReference: Integer): TObject;
begin
  Result := Fake(IntToStr(AReference - 1));
  if AReference = 0 then
    Result := nil;
end;

procedure TD3SightScenarioRunner.AlertAI(const AEntity: TObject);
begin
  // the rule of TD3AIAlert.Alert on the fakes: only an actor, heard until the next frame
  if Assigned(AEntity) and Describe(AEntity).IsActor then
  begin
    FAlertTime := FTime + HARNESS_MSEC;
    FAlertReference := TrackEntity(AEntity);
  end;
end;

function TD3SightScenarioRunner.GetAlertEntity: TObject;
begin
  Result := nil;
  if FAlertTime >= FTime then
    Result := ResolveEntity(FAlertReference);
end;

end.

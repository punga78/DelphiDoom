{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the scenarios of the sight   }
{  and of the enemy of idAI                                                    }
{                                                                              }
{  The fakes of Tools\Verifica\255\harness_sight.cpp written in Delphi: the    }
{  entities (the AI is entity 0), their physics, the traces, the clients, the  }
{  active entities and the PVS. Every call writes the line of the golden       }
{  format; the scenario runs on TD3AISight and TD3AIEnemy.                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SightScenario;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.AI.Sight.Intf, DelphiDoom.D3Game.AI.Movement,
  DelphiDoom.D3Game.AI.Enemy;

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

  /// <summary>The game and the AI of the harness, and the commands of its scenarios</summary>
  // stile-ok: S05 i finti dell'harness stanno con il pilota che li usa
  TD3SightScenarioRunner = class(TInterfacedObject, ID3SightWorld)
  strict private
    FOut: TStringList;
    FEntities: TObjectDictionary<Integer, TD3SightFakeEntity>;
    FAi: TD3SightFakeEntity;
    FWorldEntity: TD3SightFakeEntity;
    FClients: TList<TObject>;
    FActive: TList<TObject>;
    FFractions: TList<Single>;
    FHits: TList<Integer>;
    FFlags: TDictionary<AnsiString, Boolean>;
    FTime: Integer;
    FPlayerPvs: Boolean;
    FView: TIdMat3;
    FFovDot: Single;
    FAlertReference: Integer;
    FAlertTime: Integer;
    FMovement: TD3AIMovement;
    FEnemy: TD3AIEnemy;
    function Fake(const AWord: string): TD3SightFakeEntity;
    function Eye: TD3SightEye;
    function NextTrace(const AStart, AEnd: TIdVec3): TD3ShotTrace;
    procedure Command(const AWords: TArray<string>);
    function Action(const AWords: TArray<string>): Boolean;
    procedure WriteState;
    function CreateOwner: TD3EnemyOwner;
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
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdCNumbers, DelphiDoom.D3Game.AI.Move.Types, DelphiDoom.D3Game.AI.Sight;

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

{ TD3SightScenarioRunner }

constructor TD3SightScenarioRunner.Create;
begin
  inherited Create;
  FOut := TStringList.Create;
  FEntities := TObjectDictionary<Integer, TD3SightFakeEntity>.Create([doOwnsValues]);
  FAi := TD3SightFakeEntity.Create(0, TD3SightFakeKind.Actor);
  FAi.Team := 1;
  FEntities.Add(0, FAi);
  FWorldEntity := TD3SightFakeEntity.Create(WORLD_ID, TD3SightFakeKind.Entity);
  FEntities.Add(WORLD_ID, FWorldEntity);
  FClients := TList<TObject>.Create;
  FActive := TList<TObject>.Create;
  FFractions := TList<Single>.Create;
  FHits := TList<Integer>.Create;
  FFlags := TDictionary<AnsiString, Boolean>.Create;
  FPlayerPvs := True;
  FView := TIdMat3.Identity;
  FMovement := TD3AIMovement.Create(nil, Default(TD3MoveBody));
end;

destructor TD3SightScenarioRunner.Destroy;
begin
  FreeAndNil(FEnemy);
  FMovement.Free;
  FFlags.Free;
  FHits.Free;
  FFractions.Free;
  FActive.Free;
  FClients.Free;
  FEntities.Free;
  FOut.Free;
  inherited Destroy;
end;

function TD3SightScenarioRunner.CreateOwner: TD3EnemyOwner;
var
  LSelf: TD3SightScenarioRunner;
begin
  LSelf := Self;
  Result.GetEye :=
    function: TD3SightEye
    begin
      Result := LSelf.Eye;
    end;
  Result.SetFlag :=
    procedure(AName: AnsiString; AValue: Boolean)
    begin
      LSelf.FFlags.AddOrSetValue(AName, AValue);
    end;
  Result.GetFlag :=
    function(AName: AnsiString): Boolean
    begin
      Result := LSelf.FFlags.TryGetValue(AName, Result) and Result;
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

function TD3SightScenarioRunner.Eye: TD3SightEye;
begin
  Result.Entity := FAi;
  Result.Origin := FAi.Origin;
  Result.EyePosition := FAi.Origin + FAi.GravityNormal * -FAi.EyeHeight;
  Result.Forward := FView.Rows[0];
  Result.GravityNormal := FAi.GravityNormal;
  Result.FovDot := FFovDot;
  Result.Team := FAi.Team;
  Result.Rank := FAi.Rank;
end;

procedure TD3SightScenarioRunner.Run(const AScenario: TStrings);
var
  LLine: string;
  LWords: TArray<string>;
begin
  // the enemy holds the runner by its interface: it goes at the end of the run, so that the runner can go
  FEnemy := TD3AIEnemy.Create(Self, FMovement, CreateOwner);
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
    FreeAndNil(FEnemy);
  end;
end;

procedure TD3SightScenarioRunner.Command(const AWords: TArray<string>);
var
  LCommand: string;
  LEntity: TD3SightFakeEntity;
  LKind: TD3SightFakeKind;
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
  else if LCommand = 'origin' then
    Fake(AWords[1]).Origin := Vector(AWords, 2)
  else if LCommand = 'gravity' then
    Fake(AWords[1]).GravityNormal := Vector(AWords, 2)
  else if LCommand = 'eye' then
    Fake(AWords[1]).EyeHeight := Value(AWords[2])
  else if LCommand = 'ground' then
    Fake(AWords[1]).Ground := StrToInt(AWords[2]) <> 0
  else if LCommand = 'view' then
    FView := Matrix(AWords, 1)
  else if LCommand = 'fov' then
    FFovDot := Value(AWords[1])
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
    FFlags.AddOrSetValue(SDead, StrToInt(AWords[1]) <> 0)
  else if LCommand = 'movetype' then
    FMovement.SetMoveType(TD3MoveType(StrToInt(AWords[1])))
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
  else if Action(AWords) then
    WriteState;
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
    FOut.Add('FOV ' + IntToStr(Ord(TD3AISight.CheckFov(Eye, Vector(AWords, 1)))))
  else if LCommand = 'cansee' then
    FOut.Add('CANSEE ' + IntToStr(Ord(TD3AISight.CanSee(Self, Eye, Describe(Fake(AWords[1])),
      StrToInt(AWords[2]) <> 0))))
  else if LCommand = 'reaction' then
    FOut.Add('REACTION ' + IntToStr(TD3AISight.ReactionTo(Eye, Describe(Fake(AWords[1])))))
  else if LCommand = 'findenemy' then
  begin
    LFound := FEnemy.FindEnemy(StrToInt(AWords[1]) <> 0);
    FOut.Add('RETURN e ' + IntToStr(IdOf(LFound)));
  end
  else if LCommand = 'findenemyai' then
  begin
    LFound := FEnemy.FindEnemyAI(StrToInt(AWords[1]) <> 0);
    FOut.Add('RETURN e ' + IntToStr(IdOf(LFound)));
  end
  else if LCommand = 'canseeevent' then
  begin
    // idAI::Event_CanSeeEntity: nobody is not seen
    LEntity := Fake(AWords[1]);
    FOut.Add('RETURN i ' + IntToStr(Ord(Assigned(LEntity) and FEnemy.CanSee(LEntity, False))));
  end
  else if LCommand = 'setenemy' then
    FEnemy.SetEnemy(Fake(AWords[1]))
  else if LCommand = 'clearenemy' then
    FEnemy.ClearEnemy
  else if LCommand = 'update' then
    FEnemy.UpdateEnemyPosition
  else if LCommand = 'valid' then
    FOut.Add('VALID ' + IntToStr(Ord(FEnemy.EnemyPositionValid)))
  else if LCommand = 'range' then
    FOut.Add('RETURN f ' + Bits(FEnemy.EnemyRange))
  else if LCommand = 'range2d' then
    FOut.Add('RETURN f ' + Bits(FEnemy.EnemyRange2D))
  else if LCommand = 'alert' then
    AlertAI(Fake(AWords[1]))
  else if LCommand = 'heard' then
    FOut.Add('RETURN e ' + IntToStr(IdOf(FEnemy.HeardSound(StrToInt(AWords[1]) <> 0))))
  else if LCommand = 'painfrom' then
    FEnemy.ReactToDamage(Fake(AWords[1]))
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
    Result := IntToStr(Ord(FFlags.TryGetValue(AName, LValue) and LValue));
  end;

begin
  FOut.Add('STATE enemy ' + IntToStr(IdOf(FEnemy.GetEnemy)) + ' ' + Flag(SEnemyVisible) + ' ' + Flag(SEnemyInFov) +
    ' ' + Flag(SEnemyDead) + ' ' + Flag(SDestinationUnreachable) + VectorBits(FEnemy.LastVisibleEnemyPos) +
    VectorBits(FEnemy.LastVisibleEnemyEyeOffset) + VectorBits(FEnemy.LastReachableEnemyPos) +
    VectorBits(FEnemy.LastVisibleReachableEnemyPos));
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

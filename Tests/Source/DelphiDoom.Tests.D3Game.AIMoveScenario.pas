{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the scenarios of the moves   }
{  of idAI toward the enemy on the real navigation                             }
{                                                                              }
{  The twin of Tools\Verifica\255\harness_aimove.cpp: the same commands give   }
{  the same lines. The AI is a TD3AIMovement with a static body and a          }
{  TD3AIEnemy whose world is this runner (three actors, their floors, the     }
{  ladders); the navigation is the TAasNavigator of a .aas file of            }
{  Tests\Data\AasD3; the aim and the PVS of the search of the attack          }
{  positions come from the scenario. The orchestration of the events          }
{  (Event_MoveToEnemy, Event_MoveToAttackPosition) is the one of TD3AI.        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AIMoveScenario;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Aas.D3.Intf,
  DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.AI.Sight.Intf,
  DelphiDoom.D3Game.AI.AttackPosition.Intf, DelphiDoom.D3Game.AI.Movement, DelphiDoom.D3Game.AI.Enemy;

type
  /// <summary>An actor of the scenario</summary>
  TD3AIMoveActor = record
    /// <summary>The entity</summary>
    Entity: TObject;
    /// <summary>Its origin, EyeOffset and health</summary>
    Origin, EyeOffset: TIdVec3;
    Health: Integer;
    /// <summary>idEntity::GetFloorPos</summary>
    FloorPos: TIdVec3;
    OnGround: Boolean;
    /// <summary>idActor::OnLadder</summary>
    OnLadder: Boolean;
    /// <summary>The entity is not an idActor (the command <c>notactor</c>)</summary>
    NotActor: Boolean;
    /// <summary>Its absolute bounds</summary>
    AbsMins, AbsMaxs: TIdVec3;
  end;

  /// <summary>The AI, the actors, the PVS and the aim of the harness, and the commands of its scenarios</summary>
  // stile-ok: S05 l'attore del pilota sta con il pilota che lo usa
  TD3AIMoveScenarioRunner = class(TInterfacedObject, ID3SightWorld, ID3AttackPositionPvs)
  strict private
    FOut: TStringList;
    FFlags: TDictionary<AnsiString, Boolean>;
    FTime: Integer;
    FOrigin, FMins, FMaxs: TIdVec3;
    FPhysics: ID3Physics;
    FSelf: TObject;
    FActors: array[1..3] of TD3AIMoveActor;
    FAnimNames: TList<AnsiString>;
    FAnimOffsets: TList<TIdVec3>;
    FAims: TList<Boolean>;
    FPvsResults: TList<Boolean>;
    FNavigator: IAasMapNavigator;
    FMovement: TD3AIMovement;
    FEnemy: TD3AIEnemy;
    function ActorId(const AEntity: TObject): Integer;
    function Flag(const AName: AnsiString): Boolean;
    function CreateBody: TD3MoveBody;
    function CreateOwner: TD3EnemyOwner;
    procedure SetPhysics;
    procedure LoadNavigation(const AName: string; const ACrc: Cardinal);
    procedure Command(const AWords: TArray<string>);
    function Action(const AWords: TArray<string>): Boolean;
    procedure MoveToAttackPosition(const AEntity: TObject; const AAnimName: AnsiString);
    procedure PrintState;
  public
    /// <summary>A runner with the state of the harness at the start</summary>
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
    /// <inheritdoc/>
    procedure AlertAI(const AEntity: TObject);
    /// <inheritdoc/>
    function GetAlertEntity: TObject;
    { ID3AttackPositionPvs }
    /// <inheritdoc/>
    procedure Setup(const AMins, AMaxs: TIdVec3);
    /// <inheritdoc/>
    function Contains(const AMins, AMaxs: TIdVec3): Boolean;
    /// <inheritdoc/>
    procedure FreeTarget;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Scanner.IdCNumbers, DelphiDoom.MapFile.Aas.AasFile, DelphiDoom.MapFile.Aas.Factory,
  DelphiDoom.Aas.D3.Factory, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.PhysicsStatic,
  DelphiDoom.D3Game.AI.Move.Types, DelphiDoom.D3Game.AI.AttackPosition, DelphiDoom.D3Game.AI.Missile,
  DelphiDoom.Tests.Shared.Files;

const
  SMoveDone = 'AI_MOVE_DONE';
  SForward = 'AI_FORWARD';
  SDestinationUnreachable = 'AI_DEST_UNREACHABLE';
  SEnemyVisible = 'AI_ENEMY_VISIBLE';
  SUnknownCommand = 'ERROR unknown command %s';
  SUnknownAnim = 'Unknown anim ''%s''';
  SAasArea = 'AasD3';
  // the reference of the AI itself in the world of the runner (the actors are 1..3)
  SELF_REFERENCE = 9;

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

constructor TD3AIMoveScenarioRunner.Create;
var
  LIndex: Integer;
begin
  inherited Create;
  FOut := TStringList.Create;
  FFlags := TDictionary<AnsiString, Boolean>.Create;
  FAnimNames := TList<AnsiString>.Create;
  FAnimOffsets := TList<TIdVec3>.Create;
  FAims := TList<Boolean>.Create;
  FPvsResults := TList<Boolean>.Create;
  FSelf := TObject.Create;
  FOrigin.Zero;
  FMins.Zero;
  FMaxs.Zero;
  for LIndex := Low(FActors) to High(FActors) do
  begin
    FActors[LIndex] := Default(TD3AIMoveActor);
    FActors[LIndex].Entity := TObject.Create;
    FActors[LIndex].Health := 100;
    FActors[LIndex].OnGround := True;
  end;
  SetPhysics;
end;

destructor TD3AIMoveScenarioRunner.Destroy;
var
  LIndex: Integer;
begin
  FreeAndNil(FEnemy);
  FreeAndNil(FMovement);
  FNavigator := nil;
  FPhysics := nil;
  for LIndex := Low(FActors) to High(FActors) do
    FActors[LIndex].Entity.Free;
  FSelf.Free;
  FPvsResults.Free;
  FAims.Free;
  FAnimOffsets.Free;
  FAnimNames.Free;
  FFlags.Free;
  FOut.Free;
  inherited Destroy;
end;

function TD3AIMoveScenarioRunner.ActorId(const AEntity: TObject): Integer;
var
  LIndex: Integer;
begin
  for LIndex := Low(FActors) to High(FActors) do
    if Assigned(AEntity) and (FActors[LIndex].Entity = AEntity) then
      Exit(LIndex);
  Result := 0;
end;

function TD3AIMoveScenarioRunner.Flag(const AName: AnsiString): Boolean;
begin
  if not FFlags.TryGetValue(AName, Result) then
    Result := False;
end;

procedure TD3AIMoveScenarioRunner.SetPhysics;
begin
  FPhysics := TD3PhysicsStatic.Create(FOrigin, FMins, FMaxs);
end;

function TD3AIMoveScenarioRunner.CreateBody: TD3MoveBody;
var
  LSelf: TD3AIMoveScenarioRunner;
begin
  LSelf := Self;
  Result := Default(TD3MoveBody);
  Result.GetPhysics :=
    function: ID3Physics
    begin
      Result := LSelf.FPhysics;
    end;
  Result.SetFlag :=
    procedure(AName: AnsiString; AValue: Boolean)
    begin
      LSelf.FFlags.AddOrSetValue(AName, AValue);
    end;
  Result.GetTime :=
    function: Integer
    begin
      Result := LSelf.FTime;
    end;
end;

function TD3AIMoveScenarioRunner.CreateOwner: TD3EnemyOwner;
var
  LSelf: TD3AIMoveScenarioRunner;
begin
  LSelf := Self;
  Result := Default(TD3EnemyOwner);
  Result.GetEye :=
    function: TD3SightEye
    begin
      Result := Default(TD3SightEye);
      Result.Entity := LSelf.FSelf;
      Result.Origin := LSelf.FOrigin;
    end;
  Result.SetFlag :=
    procedure(AName: AnsiString; AValue: Boolean)
    begin
      LSelf.FFlags.AddOrSetValue(AName, AValue);
    end;
  Result.GetFlag :=
    function(AName: AnsiString): Boolean
    begin
      Result := LSelf.Flag(AName);
    end;
  Result.SetChatSound :=
    procedure
    begin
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

procedure TD3AIMoveScenarioRunner.LoadNavigation(const AName: string; const ACrc: Cardinal);
var
  LBytes: TBytes;
  LText: AnsiString;
  LFile: TAasFile;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile(SAasArea, AName));
  SetLength(LText, Length(LBytes));
  if Length(LBytes) > 0 then
    Move(LBytes[0], LText[1], Length(LBytes));
  LFile := TAasFileFactory.CreateReader(nil).ParseText(LText, AnsiString(AName), ACrc);
  FNavigator := TAasNavigationFactory.CreateNavigatorForFile(LFile, True);
end;

procedure TD3AIMoveScenarioRunner.Run(const AScenario: TStrings);
var
  LLine: string;
  LWords: TArray<string>;
begin
  // the movement and the enemy hold the runner by its interfaces: they go at the end of the run
  FMovement := TD3AIMovement.Create(nil, CreateBody);
  FEnemy := TD3AIEnemy.Create(Self, FMovement, CreateOwner);
  try
    try
      for LLine in AScenario do
      begin
        LWords := Trim(LLine).Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
        if (Length(LWords) = 0) or LWords[0].StartsWith('#') then
          Continue;
        FOut.Add('CMD ' + TrimRight(LLine));
        Command(LWords);
      end;
    except
      on EAbort do
        // an error of the game ends the scenario, as gameLocal.Error ends the harness
        ;
    end;
  finally
    FreeAndNil(FEnemy);
    FreeAndNil(FMovement);
    FNavigator := nil;
  end;
end;

procedure TD3AIMoveScenarioRunner.Command(const AWords: TArray<string>);
var
  LCommand: string;
  LId: Integer;
begin
  LCommand := AWords[0];
  if LCommand = 'aas' then
  begin
    FMovement.Aas := nil;
    FNavigator := nil;
    if AWords[1] <> 'none' then
    begin
      LoadNavigation(AWords[1], StrToUInt(AWords[2]));
      FMovement.Aas := FNavigator;
    end;
  end
  else if LCommand = 'time' then
    FTime := StrToInt(AWords[1])
  else if LCommand = 'movetype' then
    FMovement.SetMoveType(TD3MoveType(StrToInt(AWords[1])))
  else if LCommand = 'origin' then
  begin
    FOrigin := Vector(AWords, 1);
    SetPhysics;
  end
  else if LCommand = 'bounds' then
  begin
    FMins := Vector(AWords, 1);
    FMaxs := Vector(AWords, 4);
    SetPhysics;
  end
  else if LCommand = 'actor' then
  begin
    LId := StrToInt(AWords[1]);
    FActors[LId].Origin := Vector(AWords, 2);
    FActors[LId].EyeOffset := Vector(AWords, 5);
    FActors[LId].Health := StrToInt(AWords[8]);
  end
  else if LCommand = 'floor' then
  begin
    LId := StrToInt(AWords[1]);
    FActors[LId].FloorPos := Vector(AWords, 2);
    FActors[LId].OnGround := StrToInt(AWords[5]) <> 0;
  end
  else if LCommand = 'ladder' then
    FActors[StrToInt(AWords[1])].OnLadder := StrToInt(AWords[2]) <> 0
  else if LCommand = 'notactor' then
    FActors[StrToInt(AWords[1])].NotActor := True
  else if LCommand = 'abs' then
  begin
    LId := StrToInt(AWords[1]);
    FActors[LId].AbsMins := Vector(AWords, 2);
    FActors[LId].AbsMaxs := Vector(AWords, 5);
  end
  else if LCommand = 'visible' then
    FFlags.AddOrSetValue(SEnemyVisible, StrToInt(AWords[1]) <> 0)
  else if LCommand = 'anim' then
  begin
    FAnimNames.Add(AnsiString(AWords[1]));
    FAnimOffsets.Add(Vector(AWords, 2));
  end
  else if LCommand = 'aim' then
    FAims.Add(StrToInt(AWords[1]) <> 0)
  else if LCommand = 'pvs' then
    FPvsResults.Add(StrToInt(AWords[1]) <> 0)
  else if Action(AWords) then
    PrintState;
end;

function TD3AIMoveScenarioRunner.Action(const AWords: TArray<string>): Boolean;
var
  LEnemy: TObject;
  LCommand: string;
  LId: Integer;
  LSeek: TIdVec3;
  LResult: Boolean;
begin
  Result := True;
  LCommand := AWords[0];
  if LCommand = 'setenemy' then
  begin
    LId := StrToInt(AWords[1]);
    if LId = 0 then
      FEnemy.SetEnemy(nil)
    else
      FEnemy.SetEnemy(FActors[LId].Entity);
  end
  else if LCommand = 'clearenemy' then
    FEnemy.ClearEnemy
  else if LCommand = 'movetoenemy' then
  begin
    // TD3AI.MoveToEnemy
    FMovement.StopMove(TD3MoveStatus.DestinationNotFound);
    LEnemy := FEnemy.GetEnemy;
    if Assigned(LEnemy) then
      FEnemy.MoveToEnemy;
  end
  else if LCommand = 'movetoattack' then
  begin
    LId := StrToInt(AWords[1]);
    if LId = 0 then
      MoveToAttackPosition(nil, AnsiString(AWords[2]))
    else
      MoveToAttackPosition(FActors[LId].Entity, AnsiString(AWords[2]));
  end
  else if LCommand = 'canreach' then
    FOut.Add('RETURN ' + IntToStr(Ord(FEnemy.CanReachEnemy)))
  else if LCommand = 'canreachentity' then
  begin
    LId := StrToInt(AWords[1]);
    if LId = 0 then
      FOut.Add('RETURN ' + IntToStr(Ord(FEnemy.CanReachEntity(nil))))
    else
      FOut.Add('RETURN ' + IntToStr(Ord(FEnemy.CanReachEntity(FActors[LId].Entity))));
  end
  else if LCommand = 'reachablepos' then
    FOut.Add('RETURNV' + VectorBits(FEnemy.ReachableEntityPosition(FActors[StrToInt(AWords[1])].Entity)))
  else if LCommand = 'movepos' then
  begin
    LResult := FMovement.GetMovePos(LSeek);
    FOut.Add('MOVEPOS ' + IntToStr(Ord(LResult)) + VectorBits(LSeek));
  end
  else
  begin
    FOut.Add(Format(SUnknownCommand, [LCommand]));
    Result := False;
  end;
end;

// TD3AI.MoveToAttackPosition and MoveToAttackPositionOf, with the actors of the runner
procedure TD3AIMoveScenarioRunner.MoveToAttackPosition(const AEntity: TObject; const AAnimName: AnsiString);
var
  LAnim, LId: Integer;
  LTarget: TIdVec3;
  LBounds: TGeoBounds;
  LFinder: IAasAreaCallback;
  LAims: TList<Boolean>;
  LOut: TStringList;
begin
  FMovement.StopMove(TD3MoveStatus.DestinationNotFound);
  LAnim := FAnimNames.IndexOf(AAnimName) + 1;
  if LAnim = 0 then
  begin
    FOut.Add('ERROR ' + Format(SUnknownAnim, [string(AAnimName)]));
    Abort;
  end;
  if not (Assigned(FMovement.Aas) and Assigned(AEntity)) then
  begin
    FMovement.MoveToAttackPosition(nil, Default(TGeoBounds), LAnim, TIdVec3.Create(0, 0, 0), nil);
    Exit;
  end;
  LId := ActorId(AEntity);
  if AEntity = FEnemy.GetEnemy then
    LTarget := FEnemy.LastVisibleEnemyPos
  else
    LTarget := FActors[LId].Origin;
  LBounds := TGeoBounds.Make(TD3ClipConvert.ToGeo(FActors[LId].AbsMins), TD3ClipConvert.ToGeo(FActors[LId].AbsMaxs));
  LAims := FAims;
  LOut := FOut;
  LFinder := TD3AIAttackPosition.Create(FOrigin, TIdMat3.Identity, LTarget, FAnimOffsets[LAnim - 1],
    function(const AFromPosition: TIdVec3): Boolean
    begin
      Result := True;
      if LAims.Count > 0 then
      begin
        Result := LAims[0];
        LAims.Delete(0);
      end;
      LOut.Add('AIM' + VectorBits(AFromPosition) + ' ' + IntToStr(Ord(Result)));
    end, Self);
  try
    FMovement.MoveToAttackPosition(AEntity, LBounds, LAnim, LTarget, LFinder);
  finally
    LFinder := nil;
  end;
end;

procedure TD3AIMoveScenarioRunner.PrintState;
var
  LState: TD3MoveState;
begin
  LState := FMovement.State;
  FOut.Add(Format('MOVE %d %d %d', [Ord(LState.Command), Ord(LState.Status), LState.ToAreaNum]) +
    VectorBits(LState.Destination) + Format(' %d %d %s %d %d %d', [LState.Anim, LState.StartTime, Bits(LState.Speed),
    Ord(Flag(SMoveDone)), Ord(Flag(SForward)), Ord(Flag(SDestinationUnreachable))]));
  FOut.Add('ENEMY ' + IntToStr(ActorId(FEnemy.GetEnemy)) + VectorBits(FEnemy.LastVisibleEnemyPos) +
    VectorBits(FEnemy.LastReachableEnemyPos) + VectorBits(FEnemy.LastVisibleReachableEnemyPos));
end;

function TD3AIMoveScenarioRunner.GetTime: Integer;
begin
  Result := FTime;
end;

function TD3AIMoveScenarioRunner.TracePoint(const AStart, AEnd: TIdVec3; const AContentMask: Integer;
  const APassEntity: TObject): TD3ShotTrace;
begin
  // the harness has no trace: a line that the golden cannot have
  FOut.Add('TRACE' + VectorBits(AStart) + VectorBits(AEnd));
  Result.Fraction := 1;
  Result.EndPos := AEnd;
  Result.Entity := nil;
end;

function TD3AIMoveScenarioRunner.Describe(const AEntity: TObject): TD3SightActor;
var
  LId: Integer;
begin
  Result := Default(TD3SightActor);
  Result.Entity := AEntity;
  LId := ActorId(AEntity);
  if LId = 0 then
    Exit;
  Result.IsActor := not FActors[LId].NotActor;
  Result.Health := FActors[LId].Health;
  Result.Origin := FActors[LId].Origin;
  Result.EyeOffset := FActors[LId].EyeOffset;
  Result.EyePosition := FActors[LId].Origin + FActors[LId].EyeOffset;
end;

function TD3AIMoveScenarioRunner.GetClients: TArray<TObject>;
begin
  Result := nil;
end;

function TD3AIMoveScenarioRunner.GetActiveEntities: TArray<TObject>;
begin
  Result := nil;
end;

function TD3AIMoveScenarioRunner.InPlayerPVS(const AEntity: TObject): Boolean;
begin
  Result := True;
end;

function TD3AIMoveScenarioRunner.InPVSOf(const AFrom, ATo: TObject): Boolean;
begin
  Result := True;
end;

function TD3AIMoveScenarioRunner.GetFloorPos(const AEntity: TObject; const AMaxDistance: Single;
  out AFloorPos: TIdVec3): Boolean;
var
  LId: Integer;
begin
  LId := ActorId(AEntity);
  AFloorPos.Zero;
  if LId = 0 then
    Exit(False);
  AFloorPos := FActors[LId].FloorPos;
  Result := FActors[LId].OnGround;
end;

function TD3AIMoveScenarioRunner.OnLadder(const AEntity: TObject): Boolean;
var
  LId: Integer;
begin
  LId := ActorId(AEntity);
  Result := (LId <> 0) and FActors[LId].OnLadder;
end;

function TD3AIMoveScenarioRunner.TrackEntity(const AEntity: TObject): Integer;
begin
  if Assigned(AEntity) and (AEntity = FSelf) then
    Result := SELF_REFERENCE
  else
    Result := ActorId(AEntity);
end;

function TD3AIMoveScenarioRunner.ResolveEntity(const AReference: Integer): TObject;
begin
  if AReference = SELF_REFERENCE then
    Result := FSelf
  else if (AReference >= Low(FActors)) and (AReference <= High(FActors)) then
    Result := FActors[AReference].Entity
  else
    Result := nil;
end;

procedure TD3AIMoveScenarioRunner.AlertAI(const AEntity: TObject);
begin
end;

function TD3AIMoveScenarioRunner.GetAlertEntity: TObject;
begin
  Result := nil;
end;

procedure TD3AIMoveScenarioRunner.Setup(const AMins, AMaxs: TIdVec3);
begin
  FOut.Add('PVSAREAS' + VectorBits(AMins) + VectorBits(AMaxs));
  FOut.Add('PVSSETUP');
end;

function TD3AIMoveScenarioRunner.Contains(const AMins, AMaxs: TIdVec3): Boolean;
begin
  FOut.Add('PVSAREAS' + VectorBits(AMins) + VectorBits(AMaxs));
  Result := True;
  if FPvsResults.Count > 0 then
  begin
    Result := FPvsResults[0];
    FPvsResults.Delete(0);
  end;
  FOut.Add('PVSTEST ' + IntToStr(Ord(Result)));
end;

procedure TD3AIMoveScenarioRunner.FreeTarget;
begin
  FOut.Add('PVSFREE');
end;

end.

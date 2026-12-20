{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the scenarios of the damage  }
{  and of the death of the player                                              }
{                                                                              }
{  The driver of Tools\Verifica\255\harness_playerdamage.cpp written in        }
{  Delphi: the same commands and the same lines, on TD3PlayerDamage with the   }
{  links of the fake player of the harness.                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerDamageScenario;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.PlayerDamage;

type
  /// <summary>The player of the harness and the commands of its scenarios</summary>
  TD3PlayerDamageScenarioRunner = class
  private
    // the cvars of the runner read and write these fields (unit visibility)
    FOut: TStringList;
    FDefs: TObjectDictionary<AnsiString, TIdDict>;
    FDamage: TD3PlayerDamage;
    FTime: Integer;
    FSkill: Integer;
    FHealth: Integer;
    FArmor: Integer;
    FArmorProtection: Single;
    FKnockback: Single;
    FDamageScale: Single;
    FDynamic: Boolean;
    FTakeDamage: Boolean;
    FSpectating: Boolean;
    FCinematic: Boolean;
    FVelocity: TIdVec3;
    FViewAxis: TIdMat3;
    FOrigins: array[0..3] of TIdVec3;
    FAnims: TList<AnsiString>;
    FPrefix: AnsiString;
    FGroup: AnsiString;
    FAllowPain: Boolean;
    FPainFlag: Boolean;
    FDeadFlag: Boolean;
    FSession: string;
    function Links: TD3PlayerDamageLinks;
    procedure Command(const AWords: TArray<string>);
    procedure WriteState;
  public
    /// <summary>The state of the harness at the start: health 100, no armor, the defaults of SysCvar.cpp</summary>
    constructor Create;
    /// <summary>Frees the damage, the defs and the lines</summary>
    destructor Destroy; override;
    /// <summary>Runs every line of the scenario</summary>
    procedure Run(const AScenario: TStrings);
    /// <summary>The lines written</summary>
    property Output: TStringList read FOut;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.Scanner.IdCNumbers, DelphiDoom.D3Game.PlayerDamageCVars.Intf;

type
  // the cvars of the harness, in the runner
  TScenarioCVars = class(TInterfacedObject, ID3PlayerDamageCVars)
  strict private
    FRunner: TObject;
  public
    constructor Create(const ARunner: TObject);
    function GetArmorProtection: Single;
    procedure SetArmorProtection(const AValue: Single);
    function GetKnockback: Single;
    function GetDamageScale: Single;
    procedure SetDamageScale(const AValue: Single);
    function GetUseDynamicProtection: Boolean;
  end;

const
  SUnknownCommand = 'ERROR unknown command %s';
  PARTY_NAMES: array[0..3] of string = ('world', 'self', 'other', 'ai');

function F(const AText: string): Single;
begin
  Result := TIdCNumbers.Atof(AnsiString(AText));
end;

function I(const AText: string): Integer;
begin
  Result := TIdCNumbers.Atoi(AnsiString(AText));
end;

function V(const AWords: TArray<string>; const AIndex: Integer): TIdVec3;
begin
  Result := TIdVec3.Create(F(AWords[AIndex]), F(AWords[AIndex + 1]), F(AWords[AIndex + 2]));
end;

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

{ TScenarioCVars }

constructor TScenarioCVars.Create(const ARunner: TObject);
begin
  inherited Create;
  FRunner := ARunner;
end;

function TScenarioCVars.GetArmorProtection: Single;
begin
  Result := TD3PlayerDamageScenarioRunner(FRunner).FArmorProtection;
end;

procedure TScenarioCVars.SetArmorProtection(const AValue: Single);
begin
  TD3PlayerDamageScenarioRunner(FRunner).FArmorProtection := AValue;
end;

function TScenarioCVars.GetKnockback: Single;
begin
  Result := TD3PlayerDamageScenarioRunner(FRunner).FKnockback;
end;

function TScenarioCVars.GetDamageScale: Single;
begin
  Result := TD3PlayerDamageScenarioRunner(FRunner).FDamageScale;
end;

procedure TScenarioCVars.SetDamageScale(const AValue: Single);
begin
  TD3PlayerDamageScenarioRunner(FRunner).FDamageScale := AValue;
end;

function TScenarioCVars.GetUseDynamicProtection: Boolean;
begin
  Result := TD3PlayerDamageScenarioRunner(FRunner).FDynamic;
end;

{ TD3PlayerDamageScenarioRunner }

constructor TD3PlayerDamageScenarioRunner.Create;
begin
  inherited Create;
  FOut := TStringList.Create;
  FDefs := TObjectDictionary<AnsiString, TIdDict>.Create([doOwnsValues]);
  FAnims := TList<AnsiString>.Create;
  FHealth := 100;
  FSkill := 1;
  FArmorProtection := 0.3;
  FKnockback := 1000;
  FDamageScale := 1;
  FDynamic := True;
  FTakeDamage := True;
  FViewAxis := TIdMat3.Identity;
  FDamage := TD3PlayerDamage.Create(Links, TScenarioCVars.Create(Self));
end;

destructor TD3PlayerDamageScenarioRunner.Destroy;
begin
  FDamage.Free;
  FAnims.Free;
  FDefs.Free;
  FOut.Free;
  inherited Destroy;
end;

function TD3PlayerDamageScenarioRunner.Links: TD3PlayerDamageLinks;
var
  LSelf: TD3PlayerDamageScenarioRunner;
begin
  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  Result := Default(TD3PlayerDamageLinks);
  Result.Time :=
    function: Integer
    begin
      Result := LSelf.FTime;
    end;
  Result.Skill :=
    function: Integer
    begin
      Result := LSelf.FSkill;
    end;
  Result.FindDamageDef :=
    function(AName: AnsiString): TIdDict
    begin
      if not LSelf.FDefs.TryGetValue(AName, Result) then
        Result := nil;
    end;
  Result.Warning :=
    procedure(AText: AnsiString)
    begin
      LSelf.FOut.Add('WARNING ' + string(AText));
    end;
  Result.GetHealth :=
    function: Integer
    begin
      Result := LSelf.FHealth;
    end;
  Result.SetHealth :=
    procedure(AValue: Integer)
    begin
      LSelf.FHealth := AValue;
    end;
  Result.GetArmor :=
    function: Integer
    begin
      Result := LSelf.FArmor;
    end;
  Result.SetArmor :=
    procedure(AValue: Integer)
    begin
      LSelf.FArmor := AValue;
    end;
  Result.GetLinearVelocity :=
    function: TIdVec3
    begin
      Result := LSelf.FVelocity;
    end;
  Result.SetLinearVelocity :=
    procedure(AValue: TIdVec3)
    begin
      LSelf.FVelocity := AValue;
      LSelf.FOut.Add('VELOCITY' + VectorBits(AValue));
    end;
  Result.SetKnockBack :=
    procedure(AValue: Integer)
    begin
      LSelf.FOut.Add('KNOCKBACK ' + IntToStr(AValue));
    end;
  Result.SetDeadMovement :=
    procedure
    begin
      // PM_DEAD of pmtype_t
      LSelf.FOut.Add('MOVETYPE 1');
    end;
  Result.SetContents :=
    procedure(AValue: Integer)
    begin
      LSelf.FOut.Add('CONTENTS ' + IntToStr(AValue));
    end;
  Result.StartSound :=
    procedure(AKey: AnsiString; AChannel: Integer)
    begin
      LSelf.FOut.Add('SOUND ' + string(AKey) + ' ' + IntToStr(AChannel));
    end;
  Result.StopSound :=
    procedure(AChannel: Integer)
    begin
      LSelf.FOut.Add('STOPSOUND ' + IntToStr(AChannel));
    end;
  Result.ViewAxis :=
    function: TIdMat3
    begin
      Result := LSelf.FViewAxis;
    end;
  Result.DamageImpulse :=
    procedure(ALocal: TIdVec3; ADef: TIdDict)
    begin
      LSelf.FOut.Add('IMPULSE' + VectorBits(ALocal));
    end;
  Result.SetViewAngles :=
    procedure(AAngles: TIdAngles)
    begin
      LSelf.FOut.Add('VIEWANGLES ' + Bits(AAngles.Pitch) + ' ' + Bits(AAngles.Yaw) + ' ' + Bits(AAngles.Roll));
    end;
  Result.SetPainFlag :=
    procedure(AValue: Boolean)
    begin
      LSelf.FPainFlag := AValue;
    end;
  Result.SetDeadFlag :=
    procedure(AValue: Boolean)
    begin
      LSelf.FDeadFlag := AValue;
    end;
  Result.SetAnimState :=
    procedure(AChannel: Integer; AName: AnsiString; ABlend: Integer)
    begin
      LSelf.FOut.Add('ANIMSTATE ' + IntToStr(AChannel) + ' ' + string(AName) + ' ' + IntToStr(ABlend));
      // idActor::SetAnimState: the torso and the legs allow the pain
      if AChannel in [1, 2] then
        LSelf.FAllowPain := True;
    end;
  Result.ClearWaitState :=
    procedure
    begin
      LSelf.FOut.Add('WAITSTATE');
    end;
  Result.ClearAllJoints :=
    procedure
    begin
      LSelf.FOut.Add('CLEARJOINTS');
    end;
  Result.HasAnim :=
    function(AName: AnsiString): Boolean
    begin
      Result := LSelf.FAnims.Contains(AName);
    end;
  Result.AnimPrefix :=
    function: AnsiString
    begin
      Result := LSelf.FPrefix;
    end;
  Result.AllowPain :=
    function: Boolean
    begin
      Result := LSelf.FAllowPain;
    end;
end;

procedure TD3PlayerDamageScenarioRunner.Run(const AScenario: TStrings);
var
  LLine: string;
  LWords: TArray<string>;
begin
  for LLine in AScenario do
  begin
    LWords := Trim(LLine).Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
    if (Length(LWords) = 0) or LWords[0].StartsWith('#') then
      Continue;
    FOut.Add('CMD ' + TrimRight(LLine));
    Command(LWords);
    WriteState;
  end;
end;

procedure TD3PlayerDamageScenarioRunner.Command(const AWords: TArray<string>);

  function PartyIndex(const AName: string): Integer;
  begin
    for Result := 0 to High(PARTY_NAMES) do
      if PARTY_NAMES[Result] = AName then
        Exit;
    Result := -1;
  end;

  function MakeParty(const AName: string): TD3PlayerDamageParty;
  var
    LIndex: Integer;
  begin
    Result := Default(TD3PlayerDamageParty);
    LIndex := PartyIndex(AName);
    // a missing entity is the world (idPlayer::Damage)
    Result.IsWorld := LIndex <= 0;
    Result.IsSelf := LIndex = 1;
    Result.IsAI := LIndex = 3;
    if LIndex < 0 then
      LIndex := 0;
    Result.Origin := FOrigins[LIndex];
  end;

var
  LCommand: string;
  LDict: TIdDict;
  LIndex: Integer;
  LInput: TD3PlayerDamageInput;
  LKeys: TD3PlayerDamageKeys;
begin
  LCommand := AWords[0];
  if LCommand = 'def' then
  begin
    LDict := TIdDict.Create;
    LIndex := 2;
    while LIndex + 1 <= High(AWords) do
    begin
      LDict.SetValue(AnsiString(AWords[LIndex]), AnsiString(AWords[LIndex + 1]));
      Inc(LIndex, 2);
    end;
    FDefs.Add(AnsiString(AWords[1]), LDict);
  end
  else if LCommand = 'time' then
    FTime := I(AWords[1])
  else if LCommand = 'skill' then
    FSkill := I(AWords[1])
  else if LCommand = 'health' then
    FHealth := I(AWords[1])
  else if LCommand = 'armor' then
    FArmor := I(AWords[1])
  else if LCommand = 'cvars' then
  begin
    FArmorProtection := F(AWords[1]);
    FKnockback := F(AWords[2]);
    FDamageScale := F(AWords[3]);
    FDynamic := F(AWords[4]) <> 0;
  end
  else if LCommand = 'flags' then
  begin
    FTakeDamage := I(AWords[1]) <> 0;
    FSpectating := I(AWords[2]) <> 0;
    FCinematic := I(AWords[3]) <> 0;
  end
  else if LCommand = 'velocity' then
    FVelocity := V(AWords, 1)
  else if LCommand = 'viewyaw' then
    FViewAxis := TIdRotationConversions.AnglesToMat(TIdAngles.Create(0, F(AWords[1]), 0))
  else if LCommand = 'origin' then
  begin
    LIndex := PartyIndex(AWords[1]);
    if LIndex >= 0 then
      FOrigins[LIndex] := V(AWords, 2);
  end
  else if LCommand = 'pain' then
  begin
    LKeys := Default(TD3PlayerDamageKeys);
    LKeys.PainDelay := I(AWords[1]);
    LKeys.PainThreshold := I(AWords[2]);
    LKeys.RespawnDelay := F(AWords[3]);
    FDamage.SetKeys(LKeys);
  end
  else if LCommand = 'allowpain' then
    FAllowPain := I(AWords[1]) <> 0
  else if LCommand = 'anim' then
    FAnims.Add(AnsiString(AWords[1]))
  else if LCommand = 'prefix' then
    FPrefix := AnsiString(AWords[1])
  else if LCommand = 'group' then
  begin
    if Length(AWords) > 1 then
      FGroup := AnsiString(AWords[1])
    else
      FGroup := '';
  end
  else if LCommand = 'damage' then
  begin
    LInput := Default(TD3PlayerDamageInput);
    LInput.DamageDefName := AnsiString(AWords[1]);
    LInput.DamageScale := F(AWords[2]);
    LInput.Location := I(AWords[3]);
    LInput.Inflictor := MakeParty(AWords[4]);
    LInput.Attacker := MakeParty(AWords[5]);
    LInput.Dir := V(AWords, 6);
    LInput.TakeDamage := FTakeDamage;
    LInput.Spectating := FSpectating;
    LInput.InCinematic := FCinematic;
    LInput.Origin := FOrigins[1];
    LInput.DamageGroup := FGroup;
    // AI_DEAD is the variable of the script, shared with the harness
    FDamage.Dead := FDeadFlag;
    FDamage.Damage(LInput);
  end
  else if LCommand = 'think' then
    FDamage.ThinkProtection
  else if LCommand = 'spawnskill' then
    FDamage.ApplySpawnSkill
  else if LCommand = 'evaluate' then
  begin
    if FDamage.EvaluateRespawn(I(AWords[1]) <> 0) then
      FSession := 'died';
  end
  else
    FOut.Add(Format(SUnknownCommand, [LCommand]));
end;

procedure TD3PlayerDamageScenarioRunner.WriteState;
var
  LDefName, LSession: string;
begin
  LDefName := string(FDamage.LastDamageDef);
  if LDefName = '' then
    LDefName := '-';
  LSession := FSession;
  if LSession = '' then
    LSession := '-';
  FOut.Add(Format('STATE %d %d %d %d %s %s %d %d %d %d %d %d %d %s', [FHealth, FArmor, FDamage.LastDamageTime,
    FDamage.LastArmorPulse, Bits(FDamageScale), Bits(FArmorProtection), Ord(FPainFlag), Ord(FDeadFlag),
    Ord(FDamage.NoKnockback), FDamage.MinRespawnTime, FDamage.MaxRespawnTime, Ord(FDamage.ForceRespawn),
    FDamage.PainDebounceTime, LDefName]) + VectorBits(FDamage.LastDamageDir) + Format(' %d %s',
    [FDamage.LastDamageLocation, LSession]));
end;

end.

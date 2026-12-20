{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the scenarios of the physics }
{  of the player                                                               }
{                                                                              }
{  The driver of Tools\Verifica\255\harness_physplayer.cpp written in Delphi:  }
{  the same commands, the same frame (AdjustSpeed, the block of idPlayer::Move, }
{  Evaluate, CrashLand) and the same lines, on TD3PhysicsPlayer, TD3PlayerSpeed }
{  and TD3PlayerCrashLand in the world of planes of TFakePlaneWorld.            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PhysPlayerScenario;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.D3Game.PlayerPhysics.Types,
  DelphiDoom.D3Game.Physics.Player, DelphiDoom.D3Game.PlayerSpeed, DelphiDoom.Tests.D3Game.FakePlaneWorld;

type
  /// <summary>The player and the world of the harness, and the commands of its scenarios</summary>
  TD3PhysPlayerScenarioRunner = class
  strict private
    FOut: TStringList;
    FWorld: TFakePlaneWorld;
    FWorldReference: IInterface;
    FPhysics: TD3PhysicsPlayer;
    FPhysicsReference: IInterface;
    FSpeed: TD3PlayerSpeed;
    FSettings: TD3PlayerPhysicsSettings;
    FCommand: TD3PlayerMoveCmd;
    FButtons: Integer;
    FViewAngles: TIdAngles;
    FHealth: Integer;
    FSpectating: Boolean;
    FNoclip: Boolean;
    FCinematic: Boolean;
    FTime: Integer;
    FMsec: Integer;
    FSpawned: Boolean;
    FSoftLanding: Boolean;
    FHardLanding: Boolean;
    FLandChange: Integer;
    FLandTime: Integer;
    procedure Line(const AText: string);
    procedure Spawn(const AOrigin: TIdVec3);
    procedure Think;
    procedure PrintFrame;
    procedure Command(const ALine: string);
  public
    /// <summary>A player at the origin, not spawned yet, in an empty world (gravity zero, 16 ms a frame)</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Runs every line of the scenario</summary>
    procedure Run(const AScenario: TStrings);
    /// <summary>The physics of the player (after Run: its last state)</summary>
    property Physics: TD3PhysicsPlayer read FPhysics;
    /// <summary>The lines written</summary>
    property Output: TStringList read FOut;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.PlayerLanding, DelphiDoom.D3Game.PlayerMoveRules,
  DelphiDoom.Tests.D3Game.FakePlayerPhysicsOwner;

const
  SUnknownCommand = 'UNKNOWN %s';
  SLandHard = 'snd_land_hard';
  MASK_PLAYERSOLID = CONTENTS_SOLID or CONTENTS_PLAYERCLIP or CONTENTS_BODY;

function ReadFloat(const AText: string): Single;
begin
  Result := StrToFloat(AText, TFormatSettings.Invariant);
end;

{ TD3PhysPlayerScenarioRunner }

constructor TD3PhysPlayerScenarioRunner.Create;
var
  LHost: TD3PhysicsHost;
  LSelf: TD3PhysPlayerScenarioRunner;
begin
  inherited Create;
  FOut := TStringList.Create;
  FOut.LineBreak := #10;
  FSettings := TD3PlayerPhysicsSettings.Defaults;
  FWorld := TFakePlaneWorld.Create;
  FWorldReference := FWorld;
  LSelf := Self;
  LHost := Default(TD3PhysicsHost);
  LHost.GetTime :=
    function: Integer
    begin
      Result := LSelf.FTime;
    end;
  FPhysics := TD3PhysicsPlayer.Create(LHost, FWorld, TFakePlayerPhysicsOwner.Create(FOut), FSettings);
  FPhysicsReference := FPhysics;
  FSpeed := TD3PlayerSpeed.Create(FSettings);
  FSpeed.Stamina := 0;
  FViewAngles := TIdAngles.Create(0, 0, 0);
  FHealth := 100;
  FMsec := 16;
end;

destructor TD3PhysPlayerScenarioRunner.Destroy;
begin
  FSpeed.Free;
  FPhysicsReference := nil;
  FWorldReference := nil;
  FOut.Free;
  inherited Destroy;
end;

procedure TD3PhysPlayerScenarioRunner.Line(const AText: string);
begin
  FOut.Add(AText);
end;

procedure TD3PhysPlayerScenarioRunner.Spawn(const AOrigin: TIdVec3);
var
  LBounds: TGeoBounds;
  LHalf: Single;
begin
  // idPlayer::SetClipModel (not spectating)
  LHalf := -FSettings.BoxWidth * 0.5;
  LBounds.Mins := TGeoVec3.Make(LHalf, LHalf, 0);
  LHalf := FSettings.BoxWidth * 0.5;
  LBounds.Maxs := TGeoVec3.Make(LHalf, LHalf, FSettings.NormalHeight);
  FWorld.SetBounds(LBounds);
  FWorld.Link(FWorld.GetOrigin, FPhysics.GetGravityAxis);
  FPhysics.SetMass(100);
  FPhysics.SetContents(CONTENTS_BODY);
  FPhysics.SetClipMask(MASK_PLAYERSOLID);
  FPhysics.SetClipModelAxis;
  FPhysics.SetLinearVelocity(TIdVec3.Create(0, 0, 0));
  FPhysics.SetOrigin(AOrigin);
  FSpeed.ResetStamina;
  FSpawned := True;
end;

procedure TD3PhysPlayerScenarioRunner.PrintFrame;
var
  LState: TD3PlayerPState;
begin
  LState := FPhysics.GetState;
  Line('SPEED ' + PhysBits(FSpeed.Speed) + ' ' + PhysBits(FSpeed.CrouchSpeed) + ' ' + PhysBits(FSpeed.BobFrac) + ' ' +
    PhysBits(FSpeed.Stamina));
  Line('FRAME ' + IntToStr(FTime) + PhysVectorBits(LState.Origin) + PhysVectorBits(LState.Velocity) + ' ' +
    PhysBits(LState.StepUp) + ' ' + IntToStr(LState.MovementType) + ' ' + IntToStr(LState.MovementFlags) + ' ' +
    IntToStr(LState.MovementTime) + ' ' + IntToStr(Ord(FPhysics.IsWalking)) + ' ' +
    IntToStr(Ord(FPhysics.HasGroundPlane)) + ' ' + IntToStr(Ord(FPhysics.OnLadder)) +
    PhysVectorBits(FPhysics.GetLadderNormal) + ' ' + IntToStr(FPhysics.GetWaterLevel) + ' ' +
    IntToStr(FPhysics.GetWaterType) + ' ' + PhysBits(FWorld.GetBounds.Maxs.Z) + ' ' +
    IntToStr(FPhysics.GetNumContacts) + ' ' + IntToStr(Ord(FPhysics.HasGroundContacts)) + ' ' +
    IntToStr(FPhysics.GetContents) + ' ' + IntToStr(FPhysics.GetClipMask));
  Line('LAND ' + IntToStr(Ord(FSoftLanding)) + ' ' + IntToStr(Ord(FHardLanding)) + ' ' + IntToStr(FLandChange) + ' ' +
    IntToStr(FLandTime));
end;

procedure TD3PhysPlayerScenarioRunner.Think;
var
  LInput: TD3PlayerSpeedInput;
  LState: TD3PlayerMoveState;
  LOldOrigin, LOldVelocity: TIdVec3;
  LLanding: TD3PlayerLanding;
begin
  Inc(FTime, FMsec);
  // idPlayer::AdjustSpeed
  LInput := Default(TD3PlayerSpeedInput);
  LInput.Spectating := FSpectating;
  LInput.Noclip := FNoclip;
  LInput.OnLadder := FPhysics.OnLadder;
  LInput.Crouching := FPhysics.IsCrouching;
  LInput.Buttons := FButtons;
  LInput.ForwardMove := FCommand.ForwardMove;
  LInput.RightMove := FCommand.RightMove;
  LInput.UpMove := FCommand.UpMove;
  LInput.Msec := FMsec;
  FSpeed.Adjust(LInput);
  FPhysics.SetSpeed(FSpeed.Speed, FSpeed.CrouchSpeed);
  // idPlayer::Move: save old origin and velocity for crashlanding
  LOldOrigin := FPhysics.GetOrigin;
  LOldVelocity := FPhysics.GetLinearVelocity;
  LState.Noclip := FNoclip;
  LState.Spectating := FSpectating;
  LState.Health := FHealth;
  LState.Frozen := FCinematic;
  TD3PlayerMoveRules.Apply(FPhysics, FSettings, LState);
  FPhysics.SetPlayerInput(FCommand, FViewAngles);
  // RunPhysics
  FPhysics.Evaluate(FMsec, FTime);
  // CrashLand
  LLanding := TD3PlayerCrashLand.Evaluate(FPhysics, LOldOrigin, LOldVelocity, False);
  FSoftLanding := LLanding.SoftLanding;
  FHardLanding := LLanding.HardLanding;
  if LLanding.NoDamageSound then
    Line('SOUND ' + SLandHard);
  if LLanding.Landed then
  begin
    FLandChange := LLanding.LandChange;
    FLandTime := FTime;
  end;
  if LLanding.DamageDefName <> '' then
    Line('DAMAGE ' + string(LLanding.DamageDefName));
  PrintFrame;
end;

procedure TD3PhysPlayerScenarioRunner.Command(const ALine: string);
var
  LWords: TArray<string>;
  LName: string;
  LIndex, LCount: Integer;
  LPlanes: TArray<TFakePlane>;
  LGravity: TIdVec3;

  function F(const AIndex: Integer): Single;
  begin
    Result := ReadFloat(LWords[AIndex]);
  end;

  function I(const AIndex: Integer): Integer;
  begin
    Result := StrToInt(LWords[AIndex]);
  end;

  function V(const AIndex: Integer): TIdVec3;
  begin
    Result := TIdVec3.Create(F(AIndex), F(AIndex + 1), F(AIndex + 2));
  end;

begin
  LWords := ALine.Split([' '], TStringSplitOptions.ExcludeEmpty);
  LName := LWords[0];
  if LName = 'box' then
    FWorld.AddBox(I(1), I(2), V(3), V(6))
  else if LName = 'brush' then
  begin
    LCount := I(3);
    SetLength(LPlanes, LCount);
    for LIndex := 0 to LCount - 1 do
    begin
      LPlanes[LIndex].Normal := V(4 + LIndex * 4);
      LPlanes[LIndex].Dist := F(7 + LIndex * 4);
    end;
    FWorld.AddBrush(I(1), I(2), LPlanes);
  end
  else if LName = 'gravity' then
  begin
    LGravity := V(1);
    FPhysics.SetGravity(LGravity);
    if FSpawned then
      FPhysics.SetClipModelAxis;
  end
  else if LName = 'spawn' then
    Spawn(V(1))
  else if LName = 'knockback' then
    FPhysics.SetKnockBack(I(1))
  else if LName = 'velocity' then
    FPhysics.SetLinearVelocity(V(1))
  else if LName = 'angles' then
    FViewAngles := TIdAngles.Create(F(1), F(2), F(3))
  else if LName = 'cmd' then
  begin
    FCommand.ForwardMove := ShortInt(I(1));
    FCommand.RightMove := ShortInt(I(2));
    FCommand.UpMove := ShortInt(I(3));
    FButtons := Byte(I(4));
  end
  else if LName = 'health' then
    FHealth := I(1)
  else if LName = 'spectating' then
    FSpectating := I(1) <> 0
  else if LName = 'noclip' then
    FNoclip := I(1) <> 0
  else if LName = 'cinematic' then
    FCinematic := I(1) <> 0
  else if LName = 'stamina' then
    FSpeed.Stamina := F(1)
  else if LName = 'msec' then
    FMsec := I(1)
  else if LName = 'think' then
  begin
    for LIndex := 1 to I(1) do
      Think;
  end
  else
    Line(Format(SUnknownCommand, [LName]));
end;

procedure TD3PhysPlayerScenarioRunner.Run(const AScenario: TStrings);
var
  LLine: string;
begin
  for LLine in AScenario do
  begin
    if (Trim(LLine) = '') or LLine.StartsWith('#') then
      Continue;
    Line('CMD ' + TrimRight(LLine));
    Command(TrimRight(LLine));
  end;
end;

end.

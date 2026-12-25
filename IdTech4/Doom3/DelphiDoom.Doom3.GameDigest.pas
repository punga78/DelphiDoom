{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the digest of the state of the game   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.GameDigest;

{$I DelphiDoom.Doom3.inc}

// The multiplication of the FNV-1a hash wraps on purpose.
{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   The 64-bit FNV-1a hash of what a save must give back: the time, the frame and the seed of the generator of the
  ///   game; for every entity its number, class, think flags, health, hidden flag, origin and axis (the bits of the
  ///   floats); for the player the origin and the velocity of its physics, the view angles, the armor, the stamina, the
  ///   current weapon and the ammo; for an entity whose guis got states from the scripts (setGuiParm) those keys and
  ///   values. A run that saves and a run that restores the save agree on it frame by frame when
  ///   the save holds the whole game. Nothing of the game is changed (the generator is read, not drawn).
  /// </summary>
  TD3GameDigest = class sealed
  public
    /// <summary>The hash of the state of the game at the end of its last frame</summary>
    class function Digest(const AGame: TD3GameLocal): UInt64; static;
    /// <summary>
    ///   The line of the summary: <c>game digest: time T, frame F, seed S, N entities, hash</c> (16 hexadecimal digits)
    /// </summary>
    class function Line(const AGame: TD3GameLocal): string; static;
    /// <summary>
    ///   The line of the guis of the entities: <c>entity guis: N entities with a gui, S states written by the scripts
    ///   on E entities</c>
    /// </summary>
    class function GuiLine(const AGame: TD3GameLocal): string; static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.Inventory, DelphiDoom.D3Game.SaveGame.Types, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.EntityGuiSet;

const
  FNV_OFFSET_BASIS: UInt64 = $CBF29CE484222325;
  FNV_PRIME: UInt64 = $00000100000001B3;
  SLine = 'game digest: time %d, frame %d, seed %d, %d entities, %s';
  SGuiLine = 'entity guis: %d entities with a gui, %d states written by the scripts on %d entities';

type
  // the hash and what feeds it, local to the unit
  TD3DigestHash = record
    Value: UInt64;
    procedure AddBytes(const ABuffer; const ALength: Integer);
    procedure AddInt(const AValue: Integer);
    procedure AddFloat(const AValue: Single);
    procedure AddText(const AValue: AnsiString);
    procedure AddVec3(const AValue: TIdVec3);
    procedure AddMat3(const AValue: TIdMat3);
  end;

procedure TD3DigestHash.AddBytes(const ABuffer; const ALength: Integer);
var
  LByte: PByte;
  LIndex: Integer;
begin
  LByte := @ABuffer;
  for LIndex := 1 to ALength do
  begin
    Value := (Value xor LByte^) * FNV_PRIME;
    Inc(LByte);
  end;
end;

procedure TD3DigestHash.AddInt(const AValue: Integer);
begin
  AddBytes(AValue, SizeOf(AValue));
end;

procedure TD3DigestHash.AddFloat(const AValue: Single);
begin
  AddBytes(AValue, SizeOf(AValue));
end;

procedure TD3DigestHash.AddText(const AValue: AnsiString);
begin
  AddInt(Length(AValue));
  if AValue <> '' then
    AddBytes(AValue[1], Length(AValue));
end;

procedure TD3DigestHash.AddVec3(const AValue: TIdVec3);
begin
  AddFloat(AValue.X);
  AddFloat(AValue.Y);
  AddFloat(AValue.Z);
end;

procedure TD3DigestHash.AddMat3(const AValue: TIdMat3);
var
  LRow: Integer;
begin
  for LRow := 0 to 2 do
    AddVec3(AValue.Rows[LRow]);
end;

// a function, so that the temporary interface of the physics is released here and not with the caller
function PhysicsOf(const AEntity: TD3Entity; out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean;
var
  LPhysics: ID3Physics;
begin
  LPhysics := AEntity.GetPhysics;
  Result := Assigned(LPhysics);
  if Result then
  begin
    AOrigin := LPhysics.GetOrigin;
    AAxis := LPhysics.GetAxis;
  end;
end;

procedure AddPlayer(var AHash: TD3DigestHash; const APlayer: TD3Player);
var
  LAngles: TIdAngles;
  LIndex: Integer;
begin
  if Assigned(APlayer.Movement.Physics) then
  begin
    AHash.AddVec3(APlayer.Movement.Physics.PlayerGetOrigin);
    AHash.AddVec3(APlayer.Movement.Physics.GetLinearVelocity);
  end;
  LAngles := APlayer.ViewAngles;
  AHash.AddFloat(LAngles.Pitch);
  AHash.AddFloat(LAngles.Yaw);
  AHash.AddFloat(LAngles.Roll);
  AHash.AddInt(APlayer.Armor);
  AHash.AddFloat(APlayer.Stamina);
  AHash.AddInt(APlayer.Weapons.CurrentWeapon);
  for LIndex := 0 to D3_AMMO_NUMTYPES - 1 do
    AHash.AddInt(APlayer.Inventory.AmmoCount(LIndex));
end;

procedure AddGuiStates(var AHash: TD3DigestHash; const AGuis: TD3EntityGuiSet);
var
  LIndex: Integer;
  LKeyValue: TIdKeyValue;
begin
  for LIndex := 0 to AGuis.Written.GetNumKeyVals - 1 do
    if AGuis.Written.TryGetKeyVal(LIndex, LKeyValue) then
    begin
      AHash.AddText(LKeyValue.Key);
      AHash.AddText(LKeyValue.Value);
    end;
end;

class function TD3GameDigest.Digest(const AGame: TD3GameLocal): UInt64;
var
  LHash: TD3DigestHash;
  LNumber: Integer;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  LHash.Value := FNV_OFFSET_BASIS;
  LHash.AddInt(AGame.Time);
  LHash.AddInt(AGame.FrameNum);
  LHash.AddInt(AGame.GetSaveState.RandomSeed);
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := AGame.Entities[LNumber];
    if not Assigned(LEntity) then
      Continue;
    LHash.AddInt(LNumber);
    LHash.AddText(LEntity.GetClassname);
    LHash.AddInt(LEntity.ThinkFlags);
    LHash.AddInt(LEntity.Health);
    LHash.AddInt(Ord(LEntity.IsHidden));
    if PhysicsOf(LEntity, LOrigin, LAxis) then
    begin
      LHash.AddVec3(LOrigin);
      LHash.AddMat3(LAxis);
    end;
    if LEntity is TD3Player then
      AddPlayer(LHash, TD3Player(LEntity));
    // only the states the scripts wrote: a map with no setGuiParm keeps the digest it had
    if Assigned(LEntity.Guis) then
      AddGuiStates(LHash, LEntity.Guis);
  end;
  Result := LHash.Value;
end;

class function TD3GameDigest.Line(const AGame: TD3GameLocal): string;
var
  LNumber: Integer;
  LCount: Integer;
begin
  LCount := 0;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
    if Assigned(AGame.Entities[LNumber]) then
      Inc(LCount);
  Result := Format(SLine, [AGame.Time, AGame.FrameNum, AGame.GetSaveState.RandomSeed, LCount,
    LowerCase(IntToHex(Digest(AGame), 16))]);
end;

class function TD3GameDigest.GuiLine(const AGame: TD3GameLocal): string;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LWithGui, LStates, LWritten: Integer;
begin
  LWithGui := 0;
  LStates := 0;
  LWritten := 0;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := AGame.Entities[LNumber];
    if (not Assigned(LEntity)) or (not Assigned(LEntity.Guis)) or (not LEntity.Guis.HasGui) then
      Continue;
    Inc(LWithGui);
    if LEntity.Guis.Written.GetNumKeyVals > 0 then
    begin
      Inc(LWritten);
      Inc(LStates, LEntity.Guis.Written.GetNumKeyVals);
    end;
  end;
  Result := Format(SGuiLine, [LWithGui, LStates, LWritten]);
end;

end.

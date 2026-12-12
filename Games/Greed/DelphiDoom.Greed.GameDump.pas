{******************************************************************************}
{                                                                              }
{  Greed32: the state of a game as text, for the proofs without a keyboard     }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.GameDump;  // stile-ok: S03 le unit di Greed non hanno un include di progetto

// the fingerprint of a plane wraps around on purpose
{$Q-}
{$R-}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Greed.Game;

type
  /// <summary>
  ///   What Greed32 -dump writes at the end of a game: the map, the clocks, the player (place, health, shield,
  ///   weapons, ammunition, inventory, score, kills), how many sprites of each kind are in the level, the
  ///   elevators, the doors and the spawn areas. One "name=value" for each line, the kinds of the sprites in
  ///   order, so two games can be compared as text
  /// </summary>
  TGreedGameDump = class
  public
    /// <summary>ATics and AFrames are the ones of the loop of the program (the clock of the game restarts at every map)</summary>
    class procedure Write(AGame: TGreedGame; ATics, AFrames, ARandomOffset: Integer; ALines: TStrings); static;
  end;

implementation

uses
  System.Generics.Collections, System.Generics.Defaults, DelphiDoom.Greed.Types, DelphiDoom.Greed.Actor.Types,
  DelphiDoom.Greed.LinkedPool, DelphiDoom.Greed.Game.State, DelphiDoom.Greed.World.Intf;

{ TGreedGameDump }

class procedure TGreedGameDump.Write(AGame: TGreedGame; ATics, AFrames, ARandomOffset: Integer; ALines: TStrings);
var
  LState: TGreedGameState;
  LCounts: TDictionary<Integer, Integer>;
  LKinds: TArray<Integer>;
  LIndex, LKind, LCount, LActive, LDead, LOpen: Integer;
  LSprite: PGreedSprite;
  LText: string;
  LPlane: TGreedPlane;
  LBytes: TBytes;
  LHash: Cardinal;
begin
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  if not Assigned(ALines) then
    raise EArgumentNilException.Create('ALines');
  LState := AGame.State;
  ALines.Add(Format('map=%d', [LState.Player.Map]));
  ALines.Add(Format('tics=%d', [ATics]));
  ALines.Add(Format('frames=%d', [AFrames]));
  ALines.Add(Format('timecount=%d', [LState.TimeCount]));
  ALines.Add(Format('rndofs=%d', [ARandomOffset]));
  ALines.Add(Format('quitgame=%d', [Ord(LState.QuitGame)]));
  ALines.Add(Format('warping=%d lighting=%d changelight=%d exitexists=%d godmode=%d', [LState.Warping, LState.Lighting,
    LState.ChangeLight, Ord(LState.ExitExists), Ord(LState.GodMode)]));
  ALines.Add(Format('player.x=%d', [LState.Player.X]));
  ALines.Add(Format('player.y=%d', [LState.Player.Y]));
  ALines.Add(Format('player.z=%d', [LState.Player.Z]));
  ALines.Add(Format('player.tile=%d,%d', [LState.Player.X div GREED_FRACTILEUNIT,
    LState.Player.Y div GREED_FRACTILEUNIT]));
  ALines.Add(Format('player.angle=%d', [LState.Player.Angle]));
  ALines.Add(Format('player.angst=%d', [LState.Player.Angst]));
  ALines.Add(Format('player.shield=%d', [LState.Player.Shield]));
  ALines.Add(Format('player.chartype=%d', [LState.Player.CharType]));
  ALines.Add(Format('player.difficulty=%d', [LState.Player.Difficulty]));
  ALines.Add(Format('player.currentweapon=%d', [LState.Player.CurrentWeapon]));
  ALines.Add(Format('player.weapons=%d,%d,%d,%d,%d', [LState.Player.Weapons[0], LState.Player.Weapons[1],
    LState.Player.Weapons[2], LState.Player.Weapons[3], LState.Player.Weapons[4]]));
  ALines.Add(Format('player.ammo=%d,%d,%d', [LState.Player.Ammo[0], LState.Player.Ammo[1], LState.Player.Ammo[2]]));
  LText := '';
  for LIndex := Low(LState.Player.Inventory) to High(LState.Player.Inventory) do
  begin
    if LIndex > Low(LState.Player.Inventory) then
      LText := LText + ',';
    LText := LText + IntToStr(LState.Player.Inventory[LIndex]);
  end;
  ALines.Add('player.inventory=' + LText);
  ALines.Add(Format('inventorycursor=%d', [AGame.Inventory.Cursor]));
  ALines.Add(Format('player.score=%d', [LState.Player.Score]));
  ALines.Add(Format('player.levelscore=%d', [LState.Player.LevelScore]));
  ALines.Add(Format('player.bodycount=%d', [LState.Player.BodyCount]));
  ALines.Add(Format('player.primaries=%d,%d', [LState.Player.Primaries[0], LState.Player.Primaries[1]]));
  LCounts := TDictionary<Integer, Integer>.Create;
  try
    LActive := 0;
    LDead := 0;
    LIndex := LState.Sprites.First;
    while LIndex <> GREED_POOL_NIL do
    begin
      LSprite := PGreedSprite(LState.Sprites.Item(LIndex));
      if not LCounts.TryGetValue(LSprite^.Kind, LCount) then
        LCount := 0;
      LCounts.AddOrSetValue(LSprite^.Kind, LCount + 1);
      if LSprite^.Active then
        Inc(LActive);
      if (LSprite^.HitPoints = 0) and (LSprite^.Intelligence <> 0) then
        Inc(LDead);
      LIndex := LState.Sprites.Next(LIndex);
    end;
    ALines.Add(Format('sprites=%d', [LState.Sprites.Count]));
    ALines.Add(Format('sprites.active=%d', [LActive]));
    ALines.Add(Format('sprites.thinking.nohitpoints=%d', [LDead]));
    LKinds := LCounts.Keys.ToArray;
    TArray.Sort<Integer>(LKinds);
    for LKind in LKinds do
      ALines.Add(Format('sprites.kind.%d=%d', [LKind, LCounts[LKind]]));
  finally
    LCounts.Free;
  end;
  ALines.Add(Format('elevators=%d', [LState.Elevators.Count]));
  LOpen := 0;
  for LIndex := 0 to AGame.World.DoorCount - 1 do
    if AGame.World.GetDoor(LIndex).Open then
      Inc(LOpen);
  ALines.Add(Format('doors=%d', [AGame.World.DoorCount]));
  ALines.Add(Format('doors.open=%d', [LOpen]));
  ALines.Add(Format('spawnareas=%d', [AGame.World.SpawnAreaCount]));
  // a fingerprint of each plane of the map (FNV-1a), to compare a map before and after a saved game is loaded
  for LPlane := Low(TGreedPlane) to High(TGreedPlane) do
  begin
    SetLength(LBytes, GREED_MAP_TILES);
    AGame.World.CopyPlane(LPlane, @LBytes[0]);
    LHash := 2166136261;
    for LIndex := 0 to High(LBytes) do
      LHash := (LHash xor LBytes[LIndex]) * 16777619;
    ALines.Add(Format('plane.%d=%x', [Ord(LPlane), LHash]));
  end;
  ALines.Add(Format('numprocesses=%d', [LState.NumProcesses]));
  ALines.Add(Format('numzones=%d', [LState.NumZones]));
end;

end.

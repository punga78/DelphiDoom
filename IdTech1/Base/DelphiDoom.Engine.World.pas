{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the world of a level (thinkers, time, random)          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World;

{$I Doom32.inc}

interface

uses
  DelphiDoom.MathCore.Intf,
  DelphiDoom.Thinkers.ActiveSlots,
  DelphiDoom.Thinkers.BodyQueue,
  DelphiDoom.Thinkers.LevelCorpses,
  DelphiDoom.Thinkers.List,
  DelphiDoom.Thinkers.LevelTotals,
  DelphiDoom.Thinkers.RespawnQueue,
  doomdata,
  d_think,
  p_mobj_h;

const
  /// <summary>The slots of the ceilings (MAXCEILINGS of p_spec_h: the same in the four games)</summary>
  WORLD_CEILING_SLOTS = 128;
  /// <summary>The slots of the platforms (MAXPLATS of p_spec_h: the same in the four games)</summary>
  WORLD_PLATFORM_SLOTS = 512;

type
  /// <summary>
  ///   The time of the level, as references to the memory where the engine keeps it (the saved
  ///   games write it there): the classes read and write through these, never the globals
  /// </summary>
  TEngineWorldTime = record
    /// <summary>The tics of the level (leveltime)</summary>
    LevelTime: PInteger;
    /// <summary>The thinkers that are not of a player stand still (isgamefreezed)</summary>
    IsFrozen: PBoolean;
    /// <summary>The last tic did not run: pause, menu, console (isgamesuspended)</summary>
    IsSuspended: PBoolean;
    /// <summary>The tics left of a timed game; nil in the games that have none (only Hexen has it)</summary>
    TimerGame: PInteger;
  end;

  /// <summary>
  ///   The deterministic state of the level: the one owner of the list of the thinkers, of the
  ///   time and of the random numbers of the game
  /// </summary>
  /// <remarks>
  ///   The turn of the thinkers is the hot path: no method here is virtual and the list is called
  ///   as an object, not through an interface
  /// </remarks>
  TEngineWorld = class sealed
  strict private
    FThinkers: TThinkerList;
    FTime: TEngineWorldTime;
    FRandom: IGameRandom;
    FItemRespawn: TRespawnQueue<mapthing_t>;
    FCorpses: TLevelCorpses;
    FTotals: TLevelTotals;
    FActiveCeilings: TActiveSlots;
    FActivePlats: TActiveSlots;
    FUdmfCeilings: TActiveSlots;
    FUdmfPlats: TActiveSlots;
    function GetPlayerCorpses: TBodyQueue;
    function GetEnemyCorpses: TBodyQueue;
    class procedure WorldThinkersCleared; static;
    class procedure WorldThinkerAdded(ANode: PThinkerNode); static;
    class procedure WorldThinkerRemoved(ANode: PThinkerNode); static;
    class procedure WorldThinkerRelease(ANode: PThinkerNode); static;
    class function WorldThinkerRunsWhenFrozen(ANode: PThinkerNode): Boolean; static;
  public
    /// <summary>
    ///   Builds the world of the level: the thinker list on AThinkerCap, with hooks that keep the map object list in
    ///   step, plus the queues of corpses and item respawns, the level totals and the active ceiling and platform
    ///   slots. Raises EArgumentNilException if a required time callback or ARandom is nil.
    /// </summary>
    /// <param name="AThinkerCap">The head of the list of the thinkers (it stays where the saved games look for it)</param>
    /// <param name="ATime">Where the time of the level is kept; only TimerGame may be nil</param>
    /// <param name="ARandom">The random numbers of the game (the ones of P_Random)</param>
    /// <exception cref="EArgumentNilException">A required argument is nil</exception>
    constructor Create(AThinkerCap: Pthinker_t; const ATime: TEngineWorldTime;
      const ARandom: IGameRandom);
    destructor Destroy; override;

    /// <summary>The turn of the thinkers of a tic, all of them or only the ones that run while frozen</summary>
    procedure RunThinkers;

    /// <summary>
    ///   The list of thinkers of the level, headed by the cap given at construction. Added, removed and cleared
    ///   thinkers also update the map object index.
    /// </summary>
    property Thinkers: TThinkerList read FThinkers;
    /// <summary>
    ///   The pointers to the time of the level (level time, frozen and suspended flags, and for Hexen the timer game)
    ///   that this world reads.
    /// </summary>
    property Time: TEngineWorldTime read FTime;
    /// <summary>
    ///   The random number source of the game, the one behind P_Random, as given at construction.
    /// </summary>
    property Random: IGameRandom read FRandom;
    /// <summary>The items that come back in a deathmatch 2 game (not written in the saved games)</summary>
    property ItemRespawn: TRespawnQueue<mapthing_t> read FItemRespawn;
    /// <summary>The corpses of the players left on the spawn spots (bodyque of g_game); emptied when the things of a level are spawned</summary>
    property PlayerCorpses: TBodyQueue read GetPlayerCorpses;
    /// <summary>The corpses added by A_AddPlayerCorpse (Heretic and Hexen): a queue of its own, emptied with the other one when the things of a level are spawned (C15)</summary>
    property EnemyCorpses: TBodyQueue read GetEnemyCorpses;
    /// <summary>The monsters, items and secret sectors of the level (totalkills, totalitems, totalsecret; not written in the saved games)</summary>
    property Totals: TLevelTotals read FTotals;
    /// <summary>The classic ceilings that can be stopped (activeceilings); not written in the saved games: the loader adds them again</summary>
    property ActiveCeilings: TActiveSlots read FActiveCeilings;
    /// <summary>The classic platforms that can be stopped (activeplats); same as the ceilings</summary>
    property ActivePlats: TActiveSlots read FActivePlats;
    /// <summary>The ceilings of the special actions (hactiveceilings)</summary>
    property UdmfCeilings: TActiveSlots read FUdmfCeilings;
    /// <summary>The platforms of the special actions (hactiveplats)</summary>
    property UdmfPlats: TActiveSlots read FUdmfPlats;

    /// <summary>Keeps the corpse of a player left on a spawn spot and removes the oldest one if the queue is full</summary>
    procedure AddPlayerCorpse(AMobj: Pmobj_t);
    /// <summary>Keeps a corpse added by an action and removes the oldest one if the queue is full</summary>
    procedure AddEnemyCorpse(AMobj: Pmobj_t);
    /// <summary>Forgets the corpses of both queues (the things of a new level are spawned)</summary>
    procedure ClearCorpses;
  end;

implementation

uses
  System.SysUtils,
  p_mobj,
  p_mobjlist,
  z_zone;

// The index of the map objects by key follows the list: it is emptied with it

class procedure TEngineWorld.WorldThinkersCleared;
begin
  TMobjListState.mobjlist.Clear;
end;

class procedure TEngineWorld.WorldThinkerAdded(ANode: PThinkerNode);
begin
  if @ANode.Think = @TMobjBaseRoutines.P_MobjThinker then
    TMobjListState.mobjlist.Add(Pmobj_t(ANode));
end;

class procedure TEngineWorld.WorldThinkerRemoved(ANode: PThinkerNode);
begin
  if @ANode.Think = @TMobjBaseRoutines.P_MobjThinker then
    TMobjListState.mobjlist.Remove(Pmobj_t(ANode));
end;

// The thinkers are blocks of the zone memory
class procedure TEngineWorld.WorldThinkerRelease(ANode: PThinkerNode);
begin
  TZoneRoutines.Z_Free(ANode);
end;

// While the game is frozen only the players and the objects that ignore the freeze think
class function TEngineWorld.WorldThinkerRunsWhenFrozen(ANode: PThinkerNode): Boolean;
begin
  Result := False;
  if @ANode.Think = @TMobjBaseRoutines.P_MobjThinker then
    if Assigned(Pmobj_t(ANode).player) or (Pmobj_t(ANode).flags3_ex and MF3_EX_NOTIMEFREEZE <> 0) then
      Result := True;
end;

{ TEngineWorld }

constructor TEngineWorld.Create(AThinkerCap: Pthinker_t; const ATime: TEngineWorldTime;
  const ARandom: IGameRandom);
var
  LHooks: TThinkerListHooks;
begin
  inherited Create;
  if not Assigned(ATime.LevelTime) then
    raise EArgumentNilException.Create('ATime.LevelTime');
  if not Assigned(ATime.IsFrozen) then
    raise EArgumentNilException.Create('ATime.IsFrozen');
  if not Assigned(ATime.IsSuspended) then
    raise EArgumentNilException.Create('ATime.IsSuspended');
  if not Assigned(ARandom) then
    raise EArgumentNilException.Create('ARandom');
  FTime := ATime;
  FRandom := ARandom;
  LHooks.Cleared := WorldThinkersCleared;
  LHooks.Added := WorldThinkerAdded;
  LHooks.Removed := WorldThinkerRemoved;
  LHooks.Release := WorldThinkerRelease;
  LHooks.RunsWhenFrozen := WorldThinkerRunsWhenFrozen;
  // thinker_t and TThinkerNode have the same layout: three pointers
  FThinkers := TThinkerList.Create(PThinkerNode(AThinkerCap), LHooks);
  FItemRespawn := TRespawnQueue<mapthing_t>.Create;
  FCorpses := TLevelCorpses.Create;
  FTotals := TLevelTotals.Create;
  FActiveCeilings := TActiveSlots.Create(WORLD_CEILING_SLOTS);
  FActivePlats := TActiveSlots.Create(WORLD_PLATFORM_SLOTS);
  FUdmfCeilings := TActiveSlots.Create(WORLD_CEILING_SLOTS);
  FUdmfPlats := TActiveSlots.Create(WORLD_PLATFORM_SLOTS);
end;

destructor TEngineWorld.Destroy;
begin
  FUdmfPlats.Free;
  FUdmfCeilings.Free;
  FActivePlats.Free;
  FActiveCeilings.Free;
  FTotals.Free;
  FCorpses.Free;
  FItemRespawn.Free;
  FThinkers.Free;
  inherited;
end;

procedure TEngineWorld.AddPlayerCorpse(AMobj: Pmobj_t);
var
  LEvicted: Pointer;
begin
  // too many corpses: remove an old one
  LEvicted := FCorpses.Players.Add(AMobj);
  if Assigned(LEvicted) then
    TMobjBaseRoutines.P_RemoveMobj(LEvicted);
end;

procedure TEngineWorld.AddEnemyCorpse(AMobj: Pmobj_t);
var
  LEvicted: Pointer;
begin
  LEvicted := FCorpses.Enemies.Add(AMobj);
  if Assigned(LEvicted) then
    TMobjBaseRoutines.P_RemoveMobj(LEvicted);
end;

function TEngineWorld.GetPlayerCorpses: TBodyQueue;
begin
  Result := FCorpses.Players;
end;

function TEngineWorld.GetEnemyCorpses: TBodyQueue;
begin
  Result := FCorpses.Enemies;
end;

procedure TEngineWorld.ClearCorpses;
begin
  FCorpses.Clear;
end;

procedure TEngineWorld.RunThinkers;
begin
  if FTime.IsFrozen^ then
    FThinkers.RunFrozen
  else
    FThinkers.Run;
end;

end.

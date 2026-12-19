{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the pointers of states, mobjs and players of a save    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Serializer.Resolver;

interface

uses
  DelphiDoom.Serializer.Intf,
  DelphiDoom.Serializer.SerializerStateResolver.Intf, DelphiDoom.Serializer.SerializerPlayerResolver.Intf, DelphiDoom.Serializer.SerializerMobjResolver.Intf;

type
  /// <summary>
  ///   Answers the serializer: a state is an index in states[], a mobj has the key that it got
  ///   when it was spawned, a player is its index in players[] plus one. The only class that
  ///   reads those globals for the save files
  /// </summary>
  TEngineSerializerResolver = class(TInterfacedObject, ISerializerStateResolver,
    ISerializerMobjResolver, ISerializerPlayerResolver)
  public
    /// <summary>
    ///   Returns the index of the state_t that AState points to in the states array, computed from the address
    ///   difference; used when a mobj state is saved.
    /// </summary>
    function StateIndex(const AState: Pointer): Cardinal;
    /// <summary>
    ///   Returns a pointer to states[AIndex], the inverse of StateIndex, used when a saved state is loaded.
    /// </summary>
    function StateAt(AIndex: Cardinal): Pointer;
    /// <summary>
    ///   Returns the key that the mobj AMobj received at spawn; the key identifies the mobj in save files instead of
    ///   its address.
    /// </summary>
    function MobjKey(const AMobj: Pointer): Cardinal;
    /// <summary>
    ///   Finds the live mobj with key AKey through P_FindMobjFromKey and returns it as a pointer (nil if none).
    /// </summary>
    function MobjByKey(AKey: Cardinal): Pointer;
    /// <summary>
    ///   Returns the one based position of APlayer in the players array, so 0 is free to mean no player.
    /// </summary>
    function PlayerNumber(const APlayer: Pointer): Cardinal;
    /// <summary>
    ///   Returns a pointer to players[ANumber - 1], the inverse of PlayerNumber.
    /// </summary>
    function PlayerByNumber(ANumber: Cardinal): Pointer;
  end;

implementation

uses
  g_game,
  d_player,
  info_h,
  info,
  p_mobj_h,
  p_mobj;

{ TEngineSerializerResolver }

function TEngineSerializerResolver.StateIndex(const AState: Pointer): Cardinal;
begin
  Result := Cardinal((NativeInt(AState) - NativeInt(@TInfoRoutines.states[0])) div SizeOf(state_t));
end;

function TEngineSerializerResolver.StateAt(AIndex: Cardinal): Pointer;
begin
  Result := @TInfoRoutines.states[AIndex];
end;

function TEngineSerializerResolver.MobjKey(const AMobj: Pointer): Cardinal;
begin
  Result := Pmobj_t(AMobj).key;
end;

function TEngineSerializerResolver.MobjByKey(AKey: Cardinal): Pointer;
begin
  Result := TMobjBaseRoutines.P_FindMobjFromKey(AKey);
end;

function TEngineSerializerResolver.PlayerNumber(const APlayer: Pointer): Cardinal;
begin
  Result := Cardinal((NativeInt(APlayer) - NativeInt(@TGameSession.Players[0])) div SizeOf(player_t)) + 1;
end;

function TEngineSerializerResolver.PlayerByNumber(ANumber: Cardinal): Pointer;
begin
  Result := @TGameSession.Players[ANumber - 1];
end;

end.

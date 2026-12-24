{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the implicit actor of the scripts                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Script.ActorContext;

{$I Doom32.inc}

interface

uses
  p_mobj_h,
  DelphiDoom.Engine.Script.ActorContext.Intf;

type
  /// <summary>
  ///   The current actor of the scripts: a pointer to the mobj, as the old variable was (the key 0
  ///   gives it back without looking for it among the mobjs)
  /// </summary>
  TEngineScriptActorContext = class(TInterfacedObject, IEngineScriptActorContext)
  strict private
    FActor: Pmobj_t;
  public
    /// <summary>
    ///   Creates the context with no current actor.
    /// </summary>
    constructor Create;
    /// <summary>
    ///   Returns the key of the current actor, or SCRIPT_INVALID_ID when there is none. The library knows the actor
    ///   only by this key.
    /// </summary>
    function CurrentKey: Cardinal;
    /// <summary>
    ///   Makes AActor the current actor of the scripts, replacing any previous one without remembering it.
    /// </summary>
    procedure Enter(const AActor: Pmobj_t);
    /// <summary>
    ///   Clears the current actor. The previous actor is not restored, so a script run inside another one leaves the
    ///   first without an actor.
    /// </summary>
    procedure Leave;
    /// <summary>
    ///   Returns the mobj that is the current actor, or nil when no script is running for an actor.
    /// </summary>
    function Current: Pmobj_t;
    /// <summary>
    ///   Returns the mobj for AKey as scripts mean it: key 0 gives the current actor directly, SCRIPT_INVALID_ID
    ///   gives nil, any other key is searched in the mobj list (FindMobjFromKey).
    /// </summary>
    function MobjFromKey(const AKey: Cardinal): Pmobj_t;
  end;

implementation

uses
  p_mobjlist,
  DelphiDoom.ScriptHost.World.Intf;

{ TEngineScriptActorContext }

constructor TEngineScriptActorContext.Create;
begin
  inherited Create;
  FActor := nil;
end;

function TEngineScriptActorContext.CurrentKey: Cardinal;
begin
  if Assigned(FActor) then
    Result := FActor.key
  else
    Result := SCRIPT_INVALID_ID;
end;

procedure TEngineScriptActorContext.Enter(const AActor: Pmobj_t);
begin
  FActor := AActor;
end;

procedure TEngineScriptActorContext.Leave;
begin
  FActor := nil;
end;

function TEngineScriptActorContext.Current: Pmobj_t;
begin
  Result := FActor;
end;

function TEngineScriptActorContext.MobjFromKey(const AKey: Cardinal): Pmobj_t;
begin
  if AKey = 0 then
    Result := FActor
  else if AKey = SCRIPT_INVALID_ID then
    Result := nil
  else
    Result := TMobjListState.mobjlist.FindMobjFromKey(AKey);
end;

end.

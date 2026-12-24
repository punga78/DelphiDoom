//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit DelphiDoom.Engine.Info.Tables;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Info.Intf,
  DelphiDoom.Info.Types;

type
  /// <summary>
  ///   The tables of the game (mobjinfo[], states[], sprnames[]) as the library reads them:
  ///   the tables stay data, this class only looks at them
  /// </summary>
  TEngineInfoTables = class(TInterfacedObject, IInfoMobjSource, IInfoStateSource, IInfoSpriteSource)
  public
    // IInfoMobjSource
    /// <summary>
    ///   Returns the number of entries of mobjinfo, including the ones added at run time by DECORATE and DEHACKED
    ///   definitions (nummobjtypes).
    /// </summary>
    function Count: Integer;
    /// <summary>
    ///   Returns the number of entries that the game table has before any definition adds more (DO_NUMMOBJTYPES).
    /// </summary>
    function BuiltInCount: Integer;
    /// <summary>
    ///   Copies the fields of mobjinfo[AIndex] that the library needs (name, doomed number, parent, spawn health,
    ///   flags and every state number) into a TInfoMobj. The index is not checked.
    /// </summary>
    function Get(const AIndex: Integer): TInfoMobj;
    /// <summary>
    ///   Returns the name of mobjinfo[AIndex] as Info_GetMobjName gives it. The index is not checked.
    /// </summary>
    function Name(const AIndex: Integer): string;
    /// <summary>
    ///   Returns the editor (doomed) number of mobjinfo[AIndex]. The index is not checked.
    /// </summary>
    function DoomedNum(const AIndex: Integer): Integer;
    /// <summary>
    ///   Returns the index of the thing that mobjinfo[AIndex] inherits from, the field inheritsfrom set by DECORATE
    ///   definitions. The index is not checked.
    /// </summary>
    function InheritsFrom(const AIndex: Integer): Integer;
  strict private
    // IInfoStateSource and IInfoSpriteSource share the names of Count and Get with the first one:
    // the methods are resolved to the ones below
    function StateCount: Integer;
    function StateGet(const AIndex: Integer): TInfoState;
    function SpriteCount: Integer;
    function SpriteCode(const AIndex: Integer): Integer;
    function IInfoStateSource.Count = StateCount;
    function IInfoStateSource.Get = StateGet;
    function IInfoSpriteSource.Count = SpriteCount;
    function IInfoSpriteSource.Code = SpriteCode;
  public
    /// <summary>
    ///   True when the state AState has an owners list and AMobj is in it. The owners list records which things use
    ///   the state.
    /// </summary>
    function IsOwnedBy(const AState, AMobj: Integer): Boolean;
  end;

implementation

uses
  info_h,
  info,
  info_common,
  p_pspr;

{ TEngineInfoTables }

function TEngineInfoTables.Count: Integer;
begin
  Result := TInfoRoutines.nummobjtypes;
end;

function TEngineInfoTables.BuiltInCount: Integer;
begin
  Result := Ord(DO_NUMMOBJTYPES);
end;

function TEngineInfoTables.Get(const AIndex: Integer): TInfoMobj;
var
  LInfo: Pmobjinfo_t;
begin
  LInfo := @TInfoRoutines.mobjinfo[AIndex];
  Result.Name := TInfoCommonRoutines.Info_GetMobjName(LInfo);
  Result.DoomedNum := LInfo.doomednum;
  Result.InheritsFrom := LInfo.inheritsfrom;
  Result.SpawnHealth := LInfo.spawnhealth;
  Result.Flags := LInfo.flags;
  Result.SpawnState := LInfo.spawnstate;
  Result.SeeState := LInfo.seestate;
  Result.PainState := LInfo.painstate;
  Result.MeleeState := LInfo.meleestate;
  Result.MissileState := LInfo.missilestate;
  Result.DeathState := LInfo.deathstate;
  Result.XDeathState := LInfo.xdeathstate;
  Result.RaiseState := LInfo.raisestate;
  Result.HealState := LInfo.healstate;
  Result.CrashState := LInfo.crashstate;
  Result.CrushState := LInfo.crushstate;
  Result.InteractState := LInfo.interactstate;
end;

function TEngineInfoTables.Name(const AIndex: Integer): string;
begin
  Result := TInfoCommonRoutines.Info_GetMobjName(AIndex);
end;

function TEngineInfoTables.DoomedNum(const AIndex: Integer): Integer;
begin
  Result := TInfoRoutines.mobjinfo[AIndex].doomednum;
end;

function TEngineInfoTables.InheritsFrom(const AIndex: Integer): Integer;
begin
  Result := TInfoRoutines.mobjinfo[AIndex].inheritsfrom;
end;

function TEngineInfoTables.StateCount: Integer;
begin
  Result := TInfoRoutines.numstates;
end;

function TEngineInfoTables.StateGet(const AIndex: Integer): TInfoState;
begin
  Result.Sprite := TInfoRoutines.states[AIndex].sprite;
  Result.Frame := TInfoRoutines.states[AIndex].frame and FF_FRAMEMASK;
  Result.NextState := Ord(TInfoRoutines.states[AIndex].nextstate);
  Result.Tics := TInfoRoutines.states[AIndex].tics;
end;

function TEngineInfoTables.IsOwnedBy(const AState, AMobj: Integer): Boolean;
begin
  Result := (Assigned(TInfoRoutines.states[AState].owners)) and (TInfoRoutines.states[AState].owners.IndexOf(AMobj) >= 0);
end;

function TEngineInfoTables.SpriteCount: Integer;
begin
  Result := TInfoRoutines.numsprites;
end;

function TEngineInfoTables.SpriteCode(const AIndex: Integer): Integer;
begin
  Result := TInfoRoutines.sprnames[AIndex];
end;

end.

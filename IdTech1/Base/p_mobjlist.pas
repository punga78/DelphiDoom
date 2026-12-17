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
// DESCRIPTION:
//  Holds a list with current mobjs
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_mobjlist;

{$I Doom32.inc}

interface

uses
  m_smartpointerlist,
  p_mobj_h;

const
  MOBJHASHSIZE = 8192;

type
  /// <summary>
  ///   The mobjs of the level, hashed by their key, and the generator of the keys (the old free routines of the unit
  ///   are its static methods, issue #266)
  /// </summary>
  TMobjList = class(TObject)
  private
    FContainers: array[0..MOBJHASHSIZE - 1] of TSmartPointerList;
  public
    /// <summary>Creates the empty hash lists</summary>
    constructor Create; virtual;
    /// <summary>Frees the hash lists</summary>
    destructor Destroy; override;
    /// <summary>Empties the list</summary>
    procedure Clear; virtual;
    /// <summary>Adds a mobj to the list</summary>
    procedure Add(const AMobj: Pmobj_t); virtual;
    /// <summary>Removes a mobj from the list</summary>
    procedure Remove(const AMobj: Pmobj_t); virtual;
    /// <summary>The mobj with that key, or nil</summary>
    function FindMobjFromKey(const AKey: Cardinal): Pmobj_t;
    /// <summary>A new unique key for a mobj</summary>
    class function P_GenGlobalMobjKey: Cardinal; static;
    /// <summary>Keeps the next key above the key of a loaded mobj</summary>
    class procedure P_NotifyMobjKey(const AMobj: Pmobj_t); static;
  end;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TMobjListState = class sealed // stile-ok: S05 state of the unit, next to its historic types
  public
    class var
      mobjlist: TMobjList;
  end;

const
  MAXKEY = 2147483647;

implementation

//==============================================================================
//
// TMobjList.Create
//
//==============================================================================
constructor TMobjList.Create;
var
  LI: integer;
begin
  inherited;
  for LI := 0 to MOBJHASHSIZE - 1 do
    FContainers[LI] := TSmartPointerList.Create;
end;

//==============================================================================
//
// TMobjList.Destroy
//
//==============================================================================
destructor TMobjList.Destroy;
var
  LI: integer;
begin
  for LI := 0 to MOBJHASHSIZE - 1 do
    FContainers[LI].Free;
  inherited;
end;

//==============================================================================
//
// TMobjList.Clear
//
//==============================================================================
procedure TMobjList.Clear;
var
  LI: integer;
begin
  for LI := 0 to MOBJHASHSIZE - 1 do
    FContainers[LI].Clear;
end;

//==============================================================================
// TMobjList.Add
//
// Must be called from P_AddThinker
//
//==============================================================================
procedure TMobjList.Add(const AMobj: Pmobj_t);
var
  LHash: Cardinal;
begin
  LHash := AMobj.key and (MOBJHASHSIZE - 1);
  FContainers[LHash].AddItem(AMobj);
end;

//==============================================================================
// TMobjList.Remove
//
// Must be called from P_RemoveThinker
//
//==============================================================================
procedure TMobjList.Remove(const AMobj: Pmobj_t);
var
  LHash: Cardinal;
begin
  LHash := AMobj.key and (MOBJHASHSIZE - 1);
  FContainers[LHash].DeleteItem(AMobj);
end;

//==============================================================================
//
// TMobjList.FindMobjFromKey
//
//==============================================================================
function TMobjList.FindMobjFromKey(const AKey: Cardinal): Pmobj_t;
var
  LHash: Cardinal;
  LI: integer;
  LList: TSmartPointerList;
begin
  LHash := AKey and (MOBJHASHSIZE - 1);
  LList := FContainers[LHash];
  for LI := 0 to LList.Count - 1 do
    if Pmobj_t(LList.List[LI]).key = AKey then
    begin
      Result := LList.List[LI];
      LList.Priority(LI);  // JVAL: Increase priority for last found item
      Exit;
    end;
  Result := nil;
end;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TMobjListData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      mobjkeycnt: Cardinal = 1;
  end;

//==============================================================================
//
// P_GenGlobalMobjKey
//
//==============================================================================
class function TMobjList.P_GenGlobalMobjKey: Cardinal;
begin
  Result := TMobjListData.mobjkeycnt;
  if (Result < 1) or (Result >= MAXKEY) then
  begin
    TMobjListData.mobjkeycnt := 1;
    Result := 1;
  end;
  inc(TMobjListData.mobjkeycnt);
  if TMobjListData.mobjkeycnt >= MAXKEY then
    TMobjListData.mobjkeycnt := 1;
end;

//==============================================================================
//
// P_NotifyMobjKey
//
//==============================================================================
class procedure TMobjList.P_NotifyMobjKey(const AMobj: Pmobj_t);
begin
  if Assigned(AMobj) then
    if TMobjListData.mobjkeycnt <= AMobj.key then
    begin
      if AMobj.key >= MAXKEY then
        AMobj.key := P_GenGlobalMobjKey
      else
        TMobjListData.mobjkeycnt := AMobj.key + 1;
    end;
end;

end.

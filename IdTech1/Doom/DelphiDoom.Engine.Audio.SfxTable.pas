{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the table of the sounds of Doom (S_sfx)                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Audio.SfxTable;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Audio.Sound.Intf;

type
  /// <summary>
  ///   ISfxTable on S_sfx, numsfx and MAX_NUMSFX of the sounddata.pas of Doom (the unit exists
  ///   with this name in the folders of the four games and the project takes the one of its
  ///   game; Radix and Speed take this one). The rules are in TSfxNumberResolver: here the
  ///   record and the loops
  /// </summary>
  TEngineSfxTable = class(TInterfacedObject, ISfxTable)
  public
    /// <summary>Returns the number of sound effects in use (numsfx of sounddata).</summary>
    function GetCount: Integer;
    /// <summary>Sets the number of sound effects in use (numsfx of sounddata), after new ones are defined.</summary>
    procedure SetCount(AValue: Integer);
    /// <summary>Returns the size of the S_sfx table (MAX_NUMSFX), the most sound effects that can be defined.</summary>
    function Capacity: Integer;
    /// <summary>Returns the lump name of the sound effect at the given index of S_sfx.</summary>
    function NameOf(AIndex: Integer): string;
    /// <summary>Returns the sound used when a name is not found: the pistol shot.</summary>
    function DefaultSfx: Integer;
    /// <summary>
    ///   Returns True: Doom keeps free slots in the S_sfx table where sounds defined by SNDINFO or DECORATE are added.
    /// </summary>
    function HasDynamicSlots: Boolean;
    /// <summary>
    ///   Looks for a sound effect by its upper case name from index 1 and returns its index, or -1 when it is not
    ///   defined.
    /// </summary>
    function FindByName(const AUpperName: string): Integer;
    /// <summary>
    ///   Returns the first slot at or after the given index whose name is empty, or -1 when the table is full.
    /// </summary>
    function FindEmptySlot(AFirst: Integer): Integer;
    /// <summary>
    ///   Fills the slot with a new sound effect: its lump name and tag name, default priority 72, no link, no pitch,
    ///   and not singular.
    /// </summary>
    procedure Define(AIndex: Integer; const AName, ATagName: string);
  end;

implementation

uses
  sounddata,
  DelphiDoom.Audio.SoundNames;

{ TEngineSfxTable }

function TEngineSfxTable.GetCount: Integer;
begin
  Result := TSoundDataState.numsfx;
end;

procedure TEngineSfxTable.SetCount(AValue: Integer);
begin
  TSoundDataState.numsfx := AValue;
end;

function TEngineSfxTable.Capacity: Integer;
begin
  Result := MAX_NUMSFX;
end;

function TEngineSfxTable.NameOf(AIndex: Integer): string;
begin
  Result := S_sfx[AIndex].name;
end;

function TEngineSfxTable.DefaultSfx: Integer;
begin
  Result := Ord(sfx_pistol);
end;

function TEngineSfxTable.HasDynamicSlots: Boolean;
begin
  Result := True;
end;

function TEngineSfxTable.FindByName(const AUpperName: string): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 1 to TSoundDataState.numsfx - 1 do
    if TSoundNames.SfxMatches(S_sfx[LIndex].name, AUpperName) then
    begin
      Result := LIndex;
      Exit;
    end;
  Result := -1;
end;

function TEngineSfxTable.FindEmptySlot(AFirst: Integer): Integer;
var
  LIndex: Integer;
begin
  for LIndex := AFirst to TSoundDataState.numsfx - 1 do
    if S_sfx[LIndex].name = '' then
    begin
      Result := LIndex;
      Exit;
    end;
  Result := -1;
end;

procedure TEngineSfxTable.Define(AIndex: Integer; const AName, ATagName: string);
var
  LSfx: Psfxinfo_t;
begin
  LSfx := @S_sfx[AIndex];
  LSfx.name := AName;
  LSfx.singularity := False;
  LSfx.priority := 72;
  LSfx.link := nil;
  LSfx.pitch := -1;
  LSfx.volume := -1;
  LSfx.data := nil;
  LSfx.usefulness := 0;
  LSfx.lumpnum := -1; // JVAL: was = 0;
  LSfx.randomsoundlist := nil;
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the table of the sounds of Heretic (S_sfx)                }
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
  ///   ISfxTable on S_sfx, numsfx and MAX_NUMSFX of the sounddata.pas of Heretic (the unit exists
  ///   with this name in the folders of the four games and the project takes the one of its
  ///   game). The rules are in TSfxNumberResolver: here the
  ///   record and the loops
  /// </summary>
  TEngineSfxTable = class(TInterfacedObject, ISfxTable)
  public
    /// <summary>
    ///   Returns the number of sound effects currently defined, read from the global sound data state (numsfx).
    /// </summary>
    function GetCount: Integer;
    /// <summary>
    ///   Sets the number of defined sound effects in the global sound data state (numsfx), for example after new slots
    ///   are added.
    /// </summary>
    procedure SetCount(AValue: Integer);
    /// <summary>Returns the fixed maximum number of entries of the Heretic S_sfx table (MAX_NUMSFX).</summary>
    function Capacity: Integer;
    /// <summary>Returns the lump name stored in the S_sfx entry at the given index.</summary>
    function NameOf(AIndex: Integer): string;
    /// <summary>Returns the sound used as fallback for unknown effects, the gold-wand hit sound (sfx_gldhit).</summary>
    function DefaultSfx: Integer;
    /// <summary>Tells that Heretic has no dynamic sound slots: the table is fixed and always returns False.</summary>
    function HasDynamicSlots: Boolean;
    /// <summary>
    ///   Searches the defined effects, skipping index 0, for one whose name matches the upper-case name; returns its
    ///   index or -1.
    /// </summary>
    function FindByName(const AUpperName: string): Integer;
    /// <summary>
    ///   Returns the first S_sfx index from AFirst up to the defined count whose name is empty, or -1 if none is free.
    /// </summary>
    function FindEmptySlot(AFirst: Integer): Integer;
    /// <summary>
    ///   Fills the S_sfx entry at AIndex with the given name: not singular, priority 72, no link and default pitch.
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
  Result := Ord(sfx_gldhit);
end;

function TEngineSfxTable.HasDynamicSlots: Boolean;
begin
  Result := False;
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

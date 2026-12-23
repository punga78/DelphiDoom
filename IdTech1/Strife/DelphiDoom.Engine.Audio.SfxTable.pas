{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the table of the sounds of Strife (S_sfx)                }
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
  ///   ISfxTable on S_sfx, numsfx and MAX_NUMSFX of the sounddata.pas of Strife (the unit exists
  ///   with this name in the folders of the four games and the project takes the one of its
  ///   game). The rules are in TSfxNumberResolver: here the
  ///   record and the loops
  /// </summary>
  TEngineSfxTable = class(TInterfacedObject, ISfxTable)
  public
    /// <summary>Returns the number of entries currently in the Strife sound effects table (numsfx).</summary>
    function GetCount: Integer;
    /// <summary>Sets the number of entries in the Strife sound effects table (numsfx).</summary>
    procedure SetCount(AValue: Integer);
    /// <summary>Returns the fixed maximum number of sound effect slots in Strife (MAX_NUMSFX).</summary>
    function Capacity: Integer;
    /// <summary>Returns the lump name of the sound effect at the given index of the S_sfx table.</summary>
    function NameOf(AIndex: Integer): string;
    /// <summary>
    ///   Returns the sound effect used as fallback when a requested one is missing, sfx_mtalht in Strife.
    /// </summary>
    function DefaultSfx: Integer;
    /// <summary>Always False: Strife has no reserved dynamic sound slots that scripts can claim.</summary>
    function HasDynamicSlots: Boolean;
    /// <summary>
    ///   Searches the table from index 1 for a sound whose name matches the upper-case name, returning its index or -1.
    /// </summary>
    function FindByName(const AUpperName: string): Integer;
    /// <summary>
    ///   Returns the first index at or after AFirst whose sound name is empty, or -1 when no free slot exists.
    /// </summary>
    function FindEmptySlot(AFirst: Integer): Integer;
    /// <summary>
    ///   Fills the slot with a new sound definition (name, default priority 72, no link, default pitch and volume) for
    ///   DEHACKED or script sounds.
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
  Result := Ord(sfx_mtalht);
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

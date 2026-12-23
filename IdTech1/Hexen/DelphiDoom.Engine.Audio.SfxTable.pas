{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the table of the sounds of Hexen (S_sfx)               }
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
  ///   ISfxTable on S_sfx, numsfx and MAX_NUMSFX of the sounddata.pas of Hexen (the unit exists
  ///   with this name in the folders of the four games and the project takes the one of its
  ///   game). The record of Hexen has a tag name (the name of the sound in SNDINFO, which also
  ///   matches a search) and the number of channels, and no link, singularity or volume
  /// </summary>
  TEngineSfxTable = class(TInterfacedObject, ISfxTable)
  public
    /// <summary>Returns the number of sound effects currently defined in S_sfx (numsfx of sounddata)</summary>
    function GetCount: Integer;
    /// <summary>Sets numsfx, the number of used entries of S_sfx, after sounds are added from SNDINFO</summary>
    procedure SetCount(AValue: Integer);
    /// <summary>Returns MAX_NUMSFX, the fixed size of the Hexen S_sfx array (no dynamic growth)</summary>
    function Capacity: Integer;
    /// <summary>Returns the lump name of the sound effect at the given index of S_sfx</summary>
    function NameOf(AIndex: Integer): string;
    /// <summary>Returns the sound used as fallback, SFX_CHAT in Hexen</summary>
    function DefaultSfx: Integer;
    /// <summary>Always False: the Hexen sound table has no spare slots to be filled at run time</summary>
    function HasDynamicSlots: Boolean;
    /// <summary>
    ///   Searches S_sfx from index 1 for an entry whose name or SNDINFO tag matches the upper-case name; returns -1 if
    ///   none
    /// </summary>
    function FindByName(const AUpperName: string): Integer;
    /// <summary>
    ///   Returns the first index at or after AFirst, below numsfx, whose name is empty, or -1 if there is none
    /// </summary>
    function FindEmptySlot(AFirst: Integer): Integer;
    /// <summary>
    ///   Fills the S_sfx entry with the given name and tag name, priority 72, default pitch and no loaded data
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
  Result := Ord(SFX_CHAT);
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
    if TSoundNames.SfxMatchesTagged(S_sfx[LIndex].tagname, S_sfx[LIndex].name, AUpperName) then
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
  LSfx.tagname := ATagName;
  LSfx.name := AName;
  LSfx.priority := 72;
  LSfx.pitch := -1;
  LSfx.data := nil;
  LSfx.usefulness := 0;
  LSfx.lumpnum := -1; // JVAL: was = 0;
  LSfx.numchannels := 1;
  LSfx.changePitch := False;
  LSfx.randomsoundlist := nil;
end;

end.

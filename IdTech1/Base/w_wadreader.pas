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


unit w_wadreader;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Engine.Wad.Intf;

type
  /// <summary>
  ///   Reads the lumps of one WAD file, apart from the lumps the game has loaded.
  ///   It is the API the engine had, kept on top of the WAD library (Framework\Formati\Wad)
  /// </summary>
  TWadReader = class
  private
    FSource: IWadSource;
    FDirectory: IWadDirectory;
    FFinder: IWadFinder;
    FFileName: string;
    class var FServices: IEngineWadServices;
  public
    /// <summary>The services the readers work on; the composition root calls it once</summary>
    class procedure Configure(const AServices: IEngineWadServices); static;
    /// <summary>An empty reader; stops with I_Error when Configure was not called</summary>
    constructor Create; virtual;
    destructor Destroy; override;
    /// <summary>Forgets the open file: the reader is empty again</summary>
    procedure Clear; virtual;
    /// <summary>Opens the file; a missing or damaged file leaves the reader empty and warns</summary>
    procedure OpenWadFile(const AName: string);
    /// <summary>The bytes of the lump with that index as a string, one character each ('' when out of range)</summary>
    function EntryAsString(const AId: integer): string; overload;
    /// <summary>The bytes of the last lump with that name as a string ('' when none)</summary>
    function EntryAsString(const AName: string): string; overload;
    /// <summary>Gives a buffer made with malloc: the caller frees it with memfree</summary>
    function ReadEntry(const AId: integer; var ABuf: pointer; var ABufSize: integer): boolean; overload;
    /// <summary>As ReadEntry by index, for the last lump with that name (false when none)</summary>
    function ReadEntry(const AName: string; var ABuf: pointer; var ABufSize: integer): boolean; overload;
    /// <summary>The name of the lump with that index ('' when out of range)</summary>
    function EntryName(const AId: integer): string;
    /// <summary>The last lump with that name (-1 when none)</summary>
    function EntryId(const AName: string): integer;
    /// <summary>The number of lumps of the open file (0 when none is open)</summary>
    function NumEntries: integer;
    /// <summary>The file that is open ('' when none)</summary>
    property FileName: string read FFileName;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Wad.Types,
  i_system;

//==============================================================================
//
// TWadReader.Create
//
//==============================================================================
class procedure TWadReader.Configure(const AServices: IEngineWadServices);
begin
  FServices := AServices;
end;

//==============================================================================
//
// TWadReader.Create
//
//==============================================================================
constructor TWadReader.Create;
begin
  inherited Create;
  if not Assigned(FServices) then
    I_Error('TWadReader.Create(): the WAD services were not configured (TWadReader.Configure)');
  FFileName := '';
end;

//==============================================================================
//
// TWadReader.Destroy
//
//==============================================================================
destructor TWadReader.Destroy;
begin
  Clear;
  inherited Destroy;
end;

//==============================================================================
//
// TWadReader.Clear
//
//==============================================================================
procedure TWadReader.Clear;
begin
  FFinder := nil;
  FDirectory := nil;
  FSource := nil;
  FFileName := '';
end;

//==============================================================================
//
// TWadReader.OpenWadFile
//
//==============================================================================
procedure TWadReader.OpenWadFile(const AName: string);
var
  LSource: IWadSource;
begin
  if AName = '' then
    Exit;
  Clear;
  if not TDelphiRoutines.fexists(AName) then
  begin
    I_Warning('TWadReader.OpenWadFile(): Can not find WAD file ' + AName + #13#10);
    Exit;
  end;

  try
    LSource := FServices.OpenPath(AName);
  except
    on E: EWadException do
    begin
      I_Warning('TWadReader.OpenWadFile(): Invalid WAD file ' + AName + #13#10);
      Exit;
    end;
  end;
  if LSource.Kind <> TWadSourceKind.Wad then
  begin
    I_Warning('TWadReader.OpenWadFile(): Invalid WAD file ' + AName + #13#10);
    Exit;
  end;

  FSource := LSource;
  FDirectory := FServices.CreateDirectory;
  FDirectory.AddSource(LSource);
  FFinder := FServices.CreateFinder(FDirectory);
  FFileName := AName;
end;

//==============================================================================
//
// TWadReader.EntryAsString
//
//==============================================================================
function TWadReader.EntryAsString(const AId: integer): string;
var
  LA: AnsiString;
begin
  Result := '';
  if Assigned(FSource) and (AId >= 0) and (AId < FSource.Count) then
  begin
    SetLength(LA, FSource.Entries[AId].Size);
    if Length(LA) > 0 then
      FSource.ReadEntryInto(AId, @LA[1]);
    Result := string(LA);
  end;
end;

//==============================================================================
//
// TWadReader.EntryAsString
//
//==============================================================================
function TWadReader.EntryAsString(const AName: string): string;
var
  LId: integer;
begin
  LId := EntryId(AName);
  if LId >= 0 then
    Result := EntryAsString(LId)
  else
    Result := '';
end;

//==============================================================================
//
// TWadReader.ReadEntry
//
//==============================================================================
function TWadReader.ReadEntry(const AId: integer; var ABuf: pointer; var ABufSize: integer): boolean;
begin
  if Assigned(FSource) and (AId >= 0) and (AId < FSource.Count) then
  begin
    ABufSize := FSource.Entries[AId].Size;
    ABuf := TDelphiRoutines.malloc(ABufSize);
    FSource.ReadEntryInto(AId, ABuf);
    Result := true;
  end
  else
    Result := false;
end;

//==============================================================================
//
// TWadReader.ReadEntry
//
//==============================================================================
function TWadReader.ReadEntry(const AName: string; var ABuf: pointer; var ABufSize: integer): boolean;
var
  LId: integer;
begin
  LId := EntryId(AName);
  if LId >= 0 then
    Result := ReadEntry(LId, ABuf, ABufSize)
  else
    Result := false;
end;

//==============================================================================
//
// TWadReader.EntryName
//
//==============================================================================
function TWadReader.EntryName(const AId: integer): string;
begin
  if Assigned(FSource) and (AId >= 0) and (AId < FSource.Count) then
    Result := FSource.Entries[AId].Name
  else
    Result := '';
end;

//==============================================================================
//
// TWadReader.EntryId
//
//==============================================================================
function TWadReader.EntryId(const AName: string): integer;
begin
  if Assigned(FFinder) then
    Result := FFinder.CheckNumForName(AName)
  else
    Result := -1;
end;

//==============================================================================
//
// TWadReader.NumEntries
//
//==============================================================================
function TWadReader.NumEntries: integer;
begin
  if Assigned(FSource) then
    Result := FSource.Count
  else
    Result := 0;
end;

end.

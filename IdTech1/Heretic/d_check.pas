//------------------------------------------------------------------------------
//
//  DelphiHeretic is a source port of the game Heretic and it is
//  based on original Linux Doom as published by "id Software", on
//  Heretic source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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

unit d_check;

{$I Doom32.inc}

interface

//==============================================================================
//
// D_CheckCustomWad
//
//==============================================================================
procedure D_CheckCustomWad(const AFileName: string);

//==============================================================================
//
// D_GetSavePath
//
//==============================================================================
function D_GetSavePath: string;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TWadCheckRoutines = class sealed
  strict private
    class function D_FileCRC32(const AFileName: string): string; static;
    class function D_CheckUnknownWad(const AFileName: string): boolean; static;

  public
    /// <summary>Recognizes a WAD given by the player and chooses the folder of its savegames</summary>
    class procedure D_CheckCustomWad(const AFileName: string); static;

    /// <summary>Creates the folder of the savegames and returns it</summary>
    class function D_GetSavePath: string; static;
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  d_delphi,
  m_argv,
  DelphiDoom.MathCore.Crc32,
  w_wadreader;

var
  savepath: string = 'heretic';

procedure D_CheckCustomWad(const AFileName: string);
begin
  TWadCheckRoutines.D_CheckCustomWad(AFileName);
end;

function D_GetSavePath: string;
begin
  Result := TWadCheckRoutines.D_GetSavePath;
end;

//==============================================================================
//
// D_FileCRC32
// The CRC-32 of the bytes of a file (TCrc32 of Framework\MathCore) in 8 hexadecimal
// digits in lower case, 'DEADDEAD' if the file does not exist (as the old
// GetCRC32 of m_crc32)
//
//==============================================================================
class function TWadCheckRoutines.D_FileCRC32(const AFileName: string): string;
var
  LStream: TFileStream;
begin
  if not fexists(AFileName) then
  begin
    Result := 'DEADDEAD';
    Exit;
  end;
  LStream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    Result := TCrc32.ToHex(TCrc32.CalculateStream(LStream));
  finally
    LStream.Free;
  end;
end;

//==============================================================================
//
// D_CheckUnknownWad
//
//==============================================================================
class function TWadCheckRoutines.D_CheckUnknownWad(const AFileName: string): boolean;
const
  sNUMS = '0123456789';
var
  LNumLumps: integer;
  LNumMaps: integer;
  LName, LEntry: string;
  LCrc: string;
  LWad: TWadReader;
  LIndex: integer;
begin
  LCrc := D_FileCRC32(AFileName);

  LWad := TWadReader.Create;
  LWad.OpenWadFile(AFileName);
  LNumLumps := LWad.NumEntries;

  splitstring_ch(fname(AFileName), LName, LEntry, '.');
  LNumMaps := 0;

  for LIndex := 0 to LNumLumps - 1 do
  begin
    LEntry := strupper(LWad.EntryName(LIndex));
    if Length(LEntry) = 4 then
    begin
      if LEntry[1] = 'E' then
        if LEntry[3] = 'M' then
          if CharPos(LEntry[2], sNUMS) > 0 then
            if CharPos(LEntry[4], sNUMS) > 0 then
              inc(LNumMaps);
    end;
  end;
  LWad.Free;

  Result := LNumMaps > 0;
  if Result then
    savepath := LName + '_' + LCrc;
end;

//==============================================================================
//
// D_CheckCustomWad
//
//==============================================================================
class procedure TWadCheckRoutines.D_CheckCustomWad(const AFileName: string);
begin
  D_CheckUnknownWad(AFileName);
end;

//==============================================================================
//
// D_GetSavePath
//
//==============================================================================
class function TWadCheckRoutines.D_GetSavePath: string;
var
  LPath: string;
begin
  LPath := 'DATA';
  MkDir(M_SaveFileName(LPath));
  LPath := LPath + '\SAVES';
  MkDir(M_SaveFileName(LPath));
  LPath := LPath + '\' + savepath;
  MkDir(M_SaveFileName(LPath));
  Result := 'DATA\SAVES\' + savepath + '\';
end;

end.

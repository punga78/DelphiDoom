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
//  Temporary files managment.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit i_tmp;

{$I Doom32.inc}

// What is left of the facade of the temporary files (issue #133). The classes of the
// engine receive the ITempFiles of Framework\Platform from ComposeEngine (the backends of the
// MIDI and XMI songs, the palette and voxel sprite generators, s_pk3sounds and the
// glBSP input of the level). These functions stay for the procedural code that has no
// object to give it to: the savegames (the PascalScript state of the map goes through a
// file: the four p_saveg and sv_save) and ps_dll (a DLL in a PAK is copied to a file before
// LoadLibrary); i_system deletes the files at the shut down.

interface

uses
  DelphiDoom.Platform.Intf;

//==============================================================================
//
// I_ConfigureTempFiles
// Gives the unit the temporary files it uses. The composition root calls it
//
//==============================================================================
procedure I_ConfigureTempFiles(const ATempFiles: ITempFiles);

//==============================================================================
//
// I_ShutDownTempFiles
//
//==============================================================================
procedure I_ShutDownTempFiles;

//==============================================================================
//
// I_NewTempFile
//
//==============================================================================
function I_NewTempFile(const AName: string): string;

//==============================================================================
//
// I_DeclareTempFile
//
//==============================================================================
procedure I_DeclareTempFile(const AName: string);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TTempFileRoutines = class sealed
  public
    /// <summary>Gives the temporary files the unit uses (composition root)</summary>
    class procedure I_ConfigureTempFiles(const ATempFiles: ITempFiles); static;

    /// <summary>Deletes all the temporary files; nothing when they were not configured</summary>
    class procedure I_ShutDownTempFiles; static;

    /// <summary>The path of a new temporary file with the given name</summary>
    class function I_NewTempFile(const AName: string): string; static;

    /// <summary>Declares a file to be deleted at the shut down</summary>
    class procedure I_DeclareTempFile(const AName: string); static;
  end;

implementation

uses
  i_system;

var
  // given by the composition root (I_ConfigureTempFiles)
  engine_tempfiles: ITempFiles = nil;

procedure I_ConfigureTempFiles(const ATempFiles: ITempFiles);
begin
  TTempFileRoutines.I_ConfigureTempFiles(ATempFiles);
end;

procedure I_ShutDownTempFiles;
begin
  TTempFileRoutines.I_ShutDownTempFiles;
end;

function I_NewTempFile(const AName: string): string;
begin
  Result := TTempFileRoutines.I_NewTempFile(AName);
end;

procedure I_DeclareTempFile(const AName: string);
begin
  TTempFileRoutines.I_DeclareTempFile(AName);
end;

//==============================================================================
//
// I_ConfigureTempFiles
//
//==============================================================================
class procedure TTempFileRoutines.I_ConfigureTempFiles(const ATempFiles: ITempFiles);
begin
  engine_tempfiles := ATempFiles;
end;

//==============================================================================
//
// I_ShutDownTempFiles
//
//==============================================================================
class procedure TTempFileRoutines.I_ShutDownTempFiles;
begin
  if Assigned(engine_tempfiles) then
    engine_tempfiles.DeleteAll;
end;

//==============================================================================
//
// I_NewTempFile
//
//==============================================================================
class function TTempFileRoutines.I_NewTempFile(const AName: string): string;
begin
  if not Assigned(engine_tempfiles) then
    I_Error('I_NewTempFile(): the temporary files were not configured');
  Result := engine_tempfiles.NewTempFile(AName);
end;

//==============================================================================
//
// I_DeclareTempFile
//
//==============================================================================
class procedure TTempFileRoutines.I_DeclareTempFile(const AName: string);
begin
  if not Assigned(engine_tempfiles) then
    I_Error('I_DeclareTempFile(): the temporary files were not configured');
  engine_tempfiles.Declare(AName);
end;

end.

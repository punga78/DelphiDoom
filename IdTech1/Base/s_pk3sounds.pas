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
//  Use wav sounds inside PK3 without a WAD corresponding alias
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit s_pk3sounds;

interface

uses
  DelphiDoom.Platform.Intf;

//==============================================================================
//
// S_ConfigurePK3Sounds
//
// The temporary files where the WAD of the sounds of the PK3 goes, given by the
// composition root (ComposeEngine); without them W_InitPK3Sounds stops with I_Error.
//
//==============================================================================
procedure S_ConfigurePK3Sounds(const ATempFiles: ITempFiles);

//==============================================================================
//
// W_InitPK3Sounds
//
//==============================================================================
procedure W_InitPK3Sounds;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  TPk3SoundRoutines = class sealed
  strict private
    class procedure S_AddFileName(const AFilename: string); static;
  public
    /// <summary>Gives the temporary files where the WAD of the PK3 sounds goes (composition root).</summary>
    class procedure S_ConfigurePK3Sounds(const ATempFiles: ITempFiles); static;
    /// <summary>Loads a stub WAD for the WAV sounds of the PK3 that have no WAD lump.</summary>
    class procedure W_InitPK3Sounds; static;
  end;

implementation

uses
  d_delphi,
  i_system,
  m_argv,
  DelphiDoom.MathCore.Sha1,
  DelphiDoom.Audio.Pk3SoundNames,
  w_pak,
  w_wad,
  w_wadwriter;

var
  s_names: TPk3SoundNames;
  // given by the composition root (S_ConfigurePK3Sounds)
  s_tempfiles: ITempFiles = nil;

const
  DSSTUBLUMP: array[0..149] of Byte = (
    $03, $00, $11, $2B, $8E, $00, $00, $00, $80, $80, $80, $80, $80, $80, $80,
    $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80,
    $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80,
    $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80,
    $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80,
    $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80,
    $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80,
    $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80,
    $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80,
    $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80, $80
  );

procedure S_ConfigurePK3Sounds(const ATempFiles: ITempFiles);
begin
  TPk3SoundRoutines.S_ConfigurePK3Sounds(ATempFiles);
end;

procedure W_InitPK3Sounds;
begin
  TPk3SoundRoutines.W_InitPK3Sounds;
end;

//==============================================================================
//
// S_ConfigurePK3Sounds
//
//==============================================================================
class procedure TPk3SoundRoutines.S_ConfigurePK3Sounds(const ATempFiles: ITempFiles);
begin
  s_tempfiles := ATempFiles;
end;

//==============================================================================
//
// S_AddFileName
//
//==============================================================================
class procedure TPk3SoundRoutines.S_AddFileName(const AFilename: string);
begin
  s_names.AddFile(AFilename);
end;

//==============================================================================
//
// W_InitPK3Sounds
//
//==============================================================================
class procedure TPk3SoundRoutines.W_InitPK3Sounds;
var
  LWad: TWADWriter;
  LWadFileName: string;
  LI: integer;
  LStream: TDMemoryStream;
  LLumpNames: TArray<string>;
begin
  if not Assigned(s_tempfiles) then
    I_Error('W_InitPK3Sounds(): the temporary files were not configured');

  s_names := TPk3SoundNames.Create(
    function(const AName: string): Integer
    begin
      Result := TWadRoutines.W_CheckNumForName(AName);
    end);

  TPakRoutines.PAK_FileNameIterator(@TPk3SoundRoutines.S_AddFileName);

  LLumpNames := s_names.Names;
  if Length(LLumpNames) > 0 then
  begin
    LWad := TWadWriter.Create;

    for LI := 0 to Length(LLumpNames) - 1 do
      LWad.AddData(LLumpNames[LI], @DSSTUBLUMP, SizeOf(DSSTUBLUMP));

    LStream := TDMemoryStream.Create;

    LWad.SaveToStream(LStream);

    LWadFileName := M_SaveFileName('DATA\');
    MkDir(LWadFileName);
    LWadFileName := LWadFileName + 'TMP\';
    MkDir(LWadFileName);
    LWadFileName := LWadFileName + 'pk3sounds_' + TDelphiRoutines.readablestring(TSha1.ToRawString(TSha1.Calculate(LStream.memory^, LStream.Size))) + '.wad';
    LStream.Free;

    LWad.SaveToFile(LWadFileName);

    LWad.Free;

    TWadRoutines.W_RuntimeLoad(LWadFileName, F_ORIGIN_WAD);

    s_tempfiles.Declare(LWadFileName);
  end;

  s_names.Free;
end;

end.

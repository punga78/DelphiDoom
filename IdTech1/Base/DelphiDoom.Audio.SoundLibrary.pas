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
//  DESCRIPTION:
//   Ogg, flac, etc sounds.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit DelphiDoom.Audio.SoundLibrary;

interface

uses
  d_delphi;

type
  /// <summary>The external and the in WAD sounds that are not in DMX format, as static methods (issue #266)</summary>
  TEngineSoundLibrary = class sealed
  public
    /// <summary>Looks for the external file of a sound and converts it to WAV; False when there is none</summary>
    class function Audiolib_SearchSoundPAK(const ASoundName: string; var AStreamOut: TDStream;
      const ANormalize: Integer): Boolean; static;
    /// <summary>Converts to WAV the sound that is in memory, allocating the result in the zone</summary>
    class function Audiolib_DecodeSoundWAD(AMemIn: Pointer; AMemInSize: Integer;
      AMemOut: PPointer; var AMemOutSize: Integer; const ANormalize: Integer): Boolean; static;
  end;

implementation

uses
  doomdef,
  i_system,
  s_sound,
  DelphiDoom.Sndfile.Intf,
  DelphiDoom.Audio.SoundConverter,
  w_folders,
  w_pak,
  z_zone;

//==============================================================================
//
// Audiolib_SearchSoundPAK
//
//==============================================================================
class function TEngineSoundLibrary.Audiolib_SearchSoundPAK(const ASoundName: string; var AStreamOut: TDStream;
  const ANormalize: Integer): Boolean;
var
  LStreamIn: TPakStream;
  LFileNames: TDStringList;
  LIndex: Integer;
  LFound: Boolean;
  LFileName: string;
  LSource: Pointer;
  LSourceSize: Integer;
  LWav: TArray<Byte>;
begin
  LFileNames := TDStringList.Create;
  LFileNames.Add('%s.ogg', [ASoundName]);
  LFileNames.Add('%s.oga', [ASoundName]);
  LFileNames.Add('%s.flac', [ASoundName]);
  LFileNames.Add('%s.voc', [ASoundName]);
  LFileNames.Add('%s.au', [ASoundName]);
  LFileNames.Add('%s.snd', [ASoundName]);
  LFileNames.Add('ds%s.ogg', [ASoundName]);
  LFileNames.Add('ds%s.oga', [ASoundName]);
  LFileNames.Add('ds%s.flac', [ASoundName]);
  LFileNames.Add('ds%s.voc', [ASoundName]);
  LFileNames.Add('ds%s.au', [ASoundName]);
  LFileNames.Add('ds%s.snd', [ASoundName]);

  LFound := false;
  LStreamIn := nil;

  for LIndex := 0 to LFileNames.Count - 1 do
  begin
    LFileName := LFileNames[LIndex];
    if TSoundRoutines.preferewavnamesingamedirectory then
      LStreamIn := TPakStream.Create(LFileName, pm_prefered, TGameDefState.gamedirectories)
    else
      LStreamIn := TPakStream.Create(LFileName, pm_short, '', FOLDER_SOUNDS);
    LStreamIn.OnBeginBusy := TSystemRoutines.I_BeginDiskBusy;
    LFound := LStreamIn.IOResult = 0;
    if LFound then
      break
    else
      LStreamIn.Free;
  end;

  LFileNames.Free;

  AStreamOut := nil;
  if not LFound then
  begin
    Result := false;
    Exit;
  end;

  LSourceSize := LStreamIn.Size;
  LSource := TDelphiRoutines.malloc(LSourceSize);
  try
    LStreamIn.Seek(0, sFromBeginning);
    LStreamIn.Read(LSource^, LSourceSize);
    try
      LWav := TSoundConverter.ToWav(LSource, LSourceSize, ANormalize <> 0);
    except
      on ESndfileException do
        LWav := nil;
    end;
  finally
    TDelphiRoutines.memfree(LSource, LSourceSize);
    LStreamIn.Free;
  end;

  Result := Length(LWav) > 0;
  if not Result then
    Exit;

  AStreamOut := TDMemoryStream.Create;
  AStreamOut.OnBeginBusy := TSystemRoutines.I_BeginDiskBusy;
  AStreamOut.Write(LWav[0], Length(LWav));
  AStreamOut.Seek(0, sFromBeginning);
  TConsolePrinter.Printf('Audiolib_SearchSoundPAK(): Found external sound %s'#13#10, [LFileName]);
end;

//==============================================================================
//
// Audiolib_DecodeSoundWAD
//
//==============================================================================
class function TEngineSoundLibrary.Audiolib_DecodeSoundWAD(AMemIn: Pointer; AMemInSize: Integer;
  AMemOut: PPointer; var AMemOutSize: Integer; const ANormalize: Integer): Boolean;
var
  LWav: TArray<Byte>;
begin
  try
    LWav := TSoundConverter.ToWav(AMemIn, AMemInSize, ANormalize <> 0);
  except
    on ESndfileException do
      LWav := nil;
  end;

  Result := Length(LWav) > 0;
  if not Result then
  begin
    AMemOut^ := nil;
    AMemOutSize := 0;
    Exit;
  end;

  AMemOutSize := Length(LWav);
  AMemOut^ := TZoneRoutines.Z_Malloc(AMemOutSize, PU_SOUND, AMemOut);
  Move(LWav[0], AMemOut^^, AMemOutSize);
end;

end.


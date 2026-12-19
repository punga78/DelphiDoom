{******************************************************************************}
{                                                                              }
{  DelphiDoom: IWAD library - the profiles of the games                         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Iwad.Games;

interface

uses
  DelphiDoom.Iwad.Intf;

type
  TIwadGame = (igDoom, igHeretic, igHexen, igStrife, igRadix, igSpeed);

  /// <summary>
  ///   The profile of each game: the IWADs it knows, in order of priority, the variables and
  ///   the Steam applications where it is looked for. The differences between the games are
  ///   data here, not conditional compilation
  /// </summary>
  TIwadGames = class
  public
    /// <summary>DOOM, HERETIC, HEXEN, STRIFE, RADIX or SPEED</summary>
    class function NameOf(AGame: TIwadGame): string; static;
    /// <summary>The game of a name, whatever the case of the letters; false if it is none of the six</summary>
    class function TryFromName(const AName: string; out AGame: TIwadGame): Boolean; static;
    /// <summary>
    /// Returns the profile of the game: its IWAD files in priority order, add-on rules, the variables and the Steam applications it uses.
    /// </summary>
    class function CreateProfile(AGame: TIwadGame): IIwadProfile; static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Iwad.Types, DelphiDoom.Iwad.Profile;

const
  GAME_NAMES: array[TIwadGame] of string = ('DOOM', 'HERETIC', 'HEXEN', 'STRIFE', 'RADIX', 'SPEED');

type
  /// <summary>The helpers of this unit, as static methods (issue #266)</summary>
  TIwadGamesLocalRoutines = class sealed
  public
    class function WithSearchable(const AEntry: TIwadEntry; ASearchable: Boolean): TIwadEntry; static;
    class function AsFrench(const AEntry: TIwadEntry): TIwadEntry; static;
    class function AsBfg2(const AEntry: TIwadEntry): TIwadEntry; static;
    class function WithCompanion(const AEntry: TIwadEntry; const AFileName: string): TIwadEntry; static;
    class function DoomProfile: IIwadProfile; static;
    class function HereticProfile: IIwadProfile; static;
    class function HexenProfile: IIwadProfile; static;
    class function StrifeProfile: IIwadProfile; static;
    class function RadixProfile: IIwadProfile; static;
    class function SpeedProfile: IIwadProfile; static;
  end;

class function TIwadGamesLocalRoutines.WithSearchable(const AEntry: TIwadEntry; ASearchable: Boolean): TIwadEntry;
begin
  Result := AEntry;
  Result.Searchable := ASearchable;
end;

class function TIwadGamesLocalRoutines.AsFrench(const AEntry: TIwadEntry): TIwadEntry;
begin
  Result := AEntry;
  Result.IsFrench := True;
end;

class function TIwadGamesLocalRoutines.AsBfg2(const AEntry: TIwadEntry): TIwadEntry;
begin
  Result := AEntry;
  Result.IsBfg2 := True;
end;

class function TIwadGamesLocalRoutines.WithCompanion(const AEntry: TIwadEntry; const AFileName: string): TIwadEntry;
begin
  Result := AEntry;
  Result.CompanionFileName := AFileName;
end;

class function TIwadGamesLocalRoutines.DoomProfile: IIwadProfile;
begin
  // the BFG editions are only taken where they are named: they were never looked for
  // in the other search paths
  Result := TIwadProfile.Create('DOOM',
    TArray<TIwadEntry>.Create(
      WithSearchable(AsBfg2(TIwadEntry.Make('doom2bfg.wad', igmCommercial, imsDoom2)), False),
      AsFrench(TIwadEntry.Make('doom2f.wad', igmCommercial, imsDoom2)),
      TIwadEntry.Make('doom2.wad', igmCommercial, imsDoom2),
      TIwadEntry.Make('plutonia.wad', igmCommercial, imsPlutonia),
      TIwadEntry.Make('tnt.wad', igmCommercial, imsTnt),
      WithSearchable(TIwadEntry.Make('doombfg.wad', igmRetail, imsDoom), False),
      // registered or retail: the engine decides later from the lumps
      TIwadEntry.Make('doomu.wad', igmIndetermined, imsDoom),
      TIwadEntry.Make('doom.wad', igmIndetermined, imsDoom),
      TIwadEntry.Make('doom1.wad', igmShareware, imsDoom)),
    TArray<TIwadCustomRule>.Create(),
    TArray<string>.Create('DOOMWADDIR'),
    TArray<string>.Create('DOOMWADPATH'),
    TArray<Integer>.Create(2280, 2290, 2300),
    'DOOMWADDIR');
end;

class function TIwadGamesLocalRoutines.HereticProfile: IIwadProfile;
begin
  Result := TIwadProfile.Create('HERETIC',
    TArray<TIwadEntry>.Create(
      // registered or extended: the engine decides later
      TIwadEntry.Make('heretic.wad', igmIndetermined),
      TIwadEntry.Make('heretic1.wad', igmShareware)),
    TArray<TIwadCustomRule>.Create(),
    TArray<string>.Create('HERETICWADDIR', 'DOOMWADDIR'),
    TArray<string>.Create('HERETICWADPATH', 'DOOMWADPATH'),
    TArray<Integer>.Create(2390),
    '');
end;

class function TIwadGamesLocalRoutines.HexenProfile: IIwadProfile;
begin
  Result := TIwadProfile.Create('HEXEN',
    TArray<TIwadEntry>.Create(
      TIwadEntry.Make('hexen.wad', igmIndetermined),
      TIwadEntry.Make('hexen1.wad', igmShareware),
      TIwadEntry.Make('hexendem.wad', igmShareware)),
    // Deathkings of the Dark Citadel is an add-on of Hexen: Hexen is added first
    TArray<TIwadCustomRule>.Create(
      TIwadCustomRule.Make('HEXDD.WAD', icrPrerequisite, 'hexen.wad')),
    TArray<string>.Create('HEXENWADDIR', 'DOOMWADDIR'),
    TArray<string>.Create('HEXENWADPATH', 'DOOMWADPATH'),
    TArray<Integer>.Create(2360, 2370),
    '');
end;

class function TIwadGamesLocalRoutines.StrifeProfile: IIwadProfile;
begin
  Result := TIwadProfile.Create('STRIFE',
    TArray<TIwadEntry>.Create(
      WithCompanion(TIwadEntry.Make('strife1.wad', igmRegistered), 'voices.wad'),
      TIwadEntry.Make('strife0.wad', igmShareware)),
    // the voices are next to the registered game, wherever the player took it from
    TArray<TIwadCustomRule>.Create(
      TIwadCustomRule.Make('STRIFE1.WAD', icrCompanion, 'voices.wad')),
    TArray<string>.Create('STRIFEWADDIR', 'DOOMWADDIR'),
    TArray<string>.Create('STRIFEWADPATH', 'DOOMWADPATH'),
    TArray<Integer>.Create(317040),
    '');
end;

class function TIwadGamesLocalRoutines.RadixProfile: IIwadProfile;
begin
  // Radix has no IWAD: its data are RADIX.DAT, a container that the engine translates into a WAD
  // in memory (IdTech1\Radix); the version (shareware or registered) is told by the CRC of the file
  Result := TIwadProfile.Create('RADIX',
    TArray<TIwadEntry>.Create(
      TIwadEntry.Make('radix.dat', igmIndetermined)),
    TArray<TIwadCustomRule>.Create(),
    TArray<string>.Create('RADIXWADDIR', 'DOOMWADDIR'),
    TArray<string>.Create('RADIXWADPATH', 'DOOMWADPATH'),
    TArray<Integer>.Create(),
    '');
end;

class function TIwadGamesLocalRoutines.SpeedProfile: IIwadProfile;
begin
  // Speed Haste has no IWAD: its data are SPEEDH.JCL, a container that the engine translates into
  // a WAD in memory (IdTech1\Speed); shareware or registered is told by the circuits it has
  Result := TIwadProfile.Create('SPEED',
    TArray<TIwadEntry>.Create(
      TIwadEntry.Make('speedh.jcl', igmIndetermined)),
    TArray<TIwadCustomRule>.Create(),
    TArray<string>.Create('SPEEDWADDIR', 'DOOMWADDIR'),
    TArray<string>.Create('SPEEDWADPATH', 'DOOMWADPATH'),
    TArray<Integer>.Create(),
    '');
end;

{ TIwadGames }

class function TIwadGames.NameOf(AGame: TIwadGame): string;
begin
  Result := GAME_NAMES[AGame];
end;

class function TIwadGames.TryFromName(const AName: string; out AGame: TIwadGame): Boolean;
var
  LGame: TIwadGame;
begin
  for LGame := Low(TIwadGame) to High(TIwadGame) do
  begin
    if SameText(AName, GAME_NAMES[LGame]) then
    begin
      AGame := LGame;
      Exit(True);
    end;
  end;
  AGame := igDoom;
  Result := False;
end;

class function TIwadGames.CreateProfile(AGame: TIwadGame): IIwadProfile;
begin
  case AGame of
    igDoom: Result := TIwadGamesLocalRoutines.DoomProfile;
    igHeretic: Result := TIwadGamesLocalRoutines.HereticProfile;
    igHexen: Result := TIwadGamesLocalRoutines.HexenProfile;
    igRadix: Result := TIwadGamesLocalRoutines.RadixProfile;
    igSpeed: Result := TIwadGamesLocalRoutines.SpeedProfile;
  else
    Result := TIwadGamesLocalRoutines.StrifeProfile;
  end;
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Radix game - the release of RADIX.DAT in use                    }
{  Copyright (C) 2004-2024 by Jim Valavanis (original DelphiDoom, Rad-X)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of radix_version.pas of Rad-X: the table of the CRC-32 is              }
{  TRadixEditions of IdTech1\Radix, the file is the one the engine translated  }
{                                                                              }
{******************************************************************************}
unit radix_version;

{$I Doom32.inc}

interface

uses
  doomdef,
  DelphiDoom.Radix.Editions,
  DelphiDoom.Engine.Radix.Edition.Intf;

//==============================================================================
//
// RX_ConfigureVersion
// Gives the unit who knows which RADIX.DAT was translated. The composition root
// calls it; without it the functions below are an I_Error
//
//==============================================================================
procedure RX_ConfigureVersion(const AEdition: IEngineRadixEdition);

//==============================================================================
//
// RX_RadixVersion
// The release of the RADIX.DAT that was loaded (radixversion of Rad-X)
//
//==============================================================================
function RX_RadixVersion: TRadixEdition;

//==============================================================================
//
// RX_GameMode
// shareware or registered; indetermined for a file that the table does not have
// (RX_GameModeFromCrc32 of Rad-X)
//
//==============================================================================
function RX_GameMode: GameMode_t;

//==============================================================================
//
// RX_VersionString
//
//==============================================================================
function RX_VersionString: string;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixVersionRoutines = class sealed
  public
    /// <summary>
    ///   Gives the unit who knows which RADIX.DAT was translated. The composition root
    ///   calls it; without it the functions below are an I_Error
    /// </summary>
    class procedure RX_ConfigureVersion(const AEdition: IEngineRadixEdition); static;

    /// <summary>The release of the RADIX.DAT that was loaded (radixversion of Rad-X)</summary>
    class function RX_RadixVersion: TRadixEdition; static;

    /// <summary>
    ///   shareware or registered; indetermined for a file that the table does not have
    ///   (RX_GameModeFromCrc32 of Rad-X)
    /// </summary>
    class function RX_GameMode: GameMode_t; static;

    /// <summary>Name of the edition of the data in use</summary>
    class function RX_VersionString: string; static;
  end;

implementation

uses
  i_system;

var
  radix_edition: IEngineRadixEdition = nil;

procedure RX_ConfigureVersion(const AEdition: IEngineRadixEdition);
begin
  TRadixVersionRoutines.RX_ConfigureVersion(AEdition);
end;

function RX_RadixVersion: TRadixEdition;
begin
  Result := TRadixVersionRoutines.RX_RadixVersion;
end;

function RX_GameMode: GameMode_t;
begin
  Result := TRadixVersionRoutines.RX_GameMode;
end;

function RX_VersionString: string;
begin
  Result := TRadixVersionRoutines.RX_VersionString;
end;

//==============================================================================
//
// RX_ConfigureVersion
//
//==============================================================================
class procedure TRadixVersionRoutines.RX_ConfigureVersion(const AEdition: IEngineRadixEdition);
begin
  radix_edition := AEdition;
end;

//==============================================================================
//
// RX_RadixVersion
//
//==============================================================================
class function TRadixVersionRoutines.RX_RadixVersion: TRadixEdition;
begin
  if not Assigned(radix_edition) then
    I_Error('RX_RadixVersion(): RX_ConfigureVersion was not called');
  result := radix_edition.Edition;
end;

//==============================================================================
//
// RX_GameMode
//
//==============================================================================
class function TRadixVersionRoutines.RX_GameMode: GameMode_t;
var
  LEdition: TRadixEdition;
begin
  LEdition := RX_RadixVersion;
  if not TRadixEditions.IsKnown(LEdition) then
    result := indetermined
  else if TRadixEditions.IsRegistered(LEdition) then
    result := registered
  else
    result := shareware;
end;

//==============================================================================
//
// RX_VersionString
//
//==============================================================================
class function TRadixVersionRoutines.RX_VersionString: string;
begin
  result := TRadixEditions.Title(RX_RadixVersion);
end;

end.

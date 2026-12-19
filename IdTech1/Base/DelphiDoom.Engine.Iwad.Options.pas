{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the options of the search of the IWADs                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Iwad.Options;

interface

uses
  DelphiDoom.Iwad.Intf;

type
  /// <summary>
  ///   The only class that reads the options searchdoomwaddir, searchdoomwadpath,
  ///   searchsteampaths and additionalwadpaths of the configuration file. It reads them every
  ///   time: the file is loaded after the composition root has run
  /// </summary>
  TEngineIwadOptions = class(TInterfacedObject, IIwadOptions)
  public
    /// <summary>
    ///   Returns the searchdoomwaddir option of the configuration file, read at each call, telling whether the IWAD
    ///   search looks in the WAD directory.
    /// </summary>
    function GetSearchWadDirectory: Boolean;
    /// <summary>
    ///   Returns the searchdoomwadpath option of the configuration file, read at each call, telling whether the IWAD
    ///   search looks in the folders of the WAD path.
    /// </summary>
    function GetSearchWadPath: Boolean;
    /// <summary>
    ///   Returns the searchsteampaths option of the configuration file, read at each call, telling whether the IWAD
    ///   search looks in the Steam installation folders.
    /// </summary>
    function GetSearchSteamPaths: Boolean;
    /// <summary>
    ///   Returns the additionalwadpaths option of the configuration file, read at each call: the extra folders where
    ///   IWADs are looked for.
    /// </summary>
    function GetAdditionalPaths: string;
  end;

implementation

uses
  d_main;

{ TEngineIwadOptions }

function TEngineIwadOptions.GetSearchWadDirectory: Boolean;
begin
  Result := TMainRoutines.searchdoomwaddir;
end;

function TEngineIwadOptions.GetSearchWadPath: Boolean;
begin
  Result := TMainRoutines.searchdoomwadpath;
end;

function TEngineIwadOptions.GetSearchSteamPaths: Boolean;
begin
  Result := TMainRoutines.searchsteampaths;
end;

function TEngineIwadOptions.GetAdditionalPaths: string;
begin
  Result := TMainRoutines.additionalwadpaths;
end;

end.

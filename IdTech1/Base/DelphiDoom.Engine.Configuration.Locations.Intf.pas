{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the options whose variable depends on the renderer     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Configuration.Locations.Intf;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Configuration.Locations.Types;

type
  /// <summary>
  ///   The variables that depend on the renderer of the program (software or OpenGL). The table of the
  ///   options of m_defs declares those rows with a nil location, so that their names, their order in the
  ///   file and their values are the same in both builds
  /// </summary>
  IEngineConfigurationLocations = interface
    ['{4B7E1C93-5A02-4F6D-9E1B-2D8C6A40F375}']
    /// <summary>One entry for each row of m_defs with a nil location (the groups excluded)</summary>
    function Locations: TArray<TEngineConfigurationLocation>;
  end;

implementation

end.

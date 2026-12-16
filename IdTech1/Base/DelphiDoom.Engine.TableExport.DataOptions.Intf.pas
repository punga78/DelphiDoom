{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the contract of the options that write the tables      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.TableExport.DataOptions.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>The options of the command line that write and check the tables (-exporttables, -checktables)</summary>
  IEngineTableDataOptions = interface
    ['{3B8D5F20-71AC-4E94-A6C3-0D92E7B1F485}']
    /// <summary>
    ///   Runs what the command line asks: with no option nothing happens; with one the tables are
    ///   written and/or checked and the program ends (a difference is a fatal error)
    /// </summary>
    procedure Run;
  end;

implementation

end.

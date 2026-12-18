{******************************************************************************}
{                                                                              }
{  DelphiDoom: command line library - ICommandLineStartup                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.CommandLine.CommandLineStartup.Intf;

{$I DelphiDoom.CommandLine.inc}

interface

uses
  DelphiDoom.CommandLine.Intf;

type
  /// <summary>Builds the command line of the start of the program (M_InitArgv)</summary>
  ICommandLineStartup = interface
    /// <summary>
    /// Builds the command line of the start: process arguments, then the default file, then the one of
    /// the CD-ROM.
    /// </summary>
    ['{E04A7C92-31B6-4D5F-8A27-96C1F3D0B84E}']
    function Collect: ICommandLine;
  end;

implementation

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: command line library - ICommandLineBuilder                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.CommandLine.CommandLineBuilder.Intf;

{$I DelphiDoom.CommandLine.inc}

interface

uses
  DelphiDoom.CommandLine.Intf;

type
  ICommandLineBuilder = interface    ['{4E90A1D7-8B26-4C3F-A5D8-72C1E0F9B346}']
    /// <summary>
    ///   Appends an argument (kept upper case; an empty one is skipped). Past the limit of the
    ///   engine the arguments are not kept; the result says whether this one was
    /// </summary>
    function Add(const AArgument: string): Boolean;
    /// <summary>
    ///   Appends the marker of the default file and the arguments of its text (the text
    ///   of the file: comments, arguments separated by spaces)
    /// </summary>
    procedure AddDefaultFile(const AText: string);
    /// <summary>
    /// How many arguments are queued, which is also the position the next one gets.
    /// </summary>
    function Count: Integer;
    /// <summary>The command line of what was added; the builder starts again from nothing</summary>
    function Build: ICommandLine;
  end;

implementation

end.

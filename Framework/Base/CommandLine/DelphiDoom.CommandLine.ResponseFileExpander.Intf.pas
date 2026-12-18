{******************************************************************************}
{                                                                              }
{  DelphiDoom: command line library - IResponseFileExpander                    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.CommandLine.ResponseFileExpander.Intf;

{$I DelphiDoom.CommandLine.inc}

interface

type
  /// <summary>
  ///   Replaces each argument that starts with '@' by the arguments written in the file it names
  ///   (separated by spaces or line breaks): the old FindResponseFile of the four d_main
  /// </summary>
  IResponseFileExpander = interface
    ['{0B94E3C7-1A58-4D26-B7F0-82C5D19A6E43}']
    /// <summary>
    ///   The arguments with the response files expanded: the program name stays first, empty
    ///   arguments are dropped and no more than AMaxArguments are kept. A file that cannot be
    ///   read is reported to the log and its argument is dropped
    /// </summary>
    function Expand(const AArguments: TArray<string>; AMaxArguments: Integer): TArray<string>;
  end;

implementation

end.

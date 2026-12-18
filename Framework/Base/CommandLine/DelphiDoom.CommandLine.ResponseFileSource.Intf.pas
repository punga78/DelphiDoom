{******************************************************************************}
{                                                                              }
{  DelphiDoom: command line library - IResponseFileSource                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.CommandLine.ResponseFileSource.Intf;

{$I DelphiDoom.CommandLine.inc}

interface

type
  /// <summary>Where the text of a response file (@name on the command line) comes from</summary>
  IResponseFileSource = interface
    ['{6D2B8F14-95A3-4E70-8C1D-3F07A4B6E259}']
    /// <summary>The whole text of the file; false when it cannot be opened</summary>
    function TryRead(const AFileName: string; out AText: string): Boolean;
  end;

implementation

end.

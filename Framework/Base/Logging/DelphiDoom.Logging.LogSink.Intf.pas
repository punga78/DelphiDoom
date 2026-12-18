{******************************************************************************}
{                                                                              }
{  DelphiDoom: logging library - ILogSink                                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Logging.LogSink.Intf;

{$I DelphiDoom.Logging.inc}

interface

uses
  DelphiDoom.Logging.Types;

type
  /// <summary>A place that takes the messages of the log (the console, a file, a message box ...)</summary>
  ILogSink = interface
    ['{3C7E19A4-D852-4F06-9B31-E50A6D2C8F17}']
    /// <summary>AText is written as it is: the line breaks are the caller's</summary>
    procedure Write(AChannel: TLogChannel; const AText: string);
  end;

implementation

end.

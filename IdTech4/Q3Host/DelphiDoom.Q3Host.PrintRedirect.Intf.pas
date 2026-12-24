{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the redirection of the console         }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): Com_BeginRedirect}
{  and Com_EndRedirect (common.c). Copyright (C) 1999-2005 Id Software, Inc.   }
{  This unit is derived from the Quake III Arena source code and is therefore  }
{  available under the GNU General Public License, version 2 or (at your       }
{  option) any later version.                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PrintRedirect.Intf;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>While it runs, what the console prints is collected and handed over instead of being written</summary>
  IQ3PrintRedirect = interface
    ['{7A1F3C58-9B0E-4D62-A4C7-2E85D9B1F630}']
    /// <summary>
    ///   Com_BeginRedirect: the texts are put together up to ACapacity - 1 characters; AFlush receives them when the
    ///   next one does not fit and at Stop
    /// </summary>
    procedure Start(ACapacity: Integer; const AFlush: TProc<AnsiString>);
    /// <summary>Com_EndRedirect: the text that is left is flushed, even when it is empty</summary>
    procedure Stop;
    /// <summary>True when the redirection took the text, which is then not to be written</summary>
    function Capture(const AText: AnsiString): Boolean;
  end;

implementation

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - the pump of the events of the platform    }
{                                                                              }
{  Written for this repository: the part of Sys_GenerateEvents that reads the  }
{  devices, for a Sys_* layer that has an input.                               }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Host.SystemEvents.Intf;

{$I DelphiDoom.D3Host.inc}

interface

type
  /// <summary>Sys_GenerateEvents as the input of the platform does it (the message pump and IN_Frame)</summary>
  ID3SystemEvents = interface
    ['{E1A64C3B-27F9-4D80-8C51-3B9F0E7D2A64}']
    /// <summary>
    ///   Reads what the devices did since the last call: the keyboard and mouse data that the usercmd generator
    ///   polls, and the events that the event loop takes. Called at the start of every frame.
    /// </summary>
    procedure GenerateEvents;
  end;

implementation

end.

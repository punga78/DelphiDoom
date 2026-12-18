{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - TGuiTimeLineEvent                                 }
{                                                                              }
{  Port of the GUI of Doom 3 (id Software, GPL v3): ui\Window.h                }
{  (idTimeLineEvent). Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media }
{  company.                                                                    }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Gui.Window.TimeLineEvent;

interface

uses
  DelphiDoom.Gui.Script;

type
  /// <summary>An <c>onTime</c> block: a script that runs once when the time line of the window reaches <c>Time</c></summary>
  TGuiTimeLineEvent = class
  strict private
    FTime: Integer;
    FScript: TGuiScriptList;
    FPending: Boolean;
  public
    /// <summary>Creates the event with time 0, an empty script and not pending.</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The time in milliseconds of the window clock at which the script runs.</summary>
    property Time: Integer read FTime write FTime;
    /// <summary>The commands run at <c>Time</c>; owned by the event.</summary>
    property Script: TGuiScriptList read FScript;
    /// <summary>
    ///   True while the script has still to run; set again by <c>ResetTime</c> for the events at or after the
    ///   new time, cleared once the script has run.
    /// </summary>
    property Pending: Boolean read FPending write FPending;
  end;

implementation

constructor TGuiTimeLineEvent.Create;
begin
  inherited Create;
  FScript := TGuiScriptList.Create;
end;

destructor TGuiTimeLineEvent.Destroy;
begin
  FScript.Free;
  inherited Destroy;
end;

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - TGuiNamedEvent                                    }
{                                                                              }
{  Port of the GUI of Doom 3 (id Software, GPL v3): ui\Window.h                }
{  (rvNamedEvent). Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media    }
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
unit DelphiDoom.Gui.Window.NamedEvent;

interface

uses
  DelphiDoom.Gui.Script;

type
  /// <summary>An <c>onNamedEvent name</c> block: a script that runs when the game sends the event</summary>
  TGuiNamedEvent = class
  strict private
    FName: AnsiString;
    FScript: TGuiScriptList;
  public
    /// <summary>
    ///   Creates the event with an empty script.
    /// </summary>
    /// <param name="AName">
    ///   The name after <c>onNamedEvent</c>; the game's calls are matched against it without distinction of case.
    /// </param>
    constructor Create(const AName: AnsiString);
    destructor Destroy; override;
    /// <summary>The name that the game uses to trigger the script.</summary>
    property Name: AnsiString read FName;
    /// <summary>The commands run when the event is sent; owned by the event.</summary>
    property Script: TGuiScriptList read FScript;
  end;

implementation

constructor TGuiNamedEvent.Create(const AName: AnsiString);
begin
  inherited Create;
  FName := AName;
  FScript := TGuiScriptList.Create;
end;

destructor TGuiNamedEvent.Destroy;
begin
  FScript.Free;
  inherited Destroy;
end;

end.

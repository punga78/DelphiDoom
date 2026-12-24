{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the entries of a script of events     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.ScriptedEvents.Types;

{$I DelphiDoom.Doom3.inc}

interface

type
  /// <summary>What an entry of the script does</summary>
  TD3ScriptedEventKind = (sekKey, sekPress, sekMouse, sekChar, sekClick);

  /// <summary>An entry of the script: from the frame on, its events come before those of the system</summary>
  TD3ScriptedEventEntry = record
    Frame: Integer;
    Kind: TD3ScriptedEventKind;
    /// <summary>The key, the character or the move in x</summary>
    Value: Integer;
    /// <summary>Down (1) or up (0), or the move in y</summary>
    Value2: Integer;
    /// <summary>The window of a click</summary>
    Window: AnsiString;
  end;

implementation

end.

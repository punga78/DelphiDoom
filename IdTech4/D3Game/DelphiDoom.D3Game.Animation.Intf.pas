{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the services of the animated entities    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Animation.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.DoomScript.EventDef, DelphiDoom.Models.Anim.Intf;

type
  /// <summary>What the animated entities ask of the engine</summary>
  ID3Animation = interface
    ['{B3A97E45-62C8-4D10-9F2E-71D8C4A50E3B}']
    /// <summary>declManager->FindType( DECL_MODELDEF, name, false ): nil for a name with no declaration</summary>
    function FindModelDef(const AName: AnsiString): IModelDef;
    /// <summary>idEventDef::FindEvent: nil if there is none</summary>
    function FindEvent(const AName: AnsiString): TDoomScriptEventDef;
    /// <summary>
    ///   idGameLocal::CallFrameCommand: a thread runs the script function with the entity as argument, at once; false
    ///   if the program has no such function
    /// </summary>
    function CallFrameFunction(const AFunctionName: AnsiString; const AEntityNumber: Integer): Boolean;
    /// <summary>
    ///   idGameLocal::CallObjectFrameCommand (<c>object_call</c>): a thread runs the function of the script object of
    ///   the entity, at once; a function the object has not is an error of the game (as in the original, which only
    ///   spares idTestModel)
    /// </summary>
    function CallObjectFrameFunction(const AFunctionName: AnsiString; const AEntityNumber: Integer;
      const AEntityName: AnsiString): Boolean;
    /// <summary>Where the warnings of the animators go</summary>
    function GetLog: IIdLibLog;
  end;

implementation

end.

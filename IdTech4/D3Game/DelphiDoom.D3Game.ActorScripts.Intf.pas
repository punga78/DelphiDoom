{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script threads of the actors          }
{                                                                              }
{  Written for this repository: the few things of idThread and idScriptObject  }
{  that idActor uses, without the script machine.                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ActorScripts.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   An idThread that its owner runs (<c>ManualControl</c>, <c>ManualDelete</c>): the reference owns it
  /// </summary>
  ID3ScriptThread = interface
    ['{7C1E5A93-2B48-4F0D-8E71-D4A9B2C6F035}']
    /// <summary>
    ///   idThread::CallFunction of a method of the script object of an entity, on an empty stack: nothing runs until
    ///   <c>Execute</c>. False if the object has no such function.
    /// </summary>
    function CallFunction(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
    /// <summary>idThread::Execute; true when the thread is done</summary>
    function Execute: Boolean;
    /// <summary>idThread::IsWaiting</summary>
    function IsWaiting: Boolean;
    /// <summary>idThread::EndThread</summary>
    procedure EndThread;
    /// <summary>idThread::DoneProcessing: the thread stops after the running event</summary>
    procedure DoneProcessing;
    /// <summary>idThread::Warning, with the file and the line of the script</summary>
    procedure Warning(const AText: AnsiString);
  end;

  /// <summary>The script objects and threads of the entities</summary>
  // stile-ok: S05 la fabbrica e il thread che restituisce si usano insieme
  ID3ActorScripts = interface
    ['{A3D86F14-5C92-4B7E-9A06-1F4E7D2B8C59}']
    /// <summary>A new thread, manual control and manual delete; an empty name keeps the default one</summary>
    function CreateThread(const AName: AnsiString): ID3ScriptThread;
    /// <summary>Whether the script object of the entity has a function of that name</summary>
    function HasFunction(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
    /// <summary>The name of the type of the script object of the entity</summary>
    function GetTypeName(const AEntityNumber: Integer): AnsiString;
    /// <summary>idScriptObject::ClearObject</summary>
    procedure ClearObject(const AEntityNumber: Integer);
    /// <summary>idScriptBool::operator=; nothing if the object has no such variable</summary>
    procedure SetBoolean(const AEntityNumber: Integer; const AName: AnsiString; const AValue: Boolean);
    /// <summary>The value of a boolean of the object; false if the object has no such variable</summary>
    function GetBoolean(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
    /// <summary>idScriptFloat::operator=; nothing if the object has no such variable</summary>
    procedure SetFloat(const AEntityNumber: Integer; const AName: AnsiString; const AValue: Single);
    /// <summary>idEntity::DeconstructScriptObject: runs <c>destroy</c>, if the object has one</summary>
    procedure Deconstruct(const AEntityNumber: Integer);
  end;

implementation

end.

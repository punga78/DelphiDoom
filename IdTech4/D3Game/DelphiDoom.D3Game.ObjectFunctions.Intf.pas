{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a function of the script object of an     }
{  entity started on a thread of its own (contract)                            }
{                                                                              }
{  What idTarget_CallObjectFunction asks of the script program: the function   }
{  of the object, its parameters and a thread that runs it. Written for the    }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ObjectFunctions.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>What happened to a call of a function of a script object</summary>
  TD3ObjectCallResult = (
    /// <summary>A new thread runs the function (it may still wait)</summary>
    ocrStarted,
    /// <summary>The entity has no script object: nothing runs</summary>
    ocrNoObject,
    /// <summary>The object has no function of that name</summary>
    ocrNoFunction,
    /// <summary>The function does not take exactly one parameter (self)</summary>
    ocrWrongParameters,
    /// <summary>The object is not of the type of the parameter of the function</summary>
    ocrWrongType);

  /// <summary>
  ///   The functions of the script objects of the entities, called as idTarget_CallObjectFunction::Event_Activate
  ///   calls them: <c>new idThread; CallFunction( ent, func, true ); Start()</c>. The checks of the original are
  ///   answered, the caller says the error.
  /// </summary>
  ID3ObjectFunctions = interface
    ['{4B7E2D19-8C53-4A6F-9E01-D5A38F7C2B64}']
    /// <summary>Starts the function of the object of the entity on a new thread, if the checks allow it</summary>
    function StartObjectFunction(const AEntityNumber: Integer; const AName: AnsiString): TD3ObjectCallResult;
  end;

implementation

end.

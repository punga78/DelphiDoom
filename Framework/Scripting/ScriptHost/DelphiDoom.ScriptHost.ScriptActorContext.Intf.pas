{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptActorContext                               }
{  the engine                                                                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  IScriptActorSource is the only door to the mobjs (mobj_t): a script knows   }
{  an actor by its key (a LongWord) and the key 0 means "the current actor",   }
{  the one that the engine runs the script for (IScriptActorContext). The      }
{  library builds what scripts see (invalid keys, values for an actor that is  }
{  not there, the lists of keys), the engine answers with the raw data.        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.ScriptActorContext.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  DelphiDoom.ScriptHost.Actors.KeyList, DelphiDoom.ScriptHost.Intf;

type
  /// <summary>The implicit actor of a script: the one that the engine is running it for</summary>
  IScriptActorContext = interface
    ['{4C8E2A71-F3D5-4B96-A018-7E5B9D2C61F3}']
    /// <summary>The key of the current actor, SCRIPT_INVALID_ID when no actor runs a script</summary>
    function CurrentKey: Cardinal;
  end;

implementation

end.

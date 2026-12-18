{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptMobjInfoSource                             }
{  of the engine                                                               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  IScriptMobjInfoSource is the only door to mobjinfo[]: the library checks    }
{  the type numbers and builds what scripts see for a type that is not there,  }
{  the engine answers with the raw data.                                       }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.ScriptMobjInfoSource.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  DelphiDoom.ScriptHost.Intf, DelphiDoom.ScriptHost.ScriptFunctionSection.Intf,
  DelphiDoom.ScriptHost.MobjInfo.Intf;

type
  /// <summary>What the library needs of mobjinfo[], mobjtypes (the engine knows how a field is stored)</summary>
  IScriptMobjInfoSource = interface
    ['{6D2B7E41-93A8-4C05-B1F7-0E58A9D3C426}']
    /// <summary>The number of mobj types</summary>
    function Count: Integer;
    /// <summary>A field of kind mikNumber or mikInheritance of a type that exists, as stored (an enum gives its ordinal)</summary>
    function Number(const AType: Integer; const AField: TScriptMobjInfoField): Integer;
    /// <summary>A field of kind mikText or mikSound of a type that exists (a sound by name, empty for no sound)</summary>
    function Text(const AType: Integer; const AField: TScriptMobjInfoField): string;
    /// <summary>One of the flags of a type that exists (the number is the one of the flags of the scripts)</summary>
    function Flag(const AType: Integer; const AFlag: Integer): Boolean;
    /// <summary>The mobj type of an editor number (doomednum); a number that is no type can give any value</summary>
    function TypeFromEditorNumber(const ANumber: Integer): Integer;
  end;

implementation

end.

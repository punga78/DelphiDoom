{******************************************************************************}
{                                                                              }
{  DelphiDoom: console library - Quake III profile, a cvar (cvar_t)            }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): q_shared.h.     }
{  Copyright (C) 1999-2005 id Software, Inc.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Console.Q3.CVar;

{$I DelphiDoom.Console.inc}

interface

type
  /// <summary>
  ///   cvar_t: the data of a console variable. The cvar system owns and changes it; the properties are
  ///   writable only because the system is another unit
  /// </summary>
  TQ3CVar = class
  strict private
    FName: AnsiString;
    FStringValue: AnsiString;
    FResetString: AnsiString;
    FLatchedString: AnsiString;
    FHasLatched: Boolean;
    FFlags: Integer;
    FModified: Boolean;
    FModificationCount: Integer;
    FValue: Single;
    FIntegerValue: Integer;
    FRemoved: Boolean;
  public
    /// <summary>
    /// Name of the variable; empty after cvar_restart removed it.
    /// </summary>
    property Name: AnsiString read FName write FName;
    /// <summary>cvar_t.string</summary>
    property StringValue: AnsiString read FStringValue write FStringValue;
    /// <summary>
    /// Initial value that reset and cvar_restart restore.
    /// </summary>
    property ResetString: AnsiString read FResetString write FResetString;
    /// <summary>latchedString; valid only when <c>HasLatched</c> (the original has a nil pointer)</summary>
    property LatchedString: AnsiString read FLatchedString write FLatchedString;
    /// <summary>
    /// True when a latched value waits for the next Get; LatchedString is meaningful only then.
    /// </summary>
    property HasLatched: Boolean read FHasLatched write FHasLatched;
    /// <summary>
    /// Q3_CVAR_ flags (archive, userinfo, serverinfo, rom, init, latch, cheat, user created, ...).
    /// </summary>
    property Flags: Integer read FFlags write FFlags;
    /// <summary>
    /// Set on every change of the value; cleared by the code that consumed the change.
    /// </summary>
    property Modified: Boolean read FModified write FModified;
    /// <summary>
    /// Counter incremented on each change, used by Update to detect that a VM copy is stale. Starts
    /// at 1.
    /// </summary>
    property ModificationCount: Integer read FModificationCount write FModificationCount;
    /// <summary>atof of the string</summary>
    property Value: Single read FValue write FValue;
    /// <summary>atoi of the string</summary>
    property IntegerValue: Integer read FIntegerValue write FIntegerValue;
    /// <summary>The slot was emptied by cvar_restart (a user created variable thrown out)</summary>
    property Removed: Boolean read FRemoved write FRemoved;
  end;

implementation

end.

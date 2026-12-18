{******************************************************************************}
{                                                                              }
{  DelphiDoom: serializer library - ISerializerMobjResolver                    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Serializer.SerializerMobjResolver.Intf;

{$I DelphiDoom.Serializer.inc}

interface

uses
  System.Classes, DelphiDoom.Serializer.Types;

type
  /// <summary>Turns a pointer to a mobj into its key and back</summary>
  ISerializerMobjResolver = interface
    ['{9E27C4B0-1D83-4A6F-8B35-F0A71C62D894}']
    /// <summary>The key of a mobj (AMobj is never nil); 0 means that it has none and it is not written</summary>
    function MobjKey(const AMobj: Pointer): Cardinal;
    /// <summary>The mobj with a key, or nil</summary>
    function MobjByKey(AKey: Cardinal): Pointer;
  end;

implementation

end.

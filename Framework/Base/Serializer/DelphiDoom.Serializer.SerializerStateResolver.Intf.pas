{******************************************************************************}
{                                                                              }
{  DelphiDoom: serializer library - ISerializerStateResolver                   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Serializer.SerializerStateResolver.Intf;

{$I DelphiDoom.Serializer.inc}

interface

uses
  System.Classes, DelphiDoom.Serializer.Types;

type
  /// <summary>Turns a pointer to a state into its index and back; the library does not know the type of a state</summary>
  ISerializerStateResolver = interface
    ['{3B5E8A12-7C40-4D9B-A1F6-52C8E0D47B91}']
    /// <summary>The index of a state (AState is never nil)</summary>
    function StateIndex(const AState: Pointer): Cardinal;
    /// <summary>The state with an index</summary>
    function StateAt(AIndex: Cardinal): Pointer;
  end;

implementation

end.

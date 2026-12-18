{******************************************************************************}
{                                                                              }
{  DelphiDoom: serializer library - ISerializerPlayerResolver                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Serializer.SerializerPlayerResolver.Intf;

{$I DelphiDoom.Serializer.inc}

interface

uses
  System.Classes, DelphiDoom.Serializer.Types;

type
  /// <summary>Turns a pointer to a player into its number (index + 1, never 0) and back</summary>
  ISerializerPlayerResolver = interface
    /// <summary>
    /// The number of a player, its index plus 1, written to the stream; the codec never passes nil.
    /// </summary>
    ['{C1704E5D-62B9-4F38-9A0E-7D3B58E1A246}']
    function PlayerNumber(const APlayer: Pointer): Cardinal;
    /// <summary>
    /// The player with this number; the codec calls it only for non-zero numbers, since 0 means no
    /// player.
    /// </summary>
    function PlayerByNumber(ANumber: Cardinal): Pointer;
  end;

implementation

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: serializer library - ISerializerFactory                         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Serializer.SerializerFactory.Intf;

{$I DelphiDoom.Serializer.inc}

interface

uses
  System.Classes, DelphiDoom.Serializer.Types, DelphiDoom.Serializer.Intf;

type
  /// <summary>Makes serializers that share the same resolvers</summary>
  ISerializerFactory = interface
    /// <summary>
    /// Makes a serializer with an empty table, sharing the state, mobj and player resolvers of the
    /// factory.
    /// </summary>
    ['{A862D1F7-30E5-4C94-B17A-E4F59B0C8D63}']
    function CreateSerializer: ISerializer;
  end;

implementation

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: serializer library - IDiskLayouts                               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Serializer.DiskLayouts.Intf;

{$I DelphiDoom.Serializer.inc}

interface

uses
  System.Classes, DelphiDoom.Serializer.Types, DelphiDoom.Serializer.DiskLayout.Intf;

type
  /// <summary>The layouts on disk of the records of the saved games, by type</summary>
  IDiskLayouts = interface
    ['{F38A27C1-5B60-4D0E-9C74-1E8D53A6B0F2}']
    /// <summary>
    ///   Tells what a field with an unnamed type is (the compiler keeps no type information for
    ///   "array[0..3] of pspdef_t" written in the record): ACount elements of the type AElement
    /// </summary>
    procedure DescribeArray(const ARecord: Pointer; const AField: string; const AElement: Pointer;
      ACount: Integer);
    /// <summary>Adds a record to the list that DescribeAll tells (ATypeInfo is TypeInfo(the record))</summary>
    procedure Declare(const ATypeInfo: Pointer);
    /// <summary>The layout of a record; ESerializerException when the record cannot be understood</summary>
    function LayoutOf(const ATypeInfo: Pointer): IDiskLayout;
    /// <summary>The lines of Describe of every declared record, in the order of the declarations</summary>
    function DescribeAll: TArray<string>;
  end;

implementation

end.

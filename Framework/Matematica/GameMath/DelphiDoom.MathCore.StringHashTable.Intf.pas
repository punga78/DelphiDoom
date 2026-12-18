{******************************************************************************}
{                                                                              }
{  DelphiDoom: math core library - IStringHashTable                            }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.MathCore.StringHashTable.Intf;

{$I DelphiDoom.GameMath.inc}

interface

uses
  DelphiDoom.MathCore.Types;

type
  /// <summary>
  ///   A table of integers addressed by the hash of a text (the old m_hash): the hash gives one
  ///   of 65536 places, a text with the same hash takes the place of the other
  /// </summary>
  IStringHashTable = interface
    ['{C3D8F5A1-6B42-4E97-8A1D-5F0E9B3C7D26}']
    /// <summary>The index stored for the hash of the text (0 if none)</summary>
    function IndexOf(const AText: string): Integer;
    /// <summary>Stores the index for the hash of the text</summary>
    procedure Update(const AText: string; const AIndex: Integer);
  end;

implementation

end.

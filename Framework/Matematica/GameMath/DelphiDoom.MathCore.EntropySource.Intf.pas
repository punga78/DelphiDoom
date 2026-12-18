{******************************************************************************}
{                                                                              }
{  DelphiDoom: math core library - IEntropySource                              }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.MathCore.EntropySource.Intf;

{$I DelphiDoom.GameMath.inc}

interface

uses
  DelphiDoom.MathCore.Types;

type
  /// <summary>Where the unpredictable numbers come from (the old I_Random used Random(256))</summary>
  IEntropySource = interface
    ['{2B7E4D19-5C83-4A06-9F31-8D52C1E7A640}']
    /// <summary>A number in 0..ARange-1</summary>
    function Next(ARange: Integer): Integer;
  end;

implementation

end.

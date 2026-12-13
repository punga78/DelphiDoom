{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - colors of the materials without image       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.FlatColor;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Doom3.View.Types;

type
  /// <summary>A color for a material, always the same for the same name (without regard to case)</summary>
  TD3ViewFlatColor = class sealed
  public
    /// <summary>An opaque color, never dark</summary>
    class function ForName(const AName: string): TD3ViewColor; static;
  end;

implementation

class function TD3ViewFlatColor.ForName(const AName: string): TD3ViewColor;
var
  LCharacter: Char;
  LHash: Cardinal;
begin
  // FNV-1a, kept in 32 bits
  LHash := 2166136261;
  for LCharacter in AName.ToLower do
    LHash := Cardinal((UInt64(LHash xor Cardinal(Ord(LCharacter))) * 16777619) and $FFFFFFFF);
  Result.Red := 80 + (LHash and $FF) mod 160;
  Result.Green := 80 + ((LHash shr 8) and $FF) mod 160;
  Result.Blue := 80 + ((LHash shr 16) and $FF) mod 160;
  Result.Alpha := 255;
end;

end.

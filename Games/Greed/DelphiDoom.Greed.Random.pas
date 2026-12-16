{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the random numbers of the game                   }
{  Port of xGreed (Jim Valavanis): MS_RndT of d_misc.pas                        }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Random;

interface

type
  /// <summary>MS_RndT: the next number (0..255) of the random table of the game</summary>
  IGreedRandom = interface
    /// <summary>Returns the next random byte.</summary>
    ['{5A1E7C30-48D2-4B9F-A6C1-0D83E2F47B59}']
    function Next: Byte;
  end;

  /// <summary>
  ///   The table of 512 numbers of the original and an index that grows (rndofs): the sequence of the game, which
  ///   the saved demos and the effects of the walls share
  /// </summary>
  TGreedRandomTable = class(TInterfacedObject, IGreedRandom)
  strict private
    FOffset: Integer;
  public
    /// <summary>Returns the next byte of the random table.</summary>
    function Next: Byte;
    /// <summary>rndofs</summary>
    property Offset: Integer read FOffset write FOffset;
  end;

implementation

const
  RANDOM_TABLE: array[0..511] of Byte = (
    0, 8, 109, 220, 222, 241, 149, 107, 75, 248, 254, 140, 16, 66, 74, 21,
    211, 47, 80, 242, 154, 27, 205, 128, 161, 89, 77, 36, 95, 110, 85, 48,
    212, 140, 211, 249, 22, 79, 200, 50, 28, 188, 52, 140, 202, 120, 68, 145,
    62, 70, 184, 190, 91, 197, 152, 224, 149, 104, 25, 178, 252, 182, 202, 182,
    141, 197, 4, 81, 181, 242, 145, 42, 39, 227, 156, 198, 225, 193, 219, 93,
    122, 175, 249, 0, 175, 143, 70, 239, 46, 246, 163, 53, 163, 109, 168, 135,
    2, 235, 25, 92, 20, 145, 138, 77, 69, 166, 78, 176, 173, 212, 166, 113,
    94, 161, 41, 50, 239, 49, 111, 164, 70, 60, 2, 37, 171, 75, 136, 156,
    11, 56, 42, 146, 138, 229, 73, 146, 77, 61, 98, 196, 135, 106, 63, 197,
    195, 86, 96, 203, 113, 101, 170, 247, 181, 113, 80, 250, 108, 7, 255, 237,
    129, 226, 79, 107, 112, 166, 103, 241, 24, 223, 239, 120, 198, 58, 60, 82,
    128, 3, 184, 66, 143, 224, 145, 224, 81, 206, 163, 45, 63, 90, 168, 114,
    59, 33, 159, 95, 28, 139, 123, 98, 125, 196, 15, 70, 194, 253, 54, 14,
    109, 226, 71, 17, 161, 93, 186, 87, 244, 138, 20, 52, 123, 251, 26, 36,
    17, 46, 52, 231, 232, 76, 31, 221, 84, 37, 216, 165, 212, 106, 197, 242,
    98, 43, 39, 175, 254, 145, 190, 84, 118, 222, 187, 136, 120, 163, 236, 249,
    74, 21, 211, 47, 80, 242, 154, 27, 205, 128, 161, 89, 77, 36, 149, 104,
    25, 178, 252, 182, 202, 182, 141, 197, 4, 81, 181, 242, 135, 106, 63, 197,
    195, 86, 96, 203, 113, 101, 170, 247, 181, 113, 71, 17, 161, 93, 186, 87,
    244, 138, 20, 52, 123, 251, 26, 36, 197, 242, 98, 43, 39, 175, 254, 145,
    190, 84, 118, 222, 187, 136, 25, 92, 20, 145, 138, 77, 69, 166, 78, 176,
    173, 212, 166, 113, 94, 161, 41, 50, 239, 49, 111, 164, 70, 60, 2, 37,
    171, 75, 175, 143, 70, 239, 46, 246, 163, 53, 163, 109, 168, 135, 2, 235,
    52, 140, 202, 120, 68, 145, 62, 70, 184, 190, 91, 197, 152, 224, 145, 224,
    81, 206, 163, 45, 63, 90, 168, 114, 59, 33, 159, 95, 17, 46, 52, 231,
    232, 76, 31, 221, 84, 37, 216, 165, 212, 106, 80, 250, 108, 7, 255, 237,
    129, 226, 79, 107, 112, 166, 103, 241, 145, 42, 39, 227, 156, 198, 225, 193,
    219, 93, 122, 175, 249, 0, 95, 110, 85, 48, 212, 140, 211, 249, 22, 79,
    200, 50, 28, 188, 0, 8, 109, 220, 222, 241, 149, 107, 75, 248, 254, 140,
    16, 66, 136, 156, 11, 56, 42, 146, 138, 229, 73, 146, 77, 61, 98, 196,
    24, 223, 239, 120, 198, 58, 60, 82, 128, 3, 184, 66, 143, 224, 28, 139,
    123, 98, 125, 196, 15, 70, 194, 253, 54, 14, 109, 226, 120, 163, 236, 249
  );

{ TGreedRandomTable }

function TGreedRandomTable.Next: Byte;
begin
  Result := RANDOM_TABLE[FOffset and 511];
  Inc(FOffset);
end;

end.

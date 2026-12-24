{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the types of the modes with the backend        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.RecordedFrame.Types;

{$I DelphiDoom.Doom3.inc}

interface

type
  /// <summary>What a recorded frame had</summary>
  TD3RecordedFrame = record
    /// <summary>The label of EndFrame</summary>
    Name: string;
    /// <summary>The GL calls</summary>
    Calls: Integer;
    /// <summary>The glDrawElements among them</summary>
    Draws: Integer;
    /// <summary>The FNV-1a (64 bit) of the lines, each ended by a line feed (the sum of the FRAME line)</summary>
    Hash: UInt64;
    /// <summary>The FNV-1a of the names of the calls only (the text before the parenthesis), each ended by a line feed</summary>
    NameHash: UInt64;
    /// <summary>
    ///   The FNV-1a of the lines without the texcoord array of the drawings with the generic attribute 8 (the
    ///   interactions): RB_StencilShadowPass enables GL_TEXTURE_COORD_ARRAY again and the interactions draw with the
    ///   pointer of an earlier surface, which the recorder reads beyond its block (attribute 8 aliases it on the
    ///   drivers of the time). Without that field the lines are the same at every run
    /// </summary>
    StableHash: UInt64;
  end;

implementation

end.

{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the counts of what the session drew   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.SessionScreen.Types;

{$I DelphiDoom.Doom3.inc}

interface

type
  /// <summary>
  ///   The screen updates of one kind (what Draw of the session drew: <c>gui name</c>, <c>loading name</c>, <c>game</c>,
  ///   <c>console</c>) and the 2D gui model of the last of them
  /// </summary>
  TD3SessionScreenStats = record
    /// <summary>What was drawn</summary>
    What: AnsiString;
    /// <summary>Screen updates of this kind</summary>
    Frames: Integer;
    /// <summary>DrawStretchPic calls of the device context in all of them</summary>
    TotalQuads: Integer;
    /// <summary>DrawStretchPic calls in the last one</summary>
    Quads: Integer;
    /// <summary>Surfaces, vertexes and indexes of the gui model in the last one</summary>
    Surfaces: Integer;
    Verts: Integer;
    Indexes: Integer;
    /// <summary>Distinct materials of the surfaces of the last one</summary>
    Materials: Integer;
    /// <summary>
    ///   FNV-1a of the last one: per surface the material name, the color and the vertexes (position and texture
    ///   coordinates in hundredths, color bytes) and the indexes
    /// </summary>
    Digest: UInt64;
  end;

implementation

end.

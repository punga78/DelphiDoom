{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the view of a camera and a .md5camera     }
{                                                                              }
{  Port of Doom 3 (id Software): renderView_t, cameraFrame_t                   }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Camera.Types;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.CQuat;

type
  /// <summary>What a camera gives of <c>renderView_t</c>: where the view is, its axis and its fields of view</summary>
  TD3ViewParms = record
    /// <summary>vieworg</summary>
    Origin: TIdVec3;
    /// <summary>viewaxis</summary>
    Axis: TIdMat3;
    /// <summary>fov_x, in degrees</summary>
    FovX: Single;
    /// <summary>fov_y, in degrees</summary>
    FovY: Single;
  end;

  /// <summary>cameraFrame_t: a frame of a camera animation</summary>
  TD3CameraFrame = record
    Q: TIdCQuat;
    T: TIdVec3;
    Fov: Single;
  end;

  /// <summary>The contents of a .md5camera</summary>
  TD3CameraAnimData = record
    /// <summary>Frames per second</summary>
    FrameRate: Integer;
    /// <summary>The frames where the camera jumps (no interpolation across them)</summary>
    Cuts: TArray<Integer>;
    Frames: TArray<TD3CameraFrame>;
  end;

implementation

end.

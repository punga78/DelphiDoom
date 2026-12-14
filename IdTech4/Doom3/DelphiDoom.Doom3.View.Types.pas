{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - shared types                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.Types;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3;

const
  /// <summary>Client size of the window of the viewer</summary>
  D3_VIEW_WIDTH = 1280;
  D3_VIEW_HEIGHT = 720;

type
  /// <summary>The viewer cannot show the map; the message says why</summary>
  ED3ViewException = class(Exception);

  /// <summary>A color of a vertex, bytes in the order OpenGL reads them</summary>
  TD3ViewColor = packed record
    Red: Byte;
    Green: Byte;
    Blue: Byte;
    Alpha: Byte;
  end;

  /// <summary>A vertex of the scene as it goes to the card: position, texture coordinates, color</summary>
  TD3ViewVertex = packed record
    Position: TGeoVec3;
    S: Single;
    T: Single;
    Color: TD3ViewColor;
  end;

  /// <summary>How a batch is drawn: solid, cut out by the alpha of the image, or blended over the solid ones</summary>
  TD3ViewDrawMode = (vdmOpaque, vdmAlphaTest, vdmBlended);

  /// <summary>What the viewer takes from a material</summary>
  TD3ViewMaterial = record
    /// <summary>False for a material that draws nothing (nodraw, portal sky)</summary>
    Visible: Boolean;
    /// <summary>The image of the base stage; empty when there is none that can be loaded</summary>
    ImageName: string;
    Mode: TD3ViewDrawMode;
    /// <summary>GLS_SRCBLEND_* and GLS_DSTBLEND_* of a blended material</summary>
    BlendBits: Integer;
    /// <summary>The image does not repeat</summary>
    Clamp: Boolean;
    /// <summary>Drawn a little nearer (decals)</summary>
    PolygonOffset: Boolean;
  end;

  /// <summary>The file a model name stands for, and what its modelDef adds to it</summary>
  TD3ViewModelInfo = record
    /// <summary>A .md5mesh, .ase or .lwo file of the game</summary>
    MeshPath: string;
    /// <summary>The skin of the modelDef; empty when it has none</summary>
    Skin: string;
    /// <summary>Where the modelDef moves the model, in its own coordinates</summary>
    Offset: TGeoVec3;
  end;

  /// <summary>Where the camera is and where it looks (degrees; Z is up, yaw 0 looks along +X)</summary>
  TD3ViewPose = record
    Position: TGeoVec3;
    Yaw: Single;
    Pitch: Single;
  end;

  /// <summary>What the player asks in one frame</summary>
  TD3ViewInput = record
    /// <summary>-1, 0 or 1</summary>
    Forward: Integer;
    /// <summary>-1, 0 or 1</summary>
    Right: Integer;
    /// <summary>-1, 0 or 1</summary>
    Up: Integer;
    Fast: Boolean;
    /// <summary>Movement of the mouse in pixels, positive to the right and down</summary>
    LookX: Integer;
    LookY: Integer;
    /// <summary>The player asked to leave</summary>
    Quit: Boolean;
  end;

  /// <summary>What the command line of the viewer asks</summary>
  TD3ViewOptions = record
    MapName: string;
    BasePath: string;
    SavePath: string;
    CdPath: string;
    DevPath: string;
    Game: string;
    GameBase: string;
  end;

implementation

end.

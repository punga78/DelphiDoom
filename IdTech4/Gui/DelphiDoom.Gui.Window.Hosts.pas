{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - the hosts of the marker and render windows        }
{                                                                              }
{  What idMarkerWindow and idRenderWindow (ui\MarkerWindow.cpp, RenderWindow.  }
{  cpp of Doom 3, id Software, GPL v3) ask of the engine: a list of files, a   }
{  scratch image, a render world and the game edit functions.                  }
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
unit DelphiDoom.Gui.Window.Hosts;

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Gui.Material.Intf;

type
  /// <summary>fileSystem->ListFiles( path, ".tga", false, true ): the full names of the files of a folder</summary>
  IGuiFileLister = interface
    ['{4C8E2B71-9D35-4F0A-B6E4-71A3D05C8F51}']
    /// <summary>
    ///   Lists the files of a folder that end in an extension (the marker window uses it for the .tga images
    ///   that sit next to a stats file).
    /// </summary>
    /// <param name="APath">The folder, with the trailing slash.</param>
    /// <param name="AExtension">Including the dot, for example <c>.tga</c>.</param>
    /// <returns>The full names of the files, empty if the folder has none.</returns>
    function ListFiles(const APath, AExtension: AnsiString): TArray<AnsiString>;
  end;

  /// <summary>image->UploadScratch: the pixels (4 bytes each) of the first stage of a material</summary>
  IGuiScratchImages = interface
    ['{4C8E2B71-9D35-4F0A-B6E4-71A3D05C8F52}']
    /// <summary>
    ///   Replaces the image of the first stage of a material with pixels built by the caller (the marker
    ///   window draws the graph of its stats this way).
    /// </summary>
    /// <param name="AMaterial">The material whose first stage is replaced.</param>
    /// <param name="APixels">
    ///   Four bytes per pixel in the order red, green, blue, alpha (a little-endian Cardinal is <c>$AABBGGRR</c>),
    ///   row after row.
    /// </param>
    /// <param name="AWidth">Width of the image in pixels.</param>
    /// <param name="AHeight">Height of the image in pixels.</param>
    procedure UploadScratch(const AMaterial: IGuiMaterial; const APixels: TArray<Cardinal>; const AWidth, AHeight: Integer);
  end;

  /// <summary>renderLight_t, the part that the window sets</summary>
  TGuiRenderLight = record
    Origin: TIdVec3;
    Red: Single;
    Green: Single;
    Blue: Single;
  end;

  /// <summary>renderEntity_t, the part that the window sets: the rotation is the angles in degrees (the host makes the axis)</summary>
  TGuiRenderEntity = record
    HasModel: Boolean;
    NumJoints: Integer;
    Origin: AnsiString;
    Pitch: Single;
    Yaw: Single;
    Roll: Single;
    ModelName: AnsiString;
  end;

  /// <summary>renderView_t, the part that the window sets</summary>
  TGuiRenderView = record
    ViewOrigin: TIdVec3;
    X: Single;
    Y: Single;
    Width: Single;
    Height: Single;
    FovX: Single;
    FovY: Single;
    Time: Integer;
  end;

  /// <summary>idRenderWorld, the calls of idRenderWindow</summary>
  IGuiRenderWorld = interface
    ['{4C8E2B71-9D35-4F0A-B6E4-71A3D05C8F53}']
    /// <summary>
    ///   Empties the world and prepares it for a new scene (<c>idRenderWorld::InitFromMap</c> with no map
    ///   name); the render window calls it each time it needs to rebuild its light and model.
    /// </summary>
    procedure InitFromMap;
    /// <summary>
    ///   Adds a light to the world.
    /// </summary>
    /// <returns>The handle to give to <c>UpdateLightDef</c>.</returns>
    function AddLightDef(const ALight: TGuiRenderLight): Integer;
    /// <summary>
    ///   Changes the origin and color of a light that was added with <c>AddLightDef</c>.
    /// </summary>
    /// <param name="AHandle">The handle returned by <c>AddLightDef</c>.</param>
    procedure UpdateLightDef(const AHandle: Integer; const ALight: TGuiRenderLight);
    /// <summary>
    ///   Adds a model to the world; the window calls it only when the entity has a model.
    /// </summary>
    /// <returns>The handle to give to <c>UpdateEntityDef</c>.</returns>
    function AddEntityDef(const AEntity: TGuiRenderEntity): Integer;
    /// <summary>
    ///   Changes the rotation (and the rest of the description) of an entity that was added with
    ///   <c>AddEntityDef</c>.
    /// </summary>
    /// <param name="AHandle">The handle returned by <c>AddEntityDef</c>.</param>
    procedure UpdateEntityDef(const AHandle: Integer; const AEntity: TGuiRenderEntity);
    /// <summary>
    ///   Draws the world seen from the view. The window calls it once per draw, with a field of view of 90
    ///   degrees across and the matching vertical angle for the shape of its rectangle.
    /// </summary>
    procedure RenderScene(const AView: TGuiRenderView);
  end;

  /// <summary>renderSystem->AllocRenderWorld and gameEdit: the world of a render window and the model and the animation of the game</summary>
  IGuiRenderHost = interface
    ['{4C8E2B71-9D35-4F0A-B6E4-71A3D05C8F54}']
    /// <summary>
    ///   Makes an empty world for one render window; the window creates it the first time it is drawn and
    ///   keeps it.
    /// </summary>
    function AllocRenderWorld: IGuiRenderWorld;
    /// <summary>ParseSpawnArgsToRenderEntity of a func_static with a model and an origin</summary>
    function ParseModelEntity(const AModelName, AOrigin: AnsiString): TGuiRenderEntity;
    /// <summary>ANIM_GetAnimFromEntityDef and ANIM_GetLength: the length of the animation, 0 if there is none</summary>
    function AnimationLength(const AAnimClass, AAnimName: AnsiString): Integer;
    /// <summary>ANIM_CreateAnimFrame at a time inside the animation</summary>
    procedure CreateAnimationFrame(const AAnimClass, AAnimName: AnsiString; const ATime: Integer);
  end;

implementation

end.
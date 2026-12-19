{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - what the scene of a map is made from              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.MapUi.SceneSetup;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Level.Intf, DelphiDoom.War.Campaign.Intf, DelphiDoom.War.Objectives.Intf,
  DelphiDoom.War.Sound.Intf,
  DelphiDoom.War.Map.Intf, DelphiDoom.War.Model.Intf, DelphiDoom.War.Model.Rescue.Intf, DelphiDoom.War.Ui.Intf,
  DelphiDoom.War.Ui.SceneBase;

type
  /// <summary>What the scene of a map is made from: the level and its tileset, the tables and the services of the game</summary>
  TWarMapSceneSetup = record
    Services: TWarSceneServices;
    Level: IWarLevel;
    TilesetPixels: TBytes;
    Units: IWarUnitCatalog;
    Objectives: IWarObjectives;
    /// <summary>The rules of missions that the port adds to the table of the C (nil: none, only the table plays)</summary>
    PortMissions: IWarPortMissions;
    Random: IWarRandom;
    /// <summary>The map type of the original (the index of the level info)</summary>
    MapType: Integer;
    /// <summary>
    ///   True for the directions of a C built with gcc (the enum is unsigned, a unit that turns from north to the left
    ///   keeps north), which is what the reference of the parity is; False is MSVC
    /// </summary>
    UnsignedDirections: Boolean;
    /// <summary>A custom game starts with the camera on its first unit (map->hasCustomCameraStart and the center)</summary>
    HasCameraStart: Boolean;
    CameraCenterX: Integer;
    CameraCenterY: Integer;
  end;

implementation

end.

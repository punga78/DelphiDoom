{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.ActionContext.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes,
  DelphiDoom.Keen.ActionView.Intf, DelphiDoom.Keen.ActorPhysics.Intf, DelphiDoom.Keen.GameEvents.Intf,
  DelphiDoom.Keen.ObjectList.Intf, DelphiDoom.Keen.PlayState.Intf, DelphiDoom.Keen.Random.Intf,
  DelphiDoom.Keen.StateTable.Intf, DelphiDoom.Keen.WorkingMap.Intf;

type
  /// <summary>What every group of actions shares: the parts of the game and the helpers of kd_act1.c (DoGravity, AccelerateX, ChangeState...)</summary>
  IKeenActionContext = interface
    /// <summary>Returns the object list.</summary>
    ['{C41F7A92-0D63-4B8E-A5C9-27E1B80D4F36}']
    function GetObjects: IKeenObjectList;
    /// <summary>Returns the state table.</summary>
    function GetStates: IKeenStateTable;
    /// <summary>Returns the random number source.</summary>
    function GetRandom: IKeenRandom;
    /// <summary>Returns the game event sink.</summary>
    function GetEvents: IKeenGameEvents;
    /// <summary>Returns the view service.</summary>
    function GetView: IKeenActionView;
    /// <summary>Returns the actor physics service.</summary>
    function GetPhysics: IKeenActorPhysics;
    /// <summary>Returns the play state.</summary>
    function GetPlay: IKeenPlayState;
    /// <summary>Returns the working map.</summary>
    function GetMap: IKeenWorkingMap;
    /// <summary>The map of the level that is played</summary>
    procedure SetMap(const AMap: IKeenWorkingMap);
    /// <summary>A tile of a plane (mapsegs[plane]); 0 outside the map, where the C reads other memory</summary>
    function Tile(APlane, ATileX, ATileY: Integer): Integer;
    /// <summary>tinf[NORTHWALL+tile] and the like; 0 for a tile that the table does not have</summary>
    function NorthWall(ATile: Integer): Integer;
    /// <summary>Returns the east wall property of the tile.</summary>
    function EastWall(ATile: Integer): Integer;
    /// <summary>Returns the south wall property of the tile.</summary>
    function SouthWall(ATile: Integer): Integer;
    /// <summary>Returns the west wall property of the tile.</summary>
    function WestWall(ATile: Integer): Integer;
    /// <summary>Returns the inside property of the tile.</summary>
    function InTile(ATile: Integer): Integer;
    /// <summary>Switches the object to the given state.</summary>
    procedure ChangeState(AObject: PKeenObject; AState: Integer);
    /// <summary>Applies gravity to the object for the current frame.</summary>
    procedure DoGravity(AObject: PKeenObject);
    /// <summary>Accelerates the object horizontally in the given direction up to the given maximum speed.</summary>
    procedure AccelerateX(AObject: PKeenObject; ADirection, AMax: Integer);
    /// <summary>Applies horizontal friction to the object.</summary>
    procedure FrictionX(AObject: PKeenObject);
    /// <summary>Runs the standard projectile think routine for the object.</summary>
    procedure ProjectileThink(AObject: PKeenObject);
    /// <summary>The RF_PlaceSprite of PLACESPRITE: the shape of the actor at its place</summary>
    procedure PlaceSprite(AObject: PKeenObject; APriority: Integer);
    /// <summary>The bounce of PowerReact and ProjectileReact: the speeds after the hit on the floor; gives the speed that is left</summary>
    function BounceOffFloor(AObject: PKeenObject): Cardinal;
    /// <summary>Object list.</summary>
    property Objects: IKeenObjectList read GetObjects;
    /// <summary>State table.</summary>
    property States: IKeenStateTable read GetStates;
    /// <summary>Random number source.</summary>
    property Random: IKeenRandom read GetRandom;
    /// <summary>Game event sink.</summary>
    property Events: IKeenGameEvents read GetEvents;
    /// <summary>View service.</summary>
    property View: IKeenActionView read GetView;
    /// <summary>Actor physics service.</summary>
    property Physics: IKeenActorPhysics read GetPhysics;
    /// <summary>Play state.</summary>
    property Play: IKeenPlayState read GetPlay;
    /// <summary>Working map.</summary>
    property Map: IKeenWorkingMap read GetMap;
  end;

implementation

end.

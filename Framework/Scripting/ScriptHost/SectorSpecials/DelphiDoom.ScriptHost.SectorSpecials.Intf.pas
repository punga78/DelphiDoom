{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the gateway to the specials of the sectors        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  The classes of the specials of the scripts know nothing of sectors, lines   }
{  and thinkers: they build the arguments and ask this gateway, which the      }
{  engine implements with the EVH_* and PO_* procedures of the map.            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.SectorSpecials.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  DelphiDoom.ScriptHost.SectorSpecials.Types;

type
  /// <summary>
  ///   Starts the specials of the map for a script. Every function gives back what the special of
  ///   the engine gives back (true if something was started). The arguments are var because the
  ///   engine may read them again: the same buffer is passed to two specials in a row by
  ///   PS_FloorAndCeiling_LowerRaise
  /// </summary>
  IScriptSectorSpecials = interface
    /// <summary>
    /// Starts a ceiling special of the given kind, with the arguments laid out as the engine special
    /// reads them.
    /// </summary>
    /// <param name="AArguments">
    ///   The 8 special arguments; passed by reference since the engine may read them again.
    /// </param>
    /// <param name="AKind">Kind of ceiling movement.</param>
    /// <returns>True if the engine started something.</returns>
    ['{5E2B8D14-93A7-4C60-B1F8-0D47A6C3E952}']
    function DoCeiling(var AArguments: TScriptSpecialArguments; const AKind: TScriptCeilingKind): Boolean;
    /// <summary>
    /// Stops the crushing ceilings that have the tag in the first argument.
    /// </summary>
    /// <param name="AArguments">The 8 special arguments; byte 0 holds the tag.</param>
    /// <returns>True if the engine stopped something.</returns>
    function CeilingCrushStop(var AArguments: TScriptSpecialArguments): Boolean;
    /// <summary>
    /// Starts a door special of the given kind.
    /// </summary>
    /// <param name="AArguments">The 8 special arguments.</param>
    /// <param name="AKind">Kind of door movement.</param>
    /// <returns>True if the engine started something.</returns>
    function DoDoor(var AArguments: TScriptSpecialArguments; const AKind: TScriptDoorKind): Boolean;
    /// <summary>
    /// Starts a floor special of the given kind.
    /// </summary>
    /// <param name="AArguments">The 8 special arguments.</param>
    /// <param name="AKind">Kind of floor movement.</param>
    /// <returns>True if the engine started something.</returns>
    function DoFloor(var AArguments: TScriptSpecialArguments; const AKind: TScriptFloorKind): Boolean;
    /// <summary>
    /// Moves the floor and the ceiling of the tagged sectors together, down or up.
    /// </summary>
    /// <param name="AArguments">The 8 special arguments.</param>
    /// <param name="ARaise">True to raise, False to lower.</param>
    /// <returns>True if the engine started something.</returns>
    function DoFloorAndCeiling(var AArguments: TScriptSpecialArguments; const ARaise: Boolean): Boolean;
    /// <summary>
    /// Stops the crushing floors that have the tag in the first argument.
    /// </summary>
    /// <param name="AArguments">The 8 special arguments; byte 0 holds the tag.</param>
    /// <returns>True if the engine stopped something.</returns>
    function FloorCrushStop(var AArguments: TScriptSpecialArguments): Boolean;
    /// <summary>
    /// Starts a waggle (wave motion) on the floor of the tagged sectors.
    /// </summary>
    /// <param name="ATag">Sector tag.</param>
    /// <param name="AAmplitude">Height of the wave.</param>
    /// <param name="AFrequency">Speed of the wave.</param>
    /// <param name="AOffset">Phase offset.</param>
    /// <param name="ATime">Duration.</param>
    /// <returns>True if the engine started something.</returns>
    function StartFloorWaggle(const ATag, AAmplitude, AFrequency, AOffset, ATime: Integer): Boolean;
    /// <summary>
    /// Starts a light effect of the given kind on the tagged sectors.
    /// </summary>
    /// <param name="AArguments">The 8 special arguments; byte 0 holds the tag.</param>
    /// <param name="AKind">Kind of light effect.</param>
    /// <returns>True if the engine started something.</returns>
    function SpawnLight(var AArguments: TScriptSpecialArguments; const AKind: TScriptLightKind): Boolean;
    /// <summary>Starts a flash of lightning (Hexen)</summary>
    procedure ForceLightning(const ATics: Integer);
    /// <summary>
    /// Builds a pillar from the floor and ceiling of the tagged sectors.
    /// </summary>
    /// <param name="AArguments">The 8 special arguments.</param>
    /// <param name="ACrush">True if the pillar crushes things in its way.</param>
    /// <returns>True if the engine started something.</returns>
    function BuildPillar(var AArguments: TScriptSpecialArguments; const ACrush: Boolean): Boolean;
    /// <summary>
    /// Opens a pillar of the tagged sectors.
    /// </summary>
    /// <param name="AArguments">The 8 special arguments.</param>
    /// <returns>True if the engine started something.</returns>
    function OpenPillar(var AArguments: TScriptSpecialArguments): Boolean;
    /// <summary>
    /// Starts a platform (lift) special of the given kind.
    /// </summary>
    /// <param name="AArguments">The 8 special arguments.</param>
    /// <param name="AKind">Kind of platform movement.</param>
    /// <returns>True if the engine started something.</returns>
    function DoPlat(var AArguments: TScriptSpecialArguments; const AKind: TScriptPlatKind): Boolean;
    /// <summary>
    /// Opens a polyobject door.
    /// </summary>
    /// <param name="AArguments">The 8 special arguments.</param>
    /// <param name="AKind">Slide or swing.</param>
    /// <returns>True if the engine started something.</returns>
    function OpenPolyDoor(var AArguments: TScriptSpecialArguments; const AKind: TScriptPolyDoorKind): Boolean;
    /// <summary>
    /// Moves a polyobject.
    /// </summary>
    /// <param name="AArguments">The 8 special arguments.</param>
    /// <param name="ATimesEight">True if the distance is to be multiplied by 8.</param>
    /// <param name="AOverride">True if the move overrides one already in progress.</param>
    /// <returns>True if the engine started something.</returns>
    function MovePoly(var AArguments: TScriptSpecialArguments; const ATimesEight, AOverride: Boolean): Boolean;
    /// <summary>
    /// Rotates a polyobject.
    /// </summary>
    /// <param name="AArguments">The 8 special arguments.</param>
    /// <param name="ADirection">1 for left (the scripts pass 1 for the Left functions), -1 for right.</param>
    /// <param name="AOverride">True if the rotation overrides one already in progress.</param>
    /// <returns>True if the engine started something.</returns>
    function RotatePoly(var AArguments: TScriptSpecialArguments; const ADirection: Integer;
      const AOverride: Boolean): Boolean;
  end;

implementation

end.

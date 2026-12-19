{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the bodies of the specials of the sectors         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.SectorSpecials.Functions.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  DelphiDoom.ScriptHost.SectorSpecials.Ceilings,
  DelphiDoom.ScriptHost.SectorSpecials.Doors,
  DelphiDoom.ScriptHost.SectorSpecials.Floors,
  DelphiDoom.ScriptHost.SectorSpecials.Lights,
  DelphiDoom.ScriptHost.SectorSpecials.Pillars,
  DelphiDoom.ScriptHost.SectorSpecials.Plats,
  DelphiDoom.ScriptHost.SectorSpecials.Polyobjects;

type
  /// <summary>
  ///   What the PS_* routines of psi_map.pas forward to: the seven classes of the specials of
  ///   the sectors. The objects belong to the one that implements the interface and live as long
  ///   as it does
  /// </summary>
  IScriptSectorSpecialFunctions = interface
    /// <summary>
    /// The door specials class.
    /// </summary>
    ['{B7A31E60-4D95-4F28-8C1B-62E0D9A57F34}']
    function Doors: TScriptDoorSpecials;
    /// <summary>
    /// The ceiling specials class.
    /// </summary>
    function Ceilings: TScriptCeilingSpecials;
    /// <summary>
    /// The floor specials class.
    /// </summary>
    function Floors: TScriptFloorSpecials;
    /// <summary>
    /// The light specials class.
    /// </summary>
    function Lights: TScriptLightSpecials;
    /// <summary>
    /// The platform specials class.
    /// </summary>
    function Plats: TScriptPlatSpecials;
    /// <summary>
    /// The pillar specials class.
    /// </summary>
    function Pillars: TScriptPillarSpecials;
    /// <summary>
    /// The polyobject specials class.
    /// </summary>
    function Polyobjects: TScriptPolyobjectSpecials;
  end;

implementation

end.

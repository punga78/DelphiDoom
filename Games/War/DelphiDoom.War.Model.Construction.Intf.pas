{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - what building and training ask of the game         }
{                                                                              }
{  Port of war1 (acoto87/war1), (c) 2019 Alejandro Coto Gutierrez, zlib        }
{  License (see Games\War\LICENSE-war1.txt). This is an altered version.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.Construction.Intf;

{$I DelphiDoom.War.inc}

interface

type
  /// <summary>
  ///   The things around the model that the states of building, repairing, training and collapsing need: the images
  ///   (how many frames a building under construction has), the sounds and the fog of war. The calls are rare (once per
  ///   purchase, once per building), never per unit and tic, so an interface is fine
  /// </summary>
  IWarConstructionHost = interface
    ['{A4C7E193-5D28-4B60-9E1F-83B6D2A05C47}']
    /// <summary>
    ///   The frames of the sprite that a unit of the type has when it is made (the original reads them from the resource
    ///   of the image of DATA.WAR): the model only keeps the number
    /// </summary>
    function UnitFrames(AUnitType: Integer): Integer;
    /// <summary>The frames of the image of a building of the type while it is built (buildingsData[type].buildingResource)</summary>
    function ConstructionFrames(AUnitType: Integer): Integer;
    /// <summary>wa_createAudio: a sound by its id (WAR_SOUND_* of the Construction.Types)</summary>
    procedure PlaySound(AAudioId: Integer);
    /// <summary>wa_createAudioRandom: one of the sounds from the first id to the last</summary>
    procedure PlayRandomSound(AFromId, AToId: Integer);
    /// <summary>wa_playAcknowledgementSound: the worker or the unit answers the order of the player</summary>
    procedure Acknowledge(APlayer: Integer);
    /// <summary>not wmap_isTileUnknown: the tile is not in the black of the fog of war (always true without fog)</summary>
    function IsTileKnown(ATileX, ATileY: Integer): Boolean;
  end;

implementation

end.

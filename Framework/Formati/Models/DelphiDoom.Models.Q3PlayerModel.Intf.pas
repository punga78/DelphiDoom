{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3PlayerModel                              }
{  the files of a player model: contracts                                      }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): renderer\       }
{  tr_image.c (RE_RegisterSkin), renderer\tr_model.c, renderer\tr_mesh.c and   }
{  cgame\cg_players.c. Copyright (C) 1999-2005 Id Software, Inc. This unit is  }
{  derived from the Quake III Arena source code and is therefore available     }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Q3PlayerModel.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Static.Md3.Intf, DelphiDoom.Models.Q3Player.Intf,
  DelphiDoom.Models.Q3Player.Skin.Types, DelphiDoom.Models.Q3Player.Skin.Intf;

type
  /// <summary>The parts of a player as CG_RegisterClientModelname leaves them in the clientInfo_t</summary>
  IQ3PlayerModel = interface
    /// <summary>Getter of LegsModel.</summary>
    ['{B1D75E02-8F36-4A49-9C61-E7A04F3D2B85}']
    function GetLegsModel: IMd3Model;
    /// <summary>Getter of TorsoModel.</summary>
    function GetTorsoModel: IMd3Model;
    /// <summary>Getter of HeadModel.</summary>
    function GetHeadModel: IMd3Model;
    /// <summary>Getter of LegsSkin.</summary>
    function GetLegsSkin: IQ3Skin;
    /// <summary>Getter of TorsoSkin.</summary>
    function GetTorsoSkin: IQ3Skin;
    /// <summary>Getter of HeadSkin.</summary>
    function GetHeadSkin: IQ3Skin;
    /// <summary>Getter of Animation.</summary>
    function GetAnimation: IQ3AnimationConfig;
    /// <summary>Getter of IconFile.</summary>
    function GetIconFile: AnsiString;
    /// <summary>The lower.md3 model; never nil in a model the loader returned.</summary>
    property LegsModel: IMd3Model read GetLegsModel;
    /// <summary>The upper.md3 model; never nil in a model the loader returned.</summary>
    property TorsoModel: IMd3Model read GetTorsoModel;
    /// <summary>The head MD3, from the player folder or from heads/; never nil in a loaded model.</summary>
    property HeadModel: IMd3Model read GetHeadModel;
    /// <summary>Skin of the legs; the registry's default skin if the handle was not valid.</summary>
    property LegsSkin: IQ3Skin read GetLegsSkin;
    /// <summary>Skin of the torso, with the same default-skin fallback as LegsSkin.</summary>
    property TorsoSkin: IQ3Skin read GetTorsoSkin;
    /// <summary>Skin of the head, with the same default-skin fallback as LegsSkin.</summary>
    property HeadSkin: IQ3Skin read GetHeadSkin;
    /// <summary>The parsed animation.cfg of the model.</summary>
    property Animation: IQ3AnimationConfig read GetAnimation;
    /// <summary>The file of the icon of the model</summary>
    property IconFile: AnsiString read GetIconFile;
  end;

implementation

end.

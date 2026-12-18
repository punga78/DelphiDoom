{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - Quake III player models, skin files and     }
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
unit DelphiDoom.Models.Q3Player.Skin.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Models.Static.Md3.Intf,
  DelphiDoom.Models.Q3Player.Intf,
  DelphiDoom.Models.Q3Player.Skin.Types;

type
  /// <summary>skin_t: the shader of each surface of a model, by the (lowercase) name of the surface</summary>
  IQ3Skin = interface
    /// <summary>Getter of Name: the path the skin was registered with, as given.</summary>
    ['{3A7D5C19-E804-4B62-9F31-C60B1D8A7E25}']
    function GetName: AnsiString;
    /// <summary>Getter of SurfaceCount: how many surface entries the skin holds.</summary>
    function GetSurfaceCount: Integer;
    /// <summary>Getter of Surfaces.</summary>
    /// <exception cref="EArgumentOutOfRangeException">AIndex is outside 0 to SurfaceCount - 1.</exception>
    function GetSurface(const AIndex: Integer): TQ3SkinSurface;
    /// <summary>The game path of the skin, with the extension</summary>
    property Name: AnsiString read GetName;
    /// <summary>Number of surfaces; a skin built from a single shader name has one, with an empty surface name.</summary>
    property SurfaceCount: Integer read GetSurfaceCount;
    /// <summary>The surface (lowercase name and shader) at a zero-based index, in file order.</summary>
    property Surfaces[const AIndex: Integer]: TQ3SkinSurface read GetSurface;
    /// <summary>The first surface with exactly that name (strcmp); False if there is none</summary>
    function FindShader(const ASurfaceName: AnsiString; out AShader: AnsiString): Boolean;
  end;

implementation

end.

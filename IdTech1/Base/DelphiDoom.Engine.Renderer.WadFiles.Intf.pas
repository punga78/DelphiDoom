{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the files of the renderer that w_wad opens as WADs     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.WadFiles.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The part of W_AddFile (w_wad) that depends on the renderer of the program (issue #252, slice 3):
  ///   which extensions, besides those of the WADs of the games, are WADs and not one lump. Cold: once per
  ///   file added
  /// </summary>
  IEngineRendererWadFiles = interface
    ['{2C7E9A15-4B3D-4E86-9F21-8D5A6C0B3E47}']
    /// <summary>
    ///   True when a file with the extension AExtension (upper case, with the dot) holds a WAD of the
    ///   renderer: none in software, the nodes of glBSP ('.GWA') in OpenGL
    /// </summary>
    function OpensAsWad(const AExtension: string): Boolean;
  end;

implementation

end.

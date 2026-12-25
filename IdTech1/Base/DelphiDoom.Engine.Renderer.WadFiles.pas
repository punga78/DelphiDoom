{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the files of the software renderer opened as WADs      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.WadFiles;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.WadFiles.Intf;

type
  /// <summary>
  ///   IEngineRendererWadFiles of the software renderer: W_AddFile (w_wad.pas) without OPENGL had no
  ///   extension of the renderer, so a '.GWA' file is one lump
  /// </summary>
  TEngineRendererWadFiles = class(TInterfacedObject, IEngineRendererWadFiles)
  public
    /// <summary>Always false: the software renderer has no WAD files of its own</summary>
    function OpensAsWad(const AExtension: string): Boolean;
  end;

implementation

{ TEngineRendererWadFiles }

function TEngineRendererWadFiles.OpensAsWad(const AExtension: string): Boolean;
begin
  Result := False;
end;

end.
